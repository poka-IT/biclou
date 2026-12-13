import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../data/account/models/content.dart';
import '../../domain/account_help.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account_help.dart';
import '../../state/city.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import 'links.dart';
import 'widgets.dart';

/// FAQ topics of the help screen, in the order shown.
const helpTopics = [
  FaqTopic.ride,
  FaqTopic.subscriptions,
  FaqTopic.payment,
  FaqTopic.rewards,
  FaqTopic.service,
];

String helpTopicLabel(L10n l, FaqTopic t) => switch (t) {
  FaqTopic.ride => l.helpTopicRide,
  FaqTopic.subscriptions => l.helpTopicSubscriptions,
  FaqTopic.payment => l.helpTopicPayment,
  FaqTopic.service => l.helpTopicService,
  FaqTopic.rewards => l.helpTopicRewards,
  FaqTopic.parking => l.helpTopicParking,
};

IconData _topicIcon(FaqTopic t) => switch (t) {
  FaqTopic.ride => LucideIcons.bike,
  FaqTopic.subscriptions => LucideIcons.ticket,
  FaqTopic.payment => LucideIcons.euro,
  FaqTopic.service => LucideIcons.info,
  FaqTopic.rewards => LucideIcons.star,
  FaqTopic.parking => LucideIcons.squareParking,
};

/// Help (mockup 13): search across the FAQ, contacts of the contract
/// (mail, phone, message form), topics, terms and diagnostics.
class HelpScreen extends ConsumerStatefulWidget {
  const HelpScreen({super.key});

  @override
  ConsumerState<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends ConsumerState<HelpScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    final mail = contract?.supportMail;
    final phone = contract?.supportPhone;
    return AccountPage(
      title: l.helpTitle,
      children: [
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l.helpSearch,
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
        const SizedBox(height: Space.l),
        if (_query.trim().isNotEmpty && contract != null)
          _SearchResults(contract: contract.name, query: _query)
        else ...[
          Row(
            children: [
              if (mail != null && mail.isNotEmpty)
                _ContactButton(
                  icon: LucideIcons.mail,
                  label: l.helpContactEmail,
                  onTap: () => openExternal(context, mailUri(mail)),
                ),
              if (phone != null && phone.isNotEmpty)
                _ContactButton(
                  icon: LucideIcons.phone,
                  label: l.helpContactPhone,
                  onTap: () => openExternal(context, phoneUri(phone)),
                ),
              if (contract?.supportsAccounts ?? false)
                _ContactButton(
                  icon: LucideIcons.messageSquare,
                  label: l.helpContactWrite,
                  onTap: () => context.push('/account/help/contact'),
                ),
            ],
          ),
          AccountSection(l.helpTopicsTitle),
          LayoutBuilder(
            builder: (context, box) {
              final width = (box.maxWidth - Space.m) / 2;
              return Wrap(
                spacing: Space.m,
                runSpacing: Space.m,
                children: [
                  for (final t in helpTopics)
                    SizedBox(
                      width: width,
                      child: _TopicButton(
                        icon: _topicIcon(t),
                        label: helpTopicLabel(l, t),
                        onTap: () => context.push('/account/help/faq/${t.api}'),
                      ),
                    ),
                ],
              );
            },
          ),
          AccountSection(l.helpMore),
          InfoList(
            children: [
              MenuRow(
                icon: LucideIcons.fileText,
                title: l.helpTerms,
                onTap: () => context.push('/account/help/terms'),
              ),
              MenuRow(
                icon: LucideIcons.activity,
                title: l.helpDiagnostics,
                subtitle: l.helpDiagnosticsHint,
                onTap: () => context.push('/account/diagnostics'),
              ),
              MenuRow(
                key: const Key('help.privacy'),
                icon: LucideIcons.shieldCheck,
                title: l.helpPrivacy,
                trailing: Icon(LucideIcons.externalLink, size: 18, color: Palette.text2),
                onTap: () => openExternal(context, privacyPolicyUrl),
              ),
              MenuRow(
                key: const Key('help.site'),
                icon: LucideIcons.globe,
                title: l.helpBiclouSite,
                trailing: Icon(LucideIcons.externalLink, size: 18, color: Palette.text2),
                onTap: () => openExternal(context, biclouSiteUrl),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ContactButton extends StatelessWidget {
  const _ContactButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      borderRadius: BorderRadius.circular(Radii.tile),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: Palette.brickLight),
            const SizedBox(height: Space.s),
            Text(label, style: TextStyles.bodyStrong),
          ],
        ),
      ),
    ),
  );
}

class _TopicButton extends StatelessWidget {
  const _TopicButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Palette.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.card),
      side: BorderSide(color: Palette.field),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
          child: Row(
            children: [
              Icon(icon, size: 20, color: Palette.text2),
              const SizedBox(width: Space.m),
              Expanded(child: Text(label, style: TextStyles.body.copyWith(fontSize: 16))),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Matches across every help topic, loaded on the first search.
class _SearchResults extends ConsumerWidget {
  const _SearchResults({required this.contract, required this.query});

  final String contract;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final topics = [
      for (final t in helpTopics) ref.watch(faqTopicProvider((contract: contract, topic: t))),
    ];
    final all = [for (final t in topics) ...?t.value];
    final loading = topics.any((t) => t.isLoading);
    final failed = topics.where((t) => t.hasError && !t.hasValue).firstOrNull;
    final found = searchFaqs(all, query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (found.isNotEmpty) FaqList(faqs: found),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(Space.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (!loading && found.isEmpty)
          Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Text(
              l.helpSearchNone(query.trim()),
              style: TextStyles.body.copyWith(color: Palette.text2),
            ),
          ),
        if (failed != null) ...[
          const SizedBox(height: Space.m),
          FailureBanner(
            failure: AppFailure.from(failed.error!),
            onRetry: () {
              for (final t in helpTopics) {
                ref.invalidate(faqTopicProvider((contract: contract, topic: t)));
              }
            },
          ),
        ],
      ],
    );
  }
}

/// Questions that unfold into their answers.
class FaqList extends StatelessWidget {
  const FaqList({super.key, required this.faqs});

  final List<Faq> faqs;

  @override
  Widget build(BuildContext context) => InfoList(
    children: [
      for (final f in faqs)
        if (f.entryFor('fr') case final entry?)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              // A plain key: a PageStorageKey here would store the tile's
              // bool where the answer's scrollable reads its offset.
              key: ValueKey('faq.${f.id}'),
              tilePadding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
              childrenPadding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.l),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              iconColor: Palette.text2,
              collapsedIconColor: Palette.text2,
              title: Text(entry.question, style: TextStyles.body.copyWith(fontSize: 16)),
              children: [
                SelectableText(
                  entry.response,
                  style: TextStyles.body.copyWith(color: Palette.text2),
                ),
              ],
            ),
          ),
    ],
  );
}

/// The questions of one topic.
class FaqScreen extends ConsumerWidget {
  const FaqScreen({super.key, required this.topic});

  final FaqTopic topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    if (contract == null) return AccountPage(title: helpTopicLabel(l, topic), children: const []);
    final key = (contract: contract.name, topic: topic);
    final faqs = ref.watch(faqTopicProvider(key));
    return AccountPage(
      title: helpTopicLabel(l, topic),
      children: [
        switch (faqs) {
          AsyncValue(value: final list?) when list.isEmpty => EmptyState(
            icon: LucideIcons.circleHelp,
            title: l.helpFaqEmpty,
          ),
          AsyncValue(value: final list?) => FaqList(faqs: list),
          AsyncValue(:final error?) => FailureView(
            failure: AppFailure.from(error),
            brand: contract.displayName,
            onRetry: () => ref.invalidate(faqTopicProvider(key)),
          ),
          _ => const Padding(
            padding: EdgeInsets.all(Space.xxxl),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
      ],
    );
  }
}
