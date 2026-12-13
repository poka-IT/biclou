import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/data/stations/bike.dart';

/// A docked bike for the ride tests.
Bike bike(
  int number, {
  String id = 'bike-uuid',
  int station = 1,
  int? stand = 6,
  BikeStatus status = BikeStatus.available,
  bool reserved = false,
  BikeType type = BikeType.mechanical,
  int? battery,
  double? rating,
  int ratingCount = 0,
}) => Bike(
  id: id,
  number: number,
  type: type,
  stationNumber: station,
  standNumber: stand,
  status: status,
  isReserved: reserved,
  batteryPercent: battery,
  batteryLevel: null,
  rating: rating,
  ratingCount: ratingCount,
  lastRatingAt: null,
  checked: false,
  lastSeen: null,
);

/// A usable subscription with one period.
Subscription sub(String id, PlanType type, {DateTime? end, int? offerId}) => Subscription(
  id: id,
  type: type,
  periods: [
    SubscriptionPeriod(
      id: 'p-$id',
      validityStart: DateTime.utc(2026),
      validityEnd: end,
      offerId: offerId,
    ),
  ],
);
