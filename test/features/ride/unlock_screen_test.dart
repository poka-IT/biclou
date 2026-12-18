import 'package:biclou/core/error/failure.dart';
import 'package:biclou/core/format.dart';
import 'package:biclou/core/geo.dart';
import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/data/stations/bike.dart';
import 'package:biclou/ui/widgets/swipe_confirm.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ride_builders.dart';
import '../../state/activity_fakes.dart' show testOffers, ticketOfferId;
import '../../state/ride_support.dart';
import '../../support/builders.dart';
import '../../support/fakes.dart';
import 'harness.dart';

void main() {
  final here = station(1, at: capitole, mechanical: 1, docks: 4);

  FakeRideApi signedIn() =>
      FakeRideApi()..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))];

  Future<void> swipe(WidgetTester tester) async {
    final knob = find
        .descendant(of: find.byType(SwipeToConfirm), matching: find.byType(GestureDetector))
        .first;
    // Frames between the moves: the knob decides on its last built position.
    await tester.timedDrag(knob, const Offset(800, 0), const Duration(milliseconds: 400));
    await tester.pump();
    await tester.pump();
  }

  Future<void> open(WidgetTester tester, FakeRideApi? api, {String tapped = '101'}) => pumpRide(
    tester,
    location: '/unlock/1?bike=$tapped',
    api: api,
    stations: [here],
    bikes: [bike(101, station: 1, stand: 6)],
    fixes: [UserLocation(capitole, accuracy: 10, at: clock.now())],
  );

  testWidgets('signed out: asks to sign in, nothing sent', (tester) async {
    await open(tester, null);
    expect(find.text('Connexion nécessaire'), findsOneWidget);
    expect(find.byType(SwipeToConfirm), findsNothing);
  });

  testWidgets('swipe sends one unlock, shows the released dock, then opens the ride', (
    tester,
  ) async {
    final api = signedIn();
    api.onUnlock = () =>
        api.ongoing = [OngoingTrip(id: 'trip-9', bikeNumber: 101, startedAt: clock.now())];
    await open(tester, api);
    expect(find.text('Vélo 101'), findsOneWidget);

    await swipe(tester);
    expect(api.unlocks, hasLength(1));
    expect(api.unlocks.single.$2.bikeNumber, 101);
    expect(find.text('Vélo libéré'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    await tester.pump();
    expect(find.text('Trajet en cours'), findsOneWidget);
    expect(api.unlocks, hasLength(1));
  });

  testWidgets('keeps the screen on while waiting for a released bike to leave the dock', (
    tester,
  ) async {
    final screen = FakeScreenWake();
    final api = signedIn();
    await pumpRide(
      tester,
      location: '/unlock/1?bike=101',
      api: api,
      stations: [here],
      bikes: [bike(101, station: 1, stand: 6)],
      fixes: [UserLocation(capitole, accuracy: 10, at: clock.now())],
      screen: screen,
    );
    expect(screen.on, isFalse);

    await swipe(tester);
    expect(find.text('Vélo libéré'), findsOneWidget);
    expect(screen.on, isTrue);

    api.ongoing = [OngoingTrip(id: 'trip-9', bikeNumber: 101, startedAt: clock.now())];
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    await tester.pump();
    expect(find.text('Trajet en cours'), findsOneWidget);
  });

  testWidgets('no answer from the dock: verifies without resending, then says no bike left', (
    tester,
  ) async {
    final api = signedIn()
      ..unlockAnswer = WriteFailed(
        AppFailure(FailureKind.uncertain, code: 'transactionState.TIME_OUT'),
        certain: false,
      );
    await open(tester, api);

    await swipe(tester);
    expect(find.text('Vérification auprès du service'), findsOneWidget);
    expect(find.byType(SwipeToConfirm), findsNothing);

    for (var i = 0; i < 13; i++) {
      await tester.pump(const Duration(seconds: 10));
    }
    await tester.pump();
    expect(find.text('Vélo non libéré'), findsOneWidget);
    expect(api.unlocks, hasLength(1));
  });

  testWidgets('no subscription: the swipe stays locked and the offers are proposed', (
    tester,
  ) async {
    final api = FakeRideApi();
    await open(tester, api);
    expect(find.text('Aucun abonnement ni ticket valable sur ce compte.'), findsOneWidget);
    expect(find.text('Voir les offres'), findsOneWidget);

    await swipe(tester);
    expect(api.unlocks, isEmpty);
  });

  group('group rental', () {
    const friendRules = RewardsConfiguration([
      RewardRule(
        name: RewardRuleName.promocode,
        rawName: 'PROMOCODE',
        type: RewardRuleType.valuation,
        enabled: true,
        reward: 50,
      ),
    ]);

    Future<void> openFriend(WidgetTester tester, FakeRideApi api) => pumpRide(
      tester,
      location: '/unlock/1?bike=101&friend=1',
      api: api,
      stations: [here],
      bikes: [bike(101, station: 1, stand: 6)],
      rules: friendRules,
      fixes: [UserLocation(capitole, accuracy: 10, at: clock.now())],
    );

    testWidgets("a friend's bike takes the spare ticket, never the yearly plan", (tester) async {
      final api = FakeRideApi()
        ..subscriptionList = [
          sub('s1', PlanType.lt, end: DateTime.utc(2099)),
          sub('t1', PlanType.st, end: DateTime.utc(2099)),
        ];
      await openFriend(tester, api);
      expect(find.text('Vélo de votre ami'), findsOneWidget);
      expect(find.text('Ticket prêt sur votre compte pour ce vélo.'), findsOneWidget);

      await swipe(tester);
      expect(api.unlocks.single.$1, 't1');
    });

    testWidgets('no spare ticket: the swipe stays locked, and points make one in two steps', (
      tester,
    ) async {
      final api = FakeRideApi()
        ..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))]
        ..points = const RewardsBalance(balance: 60);
      api.onProcess = (_) => api.subscriptionList = [
        ...api.subscriptionList,
        sub('t2', PlanType.st, end: DateTime.utc(2099)),
      ];
      await openFriend(tester, api);
      await swipe(tester);
      expect(api.unlocks, isEmpty);

      await tester.tap(find.text('Avec 50 points'));
      await tester.pumpAndSettle();
      expect(find.text('Utiliser 50 points ?'), findsOneWidget);
      await tester.tap(find.text('Utiliser les points'));
      await tester.pumpAndSettle();

      expect(api.promocodes, 1);
      expect(api.processes.single.parameters, containsPair('promocode', 'AMI-123'));
      expect(find.text('Ticket prêt sur votre compte pour ce vélo.'), findsOneWidget);

      await swipe(tester);
      expect(api.unlocks.single.$1, 't2');
    });

    testWidgets('a ticket to buy: the price is asked, confirmed, and nothing leaves on cancel', (
      tester,
    ) async {
      final api = FakeRideApi()
        ..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))]
        ..points = const RewardsBalance(balance: 20);
      await pumpRide(
        tester,
        location: '/unlock/1?bike=101&friend=1',
        api: api,
        contract: rideContract(features: {'default.short.term.offer.id': '$ticketOfferId'}),
        stations: [here],
        bikes: [bike(101, station: 1, stand: 6)],
        rules: friendRules,
        fixes: [UserLocation(capitole, accuracy: 10, at: clock.now())],
        offers: {for (final o in testOffers) o.id: o},
      );
      await tester.tap(find.textContaining('Acheter un ticket'));
      await tester.pumpAndSettle();
      expect(api.quotes, [ticketOfferId]);
      expect(find.text('Payer ${Fmt.money(100)} ?'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(api.processes, isEmpty);
      expect(api.unlocks, isEmpty);
    });

    testWidgets('too few points: says how many are missing, and sends nothing', (tester) async {
      final api = FakeRideApi()
        ..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))]
        ..points = const RewardsBalance(balance: 20);
      await openFriend(tester, api);
      expect(find.text("Avec 50 points, c'est gratuit : il vous en manque 30."), findsOneWidget);
      expect(find.text('Avec 50 points'), findsNothing);
      expect(api.promocodes, 0);
    });

    testWidgets("after the user's own bike, the friend's screen opens and counts down", (
      tester,
    ) async {
      final api = FakeRideApi()
        ..subscriptionList = [
          sub('s1', PlanType.lt, end: DateTime.utc(2099)),
          sub('t1', PlanType.st, end: DateTime.utc(2099)),
        ];
      api.onUnlock = () => api.ongoing = [
        OngoingTrip(id: 'trip-9', bikeNumber: 101, subscriptionId: 's1', startedAt: clock.now()),
      ];
      await pumpRide(
        tester,
        location: '/unlock/1?bike=101&riders=2',
        api: api,
        stations: [here],
        bikes: [bike(101, station: 1, stand: 6)],
        rules: friendRules,
        fixes: [UserLocation(capitole, accuracy: 10, at: clock.now())],
      );
      expect(find.text('+ 1 vélo d\'ami'), findsOneWidget);

      await swipe(tester);
      expect(api.unlocks.single.$1, 's1');
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.pump();
      expect(find.text('Vélo de votre ami'), findsOneWidget);
      expect(find.text('Vélo suivant possible dans'), findsOneWidget);

      // The server refuses a second unlock within the minute: nothing leaves.
      await swipe(tester);
      expect(api.unlocks, hasLength(1));
    });
  });

  testWidgets('a bike no longer at the station blocks the swipe', (tester) async {
    final api = signedIn();
    await open(tester, api, tapped: '999');
    expect(
      find.text("Ce vélo n'est plus disponible à cette station. Choisissez-en un autre."),
      findsWidgets,
    );

    await swipe(tester);
    expect(api.unlocks, isEmpty);
  });

  group('kind preferred in Préférences', () {
    final better = bike(101, station: 1, stand: 6, rating: 95, ratingCount: 30);
    final electric = bike(
      102,
      station: 1,
      stand: 7,
      type: BikeType.electrical,
      battery: 80,
      rating: 70,
      ratingCount: 5,
    );

    Future<void> openPreferring(WidgetTester tester, String location, List<Bike> bikes) => pumpRide(
      tester,
      location: location,
      api: signedIn(),
      stations: [here],
      bikes: bikes,
      fixes: [UserLocation(capitole, accuracy: 10, at: clock.now())],
      prefs: {PrefKeys.preferredBike: 'electric'},
    );

    testWidgets('opened from the station: the best bike of that kind, over a better rated one', (
      tester,
    ) async {
      await openPreferring(tester, '/unlock/1', [better, electric]);
      expect(find.text('Vélo 102'), findsOneWidget);
      expect(find.text('Vélo 101'), findsNothing);
    });

    testWidgets('none of that kind free: the best of the other, and the screen says so', (
      tester,
    ) async {
      await openPreferring(tester, '/unlock/1', [better]);
      expect(find.text('Vélo 101'), findsOneWidget);
      expect(
        find.text('Aucun vélo électrique libre ici : celui-ci est mécanique.'),
        findsOneWidget,
      );
    });

    testWidgets('a bike tapped in the list wins', (tester) async {
      await openPreferring(tester, '/unlock/1?bike=101', [better, electric]);
      expect(find.text('Vélo 101'), findsOneWidget);
    });

    testWidgets('the kind asked by the planner wins', (tester) async {
      await openPreferring(tester, '/unlock/1?kind=mechanical', [better, electric]);
      expect(find.text('Vélo 101'), findsOneWidget);
    });
  });

  testWidgets('without a bike, the bikes of the station are the screen: one tap, then swipe', (
    tester,
  ) async {
    final api = signedIn();
    await open(tester, api, tapped: '999');
    expect(find.text('Choisissez votre vélo'), findsOneWidget);
    expect(find.text("Choisissez d'abord un vélo"), findsOneWidget);

    await tester.tap(find.text('Vélo 101'));
    await tester.pump();
    expect(find.text('Choisissez votre vélo'), findsNothing);
    expect(find.text('Changer'), findsOneWidget);

    await swipe(tester);
    expect(api.unlocks.single.$2.bikeNumber, 101);
  });
}
