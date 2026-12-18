import 'dart:async';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/log/log.dart';
import '../core/ride_alerts.dart';

/// [RideAlerts] backed by flutter_local_notifications.
///
/// Android: the ride in progress runs the plugin's foreground service
/// (type `specialUse`, android/app/src/main/AndroidManifest.xml): the
/// process, and so the polling of `trips/ongoing` in the main isolate,
/// stays alive in the background. Its notification is a chronometer from
/// the start, promoted to a Live Update on Android 16. Android 12 and
/// later refuse to start a foreground service from the background: the
/// notification then shows without the service, and the next call in
/// front starts it. The service keeps the process alive; with the screen
/// off the processor still sleeps, and a partial wake lock ([keepAwake])
/// keeps the reads going.
///
/// iOS: no persistent notification (iOS has none without Live Activities);
/// the end of a ride shows while the app runs or has just left the front.
///
/// Every call swallows platform errors into the log: a notification is
/// never worth a crash.
final class LocalRideAlerts implements RideAlerts {
  LocalRideAlerts({required this.wording, FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final RideAlertWording wording;
  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<RideAlertTap>.broadcast();
  bool _ready = false;
  bool _serviceRunning = false;
  final _dockedShown = <String>{};

  /// The notification of the ride in progress, and of its foreground
  /// service (never 0).
  static const _ridingId = 7101;
  static const _ridingChannel = 'ride.riding';
  static const _dockedChannel = 'ride.docked';

  /// Monochrome bike, android/app/src/main/res/drawable/ic_stat_ride.xml.
  static const _icon = 'ic_stat_ride';

  /// `Palette.success`: the platform layer has no access to the theme.
  static const _accent = Color(0xFF5FD18E);

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  /// Sets the plugin up before the first frame. Nothing is asked of the
  /// user here: the permission waits for the first ride.
  Future<void> init() async {
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_icon),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final tap = RideAlertTap.decode(response.payload);
          if (tap != null) _taps.add(tap);
        },
      );
      _ready = true;
      // A ride notification left by a run that died without removing it;
      // the ride watcher shows it again if the ride goes on.
      await _plugin.cancel(id: _ridingId);
    } catch (e, st) {
      log.w('alerts', 'notifications not set up', error: e, stack: st);
    }
  }

  Future<void> _guard(String what, Future<void> Function() call) async {
    if (!_ready) return;
    try {
      await call();
    } catch (e, st) {
      log.w('alerts', '$what failed', error: e, stack: st);
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      if (Platform.isAndroid) return await _android?.requestNotificationsPermission() ?? true;
      if (Platform.isIOS) {
        return await _ios?.requestPermissions(alert: true, sound: true) ?? false;
      }
    } catch (e, st) {
      log.w('alerts', 'permission request failed', error: e, stack: st);
    }
    return false;
  }

  @override
  Future<void> showUnlocking(UnlockingAlert alert) => _showForeground(
    'unlock notification',
    alert,
    AndroidNotificationDetails(
      _ridingChannel,
      wording.channelName(RideAlertKind.unlocking),
      icon: _icon,
      color: _accent,
      importance: Importance.low,
      priority: Priority.low,
      category: AndroidNotificationCategory.status,
      visibility: NotificationVisibility.public,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
    ),
  );

  @override
  Future<void> showRiding(RidingAlert alert) => _showForeground(
    'ride notification',
    alert,
    AndroidNotificationDetails(
      _ridingChannel,
      wording.channelName(RideAlertKind.riding),
      icon: _icon,
      color: _accent,
      importance: Importance.low,
      priority: Priority.low,
      category: AndroidNotificationCategory.stopwatch,
      visibility: NotificationVisibility.public,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      requestPromotedOngoing: true,
      showWhen: true,
      when: alert.startedAt.millisecondsSinceEpoch,
      usesChronometer: true,
    ),
  );

  Future<void> _showForeground(
    String what,
    RideAlert alert,
    AndroidNotificationDetails details,
  ) => _guard(what, () async {
    if (!Platform.isAndroid) return;
    final android = _android;
    if (android == null) return;
    final text = wording.text(alert);
    final payload = alert.tap.encode();
    if (!_serviceRunning) {
      try {
        await android.startForegroundService(
          id: _ridingId,
          title: text.title,
          body: text.body,
          notificationDetails: details,
          payload: payload,
          // Not restarted by the system after a kill: the Dart side that
          // follows the ride would be gone with the process.
          startType: AndroidServiceStartType.startNotSticky,
          foregroundServiceTypes: const {
            AndroidServiceForegroundType.foregroundServiceTypeSpecialUse,
          },
        );
        _serviceRunning = true;
        log.i('alerts', 'ride service started');
        return;
      } catch (e) {
        log.w('alerts', 'ride service refused, plain notification', error: e);
      }
    }
    // Same id: updates the service's notification without starting it
    // again (a start from the background is refused).
    await _plugin.show(
      id: _ridingId,
      title: text.title,
      body: text.body,
      notificationDetails: NotificationDetails(android: details),
      payload: payload,
    );
  });

  @override
  Future<void> clearRiding() => _guard('ride notification removal', () async {
    if (Platform.isAndroid && _serviceRunning) {
      await _android?.stopForegroundService();
      _serviceRunning = false;
      log.i('alerts', 'ride service stopped');
    }
    await _plugin.cancel(id: _ridingId);
  });

  /// A partial wake lock held by MainActivity
  /// (android/app/src/main/kotlin/legal/p2p/biclou/MainActivity.kt).
  static const _wake = MethodChannel('legal.p2p.biclou/ride_wake');

  @override
  Future<void> keepAwake(Duration? span) async {
    if (!Platform.isAndroid) return;
    try {
      if (span == null || span <= Duration.zero) {
        await _wake.invokeMethod<void>('release');
      } else {
        await _wake.invokeMethod<void>('hold', {'ms': span.inMilliseconds});
      }
    } catch (e, st) {
      log.w('alerts', 'wake lock failed', error: e, stack: st);
    }
  }

  @override
  Future<void> showDocked(DockedAlert alert) => _guard('end notification', () async {
    final text = wording.text(alert);
    // The first show alerts; its update with the history's detail is
    // silent.
    final update = !_dockedShown.add(alert.tripId);
    await _plugin.cancel(id: _idOf('still', alert.tripId));
    await _plugin.show(
      id: _idOf('docked', alert.tripId),
      title: text.title,
      body: text.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _dockedChannel,
          wording.channelName(RideAlertKind.docked),
          icon: _icon,
          color: _accent,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.status,
          onlyAlertOnce: true,
          styleInformation: BigTextStyleInformation(text.body),
          when: alert.endedAt?.millisecondsSinceEpoch,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: !update,
          presentBanner: !update,
          presentList: true,
          presentSound: !update,
        ),
      ),
      payload: alert.tap.encode(),
    );
  });

  @override
  Future<void> cancelDocked(String tripId) => _guard('end notification removal', () async {
    _dockedShown.remove(tripId);
    await _plugin.cancel(id: _idOf('docked', tripId));
  });

  @override
  Future<void> showStillRiding(StillRidingAlert alert) => _guard('still open notification', () {
    final text = wording.text(alert);
    return _plugin.show(
      id: _idOf('still', alert.tripId),
      title: text.title,
      body: text.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _dockedChannel,
          wording.channelName(RideAlertKind.docked),
          icon: _icon,
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.status,
          styleInformation: BigTextStyleInformation(text.body),
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentBanner: true),
      ),
      payload: alert.tap.encode(),
    );
  });

  @override
  Stream<RideAlertTap> get taps => _taps.stream;

  @override
  Future<RideAlertTap?> launchTap() async {
    if (!_ready) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details == null || !details.didNotificationLaunchApp) return null;
      return RideAlertTap.decode(details.notificationResponse?.payload);
    } catch (e, st) {
      log.w('alerts', 'launch details unavailable', error: e, stack: st);
      return null;
    }
  }

  /// A stable id per [kind] and trip, away from [_ridingId] (FNV-1a, 31
  /// bits: notification ids are Java ints).
  static int _idOf(String kind, String tripId) {
    var hash = 0x811c9dc5;
    for (final unit in '$kind:$tripId'.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }
    return hash == _ridingId ? hash + 1 : hash;
  }
}
