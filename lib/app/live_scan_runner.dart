import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/log/log.dart';
import '../state/account.dart';
import '../state/environment.dart';
import '../state/services.dart';
import 'live_scan.dart';

const _asked = bool.fromEnvironment('BICLOU_LIVE_SCAN');

/// Runs the live scan once, in a debug build started with
/// `--dart-define=BICLOU_LIVE_SCAN=true` and a signed-in account. The
/// report goes to `<support dir>/live_scan.json`, to be copied into
/// `tool/api_reference/live_scan.json` (docs/api.md §4.6). A release build
/// never runs it: [kDebugMode] is a constant false there.
Future<void> runLiveScanIfAsked(WidgetRef ref) async {
  if (!kDebugMode || !_asked) return;
  // The session is restored after the first frame: wait for it, holding a
  // listener so the providers stay alive meanwhile.
  final watch = ref.listenManual(accountApiProvider, (_, _) {});
  var api = watch.read();
  for (var i = 0; api == null && i < 60; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    api = watch.read();
  }
  watch.close();
  if (api == null) {
    debugPrint('LIVE SCAN: no account signed in after 30 s');
    return;
  }
  final env = ref.read(appEnvironmentProvider);
  final scan = LiveScan(
    client: ref.read(apiClientProvider),
    stations: ref.read(stationsApiProvider),
    content: ref.read(contractContentApiProvider(api.contract)),
    account: api,
  );
  debugPrint('LIVE SCAN: started');
  final report = await scan.run(appVersion: '${env.appVersion}+${env.buildNumber}');
  final file = File('${env.supportDir.path}/live_scan.json');
  await file.writeAsString('${const JsonEncoder.withIndent(' ').convert(report)}\n');
  final routes = report['routes']! as Map<String, Object?>;
  final failed = <String>[];
  final skipped = <String>[];
  for (final e in routes.entries) {
    final r = e.value! as Map<String, Object?>;
    if (r['skipped'] != null) {
      skipped.add('${e.key} (${r['skipped']})');
    } else if (r['ok'] != true) {
      failed.add('${e.key} ${r['status']} ${r['errorCode'] ?? ''}');
    }
  }
  log.i('scan', 'live scan done', {'routes': routes.length, 'failed': failed.length});
  debugPrint('LIVE SCAN: done, ${routes.length} routes, report ${file.path}');
  debugPrint('LIVE SCAN: failed ${failed.isEmpty ? 'none' : failed.join(', ')}');
  debugPrint('LIVE SCAN: skipped ${skipped.join(', ')}');
}
