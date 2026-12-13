import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/payment.dart';
import 'package:biclou/data/account/models/trip.dart';
import 'package:biclou/domain/activity.dart';
import 'package:flutter_test/flutter_test.dart';

Trip _trip(
  String id, {
  DateTime? start,
  int? minutes,
  int? price,
  int? reducedPrice,
  int? startStation,
  int? endStation,
  int? bikeNumber,
  String? movementRef,
  TripBikeType bikeType = TripBikeType.mechanical,
}) => Trip(
  id: id,
  status: TripStatus.finished,
  startedAt: start,
  endedAt: start?.add(Duration(minutes: minutes ?? 5)),
  durationMinutes: minutes,
  price: price,
  reducedPrice: reducedPrice,
  startStation: startStation,
  endStation: endStation,
  bikeNumber: bikeNumber,
  movementRef: movementRef,
  bikeType: bikeType,
);

Sale _tripSale(
  String id, {
  String? tripId,
  String? ref,
  PaymentStatus status = PaymentStatus.paid,
}) => Sale(
  id: id,
  nature: TransactionNature.consumption,
  direction: Direction.debit,
  amount: 100,
  status: status,
  info: SaleInfo(
    type: SaleInfoType.trip,
    id: ref,
    trip: tripId == null
        ? null
        : Trip(
            id: tripId,
            startStationName: '2002 - STATION A',
            endStationName: '2001 - STATION B',
          ),
  ),
);

void main() {
  group('tripCharge', () {
    test('a trip whose charged amount is zero is included', () {
      final c = tripCharge(_trip('a', price: 0), null);
      expect(c.state, ChargeState.included);
      expect(c.amount, 0);
    });

    test('a discount down to zero is included', () {
      final c = tripCharge(_trip('a', price: 100, reducedPrice: 0), null);
      expect(c.state, ChargeState.included);
    });

    test('the sale status says paid, to pay or in review', () {
      final t = _trip('a', price: 100);
      expect(tripCharge(t, _tripSale('s', status: PaymentStatus.paid)).state, ChargeState.paid);
      expect(
        tripCharge(t, _tripSale('s', status: PaymentStatus.toInvoice)).state,
        ChargeState.toPay,
      );
      expect(
        tripCharge(t, _tripSale('s', status: PaymentStatus.toControl)).state,
        ChargeState.inReview,
      );
      expect(
        tripCharge(t, _tripSale('s', status: PaymentStatus.unknown)).state,
        ChargeState.unknown,
      );
    });

    test('a charged trip without its sale has an unknown state, never a guessed one', () {
      final c = tripCharge(_trip('a', price: 100), null);
      expect(c.state, ChargeState.unknown);
      expect(c.amount, 100);
    });

    test('without any price the amount is unknown', () {
      final c = tripCharge(_trip('a'), null);
      expect(c.amount, isNull);
      expect(c.state, ChargeState.unknown);
    });

    test('the amount falls back to the sale when the trip lost its price', () {
      final c = tripCharge(_trip('a'), _tripSale('s', status: PaymentStatus.toInvoice));
      expect(c.amount, 100);
      expect(c.state, ChargeState.toPay);
    });
  });

  group('TripSales', () {
    test('finds the sale of a trip by trip id, then by movement ref', () {
      final sales = TripSales([
        _tripSale('s1', tripId: 'trip-1'),
        _tripSale('s2', ref: '170000002'),
        // Not a trip sale: ignored.
        const Sale(
          id: 's3',
          nature: TransactionNature.subscription,
          info: SaleInfo(type: SaleInfoType.period, id: 'p'),
        ),
      ]);
      expect(sales.of(_trip('trip-1'))?.id, 's1');
      expect(sales.of(_trip('trip-2', movementRef: '170000002'))?.id, 's2');
      expect(sales.of(_trip('trip-3'))?.id, isNull);
    });

    test('a credit line (loyalty discount) is not the sale of the trip', () {
      final sales = TripSales([
        const Sale(
          id: 'credit',
          nature: TransactionNature.consumptionReduction,
          direction: Direction.credit,
          amount: 2,
          info: SaleInfo(
            type: SaleInfoType.trip,
            trip: Trip(id: 'trip-1'),
          ),
        ),
      ]);
      expect(sales.of(_trip('trip-1')), isNull);
    });

    test('station names come from the billed copy of the trip', () {
      final sales = TripSales([_tripSale('s1', tripId: 'trip-1')]);
      final names = sales.stationNames(_trip('trip-1'));
      expect(names.start, '2002 - STATION A');
      expect(names.end, '2001 - STATION B');
      expect(sales.stationNames(_trip('other')).start, isNull);
    });
  });

  group('groupTripsByDay', () {
    test('groups by local calendar day, newest day and newest trip first', () {
      final days = groupTripsByDay([
        _trip('old', start: DateTime.utc(2026, 11, 30, 12)),
        _trip('d3-early', start: DateTime.utc(2026, 12, 3, 10)),
        _trip('d10', start: DateTime.utc(2026, 12, 10, 12)),
        _trip('d3-late', start: DateTime.utc(2026, 12, 3, 14)),
      ]);
      expect(days.map((d) => d.day), [
        DateTime(2026, 12, 10),
        DateTime(2026, 12, 3),
        DateTime(2026, 11, 30),
      ]);
      expect(days[1].trips.map((t) => t.id), ['d3-late', 'd3-early']);
    });

    test('trips without any date go last, in a day of their own', () {
      final days = groupTripsByDay([
        _trip('undated'),
        _trip('d10', start: DateTime.utc(2026, 12, 10, 12)),
      ]);
      expect(days.last.day, isNull);
      expect(days.last.trips.single.id, 'undated');
    });

    test('nothing gives no day', () => expect(groupTripsByDay(const []), isEmpty));
  });

  group('appendTripPage', () {
    test('appends new trips and goes on while pages are full', () {
      final first = appendTripPage(const [], [_trip('a'), _trip('b')], pageSize: 2);
      expect(first.trips.map((t) => t.id), ['a', 'b']);
      expect(first.reachedEnd, isFalse);
    });

    test('a short page is the last one', () {
      final r = appendTripPage([_trip('a'), _trip('b')], [_trip('c')], pageSize: 2);
      expect(r.trips.map((t) => t.id), ['a', 'b', 'c']);
      expect(r.reachedEnd, isTrue);
    });

    test('an empty page is the end', () {
      expect(appendTripPage([_trip('a')], const [], pageSize: 2).reachedEnd, isTrue);
    });

    test('a page that brings nothing new (server ignoring page) is the end', () {
      final r = appendTripPage([_trip('a'), _trip('b')], [_trip('a'), _trip('b')], pageSize: 2);
      expect(r.trips, hasLength(2));
      expect(r.reachedEnd, isTrue);
    });
  });

  group('mergeTripHistory', () {
    final dec10 = DateTime.utc(2026, 12, 10, 12);
    final dec3 = DateTime.utc(2026, 12, 3, 12);
    final nov1 = DateTime.utc(2026, 11, 1, 12);

    test('the server copy wins, but a stripped trip keeps the stations it had', () {
      final known = [
        _trip(
          'a',
          start: dec3,
          startStation: 12,
          endStation: 34,
          bikeNumber: 22743,
          movementRef: 'm1',
        ),
      ];
      final fresh = [_trip('a', start: dec3, price: 100)];
      final merged = mergeTripHistory(known: known, fresh: fresh);
      final a = merged.single;
      expect(a.price, 100);
      expect(a.startStation, 12);
      expect(a.endStation, 34);
      expect(a.bikeNumber, 22743);
      expect(a.movementRef, 'm1');
    });

    test('a known trip older than every fresh one stays (later page, or aged out)', () {
      final merged = mergeTripHistory(
        known: [_trip('old', start: nov1)],
        fresh: [_trip('a', start: dec10)],
      );
      expect(merged.map((t) => t.id), ['a', 'old']);
    });

    test('a known trip inside the fresh range but gone from the server is dropped', () {
      final merged = mergeTripHistory(
        known: [_trip('gone', start: dec3)],
        fresh: [
          _trip('a', start: dec10),
          _trip('b', start: nov1),
        ],
      );
      expect(merged.map((t) => t.id), ['a', 'b']);
    });

    test('an empty server answer keeps the known history', () {
      final merged = mergeTripHistory(
        known: [_trip('old', start: nov1)],
        fresh: const [],
      );
      expect(merged.map((t) => t.id), ['old']);
    });

    test('sorted newest first', () {
      final merged = mergeTripHistory(
        known: const [],
        fresh: [
          _trip('b', start: dec3),
          _trip('a', start: dec10),
        ],
      );
      expect(merged.map((t) => t.id), ['a', 'b']);
    });
  });

  group('trip cache', () {
    test('round-trips every field the history shows', () {
      final t = Trip(
        id: 'a',
        status: TripStatus.finished,
        movementRef: 'm1',
        subscriptionId: 'sub',
        bikeNumber: 22743,
        bikeType: TripBikeType.electric,
        startedAt: DateTime.utc(2026, 3, 2, 9, 32, 14),
        endedAt: DateTime.utc(2026, 3, 2, 9, 38, 12),
        startStation: 2002,
        endStation: 2001,
        startStand: 12,
        endStand: 1,
        startStationName: '2002 - A',
        endStationName: '2001 - B',
        durationMinutes: 6,
        price: 100,
        discount: 0,
        reducedPrice: 98,
        rewardsEarned: 10,
        rewardsSpent: 2,
        litigious: true,
        isRated: false,
      );
      final raw = encodeTripCache(accountId: 'acc', trips: [t]);
      final back = decodeTripCache(raw, accountId: 'acc');
      expect(back, [t]);
    });

    test('another account never reads the cache', () {
      final raw = encodeTripCache(accountId: 'acc', trips: [_trip('a')]);
      expect(decodeTripCache(raw, accountId: 'other'), isNull);
    });

    test('garbage reads as no cache', () {
      expect(decodeTripCache('nope', accountId: 'acc'), isNull);
      expect(decodeTripCache({'v': 99, 'accountId': 'acc', 'trips': []}, accountId: 'acc'), isNull);
    });
  });

  group('invoices', () {
    test('transactions newest first', () {
      final sorted = sortTransactions([
        Transaction(id: 'old', createdAt: DateTime.utc(2026, 1, 1)),
        Transaction(id: 'new', createdAt: DateTime.utc(2026, 3, 1)),
        const Transaction(id: 'undated'),
      ]);
      expect(sorted.map((t) => t.id), ['new', 'old', 'undated']);
    });

    test('payment status maps to the chip states', () {
      expect(chargeStateOf(PaymentStatus.paid), ChargeState.paid);
      expect(chargeStateOf(PaymentStatus.toInvoice), ChargeState.toPay);
      expect(chargeStateOf(PaymentStatus.toControl), ChargeState.inReview);
      expect(chargeStateOf(PaymentStatus.unknown), ChargeState.unknown);
    });

    test('period receipts: one per paid period, newest first, duplicates dropped', () {
      Sale period(String id, String? sub, String? periodId, DateTime date) => Sale(
        id: id,
        subscriptionId: sub,
        nature: TransactionNature.subscription,
        amount: 100,
        date: date,
        status: PaymentStatus.paid,
        info: SaleInfo(type: SaleInfoType.period, periodId: periodId),
      );
      final receipts = periodReceipts([
        period('1', 'sub1', 'p1', DateTime.utc(2026, 1, 1)),
        period('2', 'sub2', 'p2', DateTime.utc(2026, 6, 1)),
        period('3', 'sub2', 'p2', DateTime.utc(2026, 6, 1)),
        period('4', null, 'p4', DateTime.utc(2026, 7, 1)),
        period('5', 'sub5', null, DateTime.utc(2026, 7, 1)),
      ]);
      expect(receipts.map((r) => r.periodId), ['p2', 'p1']);
      expect(receipts.first.subscriptionId, 'sub2');
      expect(receipts.first.amount, 100);
    });
  });

  group('dueSummary', () {
    test('nothing due, no summary', () {
      expect(dueSummary(const Balance(), const []), isNull);
    });

    test('adds what is due and what is in review, counts the trips to pay', () {
      final s = dueSummary(const Balance(due: 300, dueToControl: 100), const [
        TripCharge(100, ChargeState.toPay),
        TripCharge(100, ChargeState.inReview),
        TripCharge(100, ChargeState.paid),
        TripCharge(0, ChargeState.included),
      ])!;
      expect(s.amount, 400);
      expect(s.tripsToPay, 2);
    });
  });
}
