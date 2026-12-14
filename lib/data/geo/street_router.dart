import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';

import '../../core/error/failure.dart';
import '../../core/geo.dart';
import '../../core/json.dart';
import '../../core/log/log.dart';
import '../api/failure_classifier.dart';
import '../api/rate_limiter.dart';

/// How a leg of the trip is travelled.
enum TravelMode { foot, bike }

/// A route along the streets.
final class StreetRoute {
  const StreetRoute({required this.points, required this.metres, required this.duration});

  /// The line to draw, from the start to the end.
  final List<LatLng> points;

  /// Length along the streets.
  final double metres;

  /// The engine's travel time.
  final Duration duration;
}

/// Street routing over OSRM on the FOSSGIS server (routing.openstreetmap.de,
/// OpenStreetMap data), bike and foot profiles: `GET /routed-{bike|foot}/
/// route/v1/driving/{lon},{lat};{lon},{lat}` (docs/api.md §11.3).
///
/// Usage policy of the server: a valid User-Agent, at most one request a
/// second, no heavy use, the OpenStreetMap credit shown. Requests wait for
/// their turn here.
///
/// Privacy: the server receives the two points of the leg and the app's
/// name and version as `User-Agent`. A walk from the user's position sends
/// that position, which a route along the streets cannot do without. The
/// log keeps lengths and timings, never the points.
///
/// Not `final`: tests and the app substitute fakes with `implements`.
class StreetRouter {
  /// [adapter] carries the requests when no [dio] is given (URLSession on
  /// iOS, dart:io elsewhere).
  StreetRouter({
    required this.userAgent,
    Dio? dio,
    HttpClientAdapter? adapter,
    this.baseUrl = defaultBaseUrl,
    RateLimiter? limiter,
  }) : _dio = dio ?? Dio(BaseOptions(connectTimeout: timeout, receiveTimeout: timeout)),
       _limiter = limiter ?? RateLimiter(max: 1, window: const Duration(seconds: 1)) {
    if (dio == null && adapter != null) _dio.httpClientAdapter = adapter;
  }

  static const defaultBaseUrl = 'https://routing.openstreetmap.de';

  /// A route decorates the plan: a slow answer is dropped for the straight
  /// line rather than waited for.
  static const timeout = Duration(seconds: 10);

  final String userAgent;
  final String baseUrl;
  final Dio _dio;
  final RateLimiter _limiter;

  Future<StreetRoute> route(LatLng from, LatLng to, TravelMode mode, {CancelToken? cancel}) async {
    const op = 'route';
    await _limiter.acquire();
    if (cancel?.isCancelled ?? false) throw AppFailure(FailureKind.cancelled, operation: op);
    final profile = switch (mode) {
      TravelMode.bike => 'routed-bike',
      TravelMode.foot => 'routed-foot',
    };
    String point(LatLng p) => '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}';
    final sw = Stopwatch()..start();
    final Response<String> res;
    try {
      res = await _dio.get<String>(
        '$baseUrl/$profile/route/v1/driving/${point(from)};${point(to)}',
        queryParameters: const {
          'overview': 'full',
          'geometries': 'polyline6',
          'steps': 'false',
          'alternatives': 'false',
        },
        cancelToken: cancel,
        options: Options(
          headers: {'User-Agent': userAgent, 'Accept': 'application/json'},
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
      );
    } on DioException catch (e, st) {
      final t = classifyTransport(e);
      // The cause is the socket error: the exception's text holds the URL,
      // hence the points.
      final f = AppFailure(
        t.kind,
        code: t.code,
        operation: op,
        cause: e.error ?? e.type,
        stack: st,
      );
      if (f.kind != FailureKind.cancelled) {
        log.failure('route', f, '${mode.name} failed after ${sw.elapsedMilliseconds}ms');
      }
      throw f;
    }
    final status = res.statusCode ?? 0;
    final body = res.data ?? '';
    final html = looksLikeHtml(
      contentType: res.headers.value(Headers.contentTypeHeader),
      body: body,
    );
    Object? json;
    if (!html) {
      try {
        json = jsonDecode(body);
      } on FormatException {
        json = null;
      }
    }
    final ok = status >= 200 && status < 300;
    if (!ok || html || json == null) {
      final code = json is Map ? json['code'] : null;
      final f = AppFailure(
        html && (ok || (status >= 300 && status < 400))
            ? FailureKind.captivePortal
            : ok
            ? FailureKind.badResponse
            : code is String && status == 400
            ? FailureKind.badResponse
            : kindForStatus(status, html: html),
        code: code is String ? 'route.$code' : (html ? 'html.$status' : null),
        status: status,
        operation: op,
      );
      log.failure('route', f, '${mode.name} answered $status after ${sw.elapsedMilliseconds}ms');
      throw f;
    }
    final parsed = parseOsrmRoute(json);
    log.d('route', '${mode.name} route', {
      'metres': parsed.metres.round(),
      's': parsed.duration.inSeconds,
      'points': parsed.points.length,
      'ms': sw.elapsedMilliseconds,
    });
    return StreetRoute(
      points: joinEnds(parsed.points, from: from, to: to),
      metres: parsed.metres,
      duration: parsed.duration,
    );
  }
}

/// The first route of an OSRM answer. Throws [AppFailure] (bad response,
/// code `route.<engine code>`) when the engine found none.
StreetRoute parseOsrmRoute(Object? json) {
  AppFailure bad(String? code, String cause) =>
      AppFailure(FailureKind.badResponse, code: code, operation: 'route', cause: cause);
  if (json is! Map) throw bad(null, 'not an object');
  final code = json['code'];
  if (code != 'Ok') throw bad(code is String ? 'route.$code' : null, 'engine said $code');
  final routes = json['routes'];
  final first = routes is List && routes.isNotEmpty ? routes.first : null;
  if (first is! Map) throw bad(null, 'no route');
  final r = first.cast<String, Object?>();
  final geometry = r.str('geometry');
  final metres = asDouble(r['distance']);
  final seconds = asDouble(r['duration']);
  if (geometry == null || metres == null || seconds == null) throw bad(null, 'route fields');
  return StreetRoute(
    points: decodePolyline(geometry),
    metres: metres,
    duration: Duration(milliseconds: (seconds * 1000).round()),
  );
}

/// Points closer than this are the same point on the map.
const _samePoint = 0.5;

/// [line] with [from] in front and [to] at the end, unless already there.
/// The engine starts the line where it meets the street, sometimes tens of
/// metres from a station in a square; joining the ends makes the line meet
/// the pins.
List<LatLng> joinEnds(List<LatLng> line, {required LatLng from, required LatLng to}) {
  if (line.isEmpty) return [from, to];
  return [
    if (metresBetween(line.first, from) > _samePoint) from,
    ...line,
    if (metresBetween(line.last, to) > _samePoint) to,
  ];
}

/// Decodes an encoded polyline (Google's format) at [precision] decimals:
/// 6 for OSRM's `polyline6`. Throws [AppFailure] (bad response) on a
/// truncated string.
List<LatLng> decodePolyline(String encoded, {int precision = 6}) {
  final factor = _pow10(precision);
  final points = <LatLng>[];
  var index = 0;
  var lat = 0;
  var lng = 0;

  int next() {
    var result = 0;
    var shift = 0;
    while (true) {
      if (index >= encoded.length) {
        throw AppFailure(FailureKind.badResponse, operation: 'route', cause: 'truncated polyline');
      }
      final b = encoded.codeUnitAt(index++) - 63;
      result |= (b & 0x1f) << shift;
      shift += 5;
      if (b < 0x20) break;
    }
    return (result & 1) != 0 ? ~(result >> 1) : result >> 1;
  }

  while (index < encoded.length) {
    lat += next();
    lng += next();
    points.add(LatLng(lat / factor, lng / factor));
  }
  return points;
}

int _pow10(int n) {
  var v = 1;
  for (var i = 0; i < n; i++) {
    v *= 10;
  }
  return v;
}
