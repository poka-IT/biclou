import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/app_updater.dart';
import '../core/log/log.dart';

/// Compiled true only in `fastlane android github` (or local runs with
/// `--dart-define=BICLOU_SELF_UPDATE=true`).
const _selfUpdateCompiled = bool.fromEnvironment('BICLOU_SELF_UPDATE');

/// Platform implementation of [AppUpdater] backed by `MainActivity.kt` on
/// Android; inactive on every other platform.
final class PlatformAppUpdater implements AppUpdater {
  const PlatformAppUpdater();

  static const _channel = MethodChannel('legal.p2p.biclou/app_updater');

  @override
  Future<AppInstallInfo> installInfo() async {
    if (!Platform.isAndroid) {
      return AppInstallInfo(
        isAndroid: false,
        isIOS: Platform.isIOS,
        compileEnabled: _selfUpdateCompiled,
        isReleaseBuild: kReleaseMode,
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>('installInfo');
      return AppInstallInfo(
        isAndroid: true,
        compileEnabled: _selfUpdateCompiled,
        isReleaseBuild: kReleaseMode,
        installerPackage: raw?['installerPackage'] as String?,
        signingCertSha256: raw?['signingCertSha256'] as String?,
      );
    } catch (e) {
      log.w('update', 'failed to read install info', error: e);
      return const AppInstallInfo(
        isAndroid: true,
        compileEnabled: _selfUpdateCompiled,
        isReleaseBuild: kReleaseMode,
      );
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    if (!Platform.isAndroid || !_selfUpdateCompiled) return false;
    try {
      return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ?? false;
    } catch (e) {
      log.w('update', 'canRequestPackageInstalls failed', error: e);
      return false;
    }
  }

  @override
  Future<void> openInstallPermissionSettings() async {
    if (!Platform.isAndroid || !_selfUpdateCompiled) return;
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
  }

  @override
  Future<bool> verifyApkSignatureMatchesApp(String apkPath) async {
    if (!Platform.isAndroid || !_selfUpdateCompiled) return false;
    try {
      return await _channel.invokeMethod<bool>('verifyApkSignatureMatchesApp', {'path': apkPath}) ??
          false;
    } catch (e) {
      log.w('update', 'verifyApkSignatureMatchesApp failed', error: e);
      return false;
    }
  }

  @override
  Future<void> installApk(String apkPath) async {
    if (!Platform.isAndroid || !_selfUpdateCompiled) return;
    await _channel.invokeMethod<void>('installApk', {'path': apkPath});
  }
}
