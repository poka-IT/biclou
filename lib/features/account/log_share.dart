import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/log/log.dart';

part 'log_share.g.dart';

/// Writes the diagnostic bundle with [header] and hands it to the share
/// sheet under [subject].
typedef ShareLog = Future<void> Function(Map<String, Object?> header, String subject);

/// The log export and share sheet; widget tests replace it, since file and
/// plugin calls never end in the simulated clock.
// keepAlive: stateless service.
@Riverpod(keepAlive: true)
ShareLog logSharer(Ref ref) => _shareLog;

Future<void> _shareLog(Map<String, Object?> header, String subject) async {
  final file = await log.exportBundle(header);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: 'text/plain')],
      subject: subject,
    ),
  );
}
