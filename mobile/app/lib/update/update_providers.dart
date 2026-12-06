// The real update service (SPEC §10). Startup check and the settings switch are in
// lib/app/providers.dart (`updateProvider`, key [autoCheckKey]).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../data/providers.dart';
import 'github_updates.dart';
import 'update.dart';

final updateServiceProvider = Provider<UpdateService>((ref) {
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
