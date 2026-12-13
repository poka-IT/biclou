import 'package:material_ui/material_ui.dart';

import '../../domain/activity.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';

/// The pill-shaped segmented control of the mockup (Trajets / Factures,
/// Semaine / Mois / Année).
class SegmentedPills<T> extends StatelessWidget {
  const SegmentedPills({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Space.xs),
      decoration: BoxDecoration(
        color: Palette.card,
        borderRadius: BorderRadius.circular(Radii.action),
        border: Border.all(color: Palette.field),
      ),
      child: Row(
        children: [
          for (final (value, label) in segments)
            Expanded(
              child: Semantics(
                selected: value == selected,
                button: true,
                child: Material(
                  color: value == selected ? Palette.fieldHigh : Colors.transparent,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onChanged(value),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: Space.touch),
                      child: Center(
                        child: Text(
                          label,
                          style: TextStyles.body.copyWith(
                            color: value == selected ? Palette.text : Palette.text2,
                            fontWeight: value == selected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The chip of a charge state; nothing for an unknown state.
class ChargeChip extends StatelessWidget {
  const ChargeChip(this.state, {super.key});

  final ChargeState state;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return switch (state) {
      ChargeState.paid => StateChip(l.activityChipPaid, tone: ChipTone.success),
      ChargeState.toPay => StateChip(l.activityChipToPay, tone: ChipTone.warning),
      ChargeState.inReview => StateChip(l.activityChipInReview, tone: ChipTone.info),
      ChargeState.included => StateChip(l.activityChipIncluded),
      ChargeState.unknown => const SizedBox.shrink(),
    };
  }
}

/// A small square icon tile (trip rows, invoice rows).
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: Space.touch,
    height: Space.touch,
    decoration: BoxDecoration(
      color: Palette.field,
      borderRadius: BorderRadius.circular(Radii.tile),
    ),
    child: Icon(icon, size: 22, color: color),
  );
}

/// A centred spinner for a section that loads.
class LoadingBlock extends StatelessWidget {
  const LoadingBlock({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(Space.xxxl),
    child: Center(child: CircularProgressIndicator()),
  );
}
