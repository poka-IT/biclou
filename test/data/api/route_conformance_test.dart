import 'dart:convert';
import 'dart:io';

import 'package:biclou/data/api/routes.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every request Biclou sends has the shape of a request an official
/// client sends, or a shape measured on the live API.
///
/// The references are data, refreshed by scripts (docs/api.md §4.6):
/// - `tool/api_reference/android_routes.json`: the Retrofit interfaces of
///   the official Android app 3.6.1 (`extract_android.py`);
/// - `tool/api_reference/web_routes.json`: the calls of the Toulouse website
///   (`extract_web.py`);
/// - `tool/api_reference/live_scan.json`: what the live API answered to
///   Biclou's own requests (`lib/app/live_scan.dart`);
/// - `tool/api_reference/server_wadl.json`: what the server itself says it
///   serves, method by method, with the media types each method takes and
///   gives (`crawl_server.dart`, docs/api.md §4.7).
///
/// A shape is method, path, `Accept`, `Content-Type` and body kind.
/// Bodiless writes sent with `Content-Type: application/json` answered 500
/// at Toulouse (docs/api.md §10.1 point 22): nothing reaches a user in a
/// shape that no official client sends and no scan has seen accepted.
void main() {
  final android = _json('tool/api_reference/android_routes.json')['routes'] as List<Object?>;
  final web = _json('tool/api_reference/web_routes.json')['calls'] as List<Object?>;
  final scan = _json('tool/api_reference/live_scan.json');
  final scanned = (scan['routes'] as Map<String, Object?>).cast<String, Map<String, Object?>>();
  final server = _json('tool/api_reference/server_wadl.json');

  test('route names are unique', () {
    final names = [for (final r in Routes.all) r.name];
    expect(names.toSet(), hasLength(names.length));
  });

  test('every route is in Routes.all', () {
    final source = File('lib/data/api/routes.dart').readAsStringSync();
    final declared = RegExp(r'static const (\w+) = ApiRoute\._\(').allMatches(source).length;
    expect(Routes.all, hasLength(declared));
  });

  test('a body route names its Content-Type, a multipart one leaves it to the transport', () {
    for (final r in Routes.all) {
      switch (r.body) {
        case BodyKind.json || BodyKind.emptyObject:
          expect(r.contentType, isNotNull, reason: r.name);
        case BodyKind.multipart:
          expect(r.contentType, isNull, reason: r.name);
        case BodyKind.none:
          break;
      }
      if (r.isRead) expect(r.body, BodyKind.none, reason: r.name);
    }
  });

  group('each route has its source', () {
    for (final route in Routes.all) {
      test('${route.name}: ${route.source}', () {
        final source = route.source;
        if (source.startsWith('android ')) {
          final iface = source.substring('android '.length);
          final rows = [
            for (final r in android.cast<Map<String, Object?>>())
              if (r['interface'] == iface) r,
          ];
          expect(rows, hasLength(1), reason: 'no Android interface $iface');
          final row = rows.single;
          expect(row['method'], route.method);
          expect(_path(row['path']! as String), _path(route.template));
          expect(_accept(route.accept), _accept(row['accept'] as String?), reason: 'Accept');
          expect(_sent(route), _type(row['contentType'] as String?), reason: 'Content-Type');
          expect(route.body, _androidBody(row['body']! as String), reason: 'body');
        } else if (source.startsWith('web ')) {
          final function = source.substring('web '.length);
          final calls = [
            for (final c in web.cast<Map<String, Object?>>())
              if (c['function'] == function &&
                  c['method'] == route.method &&
                  _path('${c['url']}') == _path(route.template))
                c,
          ];
          expect(calls, isNotEmpty, reason: 'no website call $function ${route.method}');
          final call = calls.first;
          expect(route.accept, call['accept'], reason: 'Accept');
          expect(_sent(route), call['contentType'], reason: 'Content-Type');
          expect(route.body, _webBody(call['body']! as String), reason: 'body');
        } else {
          expect(source, 'live', reason: 'a source is android, web or live');
          expect(
            route.scan,
            isNot(Scan.never),
            reason: 'a write the scan cannot send must have the shape of an official client',
          );
          final entry = scanned[route.name];
          expect(entry, isNotNull, reason: 'not in the live scan report');
          expect(entry!['ok'], isTrue, reason: 'the live API refused it: $entry');
        }
      });
    }
  });

  group('the live scan report covers every route in its current shape', () {
    test('was run on a contract with an app version', () {
      expect(scan['scanned'], isA<String>());
      expect(scan['app'], isA<String>());
    });

    for (final route in Routes.all) {
      test(route.name, () {
        final entry = scanned[route.name];
        expect(entry, isNotNull, reason: 'run the live scan again (docs/api.md §4.6)');
        expect(
          [
            entry!['method'],
            entry['template'],
            entry['accept'],
            entry['contentType'],
            entry['body'],
          ],
          [route.method, route.template, route.accept, route.contentType, route.body.name],
          reason: 'the route changed since the scan: run it again (docs/api.md §4.6)',
        );
        if (route.scan == Scan.never) {
          expect(entry['skipped'], 'not sent by the scan');
        } else if (entry['skipped'] == null) {
          expect(entry['ok'], isTrue, reason: 'the live API refused it: $entry');
        } else {
          expect(
            route.source,
            isNot('live'),
            reason: 'a shape no official client sends must be measured',
          );
        }
      });
    }
  });

  group('the server serves every route at its path and method', () {
    final served = {
      for (final r in (server['resources']! as List).cast<Map<String, Object?>>())
        _path(r['template']! as String): r,
    };

    test('the map and its renderings come from the same crawl', () {
      final doc = File('docs/api_server.md').readAsStringSync();
      expect(doc, contains('Relevé du ${server['extracted']} '));
      expect(doc, contains('${served.length} ressources'));
      final openapi = _json('tool/api_reference/server_openapi.json');
      expect((openapi['info']! as Map)['version'], server['extracted']);
    });

    for (final route in Routes.all) {
      test(route.name, () {
        final described = _outsideJersey[route.name];
        final path = _path(route.template);
        // A value in the route (`/gbfs/v3/...`) fills a placeholder of the
        // server's template (`/gbfs/{version}/...`).
        final resource =
            served[path] ??
            served.entries.where((e) => _instanceOf(path, e.key)).map((e) => e.value).firstOrNull;
        if (described != null) {
          expect(resource, isNull, reason: 'now described by the server: drop the exception');
          return;
        }
        expect(
          resource,
          isNotNull,
          reason: 'the server describes no ${route.template}: crawl again (docs/api.md §4.7)',
        );
        // Path and method only: the media types the WADL lists are not the
        // ones the API accepts at its door (docs/api.md §4.7), which the
        // official clients and the live scan settle above.
        final methods = [
          for (final m in (resource!['methods']! as List).cast<Map<String, Object?>>()) m['method'],
        ];
        expect(methods, contains(route.method), reason: 'the server serves $methods there');
      });
    }
  });

  group('no request escapes the catalogue', () {
    final files = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart') && !f.path.endsWith('.g.dart')) f,
    ];

    test('API paths are written in routes.dart only', () {
      final literal = RegExp(r'''['"]/(contracts|auth/)''');
      final offenders = [
        for (final f in files)
          if (!f.path.endsWith('lib/data/api/routes.dart') &&
              literal.hasMatch(_code(f.readAsStringSync())))
            f.path,
      ];
      expect(offenders, isEmpty);
    });

    test('media types are named in routes.dart only', () {
      final use = RegExp(r'(?<![A-Za-z])MediaType\.');
      final offenders = [
        for (final f in files)
          if (!f.path.endsWith('lib/data/api/routes.dart') &&
              !f.path.endsWith('lib/data/api/media_types.dart') &&
              use.hasMatch(_code(f.readAsStringSync())))
            f.path,
      ];
      expect(offenders, isEmpty);
    });

    test('only the client and the token store talk to the API host', () {
      final offenders = [
        for (final f in files)
          if (!f.path.endsWith('lib/data/api/api_client.dart') &&
              !f.path.endsWith('lib/data/api/client_token_store.dart') &&
              !f.path.endsWith('lib/data/api/api_config.dart') &&
              _code(f.readAsStringSync())
                  .contains(RegExp(r'ApiConfig\.baseUrl|api\.cyclocity\.fr')))
            f.path,
      ];
      expect(offenders, isEmpty);
    });

    test('a route is declared in routes.dart only', () {
      final offenders = [
        for (final f in files)
          if (!f.path.endsWith('lib/data/api/routes.dart') &&
              _code(f.readAsStringSync()).contains('ApiRoute.'))
            f.path,
      ];
      expect(offenders, isEmpty);
    });
  });
}

Map<String, Object?> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

/// The source without its comments.
String _code(String source) =>
    source.split('\n').where((l) => !l.trimLeft().startsWith('//')).join('\n');

/// A path with its placeholders unnamed. The trailing slash plays no part
/// (measured on the bookmark routes, docs/api.md §10.1 point 22).
String _path(String template) {
  final p = template.replaceAll(RegExp(r'\{\w+\}'), '{}').replaceAll(RegExp(r':\w+'), '{}');
  return p.endsWith('/') ? p.substring(0, p.length - 1) : p;
}

/// Routes the server's WADL does not describe, with the reason.
const _outsideJersey = <String, String>{};

/// Whether the unnamed path [path] is [template] with some placeholders
/// written as values.
bool _instanceOf(String path, String template) {
  final a = path.split('/');
  final b = template.split('/');
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i] && b[i] != '{}') return false;
  }
  return true;
}

/// No `Accept` accepts any type (RFC 9110 §12.5.1).
String? _accept(String? accept) => accept == null || accept == '*/*' ? '*/*' : accept;

/// `application/json` defines no charset parameter (RFC 8259 §11).
String? _type(String? type) => type?.replaceAll('; charset=UTF-8', '');

/// The `Content-Type` that leaves: a multipart route names none, dio writes
/// `multipart/form-data` with its boundary.
String? _sent(ApiRoute route) =>
    route.body == BodyKind.multipart ? 'multipart/form-data' : route.contentType;

BodyKind _androidBody(String body) => switch (body) {
  'none' => BodyKind.none,
  'multipart' => BodyKind.multipart,
  _ => BodyKind.json,
};

BodyKind _webBody(String body) => switch (body) {
  'none' => BodyKind.none,
  'empty-object' => BodyKind.emptyObject,
  'form-data' => BodyKind.multipart,
  _ => BodyKind.json,
};
