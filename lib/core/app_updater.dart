/// Where the running app came from and how it was signed, used to decide
/// whether the GitHub APK self-updater applies.
final class AppInstallInfo {
  const AppInstallInfo({
    required this.isAndroid,
    required this.compileEnabled,
    required this.isReleaseBuild,
    this.installerPackage,
    this.signingCertSha256,
  });

  final bool isAndroid;

  /// True only for builds compiled with `--dart-define=BICLOU_SELF_UPDATE=true`
  /// (GitHub APK releases). Google Play, F-Droid and iOS builds leave it false.
  final bool compileEnabled;

  /// True for release builds, where the signing certificate must match the
  /// GitHub upload key.
  final bool isReleaseBuild;

  /// Package name of the installer reported by Android's PackageManager
  /// (e.g. `com.android.vending`, `org.fdroid.fdroid`, or null / browser /
  /// package installer when sideloaded).
  final String? installerPackage;

  /// SHA-256 fingerprint of the running APK's signing certificate.
  final String? signingCertSha256;
}

/// Platform seam for checking install origin and handing a verified APK to
/// Android's package installer.
///
/// Not `final`: tests substitute fakes with `implements`.
abstract class AppUpdater {
  /// Reads the running app's install source and signing certificate.
  Future<AppInstallInfo> installInfo();

  /// Whether Android allows this app to launch the system package installer.
  Future<bool> canRequestPackageInstalls();

  /// Opens Android's "Install unknown apps" settings page for Biclou.
  Future<void> openInstallPermissionSettings();

  /// Whether the APK at [apkPath] carries the same signing certificate as the
  /// running app, so Android can upgrade it in place.
  Future<bool> verifyApkSignatureMatchesApp(String apkPath);

  /// Launches Android's system package installer for the APK at [apkPath].
  Future<void> installApk(String apkPath);
}
