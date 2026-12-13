import 'package:biclou/core/json.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';

void main() {
  group('Trip', () {
    late List<Trip> trips;

    setUp(() => trips = parseList(fixtureJson('trips.json'), Trip.fromJson, 'trip'));

    test('skips the item without id and the non-object item', () {
      expect(trips.map((t) => t.id), [
        '44444444-4444-4444-8444-444444444441',
        '44444444-4444-4444-8444-444444444442',
        '44444444-4444-4444-8444-444444444443',
      ]);
    });

    test('reads a recent trip in full', () {
      final t = trips[0];
      expect(t.status, TripStatus.finished);
      expect(t.movementRef, '170000000');
      expect(t.bikeNumber, 20449);
      expect(t.bikeType, TripBikeType.mechanical);
      expect(t.startStation, 2002);
      expect(t.endStation, 2001);
      expect(t.startStand, 1);
      expect(t.endStand, 12);
      expect(t.startedAt, DateTime.utc(2026, 3, 2, 9, 32, 14));
      expect(t.endedAt, DateTime.utc(2026, 3, 2, 9, 34, 34));
      expect(t.durationMinutes, 3);
      expect(t.isRated, isFalse);
      expect(t.origin, 4);
      expect(t.isStripped, isFalse);
      expect(t.chargedAmount, 0);
    });

    test('reads a trip the API stripped after twelve days', () {
      final t = trips[1];
      expect(t.isStripped, isTrue);
      expect(t.movementRef, isNull);
      expect(t.bikeNumber, isNull);
      expect(t.startStand, isNull);
      expect(t.bikeType, TripBikeType.electric);
      expect(t.durationMinutes, 12);
      expect(t.price, 100);
      expect(t.chargedAmount, 100);
      expect(t.startedAt, DateTime.utc(2026, 2, 18, 17, 1, 10));
    });

    test('keeps an unknown status, numeric strings and nine-digit fractions', () {
      final t = trips[2];
      expect(t.status, TripStatus.unknown);
      expect(t.bikeNumber, 22743);
      expect(t.startStation, 2002);
      expect(t.endStation, 2001);
      expect(t.createdAt, DateTime.utc(2026, 1, 10, 8, 0, 0, 123, 456));
      expect(t.chargedAmount, 100, reason: 'price 150 minus discount 50');
    });

    test('compares by value', () {
      final again = parseList(fixtureJson('trips.json'), Trip.fromJson, 'trip');
      expect(again, trips);
      expect(again[0].hashCode, trips[0].hashCode);
      expect(trips[0], isNot(trips[1]));
    });

    test('a non-list body is a format error', () {
      expect(() => parseList({'content': []}, Trip.fromJson, 'trip'), throwsFormatException);
    });

    test('bike type and status fall back to unknown', () {
      expect(TripBikeType.fromApi(7), TripBikeType.unknown);
      expect(TripBikeType.fromApi(null), TripBikeType.unknown);
      expect(TripStatus.fromApi(null), TripStatus.unknown);
      expect(TripStatus.history, {TripStatus.finished, TripStatus.error, TripStatus.reversed});
    });
  });

  test('ongoing trip', () {
    final list = parseList(fixtureJson('trips_ongoing.json'), OngoingTrip.fromJson, 'ongoing');
    final t = list.single;
    expect(t.status, TripStatus.started);
    expect(t.bikeNumber, 20449);
    expect(t.startStation, 2002);
    expect(t.startStand, 1);
    expect(t.elapsed(DateTime.utc(2026, 3, 2, 9, 42, 14)), const Duration(minutes: 10));
    final again = OngoingTrip.fromJson((fixtureJson('trips_ongoing.json')! as List).first as Json);
    expect(again, t);
    expect(again.hashCode, t.hashCode);
  });

  test('UnlockRequest body', () {
    expect(const UnlockRequest(stationNumber: 2002, standNumber: 12, bikeNumber: 20449).toJson(), {
      'stationNumber': 2002,
      'standNumber': 12,
      'bikeNumber': 20449,
      'typeFrom': 'SMARTPHONE',
    });
    final virtual = const UnlockRequest(
      stationNumber: 2002,
      standNumber: null,
      bikeNumber: 20449,
    ).toJson();
    expect(virtual.containsKey('standNumber'), isTrue);
    expect(virtual['standNumber'], isNull);
  });

  test('ReleaseState', () {
    expect(ReleaseState.fromApi('OK'), ReleaseState.ok);
    expect(ReleaseState.fromApi('UNKNOW'), ReleaseState.serverUnknown);
    expect(ReleaseState.fromApi('SOMETHING'), ReleaseState.unknown);
    expect(ReleaseState.fromApi(null), ReleaseState.unknown);
    expect(ReleaseState.values.where((s) => s.isCertainFailure).toSet(), {
      ReleaseState.nok,
      ReleaseState.abort,
      ReleaseState.notConnected,
    });
  });

  group('TripRating', () {
    test('recommend sends a null rating', () {
      expect(TripRating.recommend(bikeNumber: 20449, contract: 'toulouse').toJson(), {
        'bikeId': 20449,
        'recommended': true,
        'contract': 'toulouse',
        'rating': null,
      });
    });

    test('discourage sends the defect rating', () {
      expect(TripRating.discourage(bikeNumber: 20449, contract: 'toulouse', rating: 60).toJson(), {
        'bikeId': 20449,
        'recommended': false,
        'contract': 'toulouse',
        'rating': 60,
      });
    });

    test('reads the echo', () {
      final r = TripRating.fromJson({
        'bikeId': '20449',
        'recommended': false,
        'contract': 'toulouse',
        'rating': 30,
      });
      expect(r.bikeNumber, 20449);
      expect(r.recommended, isFalse);
      expect(r.rating, 30);
    });
  });

  group('Booking', () {
    test('reads the answer', () {
      final b = Booking.fromJson(fixtureJson('booking.json')! as Json);
      expect(b.stationNumber, 2002);
      expect(b.standNumber, 12);
      expect(b.bikeId, '99999999-9999-4999-8999-999999999999');
      expect(b.endTime, DateTime.utc(2026, 3, 2, 9, 47, 14));
      expect(b.isActiveAt(DateTime.utc(2026, 3, 2, 9, 40)), isTrue);
      expect(
        b.remainingAt(DateTime.utc(2026, 3, 2, 9, 40)),
        const Duration(minutes: 7, seconds: 14),
      );
      expect(b.isActiveAt(DateTime.utc(2026, 3, 2, 9, 48)), isFalse);
      expect(b.remainingAt(DateTime.utc(2026, 3, 2, 9, 48)), Duration.zero);
      expect(Booking.fromJson(fixtureJson('booking.json')! as Json), b);
    });

    test('request body in the official field order', () {
      final body = const BookingRequest(
        stationId: 'st',
        stationNumber: 2002,
        standNumber: 12,
        subscriptionId: 'sub',
        bikeId: 'bike',
      ).toJson();
      expect(body.keys, ['stationId', 'stationNumber', 'standNumber', 'subscriptionId', 'bikeId']);
    });
  });
}
