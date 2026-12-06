// Contract for in-app updates from GitHub Releases (SPEC §10). Session 5 implements it.

class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.notes,
    required this.apkUrl,
    required this.sha256Url,
  });

  /// From the tag `mobile-v{version}`.
  final String version;
  final String notes;
  final Uri apkUrl;
  final Uri sha256Url;
}

abstract interface class UpdateService {
  /// Null when offline, up to date, or the check fails (silently).
  Future<ReleaseInfo?> checkForUpdate();

  /// Download progress 0..1; verifies SHA-256, backs up the database, then opens
  /// the Android installer. Throws if the checksum does not match.
  Stream<double> downloadAndInstall(ReleaseInfo release);
}
