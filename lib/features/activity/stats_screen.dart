import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/account/models/stats.dart';
import '../../domain/stats.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/activity.dart';
import '../../state/city.dart';
import '../../state/session.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart' show AppCard;
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';
import 'widgets.dart';

/// Statistics by week, month or year (mockup "Statistiques"). Every figure
/// comes from `GET /stats`, except the straight-line distance, computed
/// here and labelled as such.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key, required this.contract});

  final String contract;

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  StatsPeriod _period = StatsPeriod.year;
  late StatsWindow _window = StatsWindow.at(_period, clock.now());

  void _setPeriod(StatsPeriod p) => setState(() {
    _period = p;
    _window = StatsWindow.at(p, clock.now());
  });

  void _shift(int n) => setState(() => _window = _window.shift(n));

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final signedIn = ref.watch(accountKeyProvider) != null;
    final contract = ref.watch(currentContractProvider);
    final brand = contract?.displayName ?? widget.contract;
    final header = ScreenHeader(
      title: l.statsTitle,
      onLeading: context.pop,
      leadingIcon: LucideIcons.chevronLeft,
      leadingTooltip: MaterialLocalizations.of(context).backButtonTooltip,
    );
    if (!signedIn) {
      return Scaffold(
        body: SafeArea(
          child: ListView(
            children: [
              header,
              SignInRequired(brand: brand),
            ],
          ),
        ),
      );
    }
    final key = (period: _period, at: _window.start);
    final summary = ref.watch(statsSummaryProvider(key));
    final distance = ref.watch(statsDistanceProvider(key));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: Space.xxxl),
          children: [
            header,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.page),
              child: SegmentedPills<StatsPeriod>(
                segments: [
                  (StatsPeriod.week, l.statsWeek),
                  (StatsPeriod.month, l.statsMonth),
                  (StatsPeriod.year, l.statsYear),
                ],
                selected: _period,
                onChanged: _setPeriod,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: Space.m),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _shift(-1),
                    tooltip: l.statsPrevious,
                    icon: const Icon(LucideIcons.chevronLeft),
                  ),
                  Expanded(
                    child: Text(
                      _windowLabel(l, _window),
                      textAlign: TextAlign.center,
                      style: TextStyles.section.merge(TextStyles.tabular),
                    ),
                  ),
                  IconButton(
                    onPressed: _window.hasNext(clock.now()) ? () => _shift(1) : null,
                    tooltip: l.statsNext,
                    icon: const Icon(LucideIcons.chevronRight),
                  ),
                ],
              ),
            ),
            switch (summary) {
              AsyncValue(hasValue: true, :final value) =>
                value == null
                    ? SignInRequired(brand: brand)
                    : _StatsBody(summary: value, window: _window, distance: distance),
              AsyncValue(:final error?) => FailureView(
                failure: AppFailure.from(error, null, 'stats'),
                brand: brand,
                onRetry: () => ref.invalidate(statsSummaryProvider(key)),
              ),
              _ => const LoadingBlock(),
            },
          ],
        ),
      ),
    );
  }

  static String _windowLabel(L10n l, StatsWindow w) => switch (w.period) {
    StatsPeriod.week => l.statsWeekOf(Fmt.dayShort(w.start)),
    StatsPeriod.month => DateFormat('MMMM y', 'fr').format(w.start),
    _ => '${w.start.year}',
  };
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({required this.summary, required this.window, required this.distance});

  final StatsSummary summary;
  final StatsWindow window;
  final StraightLine? distance;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final tiles = <Widget>[
      if (summary.averageMinutes != null)
        _Tile(
          icon: LucideIcons.clock,
          value: Fmt.duration(Duration(minutes: summary.averageMinutes!)),
          caption: l.statsAverage,
        ),
      if (summary.minutes != null)
        _Tile(
          icon: LucideIcons.clock,
          value: Fmt.duration(Duration(minutes: summary.minutes!.round())),
          caption: l.statsTotalTime,
        ),
      if (distance != null && distance!.counted > 0)
        _Tile(
          icon: LucideIcons.route,
          value: Fmt.distance(distance!.metres),
          caption: l.statsDistance,
          note: l.statsDistanceCount(distance!.counted, summary.trips.round()),
        ),
      if (summary.points != null)
        _Tile(
          icon: LucideIcons.star,
          iconColor: Palette.electric,
          value: l.statsPointsValue(summary.points!.round()),
          caption: l.statsPoints,
        ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: Space.s,
                  runSpacing: Space.s,
                  children: [
                    Text(Fmt.number(summary.trips), style: TextStyles.figure),
                    Text(
                      l.statsTrips(summary.trips.round()),
                      style: TextStyles.body.copyWith(color: Palette.text2),
                    ),
                    if (summary.mechanical != null)
                      _Legend(
                        color: Palette.mechanical,
                        text: l.statsMechanical(summary.mechanical!.round()),
                      ),
                    if (summary.electric != null)
                      _Legend(
                        color: Palette.electric,
                        text: l.statsElectric(summary.electric!.round()),
                      ),
                  ],
                ),
                const SizedBox(height: Space.xl),
                if (summary.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: Space.xl),
                    child: Text(
                      l.statsEmpty,
                      style: TextStyles.secondary,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  _BarChart(summary: summary, window: window),
              ],
            ),
          ),
          if (tiles.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: Space.m,
              crossAxisSpacing: Space.m,
              childAspectRatio: 1.25,
              children: tiles,
            ),
          ],
          const SizedBox(height: Space.l),
          Text(l.statsSourceNote, style: TextStyles.secondary),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: Space.xs),
      Text(text, style: TextStyles.secondary),
    ],
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.value,
    required this.caption,
    this.note,
    this.iconColor,
  });

  final IconData icon;
  final String value;
  final String caption;
  final String? note;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: iconColor ?? Palette.text2),
        const Spacer(),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: TextStyles.figureSmall),
        ),
        const SizedBox(height: Space.xs),
        Text(caption, style: TextStyles.secondary, maxLines: 2, overflow: TextOverflow.ellipsis),
        if (note != null)
          Text(
            note!,
            style: TextStyles.secondary.copyWith(color: Palette.muted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    ),
  );
}

/// Stacked bars: mechanical at the bottom, electric above, and the part
/// of the total that no split series explains on top.
class _BarChart extends StatelessWidget {
  const _BarChart({required this.summary, required this.window});

  final StatsSummary summary;
  final StatsWindow window;

  static const _height = 160.0;

  String _label(int i) => switch (window.period) {
    StatsPeriod.week => DateFormat(
      'EEEEE',
      'fr',
    ).format(DateTime(window.start.year, window.start.month, window.start.day + i)),
    StatsPeriod.year => DateFormat('MMMMM', 'fr').format(DateTime(window.start.year, i + 1)),
    _ => (i + 1 == 1 || (i + 1) % 5 == 0) ? '${i + 1}' : '',
  };

  @override
  Widget build(BuildContext context) {
    final max = summary.maxBar;
    final bars = summary.bars;
    final dense = bars.length > 12;
    return ExcludeSemantics(
      child: Column(
        children: [
          SizedBox(
            height: _height + 18,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final b in bars)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: dense ? 1 : 3),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (!dense && b.total > 0)
                            Text(
                              Fmt.number(b.total),
                              style: TextStyles.secondary.copyWith(fontSize: 11),
                            ),
                          _segment(b.total - b.mechanical - b.electric, max, Palette.relief),
                          _segment(b.electric, max, Palette.electric),
                          _segment(b.mechanical, max, Palette.mechanical),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: Palette.field),
          const SizedBox(height: Space.xs),
          Row(
            children: [
              for (var i = 0; i < bars.length; i++)
                Expanded(
                  child: Text(
                    _label(i),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    style: TextStyles.secondary.copyWith(fontSize: 11),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _segment(num value, num max, Color color) {
    if (value <= 0 || max <= 0) return const SizedBox.shrink();
    return Container(
      height: _height * value / max,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
    );
  }
}
