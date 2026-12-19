import 'package:biclou/core/app_updater.dart';
import 'package:biclou/data/update/github_releases.dart';
import 'package:biclou/domain/app_update.dart';
import 'package:flutter_test/flutter_test.dart';

AppRelease _release(String version) => AppRelease(
  version: version,
  tagName: 'v$version',
  notes: '- Fix',
  htmlUrl: Uri.parse('https://github.com/poka-IT/biclou/releases/tag/v$version'),
  apkUrl: Uri.parse(
    'https://github.com/poka-IT/biclou/releases/download/v$version/Biclou-$version.apk',
  ),
  apkName: 'Biclou-$version.apk',
  apkSize: 70 * 1024 * 1024,
);

void main() {
  group('AppVersion', () {
    test('parses semver with optional v prefix and build suffix', () {
      expect(AppVersion.parse('1.0.11'), const AppVersion(1, 0, 11));
      expect(AppVersion.parse('v1.2.3'), const AppVersion(1, 2, 3));
      expect(AppVersion.parse('V2.10.0+42'), const AppVersion(2, 10, 0));
    });

    test('rejects pre-releases and malformed versions', () {
      expect(AppVersion.parse('1.0.12-beta.1'), isNull);
      expect(AppVersion.parse('1.0'), isNull);
      expect(AppVersion.parse(''), isNull);
      expect(AppVersion.parse('v1.x.0'), isNull);
    });

    test('orders major, minor, patch numerically', () {
      expect(const AppVersion(1, 0, 12) > const AppVersion(1, 0, 9), isTrue);
      expect(const AppVersion(1, 1, 0) > const AppVersion(1, 0, 99), isTrue);
      expect(const AppVersion(2, 0, 0) > const AppVersion(1, 9, 9), isTrue);
      expect(const AppVersion(1, 0, 11) > const AppVersion(1, 0, 11), isFalse);
      expect(const AppVersion(1, 0, 10) <= const AppVersion(1, 0, 11), isTrue);
    });
  });

  group('isEligibleForApkUpdate', () {
    const githubReleaseInstall = AppInstallInfo(
      isAndroid: true,
      compileEnabled: true,
      isReleaseBuild: true,
      installerPackage: 'com.google.android.packageinstaller',
      signingCertSha256: uploadCertSha256,
    );

    test('allows Android GitHub APK signed with the upload key', () {
      expect(isEligibleForApkUpdate(githubReleaseInstall), isTrue);
      expect(
        isEligibleForApkUpdate(
          const AppInstallInfo(
            isAndroid: true,
            compileEnabled: true,
            isReleaseBuild: true,
            installerPackage: null,
            signingCertSha256:
                'efa3de25b8e08350fb9c63739c34a855456299475aa5faba14550f5424fa0708',
          ),
        ),
        isTrue,
      );
    });

    test('rejects non-Android or builds compiled without BICLOU_SELF_UPDATE', () {
      expect(
        isEligibleForApkUpdate(
          const AppInstallInfo(
            isAndroid: false,
            compileEnabled: true,
            isReleaseBuild: true,
            signingCertSha256: uploadCertSha256,
          ),
        ),
        isFalse,
      );
      expect(
        isEligibleForApkUpdate(
          const AppInstallInfo(
            isAndroid: true,
            compileEnabled: false,
            isReleaseBuild: true,
            signingCertSha256: uploadCertSha256,
          ),
        ),
        isFalse,
      );
    });

    test('rejects Google Play, F-Droid and other managed stores', () {
      for (final store in const [
        'com.android.vending',
        'org.fdroid.fdroid',
        'org.fdroid.fdroid.privileged',
        'org.fdroid.basic',
        'com.amazon.venezia',
        'com.huawei.appmarket',
        'com.sec.android.app.samsungapps',
        'com.xiaomi.market',
      ]) {
        expect(
          isEligibleForApkUpdate(
            AppInstallInfo(
              isAndroid: true,
              compileEnabled: true,
              isReleaseBuild: true,
              installerPackage: store,
              signingCertSha256: uploadCertSha256,
            ),
          ),
          isFalse,
          reason: store,
        );
      }
    });

    test('rejects release builds with a different or missing signing certificate', () {
      expect(
        isEligibleForApkUpdate(
          const AppInstallInfo(
            isAndroid: true,
            compileEnabled: true,
            isReleaseBuild: true,
            signingCertSha256:
                '00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF:00:11:22:33:44:55:66:77:88:99:AA:BB:CC:DD:EE:FF',
          ),
        ),
        isFalse,
      );
      expect(
        isEligibleForApkUpdate(
          const AppInstallInfo(
            isAndroid: true,
            compileEnabled: true,
            isReleaseBuild: true,
            signingCertSha256: null,
          ),
        ),
        isFalse,
      );
    });

    test('allows debug builds with compile flag for local testing', () {
      expect(
        isEligibleForApkUpdate(
          const AppInstallInfo(
            isAndroid: true,
            compileEnabled: true,
            isReleaseBuild: false,
            signingCertSha256: 'debug-key',
          ),
        ),
        isTrue,
      );
    });
  });

  group('shouldRunAutoCheck', () {
    final base = DateTime.utc(2026, 12, 18, 12);

    test('runs when never checked or past the interval', () {
      expect(shouldRunAutoCheck(now: base, lastCheckedAt: null), isTrue);
      expect(
        shouldRunAutoCheck(now: base, lastCheckedAt: base.subtract(const Duration(hours: 6))),
        isTrue,
      );
    });

    test('throttles inside the interval', () {
      expect(
        shouldRunAutoCheck(
          now: base,
          lastCheckedAt: base.subtract(const Duration(hours: 5, minutes: 59)),
        ),
        isFalse,
      );
    });

    test('recovers when clock jumped backward', () {
      expect(
        shouldRunAutoCheck(now: base, lastCheckedAt: base.add(const Duration(hours: 1))),
        isTrue,
      );
    });
  });

  group('isUpdateAvailable', () {
    test('true only when latest is strictly newer', () {
      expect(isUpdateAvailable(currentVersion: '1.0.11', release: _release('1.0.12')), isTrue);
      expect(isUpdateAvailable(currentVersion: '1.0.11+12', release: _release('1.0.12')), isTrue);
      expect(isUpdateAvailable(currentVersion: '1.0.11', release: _release('1.0.11')), isFalse);
      expect(isUpdateAvailable(currentVersion: '1.0.12', release: _release('1.0.11')), isFalse);
      expect(isUpdateAvailable(currentVersion: '1.0.11', release: null), isFalse);
    });
  });

  group('isStaleUpdateApk', () {
    test('marks partial downloads and old or equal APKs as stale', () {
      expect(isStaleUpdateApk('Biclou-1.0.12.apk.part', '1.0.11'), isTrue);
      expect(isStaleUpdateApk('Biclou-1.0.11.apk', '1.0.11'), isTrue);
      expect(isStaleUpdateApk('Biclou-1.0.10.apk', '1.0.11'), isTrue);
      expect(isStaleUpdateApk('Biclou-1.0.12.apk', '1.0.11'), isFalse);
      expect(isStaleUpdateApk('other.txt', '1.0.11'), isFalse);
    });
  });
}
