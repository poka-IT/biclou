import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/app_updater.dart';
import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../core/pref_keys.dart';
import '../data/update/github_releases.dart';
import '../domain/app_update.dart';
import 'environment.dart';
import 'services.dart';

part 'app_update.g.dart';

/// Lifecycle of the GitHub APK self-updater.
enum UpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  verifying,
  needsPermission,
  readyToInstall,
  failed,
}

/// Immutable state exposed to the map banner, update sheet and settings.
final class AppUpdateState {
  const AppUpdateState({
    this.channel = UpdateChannel.none,
    this.phase = UpdatePhase.idle,
    this.release,
    this.storeUpdate,
    this.dismissedVersion,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.downloadedPath,
    this.failure,
  });

  /// Active update channel for this installation (GitHub APK, Google Play,
  /// App Store, or none for F-Droid / unmanaged sideloads).
  final UpdateChannel channel;
  final UpdatePhase phase;
  final AppRelease? release;
  final StoreUpdateInfo? storeUpdate;
  final String? dismissedVersion;
  final int receivedBytes;
  final int totalBytes;
  final String? downloadedPath;
  final AppFailure? failure;

  /// True when an update channel is active for this installation.
  bool get eligible => channel != UpdateChannel.none;

  /// True for Google Play and App Store installations, where updates are
  /// opened in the platform store rather than downloaded as an APK.
  bool get isStoreManaged =>
      channel == UpdateChannel.googlePlay || channel == UpdateChannel.appStore;

  /// True when a newer version is available on the active channel.
  bool get hasUpdate => release != null || storeUpdate != null;

  /// Version string of the available update, regardless of channel.
  String? get availableVersion => release?.version ?? storeUpdate?.version;

  /// Short release notes for the available update.
  String get availableNotes => release?.notes ?? storeUpdate?.notes ?? '';

  /// Whether the non-blocking update banner should show on the map.
  bool get showBanner =>
      eligible && availableVersion != null && dismissedVersion != availableVersion;

  /// Download completion from `0.0` to `1.0`, or null while total size is unknown.
  double? get progress => totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;

  bool get isBusy =>
      phase == UpdatePhase.checking ||
      phase == UpdatePhase.downloading ||
      phase == UpdatePhase.verifying;

  AppUpdateState copyWith({
    UpdateChannel? channel,
    UpdatePhase? phase,
    AppRelease? Function()? release,
    StoreUpdateInfo? Function()? storeUpdate,
    String? Function()? dismissedVersion,
    int? receivedBytes,
    int? totalBytes,
    String? Function()? downloadedPath,
    AppFailure? Function()? failure,
  }) => AppUpdateState(
    channel: channel ?? this.channel,
    phase: phase ?? this.phase,
    release: release == null ? this.release : release(),
    storeUpdate: storeUpdate == null ? this.storeUpdate : storeUpdate(),
    dismissedVersion: dismissedVersion == null ? this.dismissedVersion : dismissedVersion(),
    receivedBytes: receivedBytes ?? this.receivedBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    downloadedPath: downloadedPath == null ? this.downloadedPath : downloadedPath(),
    failure: failure == null ? this.failure : failure(),
  );
}

/// Coordinates startup checks, manual checks, store update prompts (Google
/// Play and App Store), and GitHub APK download/verification/install.
///
/// Inactive on F-Droid and other unmanaged installations.
// keepAlive: holds update check and download progress across screens.
@Riverpod(keepAlive: true)
class AppUpdateController extends _$AppUpdateController {
  bool _channelResolved = false;
  bool _startupRan = false;
  bool _checking = false;
  CancelToken? _downloadCancel;

  @override
  AppUpdateState build() {
    ref.onDispose(() {
      _downloadCancel?.cancel();
      _downloadCancel = null;
    });
    return const AppUpdateState();
  }

  /// Runs once at app startup. Resolves the update channel, restores any
  /// cached newer release, and queries the channel source if the throttle
  /// interval has elapsed. Network failures stay silent.
  Future<void> checkOnStartup() async {
    if (_startupRan) return;
    _startupRan = true;
    final channel = await _ensureChannel();
    if (channel == UpdateChannel.none || !ref.mounted) return;

    final env = ref.read(appEnvironmentProvider);
    final prefs = ref.read(preferencesProvider);
    final dismissed = prefs.getString(PrefKeys.updateDismissedVersion);

    if (channel == UpdateChannel.githubApk) {
      unawaited(_cleanStaleApks(env.cacheDir, env.appVersion));
      final cached = _readCachedRelease();
      if (isUpdateAvailable(currentVersion: env.appVersion, release: cached)) {
        state = state.copyWith(
          phase: UpdatePhase.available,
          release: () => cached,
          dismissedVersion: () => dismissed,
        );
      } else {
        state = state.copyWith(dismissedVersion: () => dismissed);
      }
    } else {
      final cached = _readCachedStoreUpdate();
      if (isStoreUpdateAvailable(currentVersion: env.appVersion, update: cached)) {
        state = state.copyWith(
          phase: UpdatePhase.available,
          storeUpdate: () => cached,
          dismissedVersion: () => dismissed,
        );
      } else {
        state = state.copyWith(dismissedVersion: () => dismissed);
      }
    }

    final lastCheckedRaw = prefs.getString(PrefKeys.updateCheckedAt);
    final lastChecked = lastCheckedRaw == null ? null : DateTime.tryParse(lastCheckedRaw);
    if (!shouldRunAutoCheck(now: clock.now().toUtc(), lastCheckedAt: lastChecked)) {
      log.d('update', 'startup check throttled', {'lastCheckedAt': lastCheckedRaw});
      return;
    }
    await _performCheck(channel, silent: true);
  }

  /// Manual check triggered by the user from settings. Bypasses the throttle
  /// interval and reports errors or up-to-date status.
  Future<void> checkNow() async {
    final channel = await _ensureChannel();
    if (channel == UpdateChannel.none || !ref.mounted || _checking) return;
    if (state.phase == UpdatePhase.downloading || state.phase == UpdatePhase.verifying) return;
    state = state.copyWith(phase: UpdatePhase.checking, failure: () => null);
    await _performCheck(channel, silent: false);
  }

  /// Downloads (or reuses a verified cached) APK, verifies its SHA-256 and
  /// signing certificate, and hands it to Android's package installer.
  Future<void> downloadAndInstall() async {
    final release = state.release;
    if (state.channel != UpdateChannel.githubApk || release == null) return;
    if (state.phase == UpdatePhase.downloading || state.phase == UpdatePhase.verifying) return;

    final env = ref.read(appEnvironmentProvider);
    final updater = ref.read(appUpdaterProvider);
    final destination = File('${env.cacheDir.path}/updates/Biclou-${release.version}.apk');

    // Reuse an already-downloaded APK if its checksum and signature still hold.
    if (await _isUsableCachedApk(destination, release)) {
      log.i('update', 'reusing verified cached apk', {'version': release.version});
      await _launchInstall(destination.path);
      return;
    }

    final cancel = CancelToken();
    _downloadCancel = cancel;
    var lastProgressMs = 0;
    state = state.copyWith(
      phase: UpdatePhase.downloading,
      receivedBytes: 0,
      totalBytes: release.apkSize,
      failure: () => null,
    );

    final File downloaded;
    try {
      downloaded = await ref
          .read(githubReleasesProvider)
          .downloadApk(
            release.apkUrl,
            destination,
            expectedSha256: release.apkSha256,
            cancel: cancel,
            onProgress: (received, total) {
              if (!ref.mounted) return;
              final nowMs = clock.now().millisecondsSinceEpoch;
              final resolvedTotal = total > 0 ? total : release.apkSize;
              // Throttle widget rebuilds while always reporting completion.
              if (received == resolvedTotal || nowMs - lastProgressMs >= 80) {
                lastProgressMs = nowMs;
                state = state.copyWith(receivedBytes: received, totalBytes: resolvedTotal);
              }
            },
          );
    } on AppFailure catch (f) {
      _downloadCancel = null;
      if (!ref.mounted) return;
      if (f.kind == FailureKind.cancelled) {
        state = state.copyWith(
          phase: UpdatePhase.available,
          receivedBytes: 0,
          failure: () => null,
        );
      } else {
        state = state.copyWith(phase: UpdatePhase.failed, failure: () => f);
      }
      return;
    } finally {
      if (identical(_downloadCancel, cancel)) _downloadCancel = null;
    }

    if (!ref.mounted) return;
    state = state.copyWith(phase: UpdatePhase.verifying);

    final sigOk = await updater.verifyApkSignatureMatchesApp(downloaded.path);
    if (!ref.mounted) return;
    if (!sigOk) {
      try {
        if (downloaded.existsSync()) downloaded.deleteSync();
      } catch (_) {}
      final f = AppFailure(
        FailureKind.badResponse,
        code: 'update.signatureMismatch',
        operation: 'update.verify',
      );
      log.failure('update', f, 'downloaded apk signature does not match installed app');
      state = state.copyWith(
        phase: UpdatePhase.failed,
        downloadedPath: () => null,
        failure: () => f,
      );
      return;
    }

    await _launchInstall(downloaded.path);
  }

  /// Cancels an in-flight APK download.
  void cancelDownload() {
    _downloadCancel?.cancel('cancelled by user');
    _downloadCancel = null;
    if (state.phase == UpdatePhase.downloading) {
      state = state.copyWith(
        phase: UpdatePhase.available,
        receivedBytes: 0,
        failure: () => null,
      );
    }
  }

  /// Opens Android's "Install unknown apps" settings screen for Biclou.
  Future<void> openPermissionSettings() async {
    if (!state.eligible) return;
    await ref.read(appUpdaterProvider).openInstallPermissionSettings();
  }

  /// Called when the app returns to the foreground: if the user just granted
  /// install permission in Android settings, resumes installation immediately.
  Future<void> onAppResumed() async {
    if (state.phase != UpdatePhase.needsPermission) return;
    final path = state.downloadedPath;
    if (path == null) return;
    final allowed = await ref.read(appUpdaterProvider).canRequestPackageInstalls();
    if (!ref.mounted || !allowed) return;
    await _launchInstall(path);
  }

  /// Hides the map banner for the currently offered version. The update stays
  /// accessible from settings.
  Future<void> dismissBanner() async {
    final version = state.availableVersion;
    if (version == null) return;
    state = state.copyWith(dismissedVersion: () => version);
    await ref.read(preferencesProvider).setString(PrefKeys.updateDismissedVersion, version);
  }

  Future<UpdateChannel> _ensureChannel() async {
    if (_channelResolved) return state.channel;
    final info = await ref.read(appUpdaterProvider).installInfo();
    _channelResolved = true;
    final channel = resolveUpdateChannel(info);
    log.i('update', 'channel', {
      'channel': channel.name,
      'android': info.isAndroid,
      'ios': info.isIOS,
      'compiled': info.compileEnabled,
      'installer': info.installerPackage,
    });
    if (ref.mounted) {
      state = state.copyWith(channel: channel);
    }
    return channel;
  }

  Future<void> _performCheck(UpdateChannel channel, {required bool silent}) async {
    if (channel == UpdateChannel.githubApk) {
      await _performGitHubCheck(silent: silent);
    } else if (channel == UpdateChannel.googlePlay || channel == UpdateChannel.appStore) {
      await _performStoreCheck(channel, silent: silent);
    }
  }

  Future<void> _performGitHubCheck({required bool silent}) async {
    if (_checking) return;
    _checking = true;
    final env = ref.read(appEnvironmentProvider);
    final prefs = ref.read(preferencesProvider);
    final etag = prefs.getString(PrefKeys.updateEtag);
    try {
      final fetched = await ref.read(githubReleasesProvider).fetchLatest(etag: etag);
      if (!ref.mounted) return;
      await prefs.setString(PrefKeys.updateCheckedAt, clock.now().toUtc().toIso8601String());

      final AppRelease? latest;
      switch (fetched) {
        case GitHubReleaseNotModified():
          latest = _readCachedRelease();
        case GitHubReleaseFetched(:final release, :final etag):
          latest = release;
          if (etag != null && etag.isNotEmpty) {
            await prefs.setString(PrefKeys.updateEtag, etag);
          } else {
            await prefs.remove(PrefKeys.updateEtag);
          }
          if (release != null) {
            await prefs.setString(PrefKeys.updateCachedRelease, jsonEncode(release.toJson()));
          } else {
            await prefs.remove(PrefKeys.updateCachedRelease);
          }
      }

      if (!ref.mounted) return;
      if (isUpdateAvailable(currentVersion: env.appVersion, release: latest)) {
        final sameRelease = state.release?.version == latest!.version;
        state = state.copyWith(
          phase: UpdatePhase.available,
          release: () => latest,
          downloadedPath: sameRelease ? null : () => null,
          failure: () => null,
        );
      } else {
        state = state.copyWith(
          phase: UpdatePhase.upToDate,
          release: () => null,
          downloadedPath: () => null,
          failure: () => null,
        );
      }
    } on AppFailure catch (f) {
      if (!ref.mounted) return;
      if (silent) {
        // Keep whatever cached release state was already displayed; never nag on startup.
        if (state.phase == UpdatePhase.checking) {
          state = state.copyWith(
            phase: state.hasUpdate ? UpdatePhase.available : UpdatePhase.idle,
          );
        }
      } else {
        state = state.copyWith(phase: UpdatePhase.failed, failure: () => f);
      }
    } finally {
      _checking = false;
    }
  }

  Future<void> _performStoreCheck(UpdateChannel channel, {required bool silent}) async {
    if (_checking) return;
    _checking = true;
    final env = ref.read(appEnvironmentProvider);
    final prefs = ref.read(preferencesProvider);
    try {
      final raw = await ref.read(storeUpdateLookupProvider).fetchLatest(channel);
      if (!ref.mounted) return;
      await prefs.setString(PrefKeys.updateCheckedAt, clock.now().toUtc().toIso8601String());

      final sanitized = raw == null
          ? null
          : StoreUpdateInfo(
              version: raw.version,
              notes: sanitizeStoreNotes(raw.notes),
              storeUrl: raw.storeUrl,
            );
      if (sanitized != null) {
        await prefs.setString(PrefKeys.updateCachedStoreRelease, jsonEncode(sanitized.toJson()));
      } else {
        await prefs.remove(PrefKeys.updateCachedStoreRelease);
      }

      if (!ref.mounted) return;
      if (isStoreUpdateAvailable(currentVersion: env.appVersion, update: sanitized)) {
        state = state.copyWith(
          phase: UpdatePhase.available,
          storeUpdate: () => sanitized,
          failure: () => null,
        );
      } else {
        state = state.copyWith(
          phase: UpdatePhase.upToDate,
          storeUpdate: () => null,
          failure: () => null,
        );
      }
    } on AppFailure catch (f) {
      if (!ref.mounted) return;
      if (silent) {
        if (state.phase == UpdatePhase.checking) {
          state = state.copyWith(
            phase: state.hasUpdate ? UpdatePhase.available : UpdatePhase.idle,
          );
        }
      } else {
        state = state.copyWith(phase: UpdatePhase.failed, failure: () => f);
      }
    } finally {
      _checking = false;
    }
  }

  Future<bool> _isUsableCachedApk(File file, AppRelease release) async {
    if (!file.existsSync()) return false;
    final sha = release.apkSha256;
    if (sha != null && !await verifyFileSha256(file, sha)) return false;
    return ref.read(appUpdaterProvider).verifyApkSignatureMatchesApp(file.path);
  }

  Future<void> _launchInstall(String path) async {
    final updater = ref.read(appUpdaterProvider);
    final allowed = await updater.canRequestPackageInstalls();
    if (!ref.mounted) return;
    if (!allowed) {
      state = state.copyWith(
        phase: UpdatePhase.needsPermission,
        downloadedPath: () => path,
        failure: () => null,
      );
      return;
    }
    try {
      await updater.installApk(path);
      if (!ref.mounted) return;
      state = state.copyWith(
        phase: UpdatePhase.readyToInstall,
        downloadedPath: () => path,
        failure: () => null,
      );
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'update.install');
      log.failure('update', f, 'failed to launch package installer');
      if (ref.mounted) {
        state = state.copyWith(phase: UpdatePhase.failed, failure: () => f);
      }
    }
  }

  AppRelease? _readCachedRelease() {
    final raw = ref.read(preferencesProvider).getString(PrefKeys.updateCachedRelease);
    if (raw == null || raw.isEmpty) return null;
    try {
      return AppRelease.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  StoreUpdateInfo? _readCachedStoreUpdate() {
    final raw = ref.read(preferencesProvider).getString(PrefKeys.updateCachedStoreRelease);
    if (raw == null || raw.isEmpty) return null;
    try {
      return StoreUpdateInfo.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> _cleanStaleApks(Directory cacheDir, String currentVersion) async {
    final dir = Directory('${cacheDir.path}/updates');
    if (!dir.existsSync()) return;
    try {
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (isStaleUpdateApk(name, currentVersion)) {
          try {
            await entity.delete();
            log.i('update', 'cleaned stale apk', {'file': name});
          } catch (_) {}
        }
      }
    } catch (_) {}
  }
}
