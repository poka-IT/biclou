import 'dart:io';
import 'dart:isolate';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../core/kv_store.dart';
import '../core/log/log.dart';
import '../core/log/redact.dart';
import '../core/pref_keys.dart';
import '../platform/stores.dart';
import '../state/environment.dart';

/// What [bootstrap] resolves before the first frame.
typedef Boot = ({AppEnvironment env, KeyValueStore prefs});

/// From `--dart-define-from-file=keys.json` (git-ignored), docs/api.md §11.2.
const _cartoKey = String.fromEnvironment('CARTO_KEY');

/// Masks secrets in whatever packages print through [debugPrint], which
/// reaches logcat in a release build too: flutter_map prints the error of a
/// failed tile, its URL and CARTO key included.
void redactConsole() {
  final inner = debugPrint;
  debugPrint = (message, {wrapWidth}) =>
      inner(message == null ? null : redactString(message), wrapWidth: wrapWidth);
}

/// Hooks every error source into the log before anything else runs:
/// framework errors, uncaught async errors, and errors of the root isolate.
void installErrorHandlers() {
  redactConsole();
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final silent = details.silent;
    log.e(
      'flutter',
      details.exceptionAsString(),
      data: {
        'library': ?details.library,
        'context': ?details.context?.toDescription(),
        'silent': silent,
      },
      error: details.exception,
      stack: details.stack,
    );
    if (kDebugMode) previous?.call(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    log.fatal('platform', 'uncaught error', error, stack);
    return true;
  };
  Isolate.current.addErrorListener(
    RawReceivePort((Object? pair) {
      final list = pair is List ? pair : const [];
      log.fatal(
        'isolate',
        'isolate error',
        list.isNotEmpty ? '${list.first}' : 'unknown',
        list.length > 1 && list[1] != null ? StackTrace.fromString('${list[1]}') : null,
      );
    }).sendPort,
  );
}

/// Resolves directories, preferences and identity, attaches the log file.
Future<Boot> bootstrap() async {
  final sw = Stopwatch()..start();
  log
    ..console = debugPrint
    ..verbose = kDebugMode;
  await initializeDateFormatting('fr');
  final support = await getApplicationSupportDirectory();
  final cache = await getApplicationCacheDirectory();
  final logDir = await _logDirectory(support);
  final previousCrash = await log.attach(logDir);

  final (prefs, package, device) = await (
    PrefsStore.open(PrefKeys.all),
    PackageInfo.fromPlatform(),
    _deviceInfo(),
  ).wait;

  final os = Platform.isAndroid
      ? 'Android'
      : Platform.isIOS
      ? 'iOS'
      : Platform.operatingSystem;
  final osVersion = device['osVersion'] ?? '';
  final env = AppEnvironment(
    supportDir: support,
    cacheDir: cache,
    logDir: logDir,
    appVersion: package.version,
    buildNumber: package.buildNumber,
    userAgent: 'Biclou/${package.version} ($os $osVersion)',
    device: device,
    previousCrash: previousCrash,
    cartoKey: _cartoKey.trim().isEmpty ? null : _cartoKey.trim(),
  );

  log.i('app', 'start', {
    'version': '${package.version}+${package.buildNumber}',
    'mode': kReleaseMode
        ? 'release'
        : kProfileMode
        ? 'profile'
        : 'debug',
    'session': log.session,
    'device': device,
    'locale': PlatformDispatcher.instance.locale.toLanguageTag(),
    'city': prefs.getString(PrefKeys.city),
    'tiles': env.cartoKey == null ? 'esri' : 'carto',
    'logDir': logDir.path,
    'bootMs': sw.elapsedMilliseconds,
  });
  if (previousCrash != null) {
    final entry = previousCrash['entry'];
    log.w(
      'app',
      'previous run crashed',
      data: {
        'session': previousCrash['session'],
        'error': entry is Map ? entry['err'] : null,
        'at': entry is Map ? entry['t'] : null,
      },
    );
  }
  return (env: env, prefs: prefs);
}

/// Android: app-specific external storage, readable with `adb pull` on any
/// build. iOS: Documents, visible in the Files app (UIFileSharingEnabled).
/// See docs/diagnostics.md.
Future<Directory> _logDirectory(Directory support) async {
  Directory? base;
  try {
    if (Platform.isAndroid) {
      base = await getExternalStorageDirectory();
    } else if (Platform.isIOS) {
      base = await getApplicationDocumentsDirectory();
    }
  } catch (_) {}
  return Directory('${(base ?? support).path}/logs');
}

Future<Map<String, Object?>> _deviceInfo() async {
  try {
    final plugin = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final a = await plugin.androidInfo;
      return {
        'model': '${a.manufacturer} ${a.model}',
        'osVersion': a.version.release,
        'sdk': a.version.sdkInt,
        'physical': a.isPhysicalDevice,
      };
    }
    if (Platform.isIOS) {
      final i = await plugin.iosInfo;
      return {
        'model': i.utsname.machine,
        'osVersion': i.systemVersion,
        'physical': i.isPhysicalDevice,
      };
    }
  } catch (e) {
    log.w('app', 'device info unavailable', error: e);
  }
  return {'osVersion': Platform.operatingSystemVersion};
}
