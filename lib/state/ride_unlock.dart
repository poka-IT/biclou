import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/models/subscription.dart';
import '../data/account/models/trip.dart';
import '../data/api/api_client.dart';
import '../data/stations/bike.dart';
import '../data/stations/station.dart';
import '../domain/ride_pending.dart';
import '../domain/unlock.dart';
import 'account.dart';
import 'app_lifecycle.dart';
import 'ride.dart';
import 'ride_pending.dart';
import 'session.dart';

part 'ride_unlock.g.dart';

/// Where an unlock stands. One at a time per account.
sealed class UnlockFlow {
  const UnlockFlow();

  /// The unlock this state is about, once sent.
  PendingWrite? get write => null;
}

/// Nothing sent, or the last attempt is settled and the screen reopened.
final class UnlockIdle extends UnlockFlow {
  const UnlockIdle();
}

/// The request is on its way.
final class UnlockSending extends UnlockFlow {
  const UnlockSending(this.write);

  @override
  final PendingWrite write;
}

/// The dock answered `OK`: the user presses the dock's button within
/// [dockButtonWindow] and pulls the bike. The trip start is awaited.
final class UnlockReleased extends UnlockFlow {
  const UnlockReleased(
    this.write, {
    required this.answeredAt,
    required this.verifier,
    this.readFailure,
  });

  @override
  final PendingWrite write;
  final DateTime answeredAt;
  final UnlockVerifier verifier;
  final AppFailure? readFailure;

  DateTime get dockDeadline => answeredAt.add(dockButtonWindow);
}

/// The answer was lost or ambiguous: the trips are read back until the
/// unlock is confirmed or refuted. Nothing is sent again.
final class UnlockVerifying extends UnlockFlow {
  const UnlockVerifying(this.write, {required this.verifier, this.failure, this.readFailure});

  @override
  final PendingWrite write;
  final UnlockVerifier verifier;

  /// The uncertain failure of the unlock itself (null after a restart: its
  /// reference is [PendingWrite.failureRef]).
  final AppFailure? failure;

  /// The last verification read that failed, if the last one did.
  final AppFailure? readFailure;
}

/// A trip with this bike started.
final class UnlockConfirmed extends UnlockFlow {
  const UnlockConfirmed(
    this.write, {
    required this.tripId,
    required this.rideOngoing,
    this.finishedTrip,
  });

  @override
  final PendingWrite write;
  final String? tripId;
  final bool rideOngoing;

  /// The finished trip that confirmed the unlock, when the ride already
  /// ended before a read saw it in `trips/ongoing`.
  final Trip? finishedTrip;
}

/// No trip in time (`UnlockAttempt.refuteAt`): the bike stayed docked or
/// the dock relocked it.
final class UnlockRefuted extends UnlockFlow {
  const UnlockRefuted(this.write);

  @override
  final PendingWrite write;

  /// The dock had answered `OK`: the bike was not pulled in time.
  bool get wasReleased => write.released;
}

/// The server certainly did not release a bike.
final class UnlockFailed extends UnlockFlow {
  const UnlockFailed(this.failure);
  final AppFailure failure;
}

/// When this app last sent an unlock, and for which account.
// keepAlive: the server's lock outlives the unlock screen.
@Riverpod(keepAlive: true)
class LastUnlockSent extends _$LastUnlockSent {
  @override
  ({String accountId, DateTime at})? build() => null;

  void mark(String accountId, DateTime at) => state = (accountId: accountId, at: at);
}

/// Until when the server refuses another unlock of the signed-in account
/// (docs/api.md §6.1 step 9), which a group rental counts down to.
@riverpod
DateTime? unlockLockedUntil(Ref ref) {
  final sent = ref.watch(lastUnlockSentProvider);
  final account = ref.watch(accountKeyProvider)?.accountId;
  return sent == null || sent.accountId != account ? null : nextUnlockAt(sent.at);
}

/// The unlock of the signed-in account: sends once, then follows the
/// outcome to a certainty (docs/api.md §4.3, §4.4, §6.1).
///
/// - Before sending, a [PendingWrite] is saved; if that fails, nothing is
///   sent. While the record exists, no other unlock of the account leaves.
/// - `OK`: the dock released the bike; the trips are read to see the ride
///   start (or, 95 s after the answer, that the bike was not pulled).
/// - A certain failure clears the record.
/// - An uncertain one keeps it, and the trips are read on the schedule of
///   [UnlockVerifier] until a verdict, never resending.
/// - After a restart, a record found at build is verified the same way.
///
/// The verification holds the provider alive until it settles, or for
/// [_holdFor] at most; after that it goes on while a screen (the unlock
/// screen, the ride banner) listens.
@riverpod
class UnlockController extends _$UnlockController {
  static const _holdFor = Duration(minutes: 3);

  Timer? _timer;
  Timer? _holdTimer;
  bool _reading = false;
  String? _settlingId;

  /// Closes the keep-alive link taken while an outcome is open.
  void Function()? _hold;

  @override
  UnlockFlow build() {
    ref.watch(accountApiProvider);
    _reading = false;
    _settlingId = null;
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
      _reading = false;
      _settlingId = null;
      _release();
    });
    // Keeps the pending records alive with this controller, without
    // rebuilding it on each change.
    ref.listen(ridePendingWritesProvider, (_, _) {});
    // Returning to the front after sleep: Dart's monotonic timers freeze
    // while the processor sleeps, so read at once instead of waiting out a
    // stale countdown.
    ref.listen(appForegroundProvider, (previous, next) {
      if (previous == false && next) _onResume();
    });
    // Any fresh ongoing-trips read (e.g. from the ride watcher on resume)
    // settles a matching unlock at once, without waiting for our own timer.
    ref.listen(ongoingRidesProvider, (_, next) {
      if (next case AsyncData(:final value?)) unawaited(_onOngoing(value));
    }, weak: true);
    final pending = ref.read(ridePendingWritesProvider.notifier).blocking(PendingWriteKind.unlock);
    if (pending == null) return const UnlockIdle();
    final verifier = UnlockVerifier(pending.attempt);
    log.i('ride', 'unlock pending at start, verifying', _logData(pending));
    _schedule(verifier);
    return pending.released
        ? UnlockReleased(
            pending,
            answeredAt: pending.releasedAt ?? pending.sentAt,
            verifier: verifier,
          )
        : UnlockVerifying(pending, verifier: verifier);
  }

  /// Back to [UnlockIdle] when the last attempt is settled (the unlock
  /// screen opens). An attempt in flight is kept.
  void prepare() {
    if (state case UnlockConfirmed() || UnlockRefuted() || UnlockFailed()) {
      state = const UnlockIdle();
    }
  }

  /// Sends the unlock of [bike] at [station] with [subscription], once.
  /// Ignored while another unlock of the account is in flight or unsettled.
  Future<void> send({
    required Subscription subscription,
    required Station station,
    required Bike bike,
  }) async {
    final current = state;
    if (current is! UnlockIdle && current is! UnlockFailed && current is! UnlockRefuted) {
      log.w(
        'ride',
        'unlock not sent: another one is in progress',
        data: {'state': current.runtimeType.toString()},
      );
      return;
    }
    final api = ref.read(accountApiProvider);
    final key = ref.read(accountKeyProvider);
    final pending = ref.read(ridePendingWritesProvider.notifier);
    if (api == null || key == null) return;
    if (pending.blocking(PendingWriteKind.unlock) != null) {
      log.w('ride', 'unlock not sent: an earlier one awaits its verification');
      return;
    }
    final write = PendingWrite(
      kind: PendingWriteKind.unlock,
      contract: key.contract,
      accountId: key.accountId,
      sentAt: clock.now().toUtc(),
      stationNumber: station.number,
      standNumber: bike.standNumber,
      bikeNumber: bike.number,
      subscriptionId: subscription.id,
    );
    state = UnlockSending(write);
    _holdAlive();
    try {
      await pending.add(write);
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'unlock');
      log.failure('ride', f, 'unlock not sent: the pending record could not be saved');
      _settle(UnlockFailed(f));
      return;
    }

    log.i('ride', 'unlock send', _logData(write));
    ref.read(lastUnlockSentProvider.notifier).mark(key.accountId, write.sentAt);
    WriteResult<ReleaseState> result;
    try {
      result = await api.unlock(subscription.id, write.unlockRequest);
    } catch (e, st) {
      // ApiClient.write reports failures as values; anything thrown here
      // happened at an unknown point of the exchange.
      final f = AppFailure(FailureKind.uncertain, operation: 'unlock', cause: e, stack: st);
      result = WriteFailed(f, certain: false);
    }
    if (!_isCurrent(write)) return;

    switch (result) {
      case WriteOk():
        // The dock opens on this answer: the verdict counts from it.
        final answeredAt = clock.now().toUtc();
        final released = write.copyWith(released: true, releasedAt: answeredAt);
        log.i('ride', 'unlock answer: released by the dock', _logData(write));
        await _persist(() => pending.replace(released));
        if (!_isCurrent(write)) return;
        final verifier = UnlockVerifier(released.attempt);
        state = UnlockReleased(released, answeredAt: answeredAt, verifier: verifier);
        _schedule(verifier);
      case WriteFailed(:final failure, certain: true):
        log.failure('ride', failure, 'unlock answer: refused, nothing released');
        await _persist(() => pending.remove(write.id));
        if (!_isCurrent(write)) return;
        _settle(UnlockFailed(failure));
      case WriteFailed(:final failure, certain: false):
        log.failure(
          'ride',
          failure,
          'unlock answer: outcome unknown, verifying by reading the trips',
        );
        final noted = write.copyWith(failureRef: failure.ref);
        await _persist(() => pending.replace(noted));
        if (!_isCurrent(write)) return;
        final verifier = UnlockVerifier(noted.attempt);
        state = UnlockVerifying(noted, verifier: verifier, failure: failure);
        _schedule(verifier);
    }
  }

  void _schedule(UnlockVerifier verifier) {
    _timer?.cancel();
    final delay = verifier.nextReadAt.difference(clock.now());
    _timer = Timer(delay.isNegative ? Duration.zero : delay, _read);
  }

  void _onResume() {
    if (_reading) return;
    if (state is! UnlockReleased && state is! UnlockVerifying) return;
    _timer?.cancel();
    _timer = null;
    unawaited(_read());
  }

  Future<void> _onOngoing(List<OngoingTrip> ongoing) async {
    final flow = state;
    final verifier = switch (flow) {
      UnlockReleased(:final verifier) || UnlockVerifying(:final verifier) => verifier,
      _ => null,
    };
    final write = flow.write;
    if (verifier == null || write == null || _settlingId == write.id) return;
    final j = judgeUnlock(
      attempt: verifier.attempt,
      readAt: clock.now().toUtc(),
      ongoing: ongoing,
    );
    if (j.verdict != UnlockVerdict.confirmed) return;
    _settlingId = write.id;
    _timer?.cancel();
    _timer = null;
    log.i('ride', 'unlock outcome: confirmed from ongoing rides', {
      ..._logData(write),
      'rideOngoing': j.rideOngoing,
    });
    final pending = ref.read(ridePendingWritesProvider.notifier);
    await _persist(() => pending.remove(write.id));
    if (!_isCurrent(write)) return;
    ref
      ..invalidate(rideSubscriptionsProvider)
      ..invalidate(rideBookingProvider);
    _settle(UnlockConfirmed(write, tripId: j.tripId, rideOngoing: j.rideOngoing));
  }

  Future<void> _read() async {
    if (_reading) return;
    final flow = state;
    final verifier = switch (flow) {
      UnlockReleased(:final verifier) || UnlockVerifying(:final verifier) => verifier,
      _ => null,
    };
    final write = flow.write;
    final api = ref.read(accountApiProvider);
    if (verifier == null || write == null || api == null) return;

    _reading = true;
    final at = clock.now().toUtc();
    List<OngoingTrip>? ongoing;
    UnlockVerifier next;
    AppFailure? readFailure;
    try {
      ongoing = await api.ongoingTrips();
      final finished = ongoingConfirms(verifier.attempt, ongoing, at)
          ? null
          : await api.trips(statuses: const {TripStatus.finished}, page: 0, size: 10);
      next = verifier.read(at: at, ongoing: ongoing, finished: finished);
    } catch (e, st) {
      readFailure = AppFailure.from(e, st, 'unlock.verify');
      log.failure('ride', readFailure, 'unlock verification read failed');
      next = verifier.readFailed(at);
    } finally {
      _reading = false;
    }
    if (!identical(state, flow)) return;
    log.i('ride', 'unlock verification read', {
      ..._logData(write),
      'read': next.reads + next.failedReads,
      'elapsedS': at.difference(write.sentAt).inSeconds,
      'verdict': next.verdict.name,
    });

    final pending = ref.read(ridePendingWritesProvider.notifier);
    switch (next.verdict) {
      case UnlockVerdict.confirmed:
        _settlingId = write.id;
        log.i('ride', 'unlock outcome: confirmed', {
          ..._logData(write),
          'rideOngoing': next.rideOngoing,
        });
        await _persist(() => pending.remove(write.id));
        if (!_isCurrent(write)) return;
        // Hand the freshly read ongoing trips to ongoingRides BEFORE
        // settling: RideWatcher receives the started ride first and updates
        // its foreground service in place instead of stopping it.
        if (ongoing != null && ref.read(ongoingRidesProvider.exists)) {
          ref.read(ongoingRidesProvider.notifier).report(ongoing);
        } else {
          ref.invalidate(ongoingRidesProvider);
        }
        ref
          ..invalidate(rideSubscriptionsProvider)
          ..invalidate(rideBookingProvider);
        if (!next.rideOngoing) ref.invalidate(rideRatingInvitationProvider);
        _settle(
          UnlockConfirmed(
            write,
            tripId: next.tripId,
            rideOngoing: next.rideOngoing,
            finishedTrip: next.finishedTrip,
          ),
        );
      case UnlockVerdict.refuted:
        log.i('ride', 'unlock outcome: refuted, no trip in time', {
          ..._logData(write),
          'elapsedS': at.difference(write.sentAt).inSeconds,
        });
        await _persist(() => pending.remove(write.id));
        if (!_isCurrent(write)) return;
        _settle(UnlockRefuted(write));
      case UnlockVerdict.pending:
        state = switch (flow) {
          UnlockReleased() => UnlockReleased(
            write,
            answeredAt: flow.answeredAt,
            verifier: next,
            readFailure: readFailure,
          ),
          UnlockVerifying() => UnlockVerifying(
            write,
            verifier: next,
            failure: flow.failure,
            readFailure: readFailure,
          ),
          _ => flow,
        };
        _schedule(next);
    }
  }

  /// Saving a record change failed: the record stays as it was on disk,
  /// which can only block more, never let a second send through.
  Future<void> _persist(Future<void> Function() change) async {
    try {
      await change();
    } catch (e, st) {
      log.e('ride', 'pending write not saved', error: e, stack: st);
    }
  }

  void _settle(UnlockFlow flow) {
    _timer?.cancel();
    _timer = null;
    state = flow;
    _release();
  }

  /// Keeps the provider alive while the outcome is open, so that leaving
  /// the screen does not stop the verification.
  void _holdAlive() {
    _hold ??= ref.keepAlive().close;
    _holdTimer?.cancel();
    _holdTimer = Timer(_holdFor, _release);
  }

  void _release() {
    _holdTimer?.cancel();
    _holdTimer = null;
    _hold?.call();
    _hold = null;
  }

  /// Still the same account and the same attempt: a sign-out or an
  /// account switch during the request makes the answer irrelevant here
  /// (its record stays for that account).
  bool _isCurrent(PendingWrite write) {
    if (!ref.mounted) return false;
    final key = ref.read(accountKeyProvider);
    return key != null &&
        write.belongsTo(key.contract, key.accountId) &&
        state.write?.id == write.id;
  }

  static Map<String, Object?> _logData(PendingWrite w) => {
    'station': w.stationNumber,
    'stand': w.standNumber,
    'bike': w.bikeNumber,
    'ref': ?w.failureRef,
  };
}
