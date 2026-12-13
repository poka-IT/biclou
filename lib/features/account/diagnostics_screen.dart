import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../../domain/account_diagnostics.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/environment.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/layout.dart';
import 'log_share.dart';
import 'widgets.dart';

/// What a support agent asks for: build, device, city, session state, the
/// crash of the previous run, the recent log with a search by error
/// reference, and the bundle to share (docs/diagnostics.md).
class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  final _search = TextEditingController();
  String _query = '';
  bool _sharing = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final l = L10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final env = ref.read(appEnvironmentProvider);
    final session = ref.read(sessionControllerProvider);
    final header = diagnosticHeader(
      appVersion: env.appVersion,
      buildNumber: env.buildNumber,
      device: env.device,
      city: ref.read(currentContractProvider)?.name,
      logSession: log.session,
      signedIn: session is SignedIn,
      accountContract: session is SignedIn ? session.contract : null,
      signedInCities: ref.read(citySessionsProvider).byContract.keys,
      previousCrash: env.previousCrash != null,
      now: clock.now(),
    );
    setState(() => _sharing = true);
    try {
      log.i('account', 'log shared');
      await ref.read(logSharerProvider)(header, l.diagShareSubject);
    } catch (e, st) {
      final f = AppFailure.from(e, st, 'log.share');
      log.failure('account', f, 'log share failed');
      messenger.showSnackBar(SnackBar(content: Text('${l.diagShareFailed} (${f.ref})')));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).copied)));
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final env = ref.watch(appEnvironmentProvider);
    final contract = ref.watch(currentContractProvider);
    final session = ref.watch(sessionControllerProvider);
    final crash = crashSummary(env.previousCrash);
    final lines = recentLog(log.recent, query: _query);
    return AccountPage(
      title: l.diagTitle,
      children: [
        Text(l.diagIntro, style: TextStyles.body.copyWith(color: Palette.text2)),
        AccountSection(l.diagSectionApp),
        InfoList(
          children: [
            FieldRow(label: l.diagVersion, value: '${env.appVersion} (${env.buildNumber})'),
            FieldRow(label: l.diagDevice, value: deviceLabel(env.device)),
            FieldRow(
              label: l.diagCity,
              value: contract?.displayName ?? l.diagCityNone,
              muted: contract == null,
            ),
            FieldRow(
              label: l.diagSession,
              value: switch (session) {
                SignedIn(:final contract) => l.diagSignedIn(contract),
                SignedOut() => l.diagSignedOut,
                SessionUnknown() => l.diagSessionReading,
              },
            ),
            FieldRow(
              key: const Key('diag.logSession'),
              label: l.diagLogSession,
              value: log.session,
              badge: const Icon(LucideIcons.copy, size: 18, color: Palette.text2),
              onTap: () => _copy(log.session),
            ),
          ],
        ),
        if (crash != null) ...[const SizedBox(height: Space.l), _CrashCard(crash: crash)],
        const SizedBox(height: Space.l),
        FilledButton.icon(
          key: const Key('diag.share'),
          icon: _sharing
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(LucideIcons.share2, size: 18),
          label: Text(l.diagShare),
          onPressed: _sharing ? null : _share,
        ),
        AccountSection(l.diagLogTitle),
        TextField(
          key: const Key('diag.search'),
          controller: _search,
          autocorrect: false,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l.diagSearch,
            prefixIcon: const Icon(LucideIcons.search, size: 20),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: l.close,
                    icon: const Icon(LucideIcons.x, size: 20),
                    onPressed: () => setState(() {
                      _search.clear();
                      _query = '';
                    }),
                  ),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: Space.m),
        Text(
          lines.isEmpty && _query.trim().isNotEmpty
              ? l.diagSearchNone
              : l.diagLogCount(lines.length),
          style: TextStyles.secondary,
        ),
        const SizedBox(height: Space.s),
        if (lines.isNotEmpty)
          InfoList(
            children: [for (final e in lines) LogRow(key: ValueKey(e.seq), entry: e)],
          ),
      ],
    );
  }
}

/// `Pixel 8 · Android 15`, from the device map of bootstrap.
String deviceLabel(Map<String, Object?> device) => [
  device['model'],
  device['osVersion'],
].whereType<Object>().map((v) => '$v').where((v) => v.isNotEmpty).join(' · ');

class _CrashCard extends StatelessWidget {
  const _CrashCard({required this.crash});

  final CrashSummary crash;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final when = crash.time == null
        ? null
        : DateFormat('d MMM HH:mm', 'fr').format(crash.time!.toLocal());
    return TintedBanner(
      icon: LucideIcons.octagonAlert,
      color: Palette.danger,
      title: l.diagCrashTitle,
      subtitle: [
        if (when != null || crash.tag != null) l.diagCrashWhen(when ?? '', crash.tag ?? ''),
        ?crash.message,
        ?crash.error,
        if (crash.ref != null) 'ref ${crash.ref}',
      ].join('\n'),
    );
  }
}

/// One log line; a tap unfolds its data, error and stack.
class LogRow extends StatefulWidget {
  const LogRow({super.key, required this.entry});

  final LogEntry entry;

  @override
  State<LogRow> createState() => _LogRowState();
}

final _clock = DateFormat('HH:mm:ss', 'fr');

class _LogRowState extends State<LogRow> {
  bool _open = false;

  static Color _levelColor(LogLevel level) => switch (level) {
    LogLevel.debug => Palette.muted,
    LogLevel.info => Palette.docks,
    LogLevel.warn => Palette.warning,
    LogLevel.error || LogLevel.fatal => Palette.danger,
  };

  bool get _hasDetails {
    final e = widget.entry;
    return (e.data?.isNotEmpty ?? false) || e.error != null || e.stack != null;
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final color = _levelColor(e.level);
    final details = [
      if (e.data?.isNotEmpty ?? false) const JsonEncoder.withIndent('  ').convert(e.data),
      ?e.error,
      ?e.stack,
    ].join('\n');
    return InkWell(
      onTap: _hasDetails ? () => setState(() => _open = !_open) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Space.touch),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    _clock.format(e.time.toLocal()),
                    style: TextStyles.secondary.merge(TextStyles.tabular),
                  ),
                  const SizedBox(width: Space.s),
                  Text(e.level.name.toUpperCase(), style: TextStyles.label.copyWith(color: color)),
                  const SizedBox(width: Space.s),
                  Expanded(
                    child: Text(
                      e.tag,
                      style: TextStyles.secondary,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (e.ref != null)
                    SelectableText(
                      e.ref!,
                      style: TextStyles.label.copyWith(color: Palette.brickLight),
                    ),
                  if (_hasDetails) ...[
                    const SizedBox(width: Space.xs),
                    Icon(
                      _open ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                      size: 16,
                      color: Palette.text2,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                e.msg,
                style: TextStyles.body,
                maxLines: _open ? null : 2,
                overflow: _open ? null : TextOverflow.ellipsis,
              ),
              if (_open && details.isNotEmpty) ...[
                const SizedBox(height: Space.s),
                SelectableText(details, style: TextStyles.secondary.merge(TextStyles.tabular)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
