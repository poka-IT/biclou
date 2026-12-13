import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/domain/city_activity.dart';
import 'package:biclou/domain/ride_pending.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const trip = OngoingTrip(id: 't-1');
  const booking = Booking(id: 'b-1', stationNumber: 12);
  final unlock = PendingWrite(
    kind: PendingWriteKind.unlock,
    contract: 'toulouse',
    accountId: 'acc-1',
    sentAt: DateTime.utc(2026, 12, 13, 9),
    stationNumber: 12,
    bikeNumber: 345,
  );

  group('cityActivity', () {
    test('idle: nothing', () {
      expect(cityActivity(ongoing: const [], pending: const []), isNull);
    });

    test('a ride first: it is charged by the minute', () {
      expect(
        cityActivity(ongoing: const [trip], pending: [unlock], booking: booking),
        CityActivity.ride,
      );
    });

    test('then a write being verified, then a running booking', () {
      expect(
        cityActivity(ongoing: const [], pending: [unlock], booking: booking),
        CityActivity.verifying,
      );
      expect(
        cityActivity(ongoing: const [], pending: const [], booking: booking),
        CityActivity.booking,
      );
    });
  });

  group('activityElsewhere', () {
    test('ignores the city on screen', () {
      expect(activityElsewhere('toulouse', {'toulouse': CityActivity.ride}), isNull);
    });

    test('the strongest activity among the other cities', () {
      final a = activityElsewhere('nantes', {
        'lyon': CityActivity.booking,
        'toulouse': CityActivity.ride,
        'dublin': null,
      });
      expect(a, (contract: 'toulouse', activity: CityActivity.ride));
    });

    test('a tie goes to the first city by name, for a choice that does not flicker', () {
      final a = activityElsewhere(null, {
        'toulouse': CityActivity.booking,
        'lyon': CityActivity.booking,
      });
      expect(a?.contract, 'lyon');
    });

    test('nothing going on anywhere: null', () {
      expect(activityElsewhere('toulouse', {'lyon': null}), isNull);
      expect(activityElsewhere('toulouse', const {}), isNull);
    });
  });
}
