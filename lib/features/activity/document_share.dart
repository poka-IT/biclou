import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../../ui/widgets/failure_view.dart';

part 'document_share.g.dart';

/// Hands a PDF to the system share sheet (save, mail, print).
typedef ShareDocument = Future<void> Function(Uint8List bytes, String filename);

/// The share sheet; widget tests replace it, a plugin call never ends in
/// the simulated clock.
// keepAlive: stateless service.
@Riverpod(keepAlive: true)
ShareDocument documentSharer(Ref ref) => _sharePdf;

Future<void> _sharePdf(Uint8List bytes, String filename) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: 'application/pdf', name: filename)],
      fileNameOverrides: [filename],
    ),
  );
}

/// Downloads a document with [fetch] and shares it as [filename]. A null
/// download (already running, signed out) does nothing; a failure shows in
/// a snack bar.
Future<void> downloadAndShare(
  BuildContext context,
  WidgetRef ref, {
  required Future<Uint8List?> Function() fetch,
  required String filename,
  String? brand,
}) async {
  final share = ref.read(documentSharerProvider);
  try {
    final bytes = await fetch();
    if (bytes == null) return;
    await share(bytes, filename);
  } catch (e, st) {
    final f = AppFailure.from(e, st, 'document.share');
    if (f.kind == FailureKind.unexpected) log.failure('activity', f, 'document share failed');
    if (context.mounted) showFailureSnack(context, f, brand: brand);
  }
}
