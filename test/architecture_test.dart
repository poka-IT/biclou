import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The layers of lib/ and what each may import (AGENTS.md, "Architecture").
///
///   core  <-  data  <-  domain  <-  state  <-  ui / features  <-  app
///                         platform (adapters of core and data interfaces)
///
/// core, data and domain are pure Dart: testable with `dart test`, no
/// Flutter, no plugin. Plugins live in platform, behind interfaces declared
/// in core or data, and are wired in app (the composition root).
const _layers = {
  'core': {'core'},
  'data': {'core', 'data'},
  'domain': {'core', 'data', 'domain'},
  'platform': {'core', 'data', 'platform'},
  'state': {'core', 'data', 'domain', 'state'},
  'ui': {'core', 'data', 'domain', 'ui', 'l10n'},
  'features': {'core', 'data', 'domain', 'state', 'ui', 'features', 'l10n'},
  'app': {'core', 'data', 'domain', 'platform', 'state', 'ui', 'features', 'app', 'l10n'},
  'l10n': {'l10n'},
};

/// Packages the pure layers may use: plain Dart libraries only.
const _purePackages = {
  'biclou',
  'dio',
  'clock',
  'collection',
  'latlong2',
  'crypto',
  'html',
  'xml',
  'intl',
  'meta',
  'path',
};
const _pureLayers = {'core', 'data', 'domain'};

final _directive = RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''', multiLine: true);

void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart'))
      .toList();

  String layerOf(String path) {
    final parts = path.replaceAll(r'\', '/').split('/');
    final i = parts.indexOf('lib');
    return parts.length > i + 2 ? parts[i + 1] : '(root)';
  }

  test('every file belongs to a known layer', () {
    final unknown = [
      for (final f in files)
        if (!_layers.containsKey(layerOf(f.path)) && f.path != 'lib/main.dart') f.path,
    ];
    expect(unknown, isEmpty);
  });

  test('layers import only the layers below them', () {
    final violations = <String>[];
    for (final f in files) {
      final layer = layerOf(f.path);
      final allowed = _layers[layer];
      if (allowed == null) continue;
      for (final m in _directive.allMatches(f.readAsStringSync())) {
        final uri = m.group(1)!;
        String? target;
        if (uri.startsWith('package:biclou/')) {
          target = uri.substring('package:biclou/'.length).split('/').first;
        } else if (!uri.contains(':')) {
          target = layerOf(
            File(f.parent.uri.resolve(uri).toFilePath()).path
                .replaceFirst(Directory.current.path + Platform.pathSeparator, ''),
          );
        }
        if (target != null && !allowed.contains(target)) violations.add('${f.path} -> $uri');
      }
    }
    expect(violations, isEmpty);
  });

  test('core, data and domain are pure Dart', () {
    final violations = <String>[];
    for (final f in files.where((f) => _pureLayers.contains(layerOf(f.path)))) {
      for (final m in _directive.allMatches(f.readAsStringSync())) {
        final uri = m.group(1)!;
        if (uri == 'dart:ui') violations.add('${f.path} -> $uri');
        if (uri.startsWith('package:')) {
          final package = uri.substring('package:'.length).split('/').first;
          if (!_purePackages.contains(package)) violations.add('${f.path} -> $uri');
        }
      }
    }
    expect(violations, isEmpty);
  });
}
