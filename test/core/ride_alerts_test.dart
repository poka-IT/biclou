import 'package:biclou/core/ride_alerts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RideAlertTap payload', () {
    test('round trip', () {
      const tap = RideAlertTap(RideAlertKind.docked, 'trip-1');
      expect(tap.encode(), 'docked:trip-1');
      expect(RideAlertTap.decode(tap.encode()), tap);
      expect(
        RideAlertTap.decode('riding:a:b'),
        const RideAlertTap(RideAlertKind.riding, 'a:b'),
        reason: 'the id keeps what follows the first colon',
      );
    });

    test('anything else is ignored', () {
      for (final p in [null, '', 'docked', 'docked:', ':t1', 'parked:t1']) {
        expect(RideAlertTap.decode(p), isNull, reason: '$p');
      }
    });
  });

  test('each alert opens its screen', () {
    final start = DateTime.utc(2026, 12, 13, 9);
    expect(
      RidingAlert(tripId: 't', startedAt: start).tap,
      const RideAlertTap(RideAlertKind.riding, 't'),
    );
    expect(const DockedAlert(tripId: 't').tap, const RideAlertTap(RideAlertKind.docked, 't'));
    expect(
      const StillRidingAlert(tripId: 't', after: Duration(hours: 3)).tap,
      const RideAlertTap(RideAlertKind.riding, 't'),
    );
    expect(
      const UnlockingAlert(tripId: 'u', stationNumber: 59, bikeNumber: 20254, standNumber: 6).tap,
      const RideAlertTap(RideAlertKind.unlocking, '59/20254'),
    );
    expect(
      RideAlertTap.decode('unlocking:59/20254'),
      const RideAlertTap(RideAlertKind.unlocking, '59/20254'),
    );
  });
}
