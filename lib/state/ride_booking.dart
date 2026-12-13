import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/models/booking.dart';
import '../data/account/models/subscription.dart';
import '../data/api/api_client.dart';
import '../data/stations/bike.dart';
import '../data/stations/station.dart';
import '../domain/ride.dart';
import '../domain/ride_pending.dart';
import 'account.dart';
import 'ride.dart';
import 'ride_pending.dart';
import 'session.dart';
import 'stations.dart';

part 'ride_booking.g.dart';

/// Where a booking stands.
sealed class BookingFlow {
  const BookingFlow();
}

final class BookingIdle extends BookingFlow {
  const BookingIdle();
}

final class BookingSending extends BookingFlow {
  const BookingSending(this.write);
  final PendingWrite write;
}

/// The bike is booked.
final class BookingDone extends BookingFlow {
  const BookingDone(this.booking, {required this.bikeNumber});
  final Booking booking;

  /// The booking carries the bike UUID only; the number comes from the
  /// request.
  final int bikeNumber;
}

/// The answer was lost: `GET /bookings` is read until the booking shows up
/// or is known absent. Nothing is sent again.
final class BookingVerifying extends BookingFlow {
  const BookingVerifying(this.write, {this.failure, this.lastReadAt, this.readFailure});
  final PendingWrite write;
  final AppFailure? failure;
  final DateTime? lastReadAt;
  final AppFailure? readFailure;
}

/// No booking of this bike after the re-read.
final class BookingRefuted extends BookingFlow {
  const BookingRefuted(this.write);
  final PendingWrite write;
}

final class BookingFailed extends BookingFlow {
  const BookingFailed(this.failure);
  final AppFailure failure;
}

/// The booking of the signed-in account: sent once, an uncertain outcome
/// kept on disk and settled by `GET /bookings` (docs/api.md §4.4, §6.2).
/// There is no cancel endpoint.
@riverpod
class BookingController extends _$BookingController {
  Timer? _timer;

  @override
  BookingFlow build() {
    ref.watch(accountApiProvider);
    ref.onDispose(() => _timer?.cancel());
    // Keeps the pending records alive with this controller, without
    // rebuilding it on each change.
    ref.listen(ridePendingWritesProvider, (_, _) {});
    final pending = ref.read(ridePendingWritesProvider.notifier).blocking(PendingWriteKind.booking);
    if (pending == null) return const BookingIdle();
    log.i('ride', 'booking pending at start, verifying', _logData(pending));
    _schedule(pending, null);
    return BookingVerifying(pending);
  }

  void prepare() {
    if (state case BookingDone() || BookingRefuted() || BookingFailed()) {
      state = const BookingIdle();
    }
  }

  /// Books [bike] (docked at [station], with a stand) for [subscription].
  Future<void> send({
    required Subscription subscription,
    required Station station,
    required Bike bike,
  }) async {
    final current = state;
    if (current is BookingSending || current is BookingVerifying) {
      log.w('ride', 'booking not sent: another one is in progress');
      return;
    }
    final api = ref.read(accountApiProvider);
    final key = ref.read(accountKeyProvider);
    final pending = ref.read(ridePendingWritesProvider.notifier);
    final stand = bike.standNumber;
    if (api == null || key == null || stand == null || bike.id.isEmpty || station.id.isEmpty) {
      log.w(
        'ride',
        'booking not sent: bike or station identifiers missing',
        data: {'station': station.number},
      );
      return;
    }
    if (pending.blocking(PendingWriteKind.booking) != null) {
      log.w('ride', 'booking not sent: an earlier one awaits its verification');
      return;
    }
    final write = PendingWrite(
      kind: PendingWriteKind.booking,
      contract: key.contract,
      accountId: key.accountId,
      sentAt: clock.now().toUtc(),
      stationNumber: station.number,
      standNumber: stand,
      bikeNumber: bike.number,
      bikeId: bike.id,
      subscriptionId: subscription.id,
    );
    state = BookingSending(write);
    final hold = ref.keepAlive();
    try {
      try {
        await pending.add(write);
      } catch (e, st) {
        final f = AppFailure.from(e, st, 'booking');
        log.failure('ride', f, 'booking not sent: the pending record could not be saved');
        state = BookingFailed(f);
        return;
      }
      log.i('ride', 'booking send', _logData(write));
      WriteResult<Booking> result;
      try {
        result = await api.book(
          BookingRequest(
            stationId: station.id,
            stationNumber: station.number,
            standNumber: stand,
            subscriptionId: subscription.id,
            bikeId: bike.id,
          ),
        );
      } catch (e, st) {
        result = WriteFailed(
          AppFailure(FailureKind.uncertain, operation: 'booking', cause: e, stack: st),
          certain: false,
        );
      }
      if (!_isCurrent(write)) return;
      switch (result) {
        case WriteOk(value: final booking):
          log.i('ride', 'booking answer: booked', _logData(write));
          await _persist(() => pending.remove(write.id));
          if (!_isCurrent(write)) return;
          _done(booking, write);
        case WriteFailed(:final failure, certain: true):
          log.failure('ride', failure, 'booking answer: refused');
          await _persist(() => pending.remove(write.id));
          if (!_isCurrent(write)) return;
          state = BookingFailed(failure);
        case WriteFailed(:final failure, certain: false):
          log.failure(
            'ride',
            failure,
            'booking answer: outcome unknown, verifying with GET /bookings',
          );
          final noted = write.copyWith(failureRef: failure.ref);
          await _persist(() => pending.replace(noted));
          if (!_isCurrent(write)) return;
          state = BookingVerifying(noted, failure: failure);
          _schedule(noted, null);
      }
    } finally {
      hold.close();
    }
  }

  void _schedule(PendingWrite write, DateTime? lastReadAt) {
    _timer?.cancel();
    final delay = nextBookingRead(
      sentAt: write.sentAt,
      lastReadAt: lastReadAt,
    ).difference(clock.now());
    _timer = Timer(delay.isNegative ? Duration.zero : delay, _read);
  }

  Future<void> _read() async {
    final flow = state;
    final api = ref.read(accountApiProvider);
    if (flow is! BookingVerifying || api == null) return;
    final write = flow.write;
    final at = clock.now().toUtc();
    BookingJudgement? judgement;
    AppFailure? readFailure;
    try {
      judgement = judgeBooking(
        sentAt: write.sentAt,
        bikeId: write.bikeId,
        readAt: at,
        bookings: await api.bookings(),
      );
    } catch (e, st) {
      readFailure = AppFailure.from(e, st, 'booking.verify');
      log.failure('ride', readFailure, 'booking verification read failed');
    }
    if (!identical(state, flow)) return;
    log.i('ride', 'booking verification read', {
      ..._logData(write),
      'elapsedS': at.difference(write.sentAt).inSeconds,
      'verdict': judgement?.verdict.name ?? 'readFailed',
    });
    final pending = ref.read(ridePendingWritesProvider.notifier);
    switch (judgement?.verdict) {
      case BookingVerdict.confirmed:
        log.i('ride', 'booking outcome: confirmed', _logData(write));
        await _persist(() => pending.remove(write.id));
        if (!_isCurrent(write)) return;
        _done(judgement!.booking!, write);
      case BookingVerdict.refuted:
        log.i('ride', 'booking outcome: refuted, absent from GET /bookings', _logData(write));
        await _persist(() => pending.remove(write.id));
        if (!_isCurrent(write)) return;
        state = BookingRefuted(write);
      case BookingVerdict.pending || null:
        state = BookingVerifying(
          write,
          failure: flow.failure,
          lastReadAt: at,
          readFailure: readFailure,
        );
        _schedule(write, at);
    }
  }

  void _done(Booking booking, PendingWrite write) {
    _timer?.cancel();
    state = BookingDone(booking, bikeNumber: write.bikeNumber);
    final key = ref.read(accountKeyProvider);
    ref
      ..invalidate(rideBookingProvider)
      ..invalidate(rideRewardsBalanceProvider);
    if (key != null) {
      ref.invalidate(stationBikesProvider((contract: key.contract, station: write.stationNumber)));
    }
  }

  Future<void> _persist(Future<void> Function() change) async {
    try {
      await change();
    } catch (e, st) {
      log.e('ride', 'pending write not saved', error: e, stack: st);
    }
  }

  bool _isCurrent(PendingWrite write) {
    if (!ref.mounted) return false;
    final key = ref.read(accountKeyProvider);
    final s = state;
    final id = switch (s) {
      BookingSending(:final write) || BookingVerifying(:final write) => write.id,
      _ => null,
    };
    return key != null && write.belongsTo(key.contract, key.accountId) && id == write.id;
  }

  static Map<String, Object?> _logData(PendingWrite w) => {
    'station': w.stationNumber,
    'stand': w.standNumber,
    'bike': w.bikeNumber,
    'ref': ?w.failureRef,
  };
}
