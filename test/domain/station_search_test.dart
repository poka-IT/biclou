import 'package:biclou/data/stations/station.dart';
import 'package:biclou/domain/station_search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import '../support/builders.dart';

/// A station with a real name and address ([station] numbers its name).
Station _named(int number, String name, {LatLng at = capitole, String address = ''}) {
  final s = station(number, at: at, docks: 3, mechanical: 2);
  return Station(
    id: s.id,
    number: number,
    rawName: '$number - ${name.toUpperCase()}',
    name: name,
    address: address,
    position: at,
    open: true,
    connected: true,
    maintenance: false,
    active: true,
    bonus: false,
    hasOverflow: false,
    paymentTerminal: false,
    capacity: s.capacity,
    overflowCapacity: 0,
    main: s.main,
    overflow: s.overflow,
    lastReport: null,
    renting: true,
    returning: true,
  );
}

void main() {
  final stations = [
    _named(1, 'Capitole', address: 'Rue Lafayette'),
    _named(2, 'Place du Capitole Nord', at: north(capitole, 300)),
    _named(3, 'Saint-Cyprien République', at: east(capitole, 1200)),
    _named(12, 'Gare Matabiau', at: east(capitole, 2000), address: 'Boulevard Pierre Semard'),
    _named(120, 'Héraclès', at: north(capitole, 900), address: 'Rue du Capitole'),
    _named(44, 'Capitaine Escudié', at: north(capitole, 3000)),
  ];

  test('folding ignores case, accents and punctuation', () {
    expect(foldForSearch("  Saint-Cyprien, l'Été  "), 'saint cyprien l ete');
    expect(foldForSearch('HÉRACLÈS'), 'heracles');
  });

  test('a blank query finds nothing', () {
    expect(searchStations(stations, '  '), isEmpty);
  });

  test('words of the name match by their start, in any order', () {
    expect(searchStations(stations, 'cyp').map((s) => s.number), [3]);
    expect(searchStations(stations, 'republique saint').map((s) => s.number), [3]);
    expect(searchStations(stations, 'heracles').map((s) => s.number), [120]);
    expect(searchStations(stations, 'yprien'), isEmpty);
  });

  test('a name starting with the query comes before a word inside the name', () {
    expect(searchStations(stations, 'capitole').map((s) => s.number).take(2), [1, 2]);
  });

  test('closer stations first among equal matches', () {
    final near = searchStations(stations, 'capit', near: north(capitole, 3000));
    // Both names start with "capit": the nearer one first.
    expect(near.map((s) => s.number).take(2), [44, 1]);
  });

  test('the address matches too, after the names', () {
    final found = searchStations(stations, 'capitole').map((s) => s.number).toList();
    expect(found, [1, 2, 120]);
    expect(searchStations(stations, 'semard').map((s) => s.number), [12]);
  });

  test('a number finds that station first', () {
    expect(searchStations(stations, '12').map((s) => s.number).first, 12);
    expect(searchStations(stations, 'n° 120').map((s) => s.number).first, 120);
  });

  test('at most limit results', () {
    expect(searchStations(stations, 'ca', limit: 2), hasLength(2));
  });
}
