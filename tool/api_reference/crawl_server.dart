// Maps what the API server itself serves, from the WADL its framework
// (Jersey) returns to an OPTIONS request on each resource (docs/api.md §4.7).
//
// Seeds: every path Biclou sends (`Routes.all`), every route of the official
// Android app and of the Toulouse website (`android_routes.json`,
// `web_routes.json`), every path written in `docs/api.md`, and, with
// `--readme`, every path of the community reference (cyclocity-api-doc
// README), plus their parent paths. Each sub-resource a WADL names becomes a
// seed in turn.
//
// Safety: OPTIONS only, which Jersey answers by describing the resource; the
// account in every path is made up (all-zero UUID), the e-mail is
// `nobody@example.invalid`, and the requests carry the client token only, so
// nothing reaches a real account. About 2.5 requests per second, under the
// operator's 40 per 10 s (docs/api.md §4.3). Prints progress to stderr and
// the map as JSON to stdout, never a token.
//
// Run: fvm dart run tool/api_reference/crawl_server.dart \
//        [--readme /path/to/cyclocity-api-doc/README.md] \
//        > tool/api_reference/server_wadl.json
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:biclou/data/api/client_token_store.dart';
import 'package:biclou/data/api/routes.dart';
import 'package:dio/dio.dart';
import 'package:xml/xml.dart';

const _zero = '00000000-0000-0000-0000-000000000000';
const _wadlNs = 'http://wadl.dev.java.net/2009/02';
const _pause = Duration(milliseconds: 400);

/// A path to ask about, with where it was found.
final class _Seed {
  _Seed(this.template, this.source);

  final String template;
  final Set<String> sources = {};
  final String source;
}

final class _Method {
  _Method(this.name, this.id, this.query, this.consumes, this.produces);

  final String name;
  final String? id;
  final List<Map<String, String>> query;
  final List<String> consumes;
  final List<String> produces;

  String get signature => jsonEncode([name, id, query, consumes, produces]);

  Map<String, Object?> toJson() => {
    'method': name,
    'id': id,
    'query': query,
    'consumes': consumes,
    'produces': produces,
  };
}

final class _Resource {
  _Resource(this.template, {required this.named});

  String template;

  /// Whether the placeholder names come from the WADL (the server's own
  /// parameter names) rather than from the seed.
  bool named;
  final Map<String, _Method> methods = {};
}

/// A path with its placeholders unnamed and no trailing slash.
String _key(String template) {
  final p = template.replaceAll(RegExp(r'\{[^}]*\}'), '{}');
  return p.length > 1 && p.endsWith('/') ? p.substring(0, p.length - 1) : p;
}

/// `{name: regex}` becomes `{name}`, braces inside the regex included
/// (`{id: [0-9a-f]{8}-...}`); `:name` becomes `{name}`.
String _normalise(String path) {
  final out = StringBuffer();
  var i = 0;
  while (i < path.length) {
    if (path[i] != '{') {
      out.write(path[i++]);
      continue;
    }
    var depth = 1;
    var j = i + 1;
    while (j < path.length && depth > 0) {
      if (path[j] == '{') depth++;
      if (path[j] == '}') depth--;
      j++;
    }
    final inner = path.substring(i + 1, depth == 0 ? j - 1 : j);
    out.write('{${inner.split(':').first.trim()}}');
    i = j;
  }
  return out.toString().replaceAllMapped(RegExp(r':(\w+)'), (m) => '{${m[1]}}');
}

String _valueFor(String name, {required bool numeric}) {
  final n = name.toLowerCase();
  if (n == 'contract' || n == 'c' || n == 'contractname') return 'toulouse';
  if (n == 'environment') return 'PRD';
  if (n.contains('mail')) return 'nobody@example.invalid';
  if (n == 'platform') return 'ANDROID';
  if (n == 'version') return 'v3';
  return numeric ? '1' : _zero;
}

String _fill(String template, {required bool numeric}) => template.replaceAllMapped(
  RegExp(r'\{(\w+)\}'),
  (m) => Uri.encodeComponent(_valueFor(m[1]!, numeric: numeric)),
);

/// Paths written between backticks in a markdown file, made absolute.
Iterable<String> _markdownPaths(String text) sync* {
  final tick = RegExp(r'`(?:https://api\.cyclocity\.fr)?(/[^`\s]*)`');
  for (final m in tick.allMatches(text)) {
    var p = m[1]!;
    final explicitHost = m[0]!.startsWith('`https://');
    p = p.split('?').first.split('[').first;
    if (p.contains('...') || p.contains('…') || p.contains('|') || p.contains('<')) continue;
    if (!RegExp(r'^/[A-Za-z]').hasMatch(p)) continue;
    if (RegExp(r'^/(tmp|Users|private|realms|sdcard|storage|data|var|etc)(/|$)').hasMatch(p)) {
      continue;
    }
    if (RegExp(r'\.(md|dart|json|py|sh|html|js|png|svg|pdf|xml|yaml|txt)$').hasMatch(p)) continue;
    // `/identities` hangs off the host; `/documents` is written both ways
    // (docs/api.md §5.2); anything else is relative to the contract.
    final hostLevel = explicitHost || RegExp(r'^/(contracts|auth|identities)(/|$)').hasMatch(p);
    if (p.startsWith('/documents')) yield _normalise(p);
    // A city written out (`/contracts/lyon/...`) stands for any contract.
    p = p.replaceFirstMapped(RegExp(r'^/contracts/[a-z]+(?=/|$)'), (_) => '/contracts/{contract}');
    yield _normalise(hostLevel ? p : '/contracts/{contract}$p');
  }
}

Future<void> main(List<String> args) async {
  String? readme;
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--readme') readme = args[++i];
  }

  final seeds = <String, _Seed>{};
  void seed(String template, String source) {
    final t = _normalise(template.trim());
    if (!t.startsWith('/')) return;
    final segments = t.split('/').where((s) => s.isNotEmpty).toList();
    for (var n = 1; n <= segments.length; n++) {
      final partial = '/${segments.take(n).join('/')}';
      final s = seeds.putIfAbsent(_key(partial), () => _Seed(partial, source));
      s.sources.add(n == segments.length ? source : '$source (parent)');
    }
  }

  for (final r in Routes.all) {
    seed(r.template, 'biclou');
  }
  Map<String, Object?> json(String path) =>
      jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  final android = json('tool/api_reference/android_routes.json');
  for (final r in (android['routes']! as List).cast<Map<String, Object?>>()) {
    seed(r['path']! as String, 'android');
  }
  final web = json('tool/api_reference/web_routes.json');
  for (final k in (web['urlKeys']! as Map).values.cast<Map<String, Object?>>()) {
    // The website writes the token gateway paths without its `/auth` base.
    final url = k['url']! as String;
    seed(RegExp(r'^/(access_tokens|environments)').hasMatch(url) ? '/auth$url' : url, 'web');
  }
  for (final p in _markdownPaths(File('docs/api.md').readAsStringSync())) {
    seed(p, 'docs');
  }
  if (readme != null) {
    for (final p in _markdownPaths(File(readme).readAsStringSync())) {
      seed(p, 'dc');
    }
  }

  final tokens = ClientTokenStore(dio: Dio(), load: () async => null, save: (_) async {});
  final token = await tokens.token();
  final dio = Dio(
    BaseOptions(
      baseUrl: 'https://api.cyclocity.fr',
      validateStatus: (_) => true,
      responseType: ResponseType.plain,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Authorization': 'Taknv1 $token', 'User-Agent': 'Biclou/1.0.3 (wadl map)'},
    ),
  );

  final resources = <String, _Resource>{};
  final notServed = <String, Set<String>>{};
  final otherAnswers = <String, Map<String, Object?>>{};
  String? generator;
  var sent = 0;

  void record(String requestTemplate, String wadlPath, XmlElement el, {required bool nested}) {
    final template = nested ? _normalise('/$wadlPath') : _mapBack(requestTemplate, wadlPath);
    final key = _key(template);
    final res = resources.putIfAbsent(key, () => _Resource(template, named: nested));
    if (nested && !res.named) {
      res
        ..template = template
        ..named = true;
    }
    for (final m in el.childElements.where((e) => e.name.local == 'method')) {
      final request = m.childElements.where((e) => e.name.local == 'request').firstOrNull;
      final response = m.childElements.where((e) => e.name.local == 'response').firstOrNull;
      List<String> media(XmlElement? e) => [
        for (final r in e?.descendantElements ?? const <XmlElement>[])
          if (r.name.local == 'representation' && r.getAttribute('mediaType') != null)
            r.getAttribute('mediaType')!,
      ]..sort();
      final query = [
        for (final p in request?.childElements ?? const <XmlElement>[])
          if (p.name.local == 'param' && p.getAttribute('style') == 'query')
            {'name': p.getAttribute('name') ?? '', 'type': p.getAttribute('type') ?? ''},
      ];
      final method = _Method(
        m.getAttribute('name') ?? '?',
        m.getAttribute('id'),
        query,
        media(request).toSet().toList()..sort(),
        media(response).toSet().toList()..sort(),
      );
      res.methods[method.signature] = method;
    }
    for (final child in el.childElements.where((e) => e.name.local == 'resource')) {
      final childPath =
          '${template.endsWith('/') ? template : '$template/'}'
          '${(child.getAttribute('path') ?? '').replaceAll(RegExp('^/+'), '')}';
      record(requestTemplate, childPath.substring(1), child, nested: true);
      final childTemplate = _normalise(childPath);
      seeds
          .putIfAbsent(_key(childTemplate), () => _Seed(childTemplate, 'wadl'))
          .sources
          .add('wadl');
    }
  }

  final done = <String>{};
  while (true) {
    final pending = seeds.keys.where((k) => !done.contains(k)).toList()..sort();
    if (pending.isEmpty) break;
    for (final key in pending) {
      done.add(key);
      final s = seeds[key]!;
      var answered = false;
      for (final numeric in [false, true]) {
        if (numeric && !s.template.contains('{')) break;
        final path = _fill(s.template, numeric: numeric);
        Response<String>? r;
        DioException? failure;
        // A transport failure is tried once more, two seconds later.
        for (final wait in [_pause, const Duration(seconds: 2)]) {
          try {
            await Future<void>.delayed(wait);
            sent++;
            r = await dio.request<String>(path, options: Options(method: 'OPTIONS'));
            failure = null;
            break;
          } on DioException catch (e) {
            failure = e;
          }
        }
        if (r == null) {
          otherAnswers[key] = {'template': s.template, 'failure': failure?.type.name};
          answered = true;
          break;
        }
        final type = r.headers.value('content-type') ?? '';
        if (r.statusCode == 200 && type.contains('wadl')) {
          final doc = XmlDocument.parse(r.data ?? '');
          generator ??= doc.descendantElements
              .where((e) => e.name.local == 'doc')
              .map((e) => e.attributes.where((a) => a.name.local == 'generatedBy').firstOrNull)
              .nonNulls
              .firstOrNull
              ?.value;
          for (final resourcesEl in doc.descendantElements.where(
            (e) => e.name.local == 'resources' && e.name.namespaceUri == _wadlNs,
          )) {
            // Each backend states its own base (`https://api.cyclocity.fr/auth/`
            // for the token gateway); resource paths are relative to it.
            final base = Uri.tryParse(resourcesEl.getAttribute('base') ?? '')?.path ?? '/';
            for (final el in resourcesEl.childElements.where((e) => e.name.local == 'resource')) {
              final path = '$base/${el.getAttribute('path') ?? ''}'
                  .replaceAll(RegExp('/+'), '/')
                  .replaceFirst(RegExp('^/'), '');
              record(s.template, path, el, nested: false);
            }
          }
          otherAnswers.remove(key);
          answered = true;
          break;
        }
        // A routing 404 is a Tomcat or nginx page; a 404 with an error code
        // comes from a service behind the path, which is served.
        final code = _errorCode(r.data);
        if (r.statusCode == 404 && code == null) continue;
        otherAnswers[key] = {
          'template': s.template,
          'status': r.statusCode,
          'allow': r.headers.value('allow'),
          'contentType': type.isEmpty ? null : type,
          'code': ?code,
        };
        answered = true;
        break;
      }
      if (!answered) notServed[key] = {...s.sources};
      stderr.writeln('[$sent] ${s.template} -> ${answered ? 'answered' : '404'}');
    }
  }

  // A path written with a value (`/offers/75171`, `/stations/1`) answers
  // with the methods of its template (`/offers/{offerId}`): keep the
  // template only. A resource the WADL itself names is never dropped.
  final instances = [
    for (final e in resources.entries)
      if (!e.value.named &&
          resources.entries.any(
            (p) =>
                p.key != e.key &&
                _instanceOf(e.key, p.key) &&
                e.value.methods.values.every(
                  (m) => p.value.methods.values.any((pm) => pm.name == m.name && pm.id == m.id),
                ),
          ))
        e.key,
  ];
  instances.forEach(resources.remove);

  // Report as not served only the routes of a client (Biclou, the Android
  // app, the website): paths picked from prose include fragments (`/rate`,
  // Keycloak paths relative to the realm) that are no route of this host.
  const clients = {'biclou', 'android', 'web'};
  notServed.removeWhere(
    (key, sources) => resources.containsKey(key) || sources.every((s) => !clients.contains(s)),
  );

  final out = {
    'source':
        'OPTIONS on https://api.cyclocity.fr for every known path, made-up account '
        '(all-zero UUID), client token only (tool/api_reference/crawl_server.dart)',
    'extracted': DateTime.now().toUtc().toIso8601String().substring(0, 10),
    'generatedBy': generator,
    'requests': sent,
    'resources': [
      for (final key in resources.keys.toList()..sort())
        {
          'template': resources[key]!.template,
          'methods': [
            for (final m
                in resources[key]!.methods.values.toList()
                  ..sort((a, b) => '${a.name} ${a.id}'.compareTo('${b.name} ${b.id}')))
              m.toJson(),
          ],
        },
    ],
    'notServed': [
      for (final key in notServed.keys.toList()..sort())
        {'template': seeds[key]!.template, 'sources': notServed[key]!.toList()..sort()},
    ],
    'otherAnswers': [for (final key in otherAnswers.keys.toList()..sort()) otherAnswers[key]],
  };
  final text = const JsonEncoder.withIndent('  ').convert(out);
  if (text.contains(_zero) || text.contains('nobody@')) {
    stderr.writeln('refusing to print: a made-up value leaked into the map');
    exit(1);
  }
  print(text);
  exit(0);
}

/// The `code` of a JSON error body, or null.
String? _errorCode(String? body) {
  try {
    final j = jsonDecode(body ?? '');
    return j is Map && j['code'] is String ? j['code'] as String : null;
  } on FormatException {
    return null;
  }
}

/// Whether the unnamed path [literal] is [pattern] with at least one
/// placeholder of [pattern] written as a value.
bool _instanceOf(String literal, String pattern) {
  final a = literal.split('/');
  final b = pattern.split('/');
  if (a.length != b.length) return false;
  var valued = false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] == b[i]) continue;
    if (b[i] != '{}' || a[i] == '{}') return false;
    valued = true;
  }
  return valued;
}

/// The concrete WADL path of a requested resource, with the request
/// template's placeholders put back segment by segment.
String _mapBack(String requestTemplate, String wadlPath) {
  final want = requestTemplate.split('/').where((s) => s.isNotEmpty).toList();
  final got = wadlPath.split('/').where((s) => s.isNotEmpty).toList();
  // A backend that sits under a prefix the front server removes (`/auth`)
  // describes its paths from its own root: align them on the end of the
  // requested path, and put the prefix back.
  final offset = want.length - got.length;
  if (offset >= 0 &&
      [
        for (var i = 0; i < got.length; i++)
          want[i + offset].startsWith('{') || want[i + offset] == got[i],
      ].every((ok) => ok)) {
    return '/${[...want.take(offset), for (var i = 0; i < got.length; i++) want[i + offset].startsWith('{') ? want[i + offset] : got[i]].join('/')}';
  }
  return '/${got.map((s) => s == _zero ? '{id}' : (s == 'toulouse' ? '{contract}' : s)).join('/')}';
}
