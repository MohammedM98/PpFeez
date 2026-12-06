import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ppfeez_mobile/data/database.dart';
import 'package:ppfeez_mobile/l10n/strings_ar.dart';
import 'package:ppfeez_mobile/update/github_updates.dart';
import 'package:ppfeez_mobile/update/update.dart';

Map<String, Object?> release(
  String tag, {
  bool assets = true,
  bool prerelease = false,
}) {
  final v = tag.replaceFirst(RegExp(r'^(mobile-)?v'), '');
  final base = 'https://github.com/MohammedM98/PpFeez/releases/download/$tag';
  return {
    'tag_name': tag,
    'draft': false,
    'prerelease': prerelease,
    'body': 'notes $v',
    'assets': [
      // Desktop releases carry their own assets, never ppfeez-X.Y.Z.apk.
      if (assets && tag.startsWith('mobile-')) ...[
        {
          'name': 'ppfeez-$v.apk',
          'browser_download_url': '$base/ppfeez-$v.apk',
        },
        {
          'name': 'ppfeez-$v.apk.sha256',
          'browser_download_url': '$base/ppfeez-$v.apk.sha256',
        },
      ],
      if (!tag.startsWith('mobile-'))
        {'name': 'latest.json', 'browser_download_url': '$base/latest.json'},
    ],
  };
}

void main() {
  group('versions', () {
    test('compare numerically, not as text', () {
      int cmp(String a, String b) =>
          compareVersions(parseVersion(a)!, parseVersion(b)!);
      expect(cmp('1.10.0', '1.9.0'), greaterThan(0));
      expect(cmp('2.0.0', '1.99.99'), greaterThan(0));
      expect(cmp('1.0.0+7', '1.0.0'), 0);
      expect(cmp('1.0.1', '1.0.0'), greaterThan(0));
      expect(parseVersion('1.0.0-beta'), isNull);
      expect(parseVersion('1.0'), isNull);
    });

    test('picks the newest mobile release, ignoring desktop v* tags', () {
      final list = [
        release('v9.0.0'), // desktop, higher number
        release('mobile-v1.2.0'),
        release('mobile-v1.10.0'),
        release('mobile-v2.0.0', prerelease: true),
        release('mobile-v1.11.0', assets: false), // build not attached yet
        release('mobile-v1.0.0'),
      ];
      final r = pickRelease(list, '1.0.0')!;
      expect(r.version, '1.10.0');
      expect(r.notes, 'notes 1.10.0');
      expect(r.apkUrl.path, endsWith('/mobile-v1.10.0/ppfeez-1.10.0.apk'));
      expect(r.sha256Url.path, endsWith('/ppfeez-1.10.0.apk.sha256'));
      expect(pickRelease(list, '1.10.0'), isNull);
      expect(pickRelease([release('v2.0.0')], '1.0.0'), isNull);
    });
  });

  group('service', () {
    late AppDatabase db;
    late Directory tmp;
    final apkBytes = utf8.encode('fake apk bytes' * 1000);
    String? installed;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      tmp = await Directory.systemTemp.createTemp('ppfeez_update_test');
      installed = null;
    });
    tearDown(() async {
      await db.close();
      await tmp.delete(recursive: true);
    });

    GithubUpdateService service(MockClientHandler handler) =>
        GithubUpdateService(
          client: MockClient(handler),
          db: db,
          currentVersion: () async => '1.0.0',
          downloadDir: () async => tmp,
          backupDir: () async => tmp,
          install: (path) async => installed = path,
        );

    Future<http.Response> releasesThen(http.Request req, String sum) async {
      if (req.url == releasesUrl) {
        return http.Response(
          jsonEncode([release('v3.0.0'), release('mobile-v1.1.0')]),
          200,
        );
      }
      if (req.url.path.endsWith('.sha256')) {
        return http.Response('$sum  ppfeez-1.1.0.apk\n', 200);
      }
      return http.Response.bytes(apkBytes, 200);
    }

    test('offline or server errors give null', () async {
      expect(
        await service((_) async => throw const SocketException('offline'))
            .checkForUpdate(),
        isNull,
      );
      expect(
        await service((_) async => http.Response('rate limited', 403))
            .checkForUpdate(),
        isNull,
      );
      expect(
        await service((_) async => http.Response('{not json', 200))
            .checkForUpdate(),
        isNull,
      );
    });

    test('auto-check is on by default and can be turned off', () async {
      final s = service((r) => releasesThen(r, ''));
      expect(await s.checkOnStartup(), isA<ReleaseInfo>());
      await s.setAutoCheck(false);
      expect(await s.checkOnStartup(), isNull);
      expect(await s.checkForUpdate(), isNotNull); // "check now" still works
    });

    test(
      'a matching checksum backs up the database and opens the installer',
      () async {
        await db
            .into(db.settings)
            .insert(SettingsCompanion.insert(key: 'k', value: 'v'));
        final s = service(
          (r) => releasesThen(r, sha256.convert(apkBytes).toString()),
        );
        final progress = await s
            .downloadAndInstall((await s.checkForUpdate())!)
            .toList();
        expect(progress.last, 1.0);
        expect(installed, endsWith('/updates/ppfeez-1.1.0.apk'));
        expect(await File(installed!).readAsBytes(), apkBytes);

        final backup = AppDatabase(
          NativeDatabase(
            File('${tmp.path}/backups/ppfeez-before-update.sqlite'),
          ),
        );
        expect((await backup.select(backup.settings).getSingle()).value, 'v');
        await backup.close();
      },
    );

    test('a wrong checksum is refused and the file deleted', () async {
      final s = service((r) => releasesThen(r, 'a' * 64));
      await expectLater(
        s.downloadAndInstall((await s.checkForUpdate())!).drain<void>(),
        throwsA(
          isA<UpdateException>().having(
            (e) => e.message,
            'message',
            S.updateChecksumMismatch,
          ),
        ),
      );
      expect(installed, isNull);
      expect(
        File('${tmp.path}/updates/ppfeez-1.1.0.apk').existsSync(),
        isFalse,
      );
      expect(Directory('${tmp.path}/backups').existsSync(), isFalse);
    });
  });
}
