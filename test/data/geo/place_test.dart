import 'package:biclou/data/geo/place.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  const theatre = Place(
    label: 'Théâtre du Capitole',
    detail: "Rue du Poids de l'Huile, Toulouse",
    position: LatLng(43.6041433, 1.4443378),
    kind: PlaceKind.poi,
  );

  test('JSON round trip keeps what a recent destination needs', () {
    final back = Place.fromJson(theatre.toJson());
    expect(back, isNotNull);
    expect(back!.label, theatre.label);
    expect(back.detail, theatre.detail);
    expect(back.position, theatre.position);
    expect(back.kind, PlaceKind.poi);
    expect(back.station, isNull);
  });

  test('a station keeps its number', () {
    const s = Place(
      label: 'Capitole',
      detail: 'Rue Lafayette',
      position: LatLng(43.6, 1.44),
      kind: PlaceKind.station,
      station: 12,
    );
    final back = Place.fromJson(s.toJson())!;
    expect(back.kind, PlaceKind.station);
    expect(back.station, 12);
  });

  test('broken entries read as null, an unknown kind as a point of interest', () {
    expect(Place.fromJson(null), isNull);
    expect(Place.fromJson('x'), isNull);
    expect(Place.fromJson({'label': 'A'}), isNull);
    expect(Place.fromJson({'label': '', 'lat': 1, 'lng': 2}), isNull);
    final p = Place.fromJson({'label': 'A', 'lat': 43.6, 'lng': 1.44, 'kind': 'spaceport'});
    expect(p?.kind, PlaceKind.poi);
    expect(p?.detail, '');
  });

  test('the same place: same station, or same label within 100 m', () {
    const near = Place(
      label: 'Théâtre du Capitole',
      position: LatLng(43.6045, 1.4443),
      kind: PlaceKind.poi,
    );
    const far = Place(
      label: 'Théâtre du Capitole',
      position: LatLng(43.62, 1.4443),
      kind: PlaceKind.poi,
    );
    const other = Place(
      label: 'Capitole',
      position: LatLng(43.6041433, 1.4443378),
      kind: PlaceKind.poi,
    );
    expect(theatre.sameAs(near), isTrue);
    expect(theatre.sameAs(far), isFalse);
    expect(theatre.sameAs(other), isFalse);
    const s1 = Place(label: 'A', position: LatLng(43.6, 1.44), kind: PlaceKind.station, station: 3);
    const s2 = Place(label: 'B', position: LatLng(43.7, 1.44), kind: PlaceKind.station, station: 3);
    expect(s1.sameAs(s2), isTrue);
  });
}
