import 'dart:convert';
import 'dart:io';

import 'package:biclou/core/app_updater.dart';
import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/kv_store.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/update/github_releases.dart';
import 'package:biclou/domain/app_update.dart';
import 'package:biclou/state/app_update.dart';
import 'package:biclou/state/environment.dart';
import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

const _eligibleInstall = AppInstallInfo(
  isAndroid: true,
  compileEnabled: true,
  isReleaseBuild: true,
  installerPackage: 'com.google.android.packageinstaller',
  signingCertSha256: uploadCertSha256,
);

AppRelease _release(String version, {String? sha256Hex, int size = 73400320}) => AppRelease(
  version: version,
  tagName: 'v$version',
  notes: '- Nouveauté A\n- Correction B',
  htmlUrl: Uri.parse('https://github.com/poka-IT/biclou/releases/tag/v$version'),
  apkUrl: Uri.parse(
    'https://github.com/poka-IT/biclou/releases/download/v$version/Biclou-$version.apk',
  ),
  apkName: 'Biclou-$version.apk',
  apkSize: size,
  apkSha256: sha256Hex,
);

AppEnvironment _env(Directory dir, {String version = '1.0.11'}) => AppEnvironment(
  supportDir: dir,
  cacheDir: Directory('${dir.path}/cache')..createSync(recursive: true),
  logDir: Directory('${dir.path}/logs')..createSync(recursive: true),
  appVersion: version,
  buildNumber: '12',
  userAgent: 'Biclou/$version',
  device: const {},
);

void main() {
  late Directory tempDir;

  setUp(() => tempDir = Directory.systemTemp.createTempSync('biclou-upd-state-'));
  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('startup check never queries GitHub on Google Play installs', () async {
    final github = FakeGitHubReleasesClient(fetchResult: GitHubReleaseFetched(_release('1.0.12')));
    final storeLookup = FakeStoreUpdateLookup();
    final container = testContainer(
      overrides: testOverrides(
        env: _env(tempDir),
        updater: FakeAppUpdater(
          info: const AppInstallInfo(
            isAndroid: true,
            compileEnabled: true,
            isReleaseBuild: true,
            installerPackage: 'com.android.vending',
            signingCertSha256: uploadCertSha256,
          ),
        ),
        storeUpdateLookup: storeLookup,
        githubReleases: github,
      ),
    );
    addTearDown(container.dispose);

    await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
    final state = container.read(appUpdateControllerProvider);
    expect(state.channel, UpdateChannel.googlePlay);
    expect(state.showBanner, isFalse);
    expect(github.fetchEtags, isEmpty);
    expect(storeLookup.requestedChannels, [UpdateChannel.googlePlay]);
  });

  test('startup check detects newer release, caches ETag and cleans stale APKs', () async {
    final env = _env(tempDir);
    final updatesDir = Directory('${env.cacheDir.path}/updates')..createSync(recursive: true);
    final oldApk = File('${updatesDir.path}/Biclou-1.0.11.apk')..writeAsBytesSync([1, 2, 3]);
    final partial = File('${updatesDir.path}/Biclou-1.0.12.apk.part')..writeAsBytesSync([1]);
    final futureApk = File('${updatesDir.path}/Biclou-1.0.12.apk')..writeAsBytesSync([4, 5, 6]);

    final prefs = MemoryKeyValueStore();
    final release = _release('1.0.12');
    final github = FakeGitHubReleasesClient(
      fetchResult: GitHubReleaseFetched(release, etag: '"etag-12"'),
    );
    final container = testContainer(
      overrides: testOverrides(
        env: env,
        prefs: prefs,
        updater: FakeAppUpdater(info: _eligibleInstall),
        githubReleases: github,
      ),
    );
    addTearDown(container.dispose);

    await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
    // Allow unawaited stale cleanup to finish.
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final state = container.read(appUpdateControllerProvider);
    expect(state.eligible, isTrue);
    expect(state.phase, UpdatePhase.available);
    expect(state.release?.version, '1.0.12');
    expect(state.showBanner, isTrue);
    expect(prefs.getString(PrefKeys.updateEtag), '"etag-12"');
    expect(prefs.getString(PrefKeys.updateCheckedAt), isNotNull);
    expect(oldApk.existsSync(), isFalse);
    expect(partial.existsSync(), isFalse);
    expect(futureApk.existsSync(), isTrue);
  });

  test('startup check respects 6-hour throttle while still showing cached release', () async {
    final now = DateTime.utc(2026, 12, 18, 12);
    final cached = _release('1.0.12');
    final prefs = MemoryKeyValueStore({
      PrefKeys.updateCheckedAt: now.subtract(const Duration(hours: 2)).toIso8601String(),
      PrefKeys.updateCachedRelease: jsonEncode(cached.toJson()),
    });
    final github = FakeGitHubReleasesClient();
    final container = testContainer(
      overrides: testOverrides(
        env: _env(tempDir),
        prefs: prefs,
        updater: FakeAppUpdater(info: _eligibleInstall),
        githubReleases: github,
      ),
    );
    addTearDown(container.dispose);

    await withClock(Clock.fixed(now), () async {
      await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
    });

    expect(github.fetchEtags, isEmpty);
    final state = container.read(appUpdateControllerProvider);
    expect(state.phase, UpdatePhase.available);
    expect(state.release?.version, '1.0.12');
    expect(state.showBanner, isTrue);
  });

  test('startup check stays silent on network error while manual check reports it', () async {
    final github = FakeGitHubReleasesClient(fetchError: AppFailure(FailureKind.offline));
    final container = testContainer(
      overrides: testOverrides(
        env: _env(tempDir),
        updater: FakeAppUpdater(info: _eligibleInstall),
        githubReleases: github,
      ),
    );
    addTearDown(container.dispose);

    final ctrl = container.read(appUpdateControllerProvider.notifier);
    await ctrl.checkOnStartup();
    expect(container.read(appUpdateControllerProvider).failure, isNull);
    expect(container.read(appUpdateControllerProvider).phase, UpdatePhase.idle);

    await ctrl.checkNow();
    expect(container.read(appUpdateControllerProvider).phase, UpdatePhase.failed);
    expect(container.read(appUpdateControllerProvider).failure?.kind, FailureKind.offline);
  });

  test('handles 304 Not Modified using cached release', () async {
    final cached = _release('1.0.12');
    final prefs = MemoryKeyValueStore({
      PrefKeys.updateEtag: '"etag-12"',
      PrefKeys.updateCachedRelease: jsonEncode(cached.toJson()),
    });
    final github = FakeGitHubReleasesClient(fetchResult: const GitHubReleaseNotModified());
    final container = testContainer(
      overrides: testOverrides(
        env: _env(tempDir),
        prefs: prefs,
        updater: FakeAppUpdater(info: _eligibleInstall),
        githubReleases: github,
      ),
    );
    addTearDown(container.dispose);

    await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
    expect(github.fetchEtags, ['"etag-12"']);
    expect(container.read(appUpdateControllerProvider).release?.version, '1.0.12');
  });

  test('dismissing hides banner for that version only', () async {
    final prefs = MemoryKeyValueStore();
    final github = FakeGitHubReleasesClient(fetchResult: GitHubReleaseFetched(_release('1.0.12')));
    final container = testContainer(
      overrides: testOverrides(
        env: _env(tempDir),
        prefs: prefs,
        updater: FakeAppUpdater(info: _eligibleInstall),
        githubReleases: github,
      ),
    );
    addTearDown(container.dispose);

    final ctrl = container.read(appUpdateControllerProvider.notifier);
    await ctrl.checkOnStartup();
    expect(container.read(appUpdateControllerProvider).showBanner, isTrue);

    await ctrl.dismissBanner();
    expect(container.read(appUpdateControllerProvider).showBanner, isFalse);
    expect(prefs.getString(PrefKeys.updateDismissedVersion), '1.0.12');

    // A newer release shows the banner again.
    github.fetchResult = GitHubReleaseFetched(_release('1.0.13'));
    await ctrl.checkNow();
    expect(container.read(appUpdateControllerProvider).showBanner, isTrue);
  });

  test('downloads APK, checks permission, resumes on return, and reuses cached APK', () async {
    final apkBytes = utf8.encode('verified-apk-content');
    final sha = sha256.convert(apkBytes).toString();
    final updater = FakeAppUpdater(info: _eligibleInstall, canInstall: false);
    final github = FakeGitHubReleasesClient(
      fetchResult: GitHubReleaseFetched(_release('1.0.12', sha256Hex: sha, size: apkBytes.length)),
      apkBytes: apkBytes,
    );
    final container = testContainer(
      overrides: testOverrides(
        env: _env(tempDir),
        updater: updater,
        githubReleases: github,
      ),
    );
    addTearDown(container.dispose);

    final ctrl = container.read(appUpdateControllerProvider.notifier);
    await ctrl.checkOnStartup();
    await ctrl.downloadAndInstall();

    expect(github.downloadedUrls, hasLength(1));
    expect(container.read(appUpdateControllerProvider).phase, UpdatePhase.needsPermission);
    expect(updater.installedPaths, isEmpty);

    await ctrl.openPermissionSettings();
    expect(updater.permissionSettingsOpened, 1);

    // User grants permission and returns to Biclou.
    updater.canInstall = true;
    await ctrl.onAppResumed();
    expect(container.read(appUpdateControllerProvider).phase, UpdatePhase.readyToInstall);
    expect(updater.installedPaths, hasLength(1));

    // Tapping install again reuses the verified file on disk without re-downloading.
    await ctrl.downloadAndInstall();
    expect(github.downloadedUrls, hasLength(1));
    expect(updater.installedPaths, hasLength(2));
  });

  test('deletes APK and fails when signing certificate does not match', () async {
    final env = _env(tempDir);
    final updater = FakeAppUpdater(info: _eligibleInstall, signatureMatches: false);
    final github = FakeGitHubReleasesClient(fetchResult: GitHubReleaseFetched(_release('1.0.12')));
    final container = testContainer(
      overrides: testOverrides(env: env, updater: updater, githubReleases: github),
    );
    addTearDown(container.dispose);

    final ctrl = container.read(appUpdateControllerProvider.notifier);
    await ctrl.checkOnStartup();
    await ctrl.downloadAndInstall();

    final state = container.read(appUpdateControllerProvider);
    expect(state.phase, UpdatePhase.failed);
    expect(state.failure?.code, 'update.signatureMismatch');
    expect(updater.installedPaths, isEmpty);
    expect(File('${env.cacheDir.path}/updates/Biclou-1.0.12.apk').existsSync(), isFalse);
  });

  group('store channels (Google Play and App Store)', () {
    const playInstall = AppInstallInfo(
      isAndroid: true,
      compileEnabled: false,
      isReleaseBuild: true,
      installerPackage: 'com.android.vending',
    );
    const iosInstall = AppInstallInfo(
      isAndroid: false,
      isIOS: true,
      compileEnabled: false,
      isReleaseBuild: true,
    );
    const fdroidInstall = AppInstallInfo(
      isAndroid: true,
      compileEnabled: false,
      isReleaseBuild: true,
      installerPackage: 'org.fdroid.fdroid',
    );

    test('Google Play checks Play Store on startup, caches update, and dismisses banner', () async {
      final prefs = MemoryKeyValueStore();
      final github = FakeGitHubReleasesClient();
      final storeLookup = FakeStoreUpdateLookup(
        result: StoreUpdateInfo(
          version: '1.0.12',
          notes: '• Favoris dans le planificateur',
          storeUrl: Uri.parse('https://play.google.com/store/apps/details?id=legal.p2p.biclou'),
        ),
      );
      final container = testContainer(
        overrides: testOverrides(
          env: _env(tempDir),
          prefs: prefs,
          updater: FakeAppUpdater(info: playInstall),
          storeUpdateLookup: storeLookup,
          githubReleases: github,
        ),
      );
      addTearDown(container.dispose);

      final ctrl = container.read(appUpdateControllerProvider.notifier);
      await ctrl.checkOnStartup();

      final state = container.read(appUpdateControllerProvider);
      expect(state.channel, UpdateChannel.googlePlay);
      expect(state.eligible, isTrue);
      expect(state.isStoreManaged, isTrue);
      expect(state.phase, UpdatePhase.available);
      expect(state.availableVersion, '1.0.12');
      expect(state.showBanner, isTrue);
      expect(storeLookup.requestedChannels, [UpdateChannel.googlePlay]);
      expect(github.fetchEtags, isEmpty);

      await ctrl.dismissBanner();
      expect(container.read(appUpdateControllerProvider).showBanner, isFalse);
      expect(prefs.getString(PrefKeys.updateDismissedVersion), '1.0.12');
    });

    test('iOS App Store checks App Store on startup and reports failure on manual check', () async {
      final storeLookup = FakeStoreUpdateLookup(
        result: StoreUpdateInfo(
          version: '1.0.12',
          notes: '• Planificateur amélioré',
          storeUrl: Uri.parse('https://apps.apple.com/fr/app/id6847208932'),
        ),
      );
      final container = testContainer(
        overrides: testOverrides(
          env: _env(tempDir),
          updater: FakeAppUpdater(info: iosInstall),
          storeUpdateLookup: storeLookup,
        ),
      );
      addTearDown(container.dispose);

      final ctrl = container.read(appUpdateControllerProvider.notifier);
      await ctrl.checkOnStartup();

      expect(container.read(appUpdateControllerProvider).channel, UpdateChannel.appStore);
      expect(container.read(appUpdateControllerProvider).availableVersion, '1.0.12');
      expect(storeLookup.requestedChannels, [UpdateChannel.appStore]);

      storeLookup.error = AppFailure(FailureKind.offline, operation: 'update.store.appStore');
      await ctrl.checkNow();
      expect(container.read(appUpdateControllerProvider).phase, UpdatePhase.failed);
      expect(container.read(appUpdateControllerProvider).failure?.kind, FailureKind.offline);
    });

    test('F-Droid stays completely inactive and performs no network requests', () async {
      final github = FakeGitHubReleasesClient();
      final storeLookup = FakeStoreUpdateLookup();
      final container = testContainer(
        overrides: testOverrides(
          env: _env(tempDir),
          updater: FakeAppUpdater(info: fdroidInstall),
          storeUpdateLookup: storeLookup,
          githubReleases: github,
        ),
      );
      addTearDown(container.dispose);

      await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
      final state = container.read(appUpdateControllerProvider);
      expect(state.channel, UpdateChannel.none);
      expect(state.eligible, isFalse);
      expect(github.fetchEtags, isEmpty);
      expect(storeLookup.requestedChannels, isEmpty);
    });
  });
}
