import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/models/defect.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/state/ride_rating.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ride_support.dart';

void main() {
  final t0 = DateTime.utc(2026, 12, 12, 9);
  final trip = Trip(
    id: 'trip-1',
    status: TripStatus.finished,
    bikeNumber: 20254,
    isRated: false,
    endedAt: t0.subtract(const Duration(minutes: 2)),
  );
  const brakes = DefectType(id: 'defect-uuid', label: 'Freine mal', rating: 30);

  void run(FakeRideApi api, void Function(FakeAsync async, ProviderContainer c) body) {
    fakeAsync((async) {
      final c = rideContainer(api);
      final sub = c.listen(ratingControllerProvider('trip-1'), (_, _) {});
      async.flushMicrotasks();
      body(async, c);
      sub.close();
      c.dispose();
      async.flushTimers();
    }, initialTime: t0);
  }

  RatingFlow flow(ProviderContainer c) => c.read(ratingControllerProvider('trip-1'));
  RatingController ctrl(ProviderContainer c) => c.read(ratingControllerProvider('trip-1').notifier);

  test('je recommande: one rate call with the bike number', () {
    final api = FakeRideApi();
    run(api, (async, c) {
      ctrl(c).recommend(trip);
      ctrl(c).recommend(trip);
      async.flushMicrotasks();
      expect(api.ratings, hasLength(1));
      expect(api.ratings.single.$1, 'trip-1');
      expect(api.ratings.single.$2.toJson(), {
        'bikeId': 20254,
        'recommended': true,
        'contract': 'toulouse',
        'rating': null,
      });
      expect(api.processes, isEmpty);
      expect((flow(c) as RatingSent).recommended, isTrue);
    });
  });

  test('je déconseille: CREATE_BIKE_DEFECT first, then the rating of the reason', () {
    final api = FakeRideApi();
    run(api, (async, c) {
      ctrl(c).discourage(trip, type: brakes, comment: ' grince ', blockBike: false);
      async.flushMicrotasks();
      final p = api.processes.single;
      expect(p.type, ProcessType.createBikeDefect);
      final params = p.toJson()['parameters'] as Map<String, Object?>;
      expect(params['bikeDefectTypeId'], ProcessFormat.uuid('defect-uuid'));
      expect(params['bikeNumber'], ProcessFormat.long(20254));
      expect(params['accountId'], ProcessFormat.uuid('acc-1'));
      expect(params['bikeDefectComment'], 'grince');
      expect(params['bikeDefectDeclaredBlocked'], false);
      expect(params['contract'], 'toulouse');
      expect(api.ratings.single.$2.toJson(), {
        'bikeId': 20254,
        'recommended': false,
        'contract': 'toulouse',
        'rating': 30,
      });
      expect((flow(c) as RatingSent).recommended, isFalse);
    });
  });

  test('a failed defect process sends no rating', () {
    final api = FakeRideApi()..processAnswer = const WriteOk(ProcessResult(inError: true));
    run(api, (async, c) {
      ctrl(c).discourage(trip, type: brakes, blockBike: false);
      async.flushMicrotasks();
      expect(api.ratings, isEmpty);
      expect(flow(c), isA<RatingFailed>());
    });
  });

  test('an uncertain defect process stops there, nothing resent', () {
    final api = FakeRideApi()
      ..processAnswer = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    run(api, (async, c) {
      ctrl(c).discourage(trip, type: brakes, blockBike: false);
      async.flushMicrotasks();
      final u = flow(c) as RatingUncertain;
      expect(u.step, RatingStep.defect);
      ctrl(c).discourage(trip, type: brakes, blockBike: false);
      async.flushMicrotasks();
      expect(api.processes, hasLength(1));
      expect(api.ratings, isEmpty);
    });
  });

  test('the rating refused after the defect went: a retry resends the rating only', () {
    final api = FakeRideApi()
      ..rateAnswer = WriteFailed(AppFailure(FailureKind.serviceDown, code: 'x'), certain: true);
    run(api, (async, c) {
      ctrl(c).discourage(trip, type: brakes, blockBike: false);
      async.flushMicrotasks();
      final f = flow(c) as RatingFailed;
      expect(f.defectSent, isTrue);
      api.rateAnswer = null;
      ctrl(c).discourage(trip, type: brakes, blockBike: false);
      async.flushMicrotasks();
      expect(api.processes, hasLength(1));
      expect(api.ratings, hasLength(2));
      expect(flow(c), isA<RatingSent>());
    });
  });

  test('an uncertain rating is settled by reading isRated', () {
    final api = FakeRideApi()
      ..rateAnswer = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    run(api, (async, c) {
      ctrl(c).recommend(trip);
      async.flushMicrotasks();
      expect((flow(c) as RatingUncertain).step, RatingStep.rating);
      api.finished = [
        Trip(
          id: 'trip-1',
          status: TripStatus.finished,
          bikeNumber: 20254,
          isRated: true,
          endedAt: trip.endedAt,
        ),
      ];
      async.elapse(const Duration(seconds: 6));
      expect(flow(c), isA<RatingSent>());
      expect(api.ratings, hasLength(1));
    });
  });

  test('an uncertain rating still unrated after 2 min may be sent again', () {
    final api = FakeRideApi()
      ..rateAnswer = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    run(api, (async, c) {
      ctrl(c).recommend(trip);
      async.flushMicrotasks();
      api.finished = [trip];
      async.elapse(const Duration(minutes: 2, seconds: 1));
      expect(flow(c), isA<RatingFailed>());
    });
  });

  test('a defect report without a trip (before unlocking)', () {
    final api = FakeRideApi();
    fakeAsync((async) {
      final c = rideContainer(api);
      final provider = ratingControllerProvider(defectReportKey(20254));
      final sub = c.listen(provider, (_, _) {});
      c.read(provider.notifier).reportDefect(20254, type: brakes, blockBike: true);
      async.flushMicrotasks();
      final params = api.processes.single.toJson()['parameters'] as Map<String, Object?>;
      expect(params['bikeDefectDeclaredBlocked'], true);
      expect(api.ratings, isEmpty);
      expect(c.read(provider), isA<RatingSent>());
      sub.close();
      c.dispose();
      async.flushTimers();
    }, initialTime: t0);
  });
}
