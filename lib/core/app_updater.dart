import 'json.dart';

/// How the running app can discover and deliver updates.
enum UpdateChannel { none, githubApk, googlePlay, appStore }

/// Where the running app came from and how it was signed, used to decide
/// which [UpdateChannel] applies.
final class AppInstallInfo {
  const AppInstallInfo({
    required this.isAndroid,
    this.isIOS = false,
    required this.compileEnabled,
    required this.isReleaseBuild,
    this.installerPackage,
    this.signingCertSha256,
  });

  final bool isAndroid;
  final bool isIOS;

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

/// Latest version advertised by Google Play or the App Store.
final class StoreUpdateInfo {
  const StoreUpdateInfo({required this.version, this.notes = '', required this.storeUrl});

  /// Semantic version string (e.g. `1.0.13`).
  final String version;

  /// Short release notes from the store listing, or empty when unavailable.
  final String notes;

  /// Store listing URL opened when the user chooses to update.
  final Uri storeUrl;

  Map<String, Object?> toJson() => {
    'version': version,
    'notes': notes,
    'storeUrl': storeUrl.toString(),
  };

  static StoreUpdateInfo? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = raw.cast<String, Object?>();
    final version = json.str('version');
    final storeUrlRaw = json.str('storeUrl');
    if (version == null || version.isEmpty || storeUrlRaw == null) return null;
    final storeUrl = Uri.tryParse(storeUrlRaw);
    if (storeUrl == null) return null;
    return StoreUpdateInfo(version: version, notes: json.str('notes') ?? '', storeUrl: storeUrl);
  }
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

/// Platform seam that queries Google Play or the App Store for the latest
/// published version (backed by `package:upgrader` in `lib/platform/`).
///
/// Not `final`: tests substitute fakes with `implements`.
abstract class StoreUpdateLookup {
  /// Looks up the latest version published on [channel] (`googlePlay` or
  /// `appStore`). Returns null when the app is not listed or unreadable.
  /// Throws an `AppFailure` on network errors.
  Future<StoreUpdateInfo?> fetchLatest(UpdateChannel channel);
}
