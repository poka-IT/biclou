import '../core/format.dart';
import '../core/ride_alerts.dart';
import '../l10n/generated/app_localizations.dart';

/// The words of the ride notifications, from the app's strings. Built in
/// `lib/main.dart` with the French strings, outside any widget, since the
/// notifications show when no screen does.
final class L10nRideAlertWording implements RideAlertWording {
  const L10nRideAlertWording(this.l);

  final L10n l;

  @override
  RideAlertText text(RideAlert alert) => switch (alert) {
    UnlockingAlert() => _unlocking(alert),
    RidingAlert() => (title: l.rideAlertRidingTitle(alert.bikes), body: _riding(alert)),
    DockedAlert() => (title: l.rideEndTitle, body: _docked(alert)),
    StillRidingAlert(:final after) => (
      title: l.rideAlertStillTitle(after.inHours),
      body: l.rideAlertStillBody,
    ),
  };

  @override
  String channelName(RideAlertKind kind) => switch (kind) {
    RideAlertKind.unlocking || RideAlertKind.riding => l.rideAlertChannelRiding,
    RideAlertKind.docked => l.rideAlertChannelDocked,
  };

  RideAlertText _unlocking(UnlockingAlert a) {
    if (!a.released) {
      return (title: l.rideBannerVerifying, body: l.rideBannerRidingBody(a.bikeNumber));
    }
    final stand = a.standNumber;
    return (
      title: l.rideBannerReleased,
      body: stand == null
          ? l.rideAlertReleasedNoStand(a.bikeNumber)
          : l.rideBannerReleasedBody(a.bikeNumber, stand.toString().padLeft(2, '0')),
    );
  }

  String _riding(RidingAlert a) {
    final time = Fmt.time(a.startedAt);
    final bike = a.bikeNumber;
    final from = a.startStation;
    if (bike != null) {
      return from == null ? l.rideBikeSince(bike, time) : l.rideBikeFrom(bike, from, time);
    }
    return from == null ? l.rideAlertRidingSince(time) : l.rideAlertRidingFrom(from, time);
  }

  String _docked(DockedAlert a) {
    final minutes = a.minutes;
    final station = a.station;
    final stand = a.stand;
    final duration = minutes == null ? null : Fmt.duration(Duration(minutes: minutes));
    final parts = [
      if (duration != null)
        a.estimated ? l.rideAlertDurationAbout(duration) : l.rideAlertDuration(duration),
      if (station != null)
        stand == null
            ? l.rideAlertPlaceNoStand(station)
            : l.rideAlertPlace(station, stand.toString().padLeft(2, '0')),
    ];
    return parts.isEmpty ? l.rideAlertDone : parts.join(' ');
  }
}
