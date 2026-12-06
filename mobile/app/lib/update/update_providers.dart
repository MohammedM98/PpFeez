// Providers for the update flow (SPEC §10); the design session builds the screens.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../app/providers.dart';
import 'github_updates.dart';
import 'update.dart';

final updateServiceProvider = Provider<GithubUpdateService>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return GithubUpdateService(
    client: client,
    db: ref.watch(databaseProvider),
    currentVersion: () async => (await PackageInfo.fromPlatform()).version,
    downloadDir: getTemporaryDirectory, // FileProvider shares cache/updates/
    backupDir: getApplicationDocumentsDirectory,
  );
});

/// The release to offer at startup, or null (none, offline, or auto-check off).
final startupUpdateProvider = FutureProvider<ReleaseInfo?>(
  (ref) => ref.watch(updateServiceProvider).checkOnStartup(),
);

/// "Check now" from settings: ignores the auto-check switch.
final manualUpdateCheckProvider = FutureProvider.autoDispose<ReleaseInfo?>(
  (ref) => ref.watch(updateServiceProvider).checkForUpdate(),
);

/// The settings switch; after `setAutoCheck`, invalidate this provider.
final autoUpdateCheckProvider = FutureProvider<bool>(
  (ref) => ref.watch(updateServiceProvider).autoCheckEnabled(),
);

/// Download progress 0..1, then Android's installer opens. Errors are
/// [UpdateException] with an Arabic message.
final updateDownloadProvider = StreamProvider.autoDispose
    .family<double, ReleaseInfo>(
      (ref, release) =>
          ref.watch(updateServiceProvider).downloadAndInstall(release),
    );
