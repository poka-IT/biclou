import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../data/account/models/defect.dart';
import '../../data/stations/bike.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/ride.dart';
import '../../state/ride_rating.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/failure_view.dart';

/// What the user picked in a [DefectPicker].
final class DefectChoice {
  const DefectChoice({this.group, this.type, this.comment = '', this.blockBike = false});

  final DefectTypeGroup? group;
  final DefectType? type;
  final String comment;
  final bool blockBike;

  /// A reason is chosen, and its comment typed when mandatory (the official
  /// app keeps "Valider" disabled until then, docs/api.md §6.4).
  bool get isComplete => type != null && (!type!.isCommentMandatory || comment.trim().isNotEmpty);

  DefectChoice copyWith({
    DefectTypeGroup? group,
    DefectType? type,
    bool clearType = false,
    String? comment,
    bool? blockBike,
  }) => DefectChoice(
    group: group ?? this.group,
    type: clearType ? null : type ?? this.type,
    comment: comment ?? this.comment,
    blockBike: blockBike ?? this.blockBike,
  );
}

/// "Je déconseille": a group, a reason, a comment, and the request to take
/// the bike out of service. The groups come from the contract
/// (`defect-type-groups`); electric-only groups are hidden for a
/// mechanical bike (docs/api.md §6.4).
class DefectPicker extends ConsumerWidget {
  const DefectPicker({
    super.key,
    required this.contract,
    required this.electric,
    required this.value,
    required this.onChanged,
  });

  final String contract;
  final bool electric;
  final DefectChoice value;
  final ValueChanged<DefectChoice> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final async = ref.watch(rideDefectGroupsProvider(contract));
    final all = async.value;
    if (all == null) {
      if (async.hasError) {
        return FailureBanner(
          failure: AppFailure.from(async.error!),
          onRetry: () => ref.invalidate(rideDefectGroupsProvider(contract)),
        );
      }
      return const Padding(
        padding: EdgeInsets.all(Space.l),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final groups = DefectTypeGroup.forBike(all, electric: electric);
    final group = value.group;
    final type = value.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l.ratingWhatGroup, style: TextStyles.bodyStrong),
        const SizedBox(height: Space.s),
        Wrap(
          spacing: Space.s,
          runSpacing: Space.s,
          children: [
            for (final g in groups)
              ChoicePill(
                label: g.name,
                selected: g.id == group?.id,
                onTap: () => onChanged(value.copyWith(group: g, clearType: true)),
              ),
          ],
        ),
        if (group != null) ...[
          const SizedBox(height: Space.l),
          Text(l.ratingWhatType, style: TextStyles.bodyStrong),
          const SizedBox(height: Space.s),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              for (final t in group.types)
                ChoicePill(
                  label: t.label,
                  selected: t.id == type?.id,
                  onTap: () => onChanged(value.copyWith(type: t)),
                ),
            ],
          ),
        ],
        if (type != null) ...[
          const SizedBox(height: Space.l),
          TextFormField(
            initialValue: value.comment,
            minLines: 1,
            maxLines: 4,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l.ratingComment,
              helperText: type.isCommentMandatory ? l.ratingCommentRequired : null,
            ),
            onChanged: (v) => onChanged(value.copyWith(comment: v)),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: value.blockBike,
            onChanged: (v) => onChanged(value.copyWith(blockBike: v)),
            title: Text(l.ratingBlockBike, style: TextStyles.body),
            subtitle: Text(l.ratingBlockBikeHint, style: TextStyles.secondary),
          ),
        ],
      ],
    );
  }
}

/// A selectable pill of text, 44 pt high.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? Palette.brick : Palette.field,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Space.touch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.l),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: selected ? Palette.ink : Palette.text2),
                    const SizedBox(width: Space.s),
                  ],
                  Text(
                    label,
                    style: TextStyles.body.copyWith(color: selected ? Palette.ink : Palette.text),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet reporting a problem on a docked bike, before unlocking it:
/// `CREATE_BIKE_DEFECT` alone, no rating (there is no trip).
class DefectReportSheet extends ConsumerStatefulWidget {
  const DefectReportSheet({super.key, required this.contract, required this.bike});

  final String contract;
  final Bike bike;

  @override
  ConsumerState<DefectReportSheet> createState() => _DefectReportSheetState();
}

class _DefectReportSheetState extends ConsumerState<DefectReportSheet> {
  var _choice = const DefectChoice();

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final provider = ratingControllerProvider(defectReportKey(widget.bike.number));
    final flow = ref.watch(provider);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          Space.page,
          Space.l,
          Space.page,
          Space.l + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.ratingReportTitle, style: TextStyles.section),
              const SizedBox(height: Space.xs),
              Text(l.bikeNumber(widget.bike.number), style: TextStyles.secondary),
              const SizedBox(height: Space.l),
              switch (flow) {
                RatingSent() => _Done(
                  icon: LucideIcons.circleCheck,
                  color: Palette.success,
                  text: l.ratingDefectThanks,
                ),
                RatingUncertain() => _Done(
                  icon: LucideIcons.hourglass,
                  color: Palette.warning,
                  text: l.ratingDefectUncertain,
                ),
                _ => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DefectPicker(
                      contract: widget.contract,
                      electric: widget.bike.isElectric,
                      value: _choice,
                      onChanged: (c) => setState(() => _choice = c),
                    ),
                    if (flow case RatingFailed(:final failure)) ...[
                      const SizedBox(height: Space.m),
                      FailureBanner(failure: failure),
                    ],
                    const SizedBox(height: Space.l),
                    FilledButton(
                      onPressed: flow is RatingSending || !_choice.isComplete
                          ? null
                          : () => ref
                                .read(provider.notifier)
                                .reportDefect(
                                  widget.bike.number,
                                  type: _choice.type!,
                                  comment: _choice.comment,
                                  blockBike: _choice.blockBike,
                                ),
                      child: flow is RatingSending
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5),
                            )
                          : Text(l.ratingReportSend),
                    ),
                  ],
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.l),
    child: Row(
      children: [
        Icon(icon, color: color),
        const SizedBox(width: Space.m),
        Expanded(
          child: Semantics(liveRegion: true, child: Text(text, style: TextStyles.body)),
        ),
      ],
    ),
  );
}
