import 'package:biclou/core/pref_keys.dart';
import 'package:biclou/data/account/models/booking.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/domain/city_activity.dart';
import 'package:biclou/features/login/sign_out.dart';
import 'package:biclou/features/ride/booking.dart';
import 'package:biclou/features/ride/ride_banner.dart';
import 'package:biclou/features/ride/ride_end_map.dart';
import 'package:biclou/features/ride/ride_screen.dart';
import 'package:biclou/state/city.dart';
import 'package:biclou/state/city_activity.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/state/plan.dart';
import 'package:biclou/state/ride_alerts.dart';
import 'package:biclou/ui/widgets/layout.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/ride_builders.dart';
import '../../state/ride_support.dart';
import '../../support/builders.dart';
import '../account/fakes.dart' show FakeWebLoginCookies;
import 'harness.dart';

void main() {
  final start = station(1, at: capitole, mechanical: 1, docks: 4);
  OngoingTrip riding() => OngoingTrip(
    id: 'trip-9',
    bikeNumber: 101,
    startStation: 1,
    startedAt: clock.now().subtract(const Duration(minutes: 7)),
  );

  group('ride in progress', () {
    testWidgets('the planned arrival fills up: proposes the nearest station with docks', (
      tester,
    ) async {
      final api = FakeRideApi()..ongoing = [riding()];
      final tight = station(2, at: north(capitole, 800), docks: 1);
      final roomy = station(3, at: north(capitole, 900), docks: 8);
      await pumpRide(tester, location: '/ride', api: api, stations: [start, tight, roomy]);
      final container = ProviderScope.containerOf(tester.element(find.byType(RideScreen)));
      container
          .read(activePlanControllerProvider.notifier)
          .start(
            ActivePlan(
              contract: 'toulouse',
              destination: north(capitole, 820),
              destinationLabel: 'Jardin',
              arrivalStation: 2,
            ),
          );
      await tester.pump();

      expect(find.text('En route vers Station 2'), findsOneWidget);
      expect(find.text('Station 2 se remplit'), findsOneWidget);
      await tester.tap(find.text('Aller à Station 3'));
      await tester.pump();
      expect(find.text('En route vers Station 3'), findsOneWidget);
      expect(container.read(activePlanControllerProvider)?.arrivalStation, 3);
    });

    testWidgets("friends' bikes show, and one more opens a friend's rental at the station", (
      tester,
    ) async {
      final api = FakeRideApi()
        ..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))]
        ..ongoing = [
          riding(),
          OngoingTrip(
            id: 'trip-10',
            bikeNumber: 202,
            startStation: 1,
            startedAt: clock.now().subtract(const Duration(minutes: 6)),
          ),
        ];
      await pumpRide(
        tester,
        location: '/ride',
        api: api,
        stations: [start],
        bikes: [bike(303, station: 1, stand: 2)],
      );
      expect(find.textContaining('202'), findsOneWidget);

      await tester.tap(find.text('Louer un vélo pour un ami'));
      await tester.pumpAndSettle();
      expect(find.text('Vélo de votre ami'), findsOneWidget);
    });

    testWidgets('the trip leaves trips/ongoing: opens the end of ride', (tester) async {
      final api = FakeRideApi()..ongoing = [riding()];
      await pumpRide(tester, location: '/ride', api: api, stations: [start]);
      expect(find.text('Trajet en cours'), findsOneWidget);

      api.ongoing = const [];
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      await tester.pump();
      expect(find.text('Bravo, vélo bien raccroché'), findsOneWidget);
      expect(find.text("Trajet terminé. Son détail arrive dans l'historique."), findsOneWidget);
    });
  });

  group('end of ride', () {
    Trip ended({int? from, int? to}) => Trip(
      id: 'trip-1',
      status: TripStatus.finished,
      bikeNumber: 20254,
      isRated: false,
      endedAt: clock.now().subtract(const Duration(minutes: 2)),
      durationMinutes: 12,
      startStation: from,
      endStation: to,
      endStationName: 'Capitole',
      endStand: 4,
    );

    testWidgets('congratulates, shows the duration, where, and the estimated route', (
      tester,
    ) async {
      final arrival = station(2, at: north(capitole, 1200));
      final api = FakeRideApi()..finished = [ended(from: 1, to: 2)];
      await pumpRide(tester, location: '/ride/end/trip-1', api: api, stations: [start, arrival]);
      await tester.pump();

      expect(find.text('Bravo, vélo bien raccroché'), findsOneWidget);
      expect(find.textContaining('Capitole · borne 04 · '), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('rideEnd.duration'))).data, '12 min');
      expect(find.text('durée'), findsOneWidget);
      expect(find.byType(RideEndMap), findsOneWidget);
      expect(find.textContaining('Itinéraire estimé depuis Station 1 · '), findsOneWidget);
    });

    testWidgets('docked where it was taken: says so', (tester) async {
      final api = FakeRideApi()..finished = [ended(from: 1, to: 1)];
      await pumpRide(tester, location: '/ride/end/trip-1', api: api, stations: [start]);

      expect(find.text('Parti et raccroché à Station 1'), findsOneWidget);
      expect(find.textContaining('Itinéraire estimé'), findsNothing);
    });

    testWidgets('the end seen before the history: an estimated duration', (tester) async {
      final api = FakeRideApi()..ongoing = [riding()];
      await pumpRide(tester, location: '/ride', api: api, stations: [start]);
      ProviderScope.containerOf(tester.element(find.byType(RideScreen)))
          .listen(rideWatcherProvider, (_, _) {});
      await tester.pump();

      api.ongoing = const [];
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      await tester.pump();
      expect(find.text('Bravo, vélo bien raccroché'), findsOneWidget);
      expect(find.byKey(const Key('rideEnd.duration')), findsOneWidget);
      expect(find.text('durée estimée'), findsOneWidget);
      expect(find.text("Trajet terminé. Son détail arrive dans l'historique."), findsOneWidget);
    });

    testWidgets('je recommande: sends one rating and thanks', (tester) async {
      final api = FakeRideApi()
        ..finished = [ended()]
        ..rateAnswer = const WriteOk(
          TripRating(bikeNumber: 20254, recommended: true, contract: 'toulouse'),
        );
      const rules = RewardsConfiguration([
        RewardRule(name: RewardRuleName.rateBike, rawName: 'RATE_BIKE', enabled: true, reward: 5),
      ]);
      await pumpRide(tester, location: '/ride/end/trip-1', api: api, rules: rules);

      expect(find.text('12 min'), findsOneWidget);
      expect(find.textContaining('Comment était le vélo'), findsOneWidget);
      await tester.ensureVisible(find.text('Je le recommande'));
      await tester.tap(find.text('Je le recommande'));
      await tester.pump();
      await tester.ensureVisible(find.text("Envoyer l'avis · +5 pts"));
      await tester.tap(find.text("Envoyer l'avis · +5 pts"));
      await tester.pump();
      await tester.pump();

      expect(api.ratings, hasLength(1));
      expect(api.ratings.single.$2.recommended, isTrue);
      expect(find.text('Merci, votre avis est enregistré.'), findsOneWidget);
    });
  });

  group('banner', () {
    final bannerRoute = GoRoute(
      path: '/banner',
      builder: (_, _) => const Scaffold(body: RideBanner(contract: 'toulouse')),
    );

    testWidgets('a ride in progress shows on the map and opens the ride', (tester) async {
      final api = FakeRideApi()..ongoing = [riding()];
      await pumpRide(
        tester,
        location: '/banner',
        api: api,
        stations: [start],
        extra: [bannerRoute],
      );
      expect(find.text('Trajet en cours'), findsOneWidget);
      expect(find.text('Vélo 101'), findsOneWidget);

      await tester.tap(find.text('Trajet en cours'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(RideScreen), findsOneWidget);
    });

    testWidgets('signed out: nothing', (tester) async {
      await pumpRide(tester, location: '/banner', extra: [bannerRoute]);
      expect(find.byType(TintedBanner), findsNothing);
    });

    group('the rating invitation', () {
      FakeRideApi unrated() => FakeRideApi()
        ..finished = [
          Trip(
            id: 'trip-9',
            status: TripStatus.finished,
            bikeNumber: 20186,
            isRated: false,
            endedAt: clock.now().subtract(const Duration(minutes: 30)),
          ),
        ];

      testWidgets('closes by its cross, for this trip', (tester) async {
        await pumpRide(tester, location: '/banner', api: unrated(), extra: [bannerRoute]);
        expect(find.text('Notez le vélo 20186'), findsOneWidget);

        await tester.tap(find.byTooltip('Ne pas noter ce vélo'));
        await tester.pump();
        expect(find.text('Notez le vélo 20186'), findsNothing);
        final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
        expect(container.read(preferencesProvider).getString(PrefKeys.ratingDismissed), 'trip-9');
      });

      testWidgets('goes away when swiped', (tester) async {
        await pumpRide(tester, location: '/banner', api: unrated(), extra: [bannerRoute]);
        await tester.drag(find.text('Notez le vélo 20186'), const Offset(-600, 0));
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(find.text('Notez le vélo 20186'), findsNothing);
        expect(find.byType(Dismissible), findsNothing);
      });

      testWidgets('closed for a trip: back after a restart, still closed', (tester) async {
        await pumpRide(
          tester,
          location: '/banner',
          api: unrated(),
          extra: [bannerRoute],
          prefs: {PrefKeys.ratingDismissed: 'trip-9'},
        );
        expect(find.text('Notez le vélo 20186'), findsNothing);
      });
    });

    group('another signed-in city', () {
      List<Override> elsewhere(CityActivity activity, FakeWebLoginCookies cookies) => [
        otherCityActivityProvider.overrideWithValue((contract: 'lyon', activity: activity)),
        webLoginCookiesProvider.overrideWithValue(cookies),
      ];

      testWidgets('a ride there shows here and opens in its city', (tester) async {
        final cookies = FakeWebLoginCookies();
        final router = await pumpRide(
          tester,
          location: '/banner',
          extra: [bannerRoute],
          overrides: elsewhere(CityActivity.ride, cookies),
        );
        expect(find.byKey(const Key('ride.elsewhere')), findsOneWidget);
        expect(find.textContaining('Trajet en cours à'), findsOneWidget);
        expect(find.text('Afficher cette ville'), findsOneWidget);

        await tester.tap(find.byKey(const Key('ride.elsewhere')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
        expect(container.read(cityChoiceProvider), 'lyon');
        expect(cookies.clears, 1);
        expect(router.state.uri.path, '/ride');
      });

      testWidgets('a booking there: shows that city, no ride screen', (tester) async {
        final router = await pumpRide(
          tester,
          location: '/banner',
          api: FakeRideApi(),
          stations: [start],
          extra: [bannerRoute],
          overrides: elsewhere(CityActivity.booking, FakeWebLoginCookies()),
        );
        await tester.pump();
        expect(find.textContaining('Vélo réservé à'), findsOneWidget);

        await tester.tap(find.byKey(const Key('ride.elsewhere')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
        expect(container.read(cityChoiceProvider), 'lyon');
        expect(router.state.uri.path, '/banner');
      });

      testWidgets('a ride in the city on screen comes first', (tester) async {
        final api = FakeRideApi()..ongoing = [riding()];
        await pumpRide(
          tester,
          location: '/banner',
          api: api,
          stations: [start],
          extra: [bannerRoute],
          overrides: elsewhere(CityActivity.ride, FakeWebLoginCookies()),
        );
        expect(find.text('Trajet en cours'), findsOneWidget);
        expect(find.byKey(const Key('ride.elsewhere')), findsNothing);
      });
    });
  });

  group('booking', () {
    final stationRoute = GoRoute(
      path: '/book',
      builder: (_, _) => Scaffold(
        body: BookBikeAction(contract: 'toulouse', station: start),
      ),
    );
    const rules = RewardsConfiguration([
      RewardRule(
        name: RewardRuleName.bikeBooking,
        rawName: 'BIKE_BOOKING',
        enabled: true,
        reward: 10,
      ),
    ]);

    testWidgets('hidden in a city without bookings', (tester) async {
      final api = FakeRideApi()
        ..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))];
      await pumpRide(tester, location: '/book', api: api, rules: rules, extra: [stationRoute]);
      expect(find.textContaining('Réserver'), findsNothing);
    });

    testWidgets('confirms, then sends one booking', (tester) async {
      final api = FakeRideApi()
        ..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))]
        ..bookAnswer = WriteOk(
          Booking(
            id: 'b1',
            stationNumber: 1,
            standNumber: 6,
            bikeId: 'bike-uuid',
            endTime: clock.now().add(const Duration(minutes: 15)),
          ),
        );
      await pumpRide(
        tester,
        location: '/book',
        api: api,
        contract: rideContract(features: {'bike.booking.duration': '900'}),
        stations: [start],
        bikes: [bike(101, station: 1, stand: 6)],
        rules: rules,
        extra: [stationRoute],
      );

      await tester.tap(find.text('Réserver · 10 pts'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Réserver le vélo 101 ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Réserver'));
      await tester.pump();
      await tester.pump();

      expect(api.bookingsSent, hasLength(1));
      expect(api.bookingsSent.single.bikeId, 'bike-uuid');
      expect(api.bookingsSent.single.standNumber, 6);
      expect(find.textContaining('Vélo 101 réservé'), findsOneWidget);
    });

    testWidgets('slow reads of the plans and points: still asks, nothing fails', (tester) async {
      final api = FakeRideApi()
        ..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))]
        ..latency = const Duration(milliseconds: 500);
      await pumpRide(
        tester,
        location: '/book',
        api: api,
        contract: rideContract(features: {'bike.booking.duration': '900'}),
        stations: [start],
        bikes: [bike(101, station: 1, stand: 6)],
        rules: rules,
        extra: [stationRoute],
      );

      await tester.tap(find.text('Réserver · 10 pts'));
      // A frame before the answers, as on a device (one every 16 ms).
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Réserver le vélo 101 ?'), findsOneWidget);
    });

    testWidgets('fewer points than the price: says so and sends nothing', (tester) async {
      final api = FakeRideApi()
        ..subscriptionList = [sub('s1', PlanType.lt, end: DateTime.utc(2099))]
        ..points = const RewardsBalance(balance: 3);
      await pumpRide(
        tester,
        location: '/book',
        api: api,
        contract: rideContract(features: {'bike.booking.duration': '900'}),
        stations: [start],
        bikes: [bike(101, station: 1, stand: 6)],
        rules: rules,
        extra: [stationRoute],
      );

      await tester.tap(find.text('Réserver · 10 pts'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Il faut 10 points pour réserver, vous en avez 3.'), findsOneWidget);
      expect(find.text('Réserver le vélo 101 ?'), findsNothing);
      expect(api.bookingsSent, isEmpty);
    });
  });
}
