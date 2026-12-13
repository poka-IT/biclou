import 'package:biclou/data/stations/station.dart';
import 'package:latlong2/latlong.dart';

/// A station for domain tests. [at] is a position; by default the station
/// is open, connected, renting and returning.
Station station(
  int number, {
  LatLng at = const LatLng(43.6, 1.44),
  int mechanical = 0,
  int electrical = 0,
  int docks = 0,
  bool open = true,
  bool connected = true,
  bool maintenance = false,
  bool renting = true,
  bool returning = true,
  bool terminal = false,
  bool bonus = false,
  String? rawName,
}) => Station(
  id: 'id-$number',
  number: number,
  rawName: rawName ?? '${number.toString().padLeft(5, '0')} - STATION $number',
  name: 'Station $number',
  address: '',
  position: at,
  open: open,
  connected: connected,
  maintenance: maintenance,
  active: true,
  bonus: bonus,
  hasOverflow: false,
  paymentTerminal: terminal,
  capacity: mechanical + electrical + docks,
  overflowCapacity: 0,
  main: Availability(stands: docks, mechanical: mechanical, electrical: electrical),
  overflow: const Availability(),
  lastReport: null,
  renting: renting,
  returning: returning,
);

/// A point [metres] east of [from] (about, at Toulouse's latitude).
LatLng east(LatLng from, double metres) => const Distance().offset(from, metres, 90);

/// A point [metres] north of [from].
LatLng north(LatLng from, double metres) => const Distance().offset(from, metres, 0);

/// Capitole, Toulouse.
const capitole = LatLng(43.6045, 1.4440);
