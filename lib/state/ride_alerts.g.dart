// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_alerts.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Follows the rides of the signed-in account for the whole session, in
/// front and in the background, and keeps the system notifications in step
/// with `trips/ongoing` (docs/api.md §6.3):
///
/// - a ride starts: the notification permission is asked (in front only,
///   once per session), then the ride in progress notification shows, a
///   running chronometer; on Android its foreground service keeps the app,
///   and so this polling, alive in the background;
/// - the ride changes (a friend's bike, the station name known): the
///   notification is updated;
/// - a trip leaves `trips/ongoing`: "vélo bien raccroché" at once, with an
///   estimated duration, then the station and the exact duration once the
///   history has the trip; the ride notification goes when no trip is left;
/// - a trip seen ended comes back in `trips/ongoing` (a read without it):
///   its end notification is withdrawn;
/// - [rideWatchLimit] after the start, the background follow-up stops and a
///   last notification says the ride is still open.
///
/// Refused notifications: nothing is shown, no service runs, the screens
/// work as before. Signing out removes the ride notification.
///
/// The root widget (lib/app/app.dart) listens to it for the life of the
/// app, whatever the screen: that subscription is what keeps it, and the
/// polling, running.

@ProviderFor(RideWatcher)
final rideWatcherProvider = RideWatcherProvider._();

/// Follows the rides of the signed-in account for the whole session, in
/// front and in the background, and keeps the system notifications in step
/// with `trips/ongoing` (docs/api.md §6.3):
///
/// - a ride starts: the notification permission is asked (in front only,
///   once per session), then the ride in progress notification shows, a
///   running chronometer; on Android its foreground service keeps the app,
///   and so this polling, alive in the background;
/// - the ride changes (a friend's bike, the station name known): the
///   notification is updated;
/// - a trip leaves `trips/ongoing`: "vélo bien raccroché" at once, with an
///   estimated duration, then the station and the exact duration once the
///   history has the trip; the ride notification goes when no trip is left;
/// - a trip seen ended comes back in `trips/ongoing` (a read without it):
///   its end notification is withdrawn;
/// - [rideWatchLimit] after the start, the background follow-up stops and a
///   last notification says the ride is still open.
///
/// Refused notifications: nothing is shown, no service runs, the screens
/// work as before. Signing out removes the ride notification.
///
/// The root widget (lib/app/app.dart) listens to it for the life of the
/// app, whatever the screen: that subscription is what keeps it, and the
/// polling, running.
final class RideWatcherProvider
    extends $NotifierProvider<RideWatcher, RideWatch> {
  /// Follows the rides of the signed-in account for the whole session, in
  /// front and in the background, and keeps the system notifications in step
  /// with `trips/ongoing` (docs/api.md §6.3):
  ///
  /// - a ride starts: the notification permission is asked (in front only,
  ///   once per session), then the ride in progress notification shows, a
  ///   running chronometer; on Android its foreground service keeps the app,
  ///   and so this polling, alive in the background;
  /// - the ride changes (a friend's bike, the station name known): the
  ///   notification is updated;
  /// - a trip leaves `trips/ongoing`: "vélo bien raccroché" at once, with an
  ///   estimated duration, then the station and the exact duration once the
  ///   history has the trip; the ride notification goes when no trip is left;
  /// - a trip seen ended comes back in `trips/ongoing` (a read without it):
  ///   its end notification is withdrawn;
  /// - [rideWatchLimit] after the start, the background follow-up stops and a
  ///   last notification says the ride is still open.
  ///
  /// Refused notifications: nothing is shown, no service runs, the screens
  /// work as before. Signing out removes the ride notification.
  ///
  /// The root widget (lib/app/app.dart) listens to it for the life of the
  /// app, whatever the screen: that subscription is what keeps it, and the
  /// polling, running.
  RideWatcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rideWatcherProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rideWatcherHash();

  @$internal
  @override
  RideWatcher create() => RideWatcher();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RideWatch value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RideWatch>(value),
    );
  }
}

String _$rideWatcherHash() => r'ea9cc53d0976f16c1ef124bcaa1456cff7137968';

/// Follows the rides of the signed-in account for the whole session, in
/// front and in the background, and keeps the system notifications in step
/// with `trips/ongoing` (docs/api.md §6.3):
///
/// - a ride starts: the notification permission is asked (in front only,
///   once per session), then the ride in progress notification shows, a
///   running chronometer; on Android its foreground service keeps the app,
///   and so this polling, alive in the background;
/// - the ride changes (a friend's bike, the station name known): the
///   notification is updated;
/// - a trip leaves `trips/ongoing`: "vélo bien raccroché" at once, with an
///   estimated duration, then the station and the exact duration once the
///   history has the trip; the ride notification goes when no trip is left;
/// - a trip seen ended comes back in `trips/ongoing` (a read without it):
///   its end notification is withdrawn;
/// - [rideWatchLimit] after the start, the background follow-up stops and a
///   last notification says the ride is still open.
///
/// Refused notifications: nothing is shown, no service runs, the screens
/// work as before. Signing out removes the ride notification.
///
/// The root widget (lib/app/app.dart) listens to it for the life of the
/// app, whatever the screen: that subscription is what keeps it, and the
/// polling, running.

abstract class _$RideWatcher extends $Notifier<RideWatch> {
  RideWatch build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<RideWatch, RideWatch>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<RideWatch, RideWatch>,
              RideWatch,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
