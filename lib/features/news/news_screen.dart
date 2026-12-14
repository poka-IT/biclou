import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../core/log/log.dart';
import '../../data/account/models/content.dart';
import '../../domain/closings.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/city.dart';
import '../../state/news.dart';
import '../../state/services.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/http_image.dart';
import '../../ui/widgets/layout.dart';

/// Station closings (in force, then announced) and, when the contract
/// publishes it, the service's news feed.
class NewsScreen extends ConsumerWidget {
  const NewsScreen({super.key, required this.contract});

  final String contract;

  Future<void> _refresh(WidgetRef ref, bool newsEnabled) async {
    log.i('news', 'manual refresh');
    try {
      await Future.wait<Object>([
        ref.refresh(stationEventsProvider(contract).future),
        if (newsEnabled) ref.refresh(newsFeedProvider(contract).future),
      ]);
    } catch (_) {
      // Each section shows its own failure, with its reference.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final c = ref.watch(currentContractProvider);
    final newsEnabled = c?.newsEnabled ?? false;
    final brand = c?.displayName;
    final closings = ref.watch(closingsProvider(contract));

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => _refresh(ref, newsEnabled),
          child: ListView(
            padding: EdgeInsets.only(bottom: Space.xxl + MediaQuery.paddingOf(context).bottom),
            children: [
              ScreenHeader(
                title: l.newsTitle,
                onLeading: () => context.canPop() ? context.pop() : context.go('/map'),
                leadingTooltip: l.close,
              ),
              ..._closings(
                l,
                closings,
                brand,
                () => ref.invalidate(stationEventsProvider(contract)),
              ),
              if (newsEnabled) _NewsSection(contract: contract, brand: brand),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _closings(L10n l, AsyncValue<Closings> async, String? brand, VoidCallback retry) {
    final value = async.value;
    if (value == null) {
      return [
        SectionLabel(l.newsActive),
        if (async.hasError)
          _Padded(
            FailureBanner(failure: AppFailure.from(async.error!), brand: brand, onRetry: retry),
          )
        else
          const _Spinner(),
      ];
    }
    return [
      if (async.hasError && !async.isLoading)
        _Padded(
          FailureBanner(failure: AppFailure.from(async.error!), brand: brand, onRetry: retry),
        ),
      SectionLabel(l.newsActive),
      if (value.active.isEmpty)
        _Padded(Text(l.newsNoClosings, style: TextStyles.body.copyWith(color: Palette.text2)))
      else
        for (final c in value.active) _Padded(_ClosingCard(closing: c, active: true)),
      if (value.upcoming.isNotEmpty) ...[
        SectionLabel(l.newsUpcoming),
        for (final c in value.upcoming) _Padded(_ClosingCard(closing: c, active: false)),
      ],
    ];
  }
}

class _Padded extends StatelessWidget {
  const _Padded(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.m), child: child);
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(Space.xxl),
    child: Center(child: CircularProgressIndicator()),
  );
}

/// One station event: what, where, when.
class _ClosingCard extends StatelessWidget {
  const _ClosingCard({required this.closing, required this.active});

  final Closing closing;
  final bool active;

  String _date(L10n l, DateTime d) => l.newsDateTime(Fmt.dayShort(d), Fmt.time(d));

  String _period(L10n l, ContractEvent e) {
    final start = e.startDate;
    final end = e.endDate;
    if (active) {
      if (end != null) return l.newsUntil(_date(l, end));
      return start == null ? l.newsOpenEnded : l.newsSince(_date(l, start));
    }
    if (start != null && end != null) return l.newsPeriod(_date(l, start), _date(l, end));
    return start == null ? l.newsOpenEnded : l.newsFrom(_date(l, start));
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final e = closing.event;
    final content = e.contentFor('fr');
    final (icon, nature) = switch (e.nature) {
      EventNature.works => (LucideIcons.construction, l.newsWorks),
      EventNature.deterioration => (LucideIcons.triangleAlert, l.newsDamage),
      EventNature.unknown => (LucideIcons.circleX, l.newsClosing),
    };
    final title = content?.title?.trim();
    final description = plainText(content?.description);
    final color = active ? Palette.danger : Palette.warning;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(Radii.tile),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title == null || title.isEmpty ? nature : title,
                      style: TextStyles.rowTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(_period(l, e), style: TextStyles.secondary),
                  ],
                ),
              ),
              if (e.highPriority) ...[
                const SizedBox(width: Space.s),
                StateChip(l.newsUrgent, tone: ChipTone.danger),
              ],
            ],
          ),
          if (closing.stations.isNotEmpty) ...[
            const SizedBox(height: Space.m),
            Text(
              l.newsStations(closing.stations.length, closing.stations.join(', ')),
              style: TextStyles.bodyStrong,
            ),
          ],
          if (description != null) ...[
            const SizedBox(height: Space.s),
            Text(description, style: TextStyles.body.copyWith(color: Palette.text2)),
          ],
        ],
      ),
    );
  }
}

class _NewsSection extends ConsumerWidget {
  const _NewsSection({required this.contract, required this.brand});

  final String contract;
  final String? brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final news = ref.watch(newsFeedProvider(contract));
    final items = news.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l.newsFeed),
        if (news.hasError && !news.isLoading)
          _Padded(
            FailureBanner(
              failure: AppFailure.from(news.error!),
              brand: brand,
              onRetry: () => ref.invalidate(newsFeedProvider(contract)),
            ),
          ),
        if (items == null && !news.hasError)
          const _Spinner()
        else if (items != null && items.isEmpty)
          _Padded(Text(l.newsNoNews, style: TextStyles.body.copyWith(color: Palette.text2)))
        else if (items != null)
          for (final item in items) _Padded(_NewsCard(item: item)),
      ],
    );
  }
}

class _NewsCard extends ConsumerWidget {
  const _NewsCard({required this.item});

  final NewsItem item;

  Future<void> _open(String link) async {
    final uri = Uri.tryParse(link);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      log.i('news', ok ? 'link opened' : 'link not opened', {'host': uri.host});
    } catch (e) {
      log.w('news', 'cannot open link', data: {'host': uri.host}, error: e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final description = plainText(item.description);
    final link = item.link;
    final image = item.imageUrl;
    final picture = image != null && image.startsWith('https://') ? Uri.tryParse(image) : null;
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: link == null ? null : () => _open(link),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (picture != null)
            AspectRatio(
              aspectRatio: 2,
              child: Image(
                image: HttpImage(picture, ref.watch(webClientProvider)),
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => ColoredBox(color: Palette.field),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.publishedAt != null) ...[
                  Text(Fmt.day(item.publishedAt!), style: TextStyles.secondary),
                  const SizedBox(height: Space.xs),
                ],
                Text(item.title, style: TextStyles.rowTitle),
                if (description != null) ...[
                  const SizedBox(height: Space.s),
                  Text(
                    description,
                    style: TextStyles.body.copyWith(color: Palette.text2),
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (link != null) ...[
                  const SizedBox(height: Space.m),
                  Row(
                    children: [
                      Text(
                        l.newsReadMore,
                        style: TextStyles.bodyStrong.copyWith(color: Palette.brickLight),
                      ),
                      const SizedBox(width: Space.xs),
                      Icon(LucideIcons.externalLink, size: 16, color: Palette.brickLight),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
