import 'package:biclou/core/geo.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/data/stations/station.dart';
import 'package:biclou/features/ride/unlock_screen.dart';
import 'package:biclou/features/station/station_panel.dart';
import 'package:biclou/state/location.dart';
import 'package:biclou/ui/theme/tokens.dart';
import 'package:biclou/ui/widgets/swipe_actions.dart';
import 'package:biclou/ui/widgets/swipe_confirm.dart';
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ride_builders.dart';
import '../../state/ride_support.dart';
import '../../support/builders.dart';
import 'harness.dart';

void main() {
  final here = station(1, at: capitole, mechanical: 2, docks: 4);
  final atStation = [UserLocation(capitole, accuracy: 10, at: clock.now())];
  const bookingRules = RewardsConfiguration([
    RewardRule(
      name: RewardRuleName.bikeBooking,
      rawName: 'BIKE_BOOKING',
      enabled: true,
      reward: 10,
    ),
  ]);

  /// The bikes of [s] as the map's station sheet shows them: the position
  /// followed, a tap opening the unlock screen on the bike.
  GoRoute stationRoute(Station s) => GoRoute(
    path: '/station',
    builder: (context, _) => Scaffold(
      body: Consumer(
        builder: (context, ref, _) {
          ref.watch(userLocationProvider);
          return ListView(
            padding: const EdgeInsets.all(Space.page),
            children: [
              StationBikes(
                contract: 'toulouse',
                station: s,
                onBike: (b) => context.push('/unlock/${s.number}?bike=${b.number}'),
              ),
            ],
          );
        },
      ),
    ),
  );

  FakeRideApi signedIn() =>
      FakeRideApi()..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))];

  Future<void> open(
    WidgetTester tester,
    FakeRideApi? api, {
    List<Bike>? bikes,
    List<UserLocation>? fixes,
    bool booking = false,
  }) async {
    await pumpRide(
      tester,
      location: '/station',
      api: api,
      contract: booking ? rideContract(features: {'bike.booking.duration': '900'}) : null,
      stations: [here],
      bikes: bikes ?? [bike(101, station: 1, stand: 6)],
      rules: booking ? bookingRules : const RewardsConfiguration([]),
      fixes: fixes ?? atStation,
      extra: [stationRoute(here)],
    );
    await tester.pump();
  }

  /// Drags the row of bike 101 by [dx], at a finger's pace, and lets the
  /// row spring back and the next screen open.
  Future<void> drag(WidgetTester tester, double dx) async {
    await tester.timedDrag(find.text('Vélo 101'), Offset(dx, 0), const Duration(milliseconds: 400));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Finder menuButton([int number = 101]) => find.byTooltip('Actions du vélo $number');

  group('drag right releases the bike', () {
    testWidgets('allowed: sends one unlock and shows its outcome', (tester) async {
      final api = signedIn();
      api.onUnlock = () =>
          api.ongoing = [OngoingTrip(id: 'trip-9', bikeNumber: 101, startedAt: clock.now())];
      await open(tester, api);

      await drag(tester, 400);
      expect(find.byType(UnlockScreen), findsOneWidget);
      expect(api.unlocks, hasLength(1));
      expect(api.unlocks.single.$1, 's1');
      expect(api.unlocks.single.$2.bikeNumber, 101);
      expect(find.text('Vélo libéré'), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.pump();
      expect(find.text('Trajet en cours'), findsOneWidget);
      expect(api.unlocks, hasLength(1));
    });

    testWidgets('a short drag does nothing, either way', (tester) async {
      final api = signedIn();
      await open(tester, api, booking: true);

      await drag(tester, 60);
      await drag(tester, -60);
      expect(find.byType(UnlockScreen), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(api.unlocks, isEmpty);
      expect(api.bookingsSent, isEmpty);
    });

    testWidgets('a tap opens the unlock screen on the bike, as before, and sends nothing', (
      tester,
    ) async {
      final api = signedIn();
      await open(tester, api);

      await tester.tap(find.text('Vélo 101'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(UnlockScreen), findsOneWidget);
      expect(find.text('Changer'), findsOneWidget);
      expect(find.text('Glissez pour libérer'), findsOneWidget);
      await tester.pump(const Duration(seconds: 11));
      expect(api.unlocks, isEmpty);
    });

    testWidgets('a quick flick short of the threshold does nothing', (tester) async {
      final api = signedIn();
      await open(tester, api);

      await tester.fling(find.text('Vélo 101'), const Offset(80, 0), 3000);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(UnlockScreen), findsNothing);
      expect(api.unlocks, isEmpty);
    });

    testWidgets('the uncovered side names the action, and ticks once past the threshold', (
      tester,
    ) async {
      final haptics = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        call,
      ) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add('${call.arguments}');
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final api = signedIn();
      await open(tester, api, booking: true);

      final finger = await tester.startGesture(tester.getCenter(find.text('Vélo 101')));
      for (var i = 0; i < 6; i++) {
        await finger.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      expect(find.text('Libérer'), findsOneWidget);
      expect(find.text('Réserver'), findsNothing);
      final ring = tester.widget<CircularProgressIndicator>(
        find.descendant(
          of: find.byType(SwipeActions),
          matching: find.byType(CircularProgressIndicator),
        ),
      );
      expect(ring.value, inExclusiveRange(0, 1));
      expect(haptics, isEmpty);

      for (var i = 0; i < 20; i++) {
        await finger.moveBy(const Offset(10, 0));
        await tester.pump();
      }
      expect(haptics, ['HapticFeedbackType.mediumImpact']);

      // Back under the threshold before letting go: nothing happens.
      for (var i = 0; i < 24; i++) {
        await finger.moveBy(const Offset(-10, 0));
        await tester.pump();
      }
      await finger.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(UnlockScreen), findsNothing);
      expect(api.unlocks, isEmpty);
    });

    testWidgets('no subscription: opens the unlock screen on the bike, which says why', (
      tester,
    ) async {
      final api = FakeRideApi();
      await open(tester, api);

      await drag(tester, 400);
      expect(find.byType(UnlockScreen), findsOneWidget);
      expect(find.text('Changer'), findsOneWidget);
      expect(find.text('Vélo 101'), findsOneWidget);
      expect(find.text('Aucun abonnement ni ticket valable sur ce compte.'), findsOneWidget);
      expect(api.unlocks, isEmpty);
    });

    testWidgets('a ride in progress: opens the unlock screen with its warning, sends nothing', (
      tester,
    ) async {
      final api = signedIn()
        ..ongoing = [
          OngoingTrip(
            id: 'trip-1',
            bikeNumber: 55,
            startedAt: clock.now().subtract(const Duration(minutes: 5)),
          ),
        ];
      await open(tester, api);

      await drag(tester, 400);
      expect(find.byType(UnlockScreen), findsOneWidget);
      expect(
        find.text('Vous avez déjà un trajet en cours : le service peut refuser un second vélo.'),
        findsOneWidget,
      );
      expect(api.unlocks, isEmpty);

      // The screen's own swipe still releases it.
      await tester.timedDrag(
        find
            .descendant(of: find.byType(SwipeToConfirm), matching: find.byType(GestureDetector))
            .first,
        const Offset(800, 0),
        const Duration(milliseconds: 400),
      );
      await tester.pump();
      await tester.pump();
      expect(api.unlocks.single.$2.bikeNumber, 101);
    });

    testWidgets('too far from the station: opens the unlock screen, which says so', (tester) async {
      final api = signedIn();
      await open(
        tester,
        api,
        fixes: [UserLocation(east(capitole, 1500), accuracy: 10, at: clock.now())],
      );

      await drag(tester, 400);
      expect(find.byType(UnlockScreen), findsOneWidget);
      expect(find.textContaining('Approchez-vous à moins de'), findsOneWidget);
      expect(api.unlocks, isEmpty);
    });

    testWidgets('position never known: the screen stops waiting, sends nothing', (tester) async {
      final api = signedIn();
      await open(tester, api, fixes: const []);

      await drag(tester, 400);
      expect(find.byType(UnlockScreen), findsOneWidget);
      expect(tester.widget<SwipeToConfirm>(find.byType(SwipeToConfirm)).busy, isTrue);

      await tester.pump(const Duration(seconds: 11));
      await tester.pump();
      expect(tester.widget<SwipeToConfirm>(find.byType(SwipeToConfirm)).busy, isFalse);
      expect(api.unlocks, isEmpty);
    });
  });

  group('drag left books the bike', () {
    testWidgets('asks to confirm, then sends one booking of this bike', (tester) async {
      final api = signedIn()
        ..bookAnswer = WriteOk(
          Booking(
            id: 'b1',
            stationNumber: 1,
            standNumber: 7,
            bikeId: 'uuid-102',
            endTime: clock.now().add(const Duration(minutes: 15)),
          ),
        );
      await open(
        tester,
        api,
        booking: true,
        bikes: [
          bike(101, id: 'uuid-101', station: 1, stand: 6, rating: 95, ratingCount: 30),
          bike(102, id: 'uuid-102', station: 1, stand: 7),
        ],
      );

      // Not the recommended one: the bike dragged is the bike booked.
      await tester.timedDrag(
        find.text('Vélo 102'),
        const Offset(-400, 0),
        const Duration(milliseconds: 400),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Réserver le vélo 102 ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Réserver'));
      await tester.pump();
      await tester.pump();

      expect(api.bookingsSent, hasLength(1));
      expect(api.bookingsSent.single.bikeId, 'uuid-102');
      expect(api.bookingsSent.single.standNumber, 7);
      expect(find.textContaining('Vélo 102 réservé'), findsOneWidget);
      expect(api.unlocks, isEmpty);
    });

    testWidgets('cancelled: nothing sent', (tester) async {
      final api = signedIn();
      await open(tester, api, booking: true);

      await drag(tester, -400);
      expect(find.text('Réserver le vélo 101 ?'), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(api.bookingsSent, isEmpty);
    });

    testWidgets('too few points: says so, sends nothing', (tester) async {
      final api = signedIn()..points = const RewardsBalance(balance: 3);
      await open(tester, api, booking: true);

      await drag(tester, -400);
      expect(find.text('Il faut 10 points pour réserver, vous en avez 3.'), findsOneWidget);
      expect(find.text('Réserver le vélo 101 ?'), findsNothing);
      expect(api.bookingsSent, isEmpty);
    });

    testWidgets('a city without bookings: the row does not move to the left', (tester) async {
      final api = signedIn();
      await open(tester, api);

      final finger = await tester.startGesture(tester.getCenter(find.text('Vélo 101')));
      for (var i = 0; i < 20; i++) {
        await finger.moveBy(const Offset(-10, 0));
        await tester.pump();
      }
      expect(find.text('Réserver'), findsNothing);
      await finger.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('the three dots', () {
    testWidgets('list release, booking and report, with the gestures they stand for', (
      tester,
    ) async {
      final api = signedIn();
      await open(tester, api, booking: true);

      expect(tester.getSize(menuButton()).width, greaterThanOrEqualTo(Space.touch));
      expect(tester.getSize(menuButton()).height, greaterThanOrEqualTo(Space.touch));
      await tester.tap(menuButton());
      await tester.pumpAndSettle();
      expect(find.text('Libérer ce vélo'), findsOneWidget);
      expect(find.text('Ou glissez-le vers la droite'), findsOneWidget);
      expect(find.text('Réserver ce vélo'), findsOneWidget);
      expect(find.text('10 pts · ou glissez-le vers la gauche'), findsOneWidget);
      expect(find.text('Signaler un problème sur ce vélo'), findsOneWidget);
    });

    testWidgets('"Libérer ce vélo" does what the drag right does', (tester) async {
      final api = signedIn();
      await open(tester, api);

      await tester.tap(menuButton());
      await tester.pumpAndSettle();
      expect(find.text('Réserver ce vélo'), findsNothing);
      await tester.tap(find.text('Libérer ce vélo'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(UnlockScreen), findsOneWidget);
      expect(api.unlocks.single.$2.bikeNumber, 101);
    });

    testWidgets('"Signaler un problème" opens the report of this bike', (tester) async {
      final api = signedIn();
      await open(tester, api);

      await tester.tap(menuButton());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Signaler un problème sur ce vélo'));
      await tester.pumpAndSettle();
      expect(find.text('Signaler un problème'), findsOneWidget);
    });

    testWidgets('a bike booked by someone else: only the report, and no drag', (tester) async {
      final api = signedIn();
      await open(tester, api, booking: true, bikes: [bike(101, station: 1, reserved: true)]);

      await tester.tap(menuButton());
      await tester.pumpAndSettle();
      expect(find.text('Libérer ce vélo'), findsNothing);
      expect(find.text('Réserver ce vélo'), findsNothing);
      expect(find.text('Signaler un problème sur ce vélo'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await drag(tester, 400);
      await drag(tester, -400);
      expect(find.byType(UnlockScreen), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('signed out: no button, no drag; a tap still opens the unlock screen', (
      tester,
    ) async {
      await open(tester, null, booking: true);
      expect(menuButton(), findsNothing);

      await drag(tester, 400);
      expect(find.byType(UnlockScreen), findsNothing);

      await tester.tap(find.text('Vélo 101'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Connexion nécessaire'), findsOneWidget);
    });
  });

  testWidgets("the unlock screen's bike list: a tap chooses, no actions", (tester) async {
    final api = signedIn();
    await pumpRide(
      tester,
      location: '/unlock/1?bike=999',
      api: api,
      stations: [here],
      bikes: [bike(101, station: 1, stand: 6)],
      fixes: atStation,
    );
    expect(find.text('Choisissez votre vélo'), findsOneWidget);
    expect(menuButton(), findsNothing);
    expect(find.byType(SwipeActions), findsNothing);
    expect(api.unlocks, isEmpty);
  });
}
