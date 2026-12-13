import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/log/log.dart';
import '../core/ride_alerts.dart';
import '../data/account/models/trip.dart';
import '../domain/ride_alerts.dart';
import '../domain/stations_view.dart';
import 'app_lifecycle.dart';
import 'environment.dart';
import 'ride.dart';
import 'session.dart';
import 'stations.dart';

part 'ride_alerts.g.dart';

/// What the ride watcher knows of the rides that just ended.
final class RideWatch {
  const RideWatch({this.ended = const {}, this.endScreenDue});

  /// Trips seen leaving `trips/ongoing` during this run, by id: the end
  /// screen shows an estimated duration until the history answers.
  final Map<String, EndedRide> ended;

  /// The trip whose end screen should open, until it shows: the last one
  /// docked when no bike of the account rides any more.
  final String? endScreenDue;

  /// How many ended trips are kept.
  static const kept = 5;

  /// Adds [ride]; [last] makes its end screen due.
  RideWatch withEnded(EndedRide ride, {required bool last}) {
    final rest = {
      for (final e in ended.entries)
        if (e.key != ride.trip.id) e.key: e.value,
    };
    final keep = rest.entries.toList().reversed.take(kept - 1).toList().reversed;
    return RideWatch(
      ended: {...Map.fromEntries(keep), ride.trip.id: ride},
      endScreenDue: last ? ride.trip.id : endScreenDue,
    );
  }

  RideWatch without(String tripId) => RideWatch(
    ended: {
      for (final e in ended.entries)
        if (e.key != tripId) e.key: e.value,
    },
    endScreenDue: endScreenDue == tripId ? null : endScreenDue,
  );
}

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
@riverpod
class RideWatcher extends _$RideWatcher {
  /// Bumped by each build: steps queued for a previous account are dropped.
  int _generation = 0;

  /// Steps run one after the other: a permission dialog or a slow platform
  /// call never lets two reads interleave.
  Future<void> _queue = Future.value();
  List<OngoingTrip> _riding = const [];
  RidingAlert? _shown;
  Future<bool>? _permission;
  final _names = <int, String>{};

  /// Closes the history lookups in progress, by trip id.
  final _history = <String, void Function()>{};

  @override
  RideWatch build() {
    final key = ref.watch(accountKeyProvider);
    final alerts = ref.watch(rideAlertsProvider);
    final generation = ++_generation;
    _queue = Future.value();
    _riding = const [];
    _shown = null;
    _permission = null;
    _names.clear();
    _history.clear();
    ref.onDispose(() {
      if (_shown != null) unawaited(alerts.clearRiding());
      _shown = null;
    });
    if (key == null) return const RideWatch();
    // Station names, whenever a screen has the stations: no request of
    // its own (see also [_readNames]).
    _stations = stationsProvider(key.contract);
    ref.listen(_stations!, (_, view) => _onStations(view, generation), weak: true);
    ref.listen(appForegroundProvider, (prev, next) => _onForeground(prev, next, generation));
    ref.listen(
      ongoingRidesProvider,
      (_, next) => _onRides(next, generation),
      fireImmediately: true,
    );
    return const RideWatch();
  }

  /// The end screen of [tripId] is showing: it is no longer due.
  void endScreenShown(String tripId) {
    if (state.endScreenDue == tripId) {
      state = RideWatch(ended: state.ended);
    }
  }

  void _enqueue(int generation, Future<void> Function() step) {
    _queue = _queue.then((_) async {
      if (generation != _generation || !ref.mounted) return;
      try {
        await step();
      } catch (e, st) {
        log.e('ride', 'ride alert step failed', error: e, stack: st);
      }
    });
  }

  String? _name(int number) => _names[number];

  /// The stations of the account's city, listened to weakly.
  StationsProvider? _stations;

  /// Takes the names of the stations a screen holds now: the weak listener
  /// only hears of the next change.
  void _readNames() {
    final stations = _stations;
    if (stations != null && ref.read(stations.exists)) _absorb(ref.read(stations));
  }

  /// Adds the names of [view]; true when one was new.
  bool _absorb(StationsView view) {
    var changed = false;
    for (final s in view.stations) {
      if (_names[s.number] != s.name) {
        _names[s.number] = s.name;
        changed = true;
      }
    }
    return changed;
  }

  void _onRides(AsyncValue<List<OngoingTrip>?> next, int generation) {
    // A refresh or a failed read decides nothing.
    if (next is! AsyncData<List<OngoingTrip>?>) return;
    final trips = next.value;
    if (trips == null) return;
    _enqueue(generation, () => _apply(trips, generation));
  }

  Future<void> _apply(List<OngoingTrip> trips, int generation) async {
    final alerts = ref.read(rideAlertsProvider);
    final now = clock.now();
    final change = diffRides(_riding, trips);
    _riding = trips;
    if (change.started.isNotEmpty || change.ended.isNotEmpty) _readNames();

    var watch = state;
    for (final t in change.started) {
      log.i('ride', 'ride seen', {'trip': t.id, 'bikes': trips.length});
      if (watch.ended.containsKey(t.id)) {
        log.w('ride', 'ended trip back in trips/ongoing', data: {'trip': t.id});
        _history.remove(t.id)?.call();
        watch = watch.without(t.id);
        state = watch;
        await alerts.cancelDocked(t.id);
      }
    }

    final allowed = await _allowed();
    if (generation != _generation || !ref.mounted) return;
    for (final t in change.ended) {
      final ended = EndedRide(t, seenAt: now);
      log.i('ride', 'ride ended: left trips/ongoing', {'trip': t.id});
      watch = watch.withEnded(ended, last: trips.isEmpty);
      state = watch;
      if (allowed) await alerts.showDocked(dockedAlertSeen(ended));
      _followHistory(t.id, generation);
    }
    await _syncRiding(alerts, allowed, now);
  }

  /// Reads the history until it has [tripId], then gives its end notification
  /// the station and the exact duration.
  void _followHistory(String tripId, int generation) {
    if (!ref.mounted) return;
    _history.remove(tripId)?.call();
    var settled = false;
    void Function()? close;
    final sub = ref.listen(endedTripProvider(tripId), (_, next) {
      final lookup = next.value;
      if (settled || lookup == null || (lookup.trip == null && !lookup.givenUp)) return;
      settled = true;
      _history.remove(tripId);
      // Not from inside its own notification.
      scheduleMicrotask(() => close?.call());
      if (lookup.trip case final trip?) _enqueue(generation, () => _docked(trip));
    }, fireImmediately: true);
    close = sub.close;
    if (!settled) _history[tripId] = sub.close;
  }

  Future<void> _docked(Trip trip) async {
    // Withdrawn meanwhile: the trip came back in trips/ongoing.
    if (!state.ended.containsKey(trip.id)) return;
    if (!await _allowed()) return;
    _readNames();
    log.i('ride', 'ride end detailed from the history', {'trip': trip.id});
    await ref.read(rideAlertsProvider).showDocked(dockedAlertFromHistory(trip, names: _name));
  }

  /// Shows, updates or removes the ride in progress notification. [again]
  /// shows it even unchanged: back in front, the foreground service the
  /// background refused may start now.
  Future<void> _syncRiding(
    RideAlerts alerts,
    bool allowed,
    DateTime now, {
    bool again = false,
  }) async {
    final next = allowed ? ridingAlert(_riding, names: _name, now: now) : null;
    final previous = _shown;
    _shown = next;
    if (next != null && (again || next != previous)) {
      await alerts.showRiding(next);
    } else if (next == null && previous != null) {
      await alerts.clearRiding();
      if (_riding.isNotEmpty && rideWatchExpired(_riding, now)) {
        final still = stillRidingAlert(_riding);
        log.i('ride', 'background follow-up stopped: ride still open', {'trip': still.tripId});
        await alerts.showStillRiding(still);
      }
    }
  }

  /// Whether notifications may show. Asked once per session, in front, when
  /// a ride is under way; until then, and from the background where the
  /// system cannot ask, they are tried and the system drops what it does
  /// not allow.
  Future<bool> _allowed() {
    final asked = _permission;
    if (asked != null) return asked;
    if (_riding.isEmpty || !ref.read(appForegroundProvider)) return Future.value(true);
    log.i('ride', 'notification permission asked');
    return _permission = ref.read(rideAlertsProvider).requestPermission().then((granted) {
      log.i('ride', 'notification permission', {'granted': granted});
      return granted;
    });
  }

  void _onForeground(bool? previous, bool next, int generation) {
    if (!next || previous != false) return;
    // A ride may have ended while the app was frozen: read at once.
    ref.invalidate(ongoingRidesProvider);
    _enqueue(generation, () async {
      final allowed = await _allowed();
      await _syncRiding(ref.read(rideAlertsProvider), allowed, clock.now(), again: true);
    });
  }

  void _onStations(StationsView view, int generation) {
    final changed = _absorb(view);
    final shown = _shown;
    if (changed && shown != null && shown.startStation == null) {
      _enqueue(generation, () => _syncRiding(ref.read(rideAlertsProvider), true, clock.now()));
    }
  }
}
