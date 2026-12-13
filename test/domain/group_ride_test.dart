import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/domain/group_ride.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ride_builders.dart';

OngoingTrip _riding(String id, String subscriptionId) => OngoingTrip(
  id: id,
  status: TripStatus.started,
  subscriptionId: subscriptionId,
  bikeNumber: 1,
  bikeType: TripBikeType.mechanical,
  startedAt: DateTime.utc(2026, 12, 13, 10),
  startStation: 6,
  startStand: 3,
  token: null,
  updatedAt: null,
);

Offer _ticket({
  int id = 1100801,
  int price = 100,
  List<Platform> platforms = const [Platform.mobile],
}) => Offer(
  id: id,
  type: PlanType.ct,
  price: price,
  platforms: platforms,
  badges: const [Badge(id: 1100401, type: BadgeType.external)],
);

void main() {
  final now = DateTime.utc(2026, 12, 13, 10, 30);
  final yearly = sub('lt', PlanType.lt, end: DateTime.utc(2027, 7, 2));
  final ticketSoon = sub('t1', PlanType.ct, end: DateTime.utc(2026, 12, 13, 18));
  final ticketLater = sub('t2', PlanType.st, end: DateTime.utc(2026, 12, 14, 9));

  group('spareTickets', () {
    test('tickets only: a yearly plan releases its holder\'s own bike', () {
      expect(
        spareTickets(
          [yearly, ticketLater, ticketSoon],
          ongoing: const [],
          now: now,
        ).map((s) => s.id),
        ['t1', 't2'],
      );
    });

    test('a ticket already riding or kept for the user\'s own bike is not spare', () {
      expect(
        spareTickets(
          [yearly, ticketSoon, ticketLater],
          ongoing: [_riding('trip', 't1')],
          mine: 't2',
          now: now,
        ),
        isEmpty,
      );
    });
  });

  group('friendTicket', () {
    test('a spare ticket on the account comes first: nothing to pay', () {
      final c = friendTicket(
        usable: [yearly, ticketSoon],
        ongoing: const [],
        now: now,
        ticketOffer: _ticket(),
        promocodeCost: 50,
        balance: 120,
      );
      expect(c.owned?.id, 't1');
      expect(c.ready, isTrue);
    });

    test('no spare ticket: the points when the balance allows, and the ticket to buy', () {
      final c = friendTicket(
        usable: [yearly],
        ongoing: const [],
        now: now,
        ticketOffer: _ticket(),
        promocodeCost: 50,
        balance: 60,
      );
      expect(c.ready, isFalse);
      expect(c.owned, isNull);
      expect(c.canUsePoints, isTrue);
      expect(c.pointsMissing, 0);
      expect(c.offer?.id, 1100801);
      expect(c.price, 100);
    });

    test('too few points: how many are missing, and the purchase still offered', () {
      final c = friendTicket(
        usable: [yearly],
        ongoing: const [],
        now: now,
        ticketOffer: _ticket(),
        promocodeCost: 50,
        balance: 20,
      );
      expect(c.canUsePoints, isFalse);
      expect(c.pointsMissing, 30);
      expect(c.offer, isNotNull);
    });

    test('no points programme and an offer not sold on mobile: nothing offered', () {
      final c = friendTicket(
        usable: [yearly],
        ongoing: const [],
        now: now,
        ticketOffer: _ticket(platforms: const [Platform.web]),
        promocodeCost: null,
        balance: 500,
      );
      expect(c.canUsePoints, isFalse);
      expect(c.pointsMissing, isNull);
      expect(c.offer, isNull);
      expect(c.nothingOffered, isTrue);
    });
  });
}
