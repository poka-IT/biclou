import 'package:clock/clock.dart';
import 'package:latlong2/latlong.dart';

import '../../core/json.dart';
import 'station_names.dart';

/// Bikes and docks available in one part of a station (main or overflow).
final class Availability {
  const Availability({this.stands = 0, this.mechanical = 0, this.electrical = 0});

  factory Availability.fromJson(Json? json) {
    if (json == null) return const Availability();
    final bikes = json.obj('bikes');
    return Availability(
      stands: json.integer('stands') ?? 0,
      mechanical: bikes?.integer('mechanical') ?? 0,
      electrical: bikes?.integer('electrical') ?? 0,
    );
  }

  final int stands;
  final int mechanical;
  final int electrical;

  int get bikes => mechanical + electrical;

  Availability operator +(Availability o) => Availability(
    stands: stands + o.stands,
    mechanical: mechanical + o.mechanical,
    electrical: electrical + o.electrical,
  );

  @override
  bool operator ==(Object other) =>
      other is Availability &&
      other.stands == stands &&
      other.mechanical == mechanical &&
      other.electrical == electrical;

  @override
  int get hashCode => Object.hash(stands, mechanical, electrical);
}

/// What a user can do at a station right now.
enum StationState {
  /// Renting and returning work.
  ok,

  /// The station does not talk to the servers: its figures may be stale and
  /// the app cannot release a bike there (the dock reader may still work).
  offline,

  /// Flagged in maintenance by the operator.
  maintenance,

  /// Closed, inactive or not installed.
  closed,
}

/// A station of the v4 catalogue (docs/api.md §5.3), possibly refreshed by the
/// GBFS live feed (see [withLive]).
final class Station {
  const Station({
    required this.id,
    required this.number,
    required this.rawName,
    required this.name,
    required this.address,
    required this.position,
    required this.open,
    required this.connected,
    required this.maintenance,
    required this.active,
    required this.bonus,
    required this.hasOverflow,
    required this.paymentTerminal,
    required this.capacity,
    required this.overflowCapacity,
    required this.main,
    required this.overflow,
    required this.lastReport,
    required this.renting,
    required this.returning,
  });

  static Station? fromJson(Json json) {
    final number = json.integer('number');
    final loc = json.obj('location');
    final lat = loc?.number('latitude');
    final lng = loc?.number('longitude');
    if (number == null || lat == null || lng == null || (lat == 0 && lng == 0)) return null;
    final raw = json.str('name') ?? '$number';
    final avail = json.obj('availabilities');
    final cap = json.obj('capacity');
    final open = json.boolean('open') ?? true;
    return Station(
      id: json.str('id') ?? '',
      number: number,
      rawName: raw,
      name: prettyStationName(raw),
      address: prettyAddress(json.str('address') ?? ''),
      position: LatLng(lat, lng),
      open: open,
      connected: json.boolean('connected') ?? true,
      maintenance: json.boolean('maintenance') ?? false,
      active: json.boolean('active') ?? true,
      bonus: json.boolean('bonus') ?? false,
      hasOverflow: json.boolean('overflow') ?? false,
      paymentTerminal: json.boolean('paymentTerminal') ?? false,
      capacity: cap?.integer('main') ?? 0,
      overflowCapacity: cap?.integer('overflow') ?? 0,
      main: Availability.fromJson(avail?.obj('main')),
      overflow: Availability.fromJson(avail?.obj('overflow')),
      lastReport: _realDate(json.date('lastComm')),
      renting: open,
      returning: open,
    );
  }

  /// UUID, needed to book a bike.
  final String id;
  final int number;
  final String rawName;
  final String name;
  final String address;
  final LatLng position;
  final bool open;
  final bool connected;
  final bool maintenance;
  final bool active;

  /// Returning a bike here earns points.
  final bool bonus;

  /// The station accepts extra bikes beyond its docks.
  final bool hasOverflow;
  final bool paymentTerminal;
  final int capacity;
  final int overflowCapacity;
  final Availability main;
  final Availability overflow;

  /// Last time the station reported to the servers.
  final DateTime? lastReport;
  final bool renting;
  final bool returning;

  Availability get total => main + overflow;
  int get bikes => total.bikes;
  int get mechanical => total.mechanical;
  int get electrical => total.electrical;
  int get stands => main.stands;
  bool get isTest => isTestStationName(rawName);

  StationState get state {
    if (!active || !open) return StationState.closed;
    if (maintenance) return StationState.maintenance;
    if (!connected) return StationState.offline;
    return StationState.ok;
  }

  bool get canRent => state == StationState.ok && renting;
  bool get canReturn => (state == StationState.ok || state == StationState.offline) && returning;

  /// Applies the live counts of the GBFS feed.
  Station withLive(LiveStatus live) => _copy(
    open: live.installed && open,
    connected: live.connected,
    bonus: live.bonus ?? bonus,
    hasOverflow: live.overflow ?? hasOverflow,
    main: Availability(
      stands: live.docks,
      mechanical: live.mechanical,
      electrical: live.electrical,
    ),
    overflow: const Availability(),
    lastReport: live.lastReported ?? lastReport,
    renting: live.renting,
    returning: live.returning,
  );

  /// Marks a card payment terminal listed by the GBFS station information
  /// (see [parseCardTerminals]).
  Station withPaymentTerminal() => _copy(paymentTerminal: true);

  Station _copy({
    bool? open,
    bool? connected,
    bool? bonus,
    bool? hasOverflow,
    bool? paymentTerminal,
    Availability? main,
    Availability? overflow,
    DateTime? lastReport,
    bool? renting,
    bool? returning,
  }) => Station(
    id: id,
    number: number,
    rawName: rawName,
    name: name,
    address: address,
    position: position,
    open: open ?? this.open,
    connected: connected ?? this.connected,
    maintenance: maintenance,
    active: active,
    bonus: bonus ?? this.bonus,
    hasOverflow: hasOverflow ?? this.hasOverflow,
    paymentTerminal: paymentTerminal ?? this.paymentTerminal,
    capacity: capacity,
    overflowCapacity: overflowCapacity,
    main: main ?? this.main,
    overflow: overflow ?? this.overflow,
    lastReport: lastReport ?? this.lastReport,
    renting: renting ?? this.renting,
    returning: returning ?? this.returning,
  );

  @override
  bool operator ==(Object other) =>
      other is Station &&
      other.number == number &&
      other.main == main &&
      other.overflow == overflow &&
      other.state == state &&
      other.renting == renting &&
      other.returning == returning &&
      other.bonus == bonus &&
      other.paymentTerminal == paymentTerminal;

  @override
  int get hashCode =>
      Object.hash(number, main, overflow, state, renting, returning, bonus, paymentTerminal);
}

/// GBFS `rental_methods` that mean a card can be used at the station
/// (GBFS 3.0, `station_information.json`). JCDecaux sends `creditcard` in
/// lower case (docs/api.md §9.3).
const _cardMethods = {'creditcard', 'paypass', 'applepay', 'androidpay'};

/// Numbers of the stations with a card payment terminal, from the GBFS
/// `station_information` feed. The v4 `paymentTerminal` flag lists far fewer
/// stations and changes from one minute to the next (docs/api.md §9.3).
Set<int> parseCardTerminals(Object? json) {
  final data = json is Map ? json['data'] : null;
  final stations = data is Map ? data['stations'] : null;
  return {
    for (final s in asJsonList(stations))
      if (s.strs('rental_methods').any((m) => _cardMethods.contains(m.toLowerCase())))
        ?asInt(s['station_id']),
  };
}

/// `lastComm` is `0001-01-01T00:00:00` on stations that never reported
/// (eight at Toulouse in the 2026-12-12 capture).
DateTime? _realDate(DateTime? d) => d == null || d.year < 2000 ? null : d;

/// One station of the GBFS `station_status` feed (docs/api.md §9).
final class LiveStatus {
  const LiveStatus({
    required this.number,
    required this.mechanical,
    required this.electrical,
    required this.docks,
    required this.installed,
    required this.renting,
    required this.returning,
    required this.connected,
    this.bonus,
    this.overflow,
    this.lastReported,
  });

  static LiveStatus? fromJson(Json json) {
    final number = asInt(json['station_id']);
    if (number == null) return null;
    var mechanical = 0;
    var electrical = 0;
    for (final t in json.objs('vehicle_types_available')) {
      final count = t.integer('count') ?? 0;
      switch (t.str('vehicle_type_id')) {
        case 'mechanical':
          mechanical += count;
        case 'electrical':
          electrical += count;
      }
    }
    return LiveStatus(
      number: number,
      mechanical: mechanical,
      electrical: electrical,
      docks: json.integer('num_docks_available') ?? 0,
      installed: json.boolean('is_installed') ?? true,
      renting: json.boolean('is_renting') ?? true,
      returning: json.boolean('is_returning') ?? true,
      connected: json.boolean('_is_connected') ?? true,
      bonus: json.boolean('_is_bonus'),
      overflow: json.boolean('_has_overflow'),
      lastReported: json.date('last_reported'),
    );
  }

  final int number;
  final int mechanical;
  final int electrical;
  final int docks;
  final bool installed;
  final bool renting;
  final bool returning;
  final bool connected;
  final bool? bonus;
  final bool? overflow;
  final DateTime? lastReported;
}

/// The whole live feed at one instant.
final class LiveFeed {
  const LiveFeed({required this.byNumber, required this.updatedAt});

  factory LiveFeed.fromJson(Json json) {
    final byNumber = <int, LiveStatus>{};
    for (final s in json.obj('data')?.objs('stations') ?? const <Json>[]) {
      final live = LiveStatus.fromJson(s);
      if (live != null) byNumber[live.number] = live;
    }
    final updated = json.date('last_updated') ?? clock.now().toUtc();
    return LiveFeed(byNumber: byNumber, updatedAt: updated);
  }

  final Map<int, LiveStatus> byNumber;
  final DateTime updatedAt;
}
