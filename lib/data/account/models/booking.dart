/// Bike bookings (docs/api.md §5.10).
library;

import '../../../core/json.dart';
import 'common.dart';

/// A booking: the `POST` answer and each item of the `GET` (docs/api.md §6.2).
/// It cannot be cancelled: it expires at [endTime] or is used by
/// unlocking the bike as any other. One at a time per account.
final class Booking {
  const Booking({
    required this.id,
    this.contractName,
    this.accountId,
    this.subscriptionId,
    this.stationId,
    this.stationNumber,
    this.standNumber,
    this.bikeId,
    this.endTime,
  });

  factory Booking.fromJson(Json json) => Booking(
    id: json.requiredStr('id'),
    contractName: json.str('contractName'),
    accountId: json.str('accountId'),
    subscriptionId: json.str('subscriptionId'),
    stationId: json.str('stationId'),
    stationNumber: json.integer('stationNumber'),
    standNumber: json.integer('standNumber'),
    bikeId: json.str('bikeId'),
    endTime: json.date('endTime'),
  );

  final String id;
  final String? contractName;
  final String? accountId;
  final String? subscriptionId;

  /// Station UUID.
  final String? stationId;
  final int? stationNumber;
  final int? standNumber;

  /// Bike UUID (not its number): match it with `GET /bikes` items.
  final String? bikeId;

  /// End of the booking. Its format was never captured; read like the
  /// other dates (UTC without zone).
  final DateTime? endTime;

  /// Feature `bike.booking.duration` (900 s at Lyon and Toulouse).
  static const defaultDuration = Duration(minutes: 15);

  bool isActiveAt(DateTime now) => endTime != null && now.isBefore(endTime!);

  Duration remainingAt(DateTime now) {
    final end = endTime;
    if (end == null || !now.isBefore(end)) return Duration.zero;
    return end.difference(now);
  }

  @override
  bool operator ==(Object other) =>
      other is Booking &&
      other.id == id &&
      other.contractName == contractName &&
      other.accountId == accountId &&
      other.subscriptionId == subscriptionId &&
      other.stationId == stationId &&
      other.stationNumber == stationNumber &&
      other.standNumber == standNumber &&
      other.bikeId == bikeId &&
      other.endTime == endTime;

  @override
  int get hashCode => Object.hash(
    id,
    contractName,
    accountId,
    subscriptionId,
    stationId,
    stationNumber,
    standNumber,
    bikeId,
    endTime,
  );
}

/// The body of `POST /accounts/{id}/bookings`, fields in the official
/// constructor order (docs/api.md §6.2). The official app refuses a bike
/// without a stand.
final class BookingRequest {
  const BookingRequest({
    required this.stationId,
    required this.stationNumber,
    required this.standNumber,
    required this.subscriptionId,
    required this.bikeId,
  });

  /// Station UUID, from `GET /stations/{n}`.
  final String stationId;
  final int stationNumber;
  final int standNumber;

  /// A current, unlocked `ST` or `LT` subscription.
  final String subscriptionId;

  /// Bike UUID, from `GET /bikes`.
  final String bikeId;

  Json toJson() => {
    'stationId': stationId,
    'stationNumber': stationNumber,
    'standNumber': standNumber,
    'subscriptionId': subscriptionId,
    'bikeId': bikeId,
  };
}
