// UpdateService over GitHub Releases (SPEC §10): mobile releases are tagged
// mobile-v{X.Y.Z}; desktop ones (v{X.Y.Z}) share the repository and are skipped.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../data/database.dart';
import '../l10n/strings_ar.dart';
import 'update.dart';

final releasesUrl = Uri.parse(
  'https://api.github.com/repos/MohammedM98/PpFeez/releases?per_page=20',
);

/// Settings key; absent means on (SPEC §10: check at startup by default).
const autoCheckKey = 'updates.auto_check';

/// A failed update step, with an Arabic message ready to show.
class UpdateException implements Exception {
  const UpdateException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Strict X.Y.Z (a "+build" suffix is ignored). Null for anything else,
/// including pre-releases, so they are never offered.
List<int>? parseVersion(String v) {
  final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)(\+\d+)?$').firstMatch(v.trim());
  return m == null ? null : [for (var i = 1; i <= 3; i++) int.parse(m[i]!)];
}

/// Negative if a < b, 0 if equal, positive if a > b.
int compareVersions(List<int> a, List<int> b) {
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] - b[i];
  }
  return 0;
}

/// The newest mobile release above [current] in a GitHub `/releases` response,
/// or null. Releases missing either asset are skipped.
ReleaseInfo? pickRelease(List<dynamic> releases, String current) {
  final cur = parseVersion(current);
  if (cur == null) return null;
  ReleaseInfo? best;
  List<int>? bestV;
  for (final r in releases) {
    if (r is! Map || r['draft'] == true || r['prerelease'] == true) continue;
    final tag = r['tag_name'];
    if (tag is! String || !tag.startsWith('mobile-v')) continue;
    final version = tag.substring('mobile-v'.length);
    final v = parseVersion(version);
    if (v == null || compareVersions(v, cur) <= 0) continue;
    if (bestV != null && compareVersions(v, bestV) <= 0) continue;
    Uri? asset(String name) {
      for (final a in r['assets'] as List? ?? const []) {
        if (a is Map && a['name'] == name) {
          final url = Uri.tryParse('${a['browser_download_url']}');
          return url != null && url.scheme == 'https' ? url : null;
        }
      }
      return null;
    }

    final apk = asset('ppfeez-$version.apk');
    final sum = asset('ppfeez-$version.apk.sha256');
    if (apk == null || sum == null) continue;
    best = ReleaseInfo(
      version: version,
      notes: '${r['body'] ?? ''}'.trim(),
      apkUrl: apk,
      sha256Url: sum,
    );
    bestV = v;
  }
  return best;
}

class GithubUpdateService implements UpdateService {
  GithubUpdateService({
    required this.client,
    required this.db,
    required this.currentVersion,
    required this.downloadDir,
    required this.backupDir,
    Future<void> Function(String apkPath)? install,
  }) : install = install ?? openAndroidInstaller;

  final http.Client client;
  final AppDatabase db;
  final Future<String> Function() currentVersion;
  final Future<Directory> Function() downloadDir;
  final Future<Directory> Function() backupDir;
  final Future<void> Function(String apkPath) install;

  Future<bool> autoCheckEnabled() async {
    final row = await (db.select(
      db.settings,
    )..where((s) => s.key.equals(autoCheckKey))).getSingleOrNull();
    return row?.value != '0';
  }

  Future<void> setAutoCheck(bool on) => db
      .into(db.settings)
      .insertOnConflictUpdate(
        SettingsCompanion.insert(key: autoCheckKey, value: on ? '1' : '0'),
      );

  /// The startup check: null when the owner turned automatic checks off.
  Future<ReleaseInfo?> checkOnStartup() async =>
      await autoCheckEnabled() ? checkForUpdate() : null;

  @override
  Future<ReleaseInfo?> checkForUpdate() async {
    try {
      final res = await client
          .get(releasesUrl, headers: {'Accept': 'application/vnd.github+json'})
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      return pickRelease(jsonDecode(res.body) as List, await currentVersion());
    } catch (_) {
      return null; // offline, rate-limited, bad JSON: the check fails silently (SPEC §10)
    }
  }

  @override
  Stream<double> downloadAndInstall(ReleaseInfo release) async* {
    final expected = await _expectedSha256(release.sha256Url);
    final dir = Directory('${(await downloadDir()).path}/updates');
    // Only the APK being installed is kept; older downloads are ~20 MB each.
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final apk = File('${dir.path}/ppfeez-${release.version}.apk');

    try {
      final res = await client.send(http.Request('GET', release.apkUrl));
      if (res.statusCode != 200) {
        throw const UpdateException(S.updateDownloadFailed);
      }
      final total = res.contentLength;
      final sink = apk.openWrite();
      final hashOut = _DigestSink();
      final hasher = sha256.startChunkedConversion(hashOut);
      var received = 0;
      var lastPct = -1;
      try {
        // A stalled connection fails instead of hanging the progress forever.
        await for (final chunk in res.stream.timeout(
          const Duration(seconds: 60),
        )) {
          sink.add(chunk);
          hasher.add(chunk);
          received += chunk.length;
          if (total != null && total > 0) {
            final pct = received * 100 ~/ total;
            if (pct != lastPct) {
              lastPct = pct;
              yield pct / 100;
            }
          }
        }
      } finally {
        await sink.close();
      }
      hasher.close();
      if (hashOut.value.toString() != expected) {
        throw const UpdateException(S.updateChecksumMismatch);
      }
    } catch (e) {
      if (await apk.exists()) await apk.delete();
      if (e is UpdateException) rethrow;
      throw const UpdateException(S.updateDownloadFailed);
    }

    await _backupDatabase();
    yield 1;
    await install(apk.path);
  }

  Future<String> _expectedSha256(Uri url) async {
    try {
      final res = await client.get(url).timeout(const Duration(seconds: 30));
      // sha256sum format: "<64 hex>  ppfeez-X.Y.Z.apk"
      final hex = res.body.trim().split(RegExp(r'\s+')).first.toLowerCase();
      if (res.statusCode == 200 && RegExp(r'^[0-9a-f]{64}$').hasMatch(hex)) {
        return hex;
      }
    } catch (_) {}
    throw const UpdateException(S.updateDownloadFailed);
  }

  /// A consistent copy of the live database, kept in case the new version's
  /// migration goes wrong. Each update replaces the previous backup.
  Future<void> _backupDatabase() async {
    final dir = Directory('${(await backupDir()).path}/backups');
    await dir.create(recursive: true);
    final out = File('${dir.path}/ppfeez-before-update.sqlite');
    // VACUUM INTO refuses an existing file.
    if (await out.exists()) await out.delete();
    try {
      await db.customStatement('VACUUM INTO ?', [out.path]);
    } catch (_) {
      throw const UpdateException(S.updateBackupFailed);
    }
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

const _installer = MethodChannel('ppfeez/installer');

/// Hands the APK to Android's package installer (MainActivity.kt). When the
/// owner has not allowed installs from this app yet, Android's settings page
/// for it is opened instead and the owner retries after allowing it.
Future<void> openAndroidInstaller(String apkPath) async {
  try {
    await _installer.invokeMethod<void>('install', {'path': apkPath});
  } on PlatformException catch (e) {
    throw UpdateException(
      e.code == 'NEEDS_PERMISSION'
          ? S.updateAllowInstalls
          : S.updateInstallFailed,
    );
  }
}
