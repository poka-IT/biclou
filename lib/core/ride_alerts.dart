/// System notifications about the ride, shown outside the app: the ride in
/// progress, the bike docked, a ride still open after the background
/// follow-up stopped. The app plugs flutter_local_notifications behind
/// [RideAlerts] (`lib/platform/ride_alerts.dart`); tests use a fake that
/// records the calls.
library;

/// A notification about the ride. Values only: the words come from a
/// [RideAlertWording], the decisions from `lib/domain/ride_alerts.dart`.
sealed class RideAlert {
  const RideAlert({required this.tripId});

  final String tripId;

  /// What a tap on the notification opens.
  RideAlertTap get tap;
}

/// An unlock awaiting its trip start (dock released the bike, or its
/// answer was lost): holds the Android foreground service open from the
/// moment the user releases in front, so locking the phone before pulling
/// the bike neither freezes the verification nor hits Android 12+'s
/// refusal to start a service from the background.
final class UnlockingAlert extends RideAlert {
  const UnlockingAlert({
    required super.tripId,
    required this.stationNumber,
    required this.bikeNumber,
    this.standNumber,
    this.released = true,
  });

  final int stationNumber;
  final int bikeNumber;
  final int? standNumber;

  /// True once the dock answered `OK`, false while an uncertain answer is
  /// being verified.
  final bool released;

  @override
  RideAlertTap get tap => RideAlertTap(RideAlertKind.unlocking, '$stationNumber/$bikeNumber');

  @override
  bool operator ==(Object other) =>
      other is UnlockingAlert &&
      other.tripId == tripId &&
      other.stationNumber == stationNumber &&
      other.bikeNumber == bikeNumber &&
      other.standNumber == standNumber &&
      other.released == released;

  @override
  int get hashCode => Object.hash(tripId, stationNumber, bikeNumber, standNumber, released);

  @override
  String toString() => 'UnlockingAlert($tripId, bike: $bikeNumber, released: $released)';
}

/// The ride in progress: a running chronometer from [startedAt], the bike
/// and where it was taken. Stays while the ride lasts.
final class RidingAlert extends RideAlert {
  const RidingAlert({
    required super.tripId,
    required this.startedAt,
    this.bikeNumber,
    this.startStation,
    this.bikes = 1,
  });

  final DateTime startedAt;
  final int? bikeNumber;

  /// Name of the departure station, when known.
  final String? startStation;

  /// Bikes riding on the account (friends' bikes included), at least 1.
  final int bikes;

  @override
  RideAlertTap get tap => RideAlertTap(RideAlertKind.riding, tripId);

  @override
  bool operator ==(Object other) =>
      other is RidingAlert &&
      other.tripId == tripId &&
      other.startedAt == startedAt &&
      other.bikeNumber == bikeNumber &&
      other.startStation == startStation &&
      other.bikes == bikes;

  @override
  int get hashCode => Object.hash(tripId, startedAt, bikeNumber, startStation, bikes);

  @override
  String toString() => 'RidingAlert($tripId, bikes: $bikes)';
}

/// The bike is docked: the trip left `trips/ongoing`. First [estimated]
/// (duration counted from the start to the read that saw the end), then
/// exact once the history has the trip (station, stand, end time).
final class DockedAlert extends RideAlert {
  const DockedAlert({
    required super.tripId,
    this.minutes,
    this.estimated = false,
    this.station,
    this.stand,
    this.endedAt,
  });

  /// Duration in minutes, rounded up like the API's `duration`.
  final int? minutes;

  /// [minutes] is an estimate: the history has not answered yet.
  final bool estimated;

  /// Name of the arrival station, when known.
  final String? station;
  final int? stand;
  final DateTime? endedAt;

  @override
  RideAlertTap get tap => RideAlertTap(RideAlertKind.docked, tripId);

  @override
  bool operator ==(Object other) =>
      other is DockedAlert &&
      other.tripId == tripId &&
      other.minutes == minutes &&
      other.estimated == estimated &&
      other.station == station &&
      other.stand == stand &&
      other.endedAt == endedAt;

  @override
  int get hashCode => Object.hash(tripId, minutes, estimated, station, stand, endedAt);

  @override
  String toString() => 'DockedAlert($tripId, $minutes min, estimated: $estimated)';
}

/// The ride is still open after the background follow-up limit: the bike
/// may be badly docked. Replaces the ride in progress notification.
final class StillRidingAlert extends RideAlert {
  const StillRidingAlert({required super.tripId, required this.after, this.bikeNumber});

  /// How long after the start the follow-up stopped.
  final Duration after;
  final int? bikeNumber;

  @override
  RideAlertTap get tap => RideAlertTap(RideAlertKind.riding, tripId);

  @override
  bool operator ==(Object other) =>
      other is StillRidingAlert &&
      other.tripId == tripId &&
      other.after == after &&
      other.bikeNumber == bikeNumber;

  @override
  int get hashCode => Object.hash(tripId, after, bikeNumber);
}

enum RideAlertKind { unlocking, riding, docked }

/// What the user tapped: the ride in progress, or the end of a trip.
final class RideAlertTap {
  const RideAlertTap(this.kind, this.tripId);

  final RideAlertKind kind;
  final String tripId;

  /// The notification payload, `riding:<tripId>` or `docked:<tripId>`.
  String encode() => '${kind.name}:$tripId';

  /// Reads a payload of [encode]; null for anything else.
  static RideAlertTap? decode(String? payload) {
    if (payload == null) return null;
    final i = payload.indexOf(':');
    if (i <= 0 || i == payload.length - 1) return null;
    final kind = RideAlertKind.values.asNameMap()[payload.substring(0, i)];
    return kind == null ? null : RideAlertTap(kind, payload.substring(i + 1));
  }

  @override
  bool operator ==(Object other) =>
      other is RideAlertTap && other.kind == kind && other.tripId == tripId;

  @override
  int get hashCode => Object.hash(kind, tripId);

  @override
  String toString() => 'RideAlertTap(${encode()})';
}

/// Title and text of a notification.
typedef RideAlertText = ({String title, String body});

/// The words of the ride notifications, from the app's strings
/// (`lib/ui/ride_alert_text.dart`).
abstract interface class RideAlertWording {
  RideAlertText text(RideAlert alert);

  /// Name of the notification channel of [kind], shown in the system
  /// settings.
  String channelName(RideAlertKind kind);
}

/// Shows the ride notifications. Every method returns normally when the
/// platform refuses (no permission, background start forbidden): the app
/// goes on without the notification.
abstract interface class RideAlerts {
  /// Asks the user to allow notifications, where the system asks (Android
  /// 13 and later, iOS). True when allowed, also when already granted.
  Future<bool> requestPermission();

  /// Shows or updates an unlock awaiting its trip start. On Android it
  /// starts the same foreground service as [showRiding] while the app is
  /// still in front, so the service is already running if the trip starts
  /// with the phone in a pocket.
  Future<void> showUnlocking(UnlockingAlert alert);

  /// Shows or updates the ride in progress. On Android it runs a
  /// foreground service: the app keeps following the ride in the
  /// background.
  Future<void> showRiding(RidingAlert alert);

  /// Removes the ride in progress and stops the service.
  Future<void> clearRiding();

  /// Keeps the phone's processor running for [span], screen off included,
  /// so that the background reads of `trips/ongoing` keep their pace; null
  /// lets it sleep again. Each call replaces the previous one. Android
  /// only: iOS suspends the app out of the front whatever is held.
  Future<void> keepAwake(Duration? span);

  /// Shows or updates the end of a trip.
  Future<void> showDocked(DockedAlert alert);

  /// Removes the end of [tripId] (the trip came back in `trips/ongoing`).
  Future<void> cancelDocked(String tripId);

  /// Shows that a ride is still open when the follow-up stops.
  Future<void> showStillRiding(StillRidingAlert alert);

  /// Taps on a notification while the app runs.
  Stream<RideAlertTap> get taps;

  /// The tap that launched the app, if one did.
  Future<RideAlertTap?> launchTap();
}
