/// Trips, the unlock request and its answer, and the bike rating
/// (docs/api.md §5.7, §6.1, §6.4).
library;

import 'package:collection/collection.dart';

import '../../../core/json.dart';
import 'common.dart';

/// `status` of a trip (docs/api.md §7.3). `STARTED` and `FINISHED` are
/// observed; the others come from VLSKit.
enum TripStatus {
  requested('REQUESTED'),
  started('STARTED'),
  finished('FINISHED'),
  rejected('REJECTED'),
  timeout('TIMEOUT'),
  paused('PAUSED'),
  autoFinished('AUTO_FINISHED'),
  error('ERROR'),
  warning('WARNING'),
  reversed('REVERSED'),
  unknown('');

  const TripStatus(this.api);

  final String api;

  /// The filter of the official app's history (docs/api.md §7.3).
  static const history = {finished, error, reversed};

  static TripStatus fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// `bikeType` of a trip: `0` mechanical, `1` electric. Trips use numbers,
/// unlike the strings of the bikes resource (docs/api.md §7.3).
enum TripBikeType {
  mechanical(0),
  electric(1),
  unknown(-1);

  const TripBikeType(this.api);

  final int api;

  static TripBikeType fromApi(int? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// A trip of `GET /accounts/{id}/trips`, `vnd.trip.v6` (docs/api.md §5.7), or
/// the `additionalInfos` of a `TRIP` sale (§5.8).
///
/// After about 12 days the API strips `movementRef`, `bikeNumber` and the
/// stations and stands; after about 13 months the trip disappears. Those
/// fields are therefore nullable, and a client that wants a full history
/// keeps its own copy.
final class Trip {
  const Trip({
    required this.id,
    this.status = TripStatus.unknown,
    this.movementRef,
    this.subscriptionId,
    this.subscriptionRef,
    this.contractName,
    this.bikeNumber,
    this.bikeType = TripBikeType.unknown,
    this.startedAt,
    this.endedAt,
    this.startStation,
    this.endStation,
    this.startStand,
    this.endStand,
    this.startStationName,
    this.endStationName,
    this.durationMinutes,
    this.price,
    this.discount,
    this.reducedPrice,
    this.rewardsEarned,
    this.rewardsSpent,
    this.litigious = false,
    this.isSpecial = false,
    this.isRated,
    this.token,
    this.origin,
    this.electricTripsCount,
    this.overchargeAmount,
    this.overchargeMaxTrips,
    this.offerId,
    this.createdAt,
    this.updatedAt,
  });

  factory Trip.fromJson(Json json) => Trip(
    id: json.requiredStr('id'),
    status: TripStatus.fromApi(json.str('status')),
    movementRef: json.str('movementRef'),
    subscriptionId: json.str('subscriptionId'),
    subscriptionRef: json.str('subscriptionRef'),
    contractName: json.str('contractName'),
    bikeNumber: json.integer('bikeNumber'),
    bikeType: TripBikeType.fromApi(json.integer('bikeType')),
    startedAt: json.date('startDateTime'),
    endedAt: json.date('endDateTime'),
    startStation: json.integer('startStation'),
    endStation: json.integer('endStation'),
    startStand: json.integer('startStand'),
    endStand: json.integer('endStand'),
    startStationName: json.str('startStationName'),
    endStationName: json.str('endStationName'),
    durationMinutes: json.integer('duration'),
    price: json.integer('price'),
    discount: json.integer('discount'),
    reducedPrice: json.integer('reducedPrice'),
    rewardsEarned: json.integer('rewardsEarned'),
    rewardsSpent: json.integer('rewardsSpent'),
    litigious: json.boolean('litigious') ?? false,
    isSpecial: json.boolean('isSpecial') ?? false,
    isRated: json.boolean('isRated'),
    token: json.str('token'),
    origin: json.integer('origin'),
    electricTripsCount: json.integer('elecTripsNb'),
    overchargeAmount: json.integer('overchargeAmount'),
    overchargeMaxTrips: json.integer('overchargeMaxTrips'),
    offerId: json.integer('offerId'),
    createdAt: json.date('createdAt'),
    updatedAt: json.date('updatedAt'),
  );

  final String id;
  final TripStatus status;

  /// Link to the `TRIP` sale (`saleAdditionnalInfo.id`); stripped early.
  final String? movementRef;
  final String? subscriptionId;
  final String? subscriptionRef;
  final String? contractName;
  final int? bikeNumber;
  final TripBikeType bikeType;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int? startStation;
  final int? endStation;
  final int? startStand;
  final int? endStand;

  /// Only in sales (`GET /sales?infoType=TRIP`), not in `GET /trips`.
  final String? startStationName;
  final String? endStationName;

  /// Minutes, rounded up.
  final int? durationMinutes;

  /// Cents.
  final int? price;
  final int? discount;
  final int? reducedPrice;
  final int? rewardsEarned;
  final int? rewardsSpent;
  final bool litigious;
  final bool isSpecial;

  /// `false` drives the rating invitation (3 h after the end).
  final bool? isRated;

  /// Trip code.
  final String? token;

  /// `4` for a smartphone unlock (constant in observations).
  final int? origin;

  /// Sales only.
  final int? electricTripsCount;
  final int? overchargeAmount;
  final int? overchargeMaxTrips;
  final int? offerId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// The API dropped the bike and the stations (anonymised history).
  bool get isStripped => bikeNumber == null && startStation == null && endStation == null;

  /// Amount charged, in cents: `reducedPrice`, else `price - discount`.
  int? get chargedAmount => reducedPrice ?? (price == null ? null : price! - (discount ?? 0));

  List<Object?> get _props => [
    id,
    status,
    movementRef,
    subscriptionId,
    subscriptionRef,
    contractName,
    bikeNumber,
    bikeType,
    startedAt,
    endedAt,
    startStation,
    endStation,
    startStand,
    endStand,
    startStationName,
    endStationName,
    durationMinutes,
    price,
    discount,
    reducedPrice,
    rewardsEarned,
    rewardsSpent,
    litigious,
    isSpecial,
    isRated,
    token,
    origin,
    electricTripsCount,
    overchargeAmount,
    overchargeMaxTrips,
    offerId,
    createdAt,
    updatedAt,
  ];

  @override
  bool operator ==(Object other) =>
      other is Trip && const ListEquality<Object?>().equals(_props, other._props);

  @override
  int get hashCode => Object.hashAll(_props);
}

/// An item of `GET /accounts/{id}/trips/ongoing` (docs/api.md §6.1, §6.3): the trip
/// appears about 10 s after the bike leaves its dock, and the list empties
/// when it is returned.
final class OngoingTrip {
  const OngoingTrip({
    required this.id,
    this.status = TripStatus.unknown,
    this.subscriptionId,
    this.bikeNumber,
    this.bikeType = TripBikeType.unknown,
    this.startedAt,
    this.startStation,
    this.startStand,
    this.token,
    this.updatedAt,
  });

  factory OngoingTrip.fromJson(Json json) => OngoingTrip(
    id: json.requiredStr('id'),
    status: TripStatus.fromApi(json.str('status')),
    subscriptionId: json.str('subscriptionId'),
    bikeNumber: json.integer('bikeNumber'),
    bikeType: TripBikeType.fromApi(json.integer('bikeType')),
    startedAt: json.date('startDateTime'),
    startStation: json.integer('startStation'),
    startStand: json.integer('startStand'),
    token: json.str('token'),
    updatedAt: json.date('updatedAt'),
  );

  final String id;
  final TripStatus status;
  final String? subscriptionId;
  final int? bikeNumber;
  final TripBikeType bikeType;
  final DateTime? startedAt;
  final int? startStation;
  final int? startStand;
  final String? token;
  final DateTime? updatedAt;

  Duration? elapsed(DateTime now) => startedAt == null ? null : now.difference(startedAt!);

  @override
  bool operator ==(Object other) =>
      other is OngoingTrip &&
      other.id == id &&
      other.status == status &&
      other.subscriptionId == subscriptionId &&
      other.bikeNumber == bikeNumber &&
      other.bikeType == bikeType &&
      other.startedAt == startedAt &&
      other.startStation == startStation &&
      other.startStand == startStand &&
      other.token == token &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(
    id,
    status,
    subscriptionId,
    bikeNumber,
    bikeType,
    startedAt,
    startStation,
    startStand,
    token,
    updatedAt,
  );
}

/// The body of an unlock, `POST .../subscriptions/{subId}/trips`
/// (docs/api.md §6.1). All three numbers come from `GET /bikes`. The request
/// carries no position: the client alone enforces the distance rule.
final class UnlockRequest {
  const UnlockRequest({
    required this.stationNumber,
    required this.standNumber,
    required this.bikeNumber,
    this.typeFrom = 'SMARTPHONE',
  });

  final int stationNumber;

  /// Absent for a bike of a virtual station; sent as `null` then, the
  /// official model having no null filter.
  final int? standNumber;
  final int bikeNumber;
  final String typeFrom;

  Json toJson() => {
    'stationNumber': stationNumber,
    'standNumber': standNumber,
    'bikeNumber': bikeNumber,
    'typeFrom': typeFrom,
  };
}

/// `transactionState` of the unlock answer (docs/api.md §6.1, §7.3).
enum ReleaseState {
  ok('OK'),
  nok('NOK'),
  abort('ABORT'),

  /// No bike connected at that stand.
  notConnected('NOT_CONNECTED'),

  /// The dock did not answer in time: the bike may still be released.
  timeOut('TIME_OUT'),
  running('RUNNING'),
  unstarted('UNSTARTED'),

  /// The server's own `UNKNOW` (sic).
  serverUnknown('UNKNOW'),

  /// Missing or not in this list.
  unknown('');

  const ReleaseState(this.api);

  final String api;

  /// Certainly not released: `ABORT`, `NOK`, `NOT_CONNECTED`.
  bool get isCertainFailure => this == nok || this == abort || this == notConnected;

  static ReleaseState fromApi(String? v) =>
      values.firstWhere((e) => e.api == v, orElse: () => unknown);
}

/// A bike rating, `POST .../trips/{tripId}/rate` (docs/api.md §6.4). "Je
/// recommande" sends `rating: null`; "je déconseille" sends the `rating`
/// (60 or 30) of the defect type chosen, after `CREATE_BIKE_DEFECT`
/// succeeded (§6.4). The server answers with the same object.
final class TripRating {
  const TripRating({
    required this.bikeNumber,
    required this.recommended,
    required this.contract,
    this.rating,
  });

  factory TripRating.recommend({required int bikeNumber, required String contract}) =>
      TripRating(bikeNumber: bikeNumber, recommended: true, contract: contract);

  /// [rating] is the `rating` of the defect type (§6.4 defect type groups).
  factory TripRating.discourage({
    required int bikeNumber,
    required String contract,
    required int rating,
  }) => TripRating(bikeNumber: bikeNumber, recommended: false, contract: contract, rating: rating);

  factory TripRating.fromJson(Json json) => TripRating(
    bikeNumber: json.requiredInt('bikeId'),
    recommended: json.boolean('recommended') ?? false,
    contract: json.str('contract') ?? '',
    rating: json.integer('rating'),
  );

  /// The bike **number** (sent as `bikeId`), not its UUID.
  final int bikeNumber;
  final bool recommended;
  final String contract;
  final int? rating;

  /// Rating window of the official app after the trip end.
  static const window = Duration(hours: 3);

  Json toJson() => {
    'bikeId': bikeNumber,
    'recommended': recommended,
    'contract': contract,
    'rating': rating,
  };
}

/// What [Trip] history paging returned: the trips, newest first, and
/// whether the walk reached the end.
final class TripHistory {
  const TripHistory({required this.trips, required this.complete});

  final List<Trip> trips;

  /// False when the page limit stopped the walk.
  final bool complete;
}
