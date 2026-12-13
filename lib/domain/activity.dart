/// The activity tab's rules: what a trip cost and whether it is paid, the
/// trip history (pages, local copy, days), invoices and receipts
/// (docs/api.md §5.7, §5.8, §6.6).
library;

import '../core/json.dart';
import '../data/account/models/common.dart';
import '../data/account/models/payment.dart';
import '../data/account/models/trip.dart';

/// Payment state of a charge, as the chips show it.
enum ChargeState {
  /// Nothing to pay (free time of a subscription).
  included,

  /// `TO_INVOICE`: collected on the next charge.
  toPay,

  /// `TO_CONTROL`: counted in `balance.dueToControl`.
  inReview,
  paid,

  /// No sale line says it, or a status this client does not know.
  unknown,
}

ChargeState chargeStateOf(PaymentStatus s) => switch (s) {
  PaymentStatus.paid => ChargeState.paid,
  PaymentStatus.toInvoice => ChargeState.toPay,
  PaymentStatus.toControl => ChargeState.inReview,
  PaymentStatus.unknown => ChargeState.unknown,
};

/// What a trip cost, in cents of the contract currency, and its state.
final class TripCharge {
  const TripCharge(this.amount, this.state);

  /// Null when neither the trip nor its sale carries a price.
  final int? amount;
  final ChargeState state;
}

/// The charge of [trip]. The amount is the trip's own (`reducedPrice`, or
/// `price - discount`), else its sale's. The state comes from the sale
/// only: without one it stays [ChargeState.unknown] rather than guessed.
TripCharge tripCharge(Trip trip, Sale? sale) {
  final amount = trip.chargedAmount ?? sale?.amount;
  if (amount == null) return const TripCharge(null, ChargeState.unknown);
  if (amount <= 0) return const TripCharge(0, ChargeState.included);
  return TripCharge(amount, sale == null ? ChargeState.unknown : chargeStateOf(sale.status));
}

/// The trip sales of `GET /sales?infoType=TRIP` (docs/api.md §5.8), found
/// by trip id, else by movement reference (`saleAdditionnalInfo.id`).
final class TripSales {
  TripSales(Iterable<Sale> sales) {
    for (final s in sales) {
      final info = s.info;
      if (info == null || info.type != SaleInfoType.trip) continue;
      if (s.nature != TransactionNature.consumption || s.direction == Direction.credit) continue;
      final tripId = info.trip?.id;
      if (tripId != null) _byTrip[tripId] = s;
      final ref = info.id;
      if (ref != null) _byRef[ref] = s;
    }
  }

  final _byTrip = <String, Sale>{};
  final _byRef = <String, Sale>{};

  Sale? of(Trip trip) {
    final ref = trip.movementRef;
    return _byTrip[trip.id] ?? (ref == null ? null : _byRef[ref]);
  }

  /// Station names of the billed copy of [trip]: `GET /trips` never has
  /// them, a `TRIP` sale does, even after the history was stripped.
  ({String? start, String? end}) stationNames(Trip trip) {
    final billed = of(trip)?.info?.trip;
    return (start: billed?.startStationName, end: billed?.endStationName);
  }
}

/// The trips of one local calendar day. [day] is local midnight; null for
/// trips that carry no date at all.
final class TripDay {
  const TripDay(this.day, this.trips);

  final DateTime? day;
  final List<Trip> trips;
}

DateTime? _when(Trip t) => t.startedAt ?? t.endedAt;

int _newestFirst(Trip a, Trip b) {
  final ta = _when(a);
  final tb = _when(b);
  if (ta == null && tb == null) return 0;
  if (ta == null) return 1;
  if (tb == null) return -1;
  return tb.compareTo(ta);
}

/// Groups [trips] by the local day they started, newest day first, newest
/// trip first within a day.
List<TripDay> groupTripsByDay(Iterable<Trip> trips) {
  final sorted = [...trips]..sort(_newestFirst);
  final out = <TripDay>[];
  final undated = <Trip>[];
  for (final t in sorted) {
    final when = _when(t);
    if (when == null) {
      undated.add(t);
      continue;
    }
    final local = when.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    if (out.isNotEmpty && out.last.day == day) {
      out.last.trips.add(t);
    } else {
      out.add(TripDay(day, [t]));
    }
  }
  if (undated.isNotEmpty) out.add(TripDay(null, undated));
  return out;
}

/// The history after one more page of `GET /trips`.
final class TripPageResult {
  const TripPageResult(this.trips, {required this.reachedEnd});

  final List<Trip> trips;
  final bool reachedEnd;
}

/// Adds [batch] to [loaded], without duplicates. The walk ends on an empty
/// page, a page with nothing new (a server that ignores `page`), or a page
/// shorter than [pageSize] (docs/api.md §3.6).
TripPageResult appendTripPage(List<Trip> loaded, List<Trip> batch, {required int pageSize}) {
  final seen = {for (final t in loaded) t.id};
  final fresh = [
    for (final t in batch)
      if (seen.add(t.id)) t,
  ];
  return TripPageResult([
    ...loaded,
    ...fresh,
  ], reachedEnd: batch.isEmpty || fresh.isEmpty || batch.length < pageSize);
}

/// Merges the trips just read from the server ([fresh], newest first,
/// possibly only the first pages) into the local copy ([known]).
///
/// The API strips the stations and the bike after about 12 days and drops
/// the trip after about 13 months (docs/api.md §5.7, trip model): a stripped
/// trip keeps the fields of its earlier copy, and a known trip older than
/// every fresh one stays. A known trip inside the range of [fresh] that the
/// server no longer returns is dropped.
List<Trip> mergeTripHistory({required List<Trip> known, required List<Trip> fresh}) {
  final knownById = {for (final t in known) t.id: t};
  final freshIds = <String>{};
  final out = <Trip>[];
  DateTime? oldestFresh;
  for (final t in fresh) {
    if (!freshIds.add(t.id)) continue;
    final old = knownById[t.id];
    out.add(old == null ? t : _restore(t, old));
    final when = _when(t);
    if (when != null && (oldestFresh == null || when.isBefore(oldestFresh))) oldestFresh = when;
  }
  for (final t in known) {
    if (freshIds.contains(t.id)) continue;
    final when = _when(t);
    if (fresh.isEmpty || (when != null && oldestFresh != null && when.isBefore(oldestFresh))) {
      out.add(t);
    }
  }
  return out..sort(_newestFirst);
}

/// [fresh] with the fields the API stripped taken back from [old].
Trip _restore(Trip fresh, Trip old) => Trip(
  id: fresh.id,
  status: fresh.status,
  movementRef: fresh.movementRef ?? old.movementRef,
  subscriptionId: fresh.subscriptionId ?? old.subscriptionId,
  subscriptionRef: fresh.subscriptionRef ?? old.subscriptionRef,
  contractName: fresh.contractName ?? old.contractName,
  bikeNumber: fresh.bikeNumber ?? old.bikeNumber,
  bikeType: fresh.bikeType == TripBikeType.unknown ? old.bikeType : fresh.bikeType,
  startedAt: fresh.startedAt ?? old.startedAt,
  endedAt: fresh.endedAt ?? old.endedAt,
  startStation: fresh.startStation ?? old.startStation,
  endStation: fresh.endStation ?? old.endStation,
  startStand: fresh.startStand ?? old.startStand,
  endStand: fresh.endStand ?? old.endStand,
  startStationName: fresh.startStationName ?? old.startStationName,
  endStationName: fresh.endStationName ?? old.endStationName,
  durationMinutes: fresh.durationMinutes ?? old.durationMinutes,
  price: fresh.price ?? old.price,
  discount: fresh.discount ?? old.discount,
  reducedPrice: fresh.reducedPrice ?? old.reducedPrice,
  rewardsEarned: fresh.rewardsEarned ?? old.rewardsEarned,
  rewardsSpent: fresh.rewardsSpent ?? old.rewardsSpent,
  litigious: fresh.litigious,
  isSpecial: fresh.isSpecial,
  isRated: fresh.isRated ?? old.isRated,
  token: fresh.token ?? old.token,
  origin: fresh.origin ?? old.origin,
  electricTripsCount: fresh.electricTripsCount ?? old.electricTripsCount,
  overchargeAmount: fresh.overchargeAmount ?? old.overchargeAmount,
  overchargeMaxTrips: fresh.overchargeMaxTrips ?? old.overchargeMaxTrips,
  offerId: fresh.offerId ?? old.offerId,
  createdAt: fresh.createdAt ?? old.createdAt,
  updatedAt: fresh.updatedAt ?? old.updatedAt,
);

// ---------------------------------------------------------------------------
// Local copy of the history

const _tripCacheVersion = 1;

/// The disk cache payload of an account's trip history. The account id is
/// inside, so that another account never reads it.
Json encodeTripCache({required String accountId, required List<Trip> trips}) => {
  'v': _tripCacheVersion,
  'accountId': accountId,
  'trips': [for (final t in trips) _tripToJson(t)],
};

/// The trips of [raw] when it is a cache of [accountId], else null.
List<Trip>? decodeTripCache(Object? raw, {required String accountId}) {
  if (raw is! Map) return null;
  final json = raw.cast<String, Object?>();
  if (json.integer('v') != _tripCacheVersion || json.str('accountId') != accountId) return null;
  return parseList(json['trips'], Trip.fromJson, 'cached trip');
}

String? _date(DateTime? t) => t?.toUtc().toIso8601String();

/// The API's own keys, so that [Trip.fromJson] reads it back.
Json _tripToJson(Trip t) => {
  'id': t.id,
  'status': t.status.api,
  'movementRef': t.movementRef,
  'subscriptionId': t.subscriptionId,
  'subscriptionRef': t.subscriptionRef,
  'contractName': t.contractName,
  'bikeNumber': t.bikeNumber,
  'bikeType': t.bikeType == TripBikeType.unknown ? null : t.bikeType.api,
  'startDateTime': _date(t.startedAt),
  'endDateTime': _date(t.endedAt),
  'startStation': t.startStation,
  'endStation': t.endStation,
  'startStand': t.startStand,
  'endStand': t.endStand,
  'startStationName': t.startStationName,
  'endStationName': t.endStationName,
  'duration': t.durationMinutes,
  'price': t.price,
  'discount': t.discount,
  'reducedPrice': t.reducedPrice,
  'rewardsEarned': t.rewardsEarned,
  'rewardsSpent': t.rewardsSpent,
  'litigious': t.litigious,
  'isSpecial': t.isSpecial,
  'isRated': t.isRated,
  'token': t.token,
  'origin': t.origin,
  'elecTripsNb': t.electricTripsCount,
  'overchargeAmount': t.overchargeAmount,
  'overchargeMaxTrips': t.overchargeMaxTrips,
  'offerId': t.offerId,
  'createdAt': _date(t.createdAt),
  'updatedAt': _date(t.updatedAt),
}..removeWhere((_, v) => v == null);

// ---------------------------------------------------------------------------
// Invoices and receipts

/// Card charges newest first; undated ones last.
List<Transaction> sortTransactions(Iterable<Transaction> txs) {
  final out = [...txs];
  out.sort((a, b) {
    final ta = a.createdAt;
    final tb = b.createdAt;
    if (ta == null && tb == null) return 0;
    if (ta == null) return 1;
    if (tb == null) return -1;
    return tb.compareTo(ta);
  });
  return out;
}

/// A paid subscription period whose PDF receipt can be asked for,
/// `POST .../subscriptions/{s}/periods/{p}/reports` (docs/api.md §5.6).
final class ReceiptRef {
  const ReceiptRef({
    required this.subscriptionId,
    required this.periodId,
    this.date,
    this.amount = 0,
  });

  final String subscriptionId;
  final String periodId;
  final DateTime? date;

  /// Cents.
  final int amount;
}

/// The receipts of the `PERIOD` sales (`GET /sales?infoType=PERIOD`), one
/// per period, newest first. Sales without subscription or period id are
/// skipped: the receipt route needs both.
List<ReceiptRef> periodReceipts(Iterable<Sale> sales) {
  final seen = <String>{};
  final out = <ReceiptRef>[];
  for (final s in sales) {
    final info = s.info;
    final periodId = info?.periodId;
    final subscriptionId = s.subscriptionId;
    if (info?.type != SaleInfoType.period || periodId == null || subscriptionId == null) continue;
    if (!seen.add(periodId)) continue;
    out.add(
      ReceiptRef(
        subscriptionId: subscriptionId,
        periodId: periodId,
        date: s.date ?? s.createdAt,
        amount: s.amount,
      ),
    );
  }
  out.sort((a, b) {
    final ta = a.date;
    final tb = b.date;
    if (ta == null && tb == null) return 0;
    if (ta == null) return 1;
    if (tb == null) return -1;
    return tb.compareTo(ta);
  });
  return out;
}

/// The "à régler" card of the activity tab.
final class DueSummary {
  const DueSummary({required this.amount, required this.tripsToPay});

  /// `due + dueToControl`, cents.
  final int amount;

  /// Trips of the loaded history whose sale is to pay or in review.
  final int tripsToPay;
}

/// Null when nothing is due.
DueSummary? dueSummary(Balance balance, Iterable<TripCharge> charges) {
  final amount = balance.due + balance.dueToControl;
  if (amount <= 0) return null;
  final trips = charges
      .where((c) => c.state == ChargeState.toPay || c.state == ChargeState.inReview)
      .length;
  return DueSummary(amount: amount, tripsToPay: trips);
}
