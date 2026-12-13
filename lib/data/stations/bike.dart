import '../../core/json.dart';

enum BikeType {
  mechanical,
  electrical,
  unknown;

  static BikeType fromApi(String? v) => switch (v?.toUpperCase()) {
    'MECHANICAL' => mechanical,
    'ELECTRICAL' => electrical,
    _ => unknown,
  };

  /// Trips carry the type as a number: 0 mechanical, 1 electric.
  static BikeType fromCode(int? v) => switch (v) {
    0 => mechanical,
    1 => electrical,
    _ => unknown,
  };
}

enum BikeStatus {
  available,
  rented,
  reserved,
  maintenance,
  unknown;

  static BikeStatus fromApi(String? v) => switch (v?.toUpperCase()) {
    'AVAILABLE' => available,
    'RENTED' => rented,
    'RESERVED' || 'BOOKED' => reserved,
    final s? when s.contains('MAINTENANCE') || s.contains('REPAR') => maintenance,
    _ => unknown,
  };
}

/// A bike docked at a station (`GET /bikes?stationNumber={n}`, bikes v4,
/// docs/api.md §5.3).
final class Bike {
  const Bike({
    required this.id,
    required this.number,
    required this.type,
    required this.stationNumber,
    required this.standNumber,
    required this.status,
    required this.isReserved,
    required this.batteryPercent,
    required this.batteryLevel,
    required this.rating,
    required this.ratingCount,
    required this.lastRatingAt,
    required this.checked,
    required this.lastSeen,
  });

  static Bike? fromJson(Json json) {
    final number = json.integer('number');
    if (number == null) return null;
    final battery = json.obj('battery');
    final pct = battery?.integer('percentage');
    final rating = json.obj('rating');
    return Bike(
      id: json.str('id') ?? '',
      number: number,
      type: BikeType.fromApi(json.str('type')),
      stationNumber: json.integer('stationNumber'),
      standNumber: json.integer('standNumber'),
      status: BikeStatus.fromApi(json.str('status')),
      isReserved: json.boolean('isReserved') ?? false,
      // Values above 100 are sensor noise (measured on the fleet).
      batteryPercent: pct != null && pct >= 0 && pct <= 100 ? pct : null,
      batteryLevel: battery?.integer('level'),
      rating: rating?.number('value'),
      ratingCount: rating?.integer('count') ?? 0,
      lastRatingAt: rating?.date('lastRatingDateTime'),
      checked: json.boolean('checked') ?? false,
      lastSeen: json.date('lastDataFrameDate'),
    );
  }

  /// UUID, needed to book.
  final String id;

  /// Number painted on the bike.
  final int number;
  final BikeType type;
  final int? stationNumber;
  final int? standNumber;
  final BikeStatus status;

  /// Booked by someone (bikes v4 only). Meaningful only when available.
  final bool isReserved;
  final int? batteryPercent;

  /// 0 to 4 quarters.
  final int? batteryLevel;

  /// Mean of votes worth 100 (good), 60 or 30; null without votes.
  final double? rating;
  final int ratingCount;
  final DateTime? lastRatingAt;

  /// Inspected by the operator since its last bad rating ("Révisé").
  final bool checked;
  final DateTime? lastSeen;

  bool get isElectric => type == BikeType.electrical;

  /// Can be released or booked by anyone.
  bool get isFree => status == BikeStatus.available && !isReserved;

  /// Stars out of 3, from the mean rating.
  int? get stars {
    final r = rating;
    if (r == null || ratingCount == 0) return null;
    if (r >= 85) return 3;
    if (r >= 60) return 2;
    return 1;
  }

  /// Battery in percent, falling back on the quarter level.
  int? get battery => batteryPercent ?? (batteryLevel == null ? null : batteryLevel! * 25);

  /// Score used to recommend a bike: good ratings with many votes first,
  /// checked bikes, then battery for electric ones.
  double get score {
    final votes = ratingCount.clamp(0, 30) / 30;
    final r = rating ?? 70;
    var s = r * (0.5 + 0.5 * votes);
    if (checked) s += 15;
    if (isElectric) {
      final b = battery ?? 50;
      s += b * 0.4;
      if (b < 20) s -= 60;
    }
    return s;
  }
}
