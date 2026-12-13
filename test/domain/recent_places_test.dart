import 'dart:convert';

import 'package:biclou/data/geo/place.dart';
import 'package:biclou/domain/recent_places.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

Place _place(String label, [double lat = 43.6]) =>
    Place(label: label, position: LatLng(lat, 1.44), kind: PlaceKind.poi);

void main() {
  test('nothing saved, or garbage, reads as no recents', () {
    expect(decodeRecentPlaces(null), isEmpty);
    expect(decodeRecentPlaces(''), isEmpty);
    expect(decodeRecentPlaces('{not json'), isEmpty);
    expect(decodeRecentPlaces('{"a": 1}'), isEmpty);
  });

  test('broken entries are skipped, the others kept in order', () {
    final raw = jsonEncode([
      _place('Gare Matabiau').toJson(),
      {'label': 'no position'},
      _place('Capitole').toJson(),
    ]);
    expect(decodeRecentPlaces(raw).map((p) => p.label), ['Gare Matabiau', 'Capitole']);
  });

  test('encode and decode round trip', () {
    final list = [_place('A'), _place('B', 43.7)];
    final back = decodeRecentPlaces(encodeRecentPlaces(list));
    expect(back.map((p) => p.label), ['A', 'B']);
    expect(back[1].position, const LatLng(43.7, 1.44));
  });

  test('the latest destination comes first, without duplicate', () {
    var recents = [_place('A'), _place('B', 43.7), _place('C', 43.8)];
    recents = rememberPlace(recents, _place('B', 43.7));
    expect(recents.map((p) => p.label), ['B', 'A', 'C']);
    recents = rememberPlace(recents, _place('D', 43.9));
    expect(recents.map((p) => p.label), ['D', 'B', 'A', 'C']);
  });

  test('at most eight are kept', () {
    var recents = <Place>[];
    for (var i = 0; i < 10; i++) {
      recents = rememberPlace(recents, _place('P$i', 43 + i / 10));
    }
    expect(recents, hasLength(maxRecentPlaces));
    expect(maxRecentPlaces, 8);
    expect(recents.first.label, 'P9');
    expect(recents.last.label, 'P2');
  });
}
