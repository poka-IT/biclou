import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../../core/error/failure.dart';
import '../../core/geo.dart';
import '../../core/json.dart';
import '../../core/log/log.dart';
import '../api/failure_classifier.dart';
import 'place.dart';

/// Address and place search over Photon (komoot's public instance, built on
/// OpenStreetMap): `GET /api?q=`, a GeoJSON FeatureCollection; `GET
/// /reverse` names a point pressed on the map.
///
/// Privacy: the instance receives the typed text, the public centre of the
/// city, the point the user pressed on the map, and the app's name and
/// version as `User-Agent`, which its usage policy asks for. Nothing else:
/// no position of the user, no account, no device identifier. The log keeps
/// counts, never the text nor the point.
///
/// Debouncing and dropping stale queries belong to the caller (state);
/// [CancelToken] lets it abort a request in flight.
///
/// Not `final`: tests and the app substitute fakes with `implements`.
class Geocoder {
  /// [adapter] carries the requests when no [dio] is given (URLSession on
  /// iOS, dart:io elsewhere).
  Geocoder({
    required this.userAgent,
    Dio? dio,
    HttpClientAdapter? adapter,
    this.baseUrl = defaultBaseUrl,
  }) : _dio = dio ?? Dio(BaseOptions(connectTimeout: timeout, receiveTimeout: timeout)) {
    if (dio == null && adapter != null) _dio.httpClientAdapter = adapter;
  }

  static const defaultBaseUrl = 'https://photon.komoot.io';

  /// A search is typed interactively: a slow answer is worth less than a
  /// quick failure the user can retry.
  static const timeout = Duration(seconds: 8);

  /// `Biclou/1.0.0`: the app's name and version, nothing about the device.
  final String userAgent;
  final String baseUrl;
  final Dio _dio;

  /// Places matching [query], at most [limit], within a box of [radiusKm]
  /// around [centre] and ranked by Photon with a preference for places near
  /// it. [centre] is the city's public centre, never the user's position:
  /// the caller orders the answer by distance to the user on the phone.
  Future<List<Place>> search(
    String query, {
    required LatLng centre,
    double radiusKm = 30,
    int limit = 8,
    CancelToken? cancel,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final json = await _get(
      '/api',
      {
        'q': q,
        'lat': _round(centre.latitude, 4),
        'lon': _round(centre.longitude, 4),
        'lang': 'fr',
        'limit': limit,
        'bbox': boxAround(centre, radiusKm).map((v) => v.toStringAsFixed(4)).join(','),
      },
      op: 'geocode',
      cancel: cancel,
    );
    final places = parsePhoton(json);
    log.i('geo', 'search', {'chars': q.length, 'results': places.length});
    return places;
  }

  /// What is at [point], nearest first, at most [limit] places: the name of
  /// a point the user pressed on the map. [point] is a destination the user
  /// chose, as a typed text is, never the user's position.
  Future<List<Place>> reverse(LatLng point, {int limit = 3, CancelToken? cancel}) async {
    final json = await _get(
      '/reverse',
      {
        'lat': _round(point.latitude, 5),
        'lon': _round(point.longitude, 5),
        'lang': 'fr',
        'limit': limit,
      },
      op: 'reverse-geocode',
      cancel: cancel,
    );
    final places = parsePhoton(json);
    log.i('geo', 'reverse', {'results': places.length});
    return places;
  }

  Future<Object?> _get(
    String path,
    Map<String, Object?> query, {
    required String op,
    CancelToken? cancel,
  }) async {
    final sw = Stopwatch()..start();
    final Response<String> res;
    try {
      res = await _dio.get<String>(
        '$baseUrl$path',
        queryParameters: query,
        cancelToken: cancel,
        options: Options(
          headers: {'User-Agent': userAgent, 'Accept': 'application/json'},
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
      );
    } on DioException catch (e, st) {
      final t = classifyTransport(e);
      // The cause is the socket error, not the exception: its text would
      // carry the URL, hence the query.
      final f = AppFailure(
        t.kind,
        code: t.code,
        operation: op,
        cause: e.error ?? e.type,
        stack: st,
      );
      if (f.kind != FailureKind.cancelled) {
        log.failure('geo', f, '$op failed after ${sw.elapsedMilliseconds}ms');
      }
      throw f;
    }
    final status = res.statusCode ?? 0;
    final body = res.data ?? '';
    final html = looksLikeHtml(
      contentType: res.headers.value(Headers.contentTypeHeader),
      body: body,
    );
    final ok = status >= 200 && status < 300;
    if (!ok || html) {
      final f = AppFailure(
        ok || (status >= 300 && status < 400)
            ? FailureKind.captivePortal
            : kindForStatus(status, html: html),
        code: html ? 'html.$status' : null,
        status: status,
        operation: op,
      );
      log.failure('geo', f, '$op answered $status after ${sw.elapsedMilliseconds}ms');
      throw f;
    }
    try {
      return jsonDecode(body);
    } on FormatException catch (e, st) {
      final f = AppFailure(
        FailureKind.badResponse,
        status: status,
        operation: op,
        cause: e,
        stack: st,
      );
      log.failure('geo', f, '$op answer is not JSON');
      throw f;
    }
  }
}

double _round(double v, int decimals) {
  final f = math.pow(10, decimals);
  return (v * f).round() / f;
}

/// `[minLon, minLat, maxLon, maxLat]` of a box reaching [km] from [centre]
/// in each direction (Photon's `bbox` order).
List<double> boxAround(LatLng centre, double km) {
  const kmPerDegree = 111.32;
  final dLat = km / kmPerDegree;
  final dLon = km / (kmPerDegree * math.cos(centre.latitude * math.pi / 180));
  return [
    centre.longitude - dLon,
    centre.latitude - dLat,
    centre.longitude + dLon,
    centre.latitude + dLat,
  ];
}

/// Two results with the same label and detail closer than this are parts
/// of one place (the segments of a street).
const _duplicateRadius = 1500.0;

/// Reads a Photon FeatureCollection into places, dropping administrative
/// boundaries, unusable features and duplicates. Throws [AppFailure]
/// (bad response) when [json] is not a collection.
List<Place> parsePhoton(Object? json) {
  if (json is! Map || json['features'] is! List) {
    throw AppFailure(
      FailureKind.badResponse,
      operation: 'geocode',
      cause: 'not a FeatureCollection',
    );
  }
  final out = <Place>[];
  for (final f in json['features'] as List) {
    if (f is! Map) continue;
    final place = placeFromPhoton(f.cast<String, Object?>());
    if (place == null) continue;
    final duplicate = out.any(
      (p) =>
          p.label == place.label &&
          p.detail == place.detail &&
          metresBetween(p.position, place.position) < _duplicateRadius,
    );
    if (!duplicate) out.add(place);
  }
  return out;
}

const _transitKeys = {'railway', 'public_transport'};
const _transitValues = {'bus_stop', 'bus_station', 'tram_stop', 'subway_entrance'};

/// One GeoJSON feature of Photon as a [Place] with a French label, or null
/// when it has no point, no name, or is an administrative boundary.
Place? placeFromPhoton(Json feature) {
  final props = feature.obj('properties');
  final coords = feature.obj('geometry')?['coordinates'];
  if (props == null || coords is! List || coords.length < 2) return null;
  final lon = asDouble(coords[0]);
  final lat = asDouble(coords[1]);
  if (lat == null || lon == null) return null;

  String? field(String key) {
    final v = props.str(key)?.trim();
    return v == null || v.isEmpty ? null : v;
  }

  final osmKey = field('osm_key');
  final osmValue = field('osm_value');
  if (osmKey == 'boundary') return null;
  final type = field('type');
  final name = field('name');
  final housenumber = field('housenumber');
  final street = field('street');
  final city = field('city');
  final postcode = field('postcode');

  String join(List<String?> parts, String separator) =>
      parts.whereType<String>().where((s) => s.isNotEmpty).join(separator);
  final streetLine = join([housenumber, street], ' ');
  final postTown = join([postcode, city], ' ');

  final transit = _transitKeys.contains(osmKey) || _transitValues.contains(osmValue);
  final kind = switch (type) {
    _ when transit && name != null => PlaceKind.transit,
    'house' when name != null => PlaceKind.poi,
    'house' when housenumber != null && street != null => PlaceKind.address,
    'street' => PlaceKind.street,
    'locality' || 'district' => PlaceKind.area,
    'city' || 'county' => PlaceKind.city,
    _ when name != null => PlaceKind.poi,
    _ => null,
  };
  if (kind == null) return null;

  final label = switch (kind) {
    PlaceKind.address => streetLine,
    PlaceKind.street => name ?? street,
    _ => name,
  };
  if (label == null || label.isEmpty) return null;

  final detail = switch (kind) {
    PlaceKind.address || PlaceKind.street => postTown,
    PlaceKind.poi ||
    PlaceKind.transit => streetLine.isEmpty ? postTown : join([streetLine, city], ', '),
    PlaceKind.area => label == city ? (field('county') ?? '') : postTown,
    PlaceKind.city => field('county') ?? field('state') ?? '',
    PlaceKind.station || PlaceKind.point => '',
  };

  return Place(label: label, detail: detail, position: LatLng(lat, lon), kind: kind);
}
