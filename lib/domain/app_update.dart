import '../core/app_updater.dart';
import '../data/update/github_releases.dart';

/// SHA-256 of the upload key certificate (`CN=Biclou`) signing every GitHub
/// release APK since 1.0.2 (docs/publication.md §3, fastlane/Fastfile).
const uploadCertSha256 =
    'EF:A3:DE:25:B8:E0:83:50:FB:9C:63:73:9C:34:A8:55:45:62:99:47:5A:A5:FA:BA:14:55:0F:54:24:FA:07:08';

/// How often an automatic check at startup queries GitHub. Manual checks from
/// settings ignore this interval.
const autoCheckInterval = Duration(hours: 6);

/// Store packages that manage updates themselves and sign with their own keys.
const _managedStores = {
  'com.android.vending', // Google Play
  'org.fdroid.fdroid', // F-Droid
  'org.fdroid.fdroid.privileged',
  'org.fdroid.basic',
  'com.amazon.venezia', // Amazon Appstore
  'com.huawei.appmarket', // Huawei AppGallery
  'com.sec.android.app.samsungapps', // Galaxy Store
  'com.xiaomi.market', // Xiaomi GetApps
};

/// A three-part semantic version (`major.minor.patch`).
final class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// Parses `1.0.12`, `v1.0.12` or `1.0.12+13`. Rejects pre-releases
  /// (`1.0.12-beta.1`) and malformed strings.
  static AppVersion? parse(String raw) {
    var s = raw.trim();
    if (s.startsWith('v') || s.startsWith('V')) s = s.substring(1);
    final plus = s.indexOf('+');
    if (plus != -1) s = s.substring(0, plus);
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)$').firstMatch(s);
    if (match == null) return null;
    final major = int.tryParse(match.group(1)!);
    final minor = int.tryParse(match.group(2)!);
    final patch = int.tryParse(match.group(3)!);
    if (major == null || minor == null || patch == null) return null;
    return AppVersion(major, minor, patch);
  }

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;
  bool operator <=(AppVersion other) => compareTo(other) <= 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && major == other.major && minor == other.minor && patch == other.patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Strips colons and spaces and uppercases a hex fingerprint for comparison.
String? normalizeFingerprint(String? raw) {
  if (raw == null) return null;
  final clean = raw.replaceAll(RegExp(r'[:\s-]'), '').toUpperCase();
  return RegExp(r'^[0-9A-F]{64}$').hasMatch(clean) ? clean : null;
}

/// Whether this installation is a GitHub APK eligible for in-app updates:
/// - Android only;
/// - compiled with `BICLOU_SELF_UPDATE=true` (GitHub release lane only);
/// - not installed by a store that manages its own updates;
/// - in release builds, signed with the GitHub upload certificate so Android
///   can install the update in place.
bool isEligibleForApkUpdate(AppInstallInfo info) {
  if (!info.isAndroid || !info.compileEnabled) return false;
  final installer = info.installerPackage?.trim().toLowerCase();
  if (installer != null && _managedStores.contains(installer)) return false;
  if (info.isReleaseBuild) {
    final cert = normalizeFingerprint(info.signingCertSha256);
    if (cert != normalizeFingerprint(uploadCertSha256)) return false;
  }
  return true;
}

/// Whether a startup check should contact GitHub now.
bool shouldRunAutoCheck({
  required DateTime now,
  required DateTime? lastCheckedAt,
  Duration interval = autoCheckInterval,
}) {
  if (lastCheckedAt == null) return true;
  if (now.isBefore(lastCheckedAt)) return true;
  return now.difference(lastCheckedAt) >= interval;
}

/// Whether [release] is strictly newer than [currentVersion].
bool isUpdateAvailable({required String currentVersion, required AppRelease? release}) {
  if (release == null) return false;
  final current = AppVersion.parse(currentVersion);
  final latest = AppVersion.parse(release.version);
  if (current == null || latest == null) return false;
  return latest > current;
}

/// Resolves which update channel applies to this installation:
/// - signed GitHub APK builds on Android -> [UpdateChannel.githubApk];
/// - Google Play installations on Android -> [UpdateChannel.googlePlay];
/// - App Store installations on iOS -> [UpdateChannel.appStore];
/// - F-Droid, other stores, or unsigned sideloads -> [UpdateChannel.none].
UpdateChannel resolveUpdateChannel(AppInstallInfo info) {
  if (isEligibleForApkUpdate(info)) return UpdateChannel.githubApk;
  if (info.isIOS) return UpdateChannel.appStore;
  final installer = info.installerPackage?.trim().toLowerCase();
  if (info.isAndroid && installer == 'com.android.vending') return UpdateChannel.googlePlay;
  return UpdateChannel.none;
}

/// Whether [update] from Google Play or the App Store is strictly newer than
/// [currentVersion].
bool isStoreUpdateAvailable({required String currentVersion, required StoreUpdateInfo? update}) {
  if (update == null) return false;
  final current = AppVersion.parse(currentVersion);
  final latest = AppVersion.parse(update.version);
  if (current == null || latest == null) return false;
  return latest > current;
}

/// Keeps store release notes short and clean; drops Play Store's fallback to
/// the full app description.
String sanitizeStoreNotes(String? rawNotes, {String? description}) {
  final notes = rawNotes?.trim() ?? '';
  if (notes.isEmpty) return '';
  if (description != null && notes == description.trim()) return '';
  if (notes.length > 800) return '';
  return notes;
}

/// Whether a file inside the `updates/` cache directory should be deleted on
/// startup: any incomplete `.part` file, or any APK whose version is already
/// installed (or older).
bool isStaleUpdateApk(String fileName, String currentVersion) {
  if (fileName.endsWith('.part')) return true;
  final m = RegExp(r'^Biclou-(\d+\.\d+\.\d+)\.apk$', caseSensitive: false).firstMatch(fileName);
  if (m == null) return false;
  final fileVersion = AppVersion.parse(m.group(1)!);
  final current = AppVersion.parse(currentVersion);
  if (fileVersion == null || current == null) return false;
  return fileVersion <= current;
}
