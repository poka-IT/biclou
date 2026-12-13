import 'dart:async';

import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/models/defect.dart';
import '../data/account/models/process.dart';
import '../data/account/models/trip.dart';
import '../data/api/api_client.dart';
import 'account.dart';
import 'ride.dart';

part 'ride_rating.g.dart';

/// Which write of a rating is uncertain.
enum RatingStep {
  /// `CREATE_BIKE_DEFECT`: the report may have reached maintenance.
  defect,

  /// `POST .../rate`.
  rating,
}

sealed class RatingFlow {
  const RatingFlow();
}

final class RatingIdle extends RatingFlow {
  const RatingIdle();
}

final class RatingSending extends RatingFlow {
  const RatingSending();
}

/// Sent and acknowledged.
final class RatingSent extends RatingFlow {
  const RatingSent({required this.recommended});
  final bool recommended;
}

final class RatingFailed extends RatingFlow {
  const RatingFailed(this.failure, {this.defectSent = false});
  final AppFailure failure;

  /// The defect report went through; only the rating failed.
  final bool defectSent;
}

/// The answer of [step] was lost. A defect is never resent (a duplicate
/// report reaches maintenance); a rating is read back (`isRated`).
final class RatingUncertain extends RatingFlow {
  const RatingUncertain(this.failure, {required this.step});
  final AppFailure failure;
  final RatingStep step;
}

/// The family key of a defect report made outside a trip (before
/// unlocking a bike).
String defectReportKey(int bikeNumber) => 'defect-$bikeNumber';

/// Rating the bike of a trip, once (docs/api.md §6.4): "je recommande" is
/// one `POST .../rate`; "je déconseille" runs `CREATE_BIKE_DEFECT` and,
/// only if it succeeded, rates with the reason's `rating`. Keyed by trip
/// id, or by [defectReportKey] for a report without a trip.
@riverpod
class RatingController extends _$RatingController {
  /// Read instants after an uncertain rating; still unrated at the last
  /// one, the rating may be sent again (docs/api.md §4.4: "valeur
  /// ancienne après 2 min").
  static const _checks = [
    Duration(seconds: 5),
    Duration(seconds: 20),
    Duration(seconds: 60),
    Duration(seconds: 120),
  ];

  bool _defectSent = false;
  Timer? _timer;

  @override
  RatingFlow build(String key) {
    ref.onDispose(() => _timer?.cancel());
    return const RatingIdle();
  }

  bool get _busy => state is RatingSending || state is RatingSent || state is RatingUncertain;

  Future<void> recommend(Trip trip) async {
    final bike = trip.bikeNumber;
    final api = ref.read(accountApiProvider);
    if (_busy || bike == null || api == null) return;
    state = const RatingSending();
    await _rate(trip, TripRating.recommend(bikeNumber: bike, contract: api.contract));
  }

  Future<void> discourage(
    Trip trip, {
    required DefectType type,
    String? comment,
    required bool blockBike,
  }) async {
    final bike = trip.bikeNumber;
    final api = ref.read(accountApiProvider);
    if (_busy || bike == null || api == null) return;
    state = const RatingSending();
    if (!_defectSent) {
      final ok = await _defect(bike, type: type, comment: comment, blockBike: blockBike);
      if (!ok) return;
    }
    await _rate(
      trip,
      TripRating(bikeNumber: bike, recommended: false, contract: api.contract, rating: type.rating),
    );
  }

  /// Reports a defect on [bikeNumber] without rating a trip.
  Future<void> reportDefect(
    int bikeNumber, {
    required DefectType type,
    String? comment,
    required bool blockBike,
  }) async {
    if (_busy || ref.read(accountApiProvider) == null) return;
    state = const RatingSending();
    if (await _defect(bikeNumber, type: type, comment: comment, blockBike: blockBike)) {
      state = const RatingSent(recommended: false);
    }
  }

  /// Runs `CREATE_BIKE_DEFECT`; true when it succeeded.
  Future<bool> _defect(
    int bike, {
    required DefectType type,
    String? comment,
    required bool blockBike,
  }) async {
    final api = ref.read(accountApiProvider)!;
    final hold = ref.keepAlive();
    try {
      log.i('ride', 'defect report send', {'bike': bike, 'type': type.id, 'block': blockBike});
      final result = await api.runProcess(
        ProcessRequest.createBikeDefect(
          defectTypeId: type.id,
          bikeNumber: bike,
          accountId: api.accountId,
          contract: api.contract,
          blockBike: blockBike,
          comment: comment == null || comment.trim().isEmpty ? null : comment.trim(),
        ),
      );
      if (!ref.mounted) return false;
      switch (result) {
        case WriteOk(value: final process) when process.succeeded:
          log.i('ride', 'defect report answer: recorded', {'bike': bike});
          _defectSent = true;
          return true;
        case WriteOk(value: final process):
          final f =
              process.failure('defect') ??
              AppFailure(FailureKind.business, code: 'process.toResume', operation: 'defect');
          log.failure('ride', f, 'defect report answer: process in error');
          state = RatingFailed(f);
        case WriteFailed(:final failure, certain: true):
          log.failure('ride', failure, 'defect report answer: refused');
          state = RatingFailed(failure);
        case WriteFailed(:final failure, certain: false):
          log.failure('ride', failure, 'defect report answer: outcome unknown, not resent');
          state = RatingUncertain(failure, step: RatingStep.defect);
      }
      return false;
    } finally {
      hold.close();
    }
  }

  Future<void> _rate(Trip trip, TripRating rating) async {
    final api = ref.read(accountApiProvider)!;
    final hold = ref.keepAlive();
    try {
      log.i('ride', 'rating send', {
        'trip': trip.id,
        'recommended': rating.recommended,
        'rating': rating.rating,
      });
      final result = await api.rateTrip(trip.id, rating);
      if (!ref.mounted) return;
      switch (result) {
        case WriteOk():
          log.i('ride', 'rating answer: recorded', {'trip': trip.id});
          _sent(trip.id, rating.recommended);
        case WriteFailed(:final failure, certain: true):
          log.failure('ride', failure, 'rating answer: refused');
          state = RatingFailed(failure, defectSent: _defectSent);
        case WriteFailed(:final failure, certain: false):
          log.failure('ride', failure, 'rating answer: outcome unknown, reading isRated back');
          state = RatingUncertain(failure, step: RatingStep.rating);
          _check(trip, rating.recommended, failure, clock.now(), 0);
      }
    } finally {
      hold.close();
    }
  }

  void _check(Trip trip, bool recommended, AppFailure failure, DateTime sentAt, int index) {
    _timer?.cancel();
    if (index >= _checks.length) {
      log.i('ride', 'rating outcome: still unrated after 2 min', {'trip': trip.id});
      state = RatingFailed(failure, defectSent: _defectSent);
      return;
    }
    final delay = sentAt.add(_checks[index]).difference(clock.now());
    _timer = Timer(delay.isNegative ? Duration.zero : delay, () async {
      final api = ref.read(accountApiProvider);
      if (api == null) return;
      bool? rated;
      try {
        final trips = await api.trips(statuses: const {TripStatus.finished}, page: 0, size: 10);
        for (final t in trips) {
          if (t.id == trip.id) rated = t.isRated;
        }
      } catch (e, st) {
        log.failure(
          'ride',
          AppFailure.from(e, st, 'rating.verify'),
          'rating verification read failed',
        );
      }
      if (!ref.mounted || state is! RatingUncertain) return;
      log.i('ride', 'rating verification read', {'trip': trip.id, 'isRated': rated});
      if (rated == true) {
        log.i('ride', 'rating outcome: confirmed', {'trip': trip.id});
        _sent(trip.id, recommended);
      } else {
        _check(trip, recommended, failure, sentAt, index + 1);
      }
    });
  }

  void _sent(String tripId, bool recommended) {
    _timer?.cancel();
    state = RatingSent(recommended: recommended);
    ref
      ..invalidate(rideRatingInvitationProvider)
      ..invalidate(endedTripProvider(tripId))
      ..invalidate(rideRewardsBalanceProvider);
  }
}
