import 'package:collection/collection.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../data/account/models/offer.dart';
import '../../data/account/models/payment.dart';
import '../../data/account/models/subscription.dart';
import '../../domain/offers.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';

/// A calendar date of the API (validity bounds are UTC midnights): printed
/// from its own fields, never shifted to the device's zone.
String apiDay(DateTime d) => DateFormat('d MMM y', 'fr').format(d);

String offerPrice(L10n l, Offer o, String currency) {
  final price = Fmt.money(o.price, currency: currency);
  return switch (priceUnit(o)) {
    PriceUnit.perMonth => l.offersPricePerMonth(price),
    PriceUnit.perTicket => l.offersPricePerTicket(price),
    PriceUnit.once => price,
  };
}

String statusText(L10n l, SubscriptionStatus s) => switch (s) {
  SubscriptionStatus.badgeWaitingAssociation ||
  SubscriptionStatus.badgeWaitingMandatoryAssociation => l.offersStatusBadgeWaiting,
  SubscriptionStatus.badgeTemporaryAssociated => l.offersStatusBadgeTemporary,
  SubscriptionStatus.notValidYet => l.offersStatusNotValidYet,
  SubscriptionStatus.incompleteFile => l.offersStatusIncompleteFile,
  SubscriptionStatus.addressEmpty => l.offersStatusAddressEmpty,
  SubscriptionStatus.badgeOrderInProgress => l.offersStatusBadgeOrder,
  SubscriptionStatus.expired => l.offersStatusExpired,
  SubscriptionStatus.closed => l.offersStatusClosed,
  SubscriptionStatus.unknown => l.offersStatusOther,
};

String eligibilityText(L10n l, OfferEligibility e) => switch (e.detail) {
  EligibilityDetail.alreadyValidSubscription => l.offersIneligibleAlready,
  EligibilityDetail.offerAgeInvalid => l.offersIneligibleAge,
  EligibilityDetail.batterySubscriptionIneligible => l.offersIneligibleBattery,
  EligibilityDetail.eligible || EligibilityDetail.unknown => l.offersIneligibleOther,
};

String planTitle(L10n l, PlanView p) => p.offer?.title ?? l.offersPlanUnknown;

/// "Votre formule": the plan, its state, how much of its period is left.
class PlanCard extends StatelessWidget {
  const PlanCard({super.key, required this.plan});

  final PlanView plan;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final sub = plan.subscription;
    final badge = plan.offer?.badges.firstWhereOrNull((b) => b.id == sub.badgeId)?.name;
    final subtitle = [
      if (badge != null && badge.trim().isNotEmpty) badge.trim(),
      if (sub.displayRef != null) l.offersContractRef(sub.displayRef!),
    ].join(' · ');
    final perk = plainText(plan.offer?.shortDescription);
    final (chip, tone) = switch (plan.state) {
      PlanState.active => (l.offersPlanActive, ChipTone.success),
      PlanState.upcoming => (l.offersPlanUpcoming, ChipTone.info),
      PlanState.blocked => (l.offersPlanBlocked, ChipTone.danger),
      PlanState.ended => (l.offersPlanEnded, ChipTone.neutral),
    };
    return AppCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(l.offersYourPlan.toUpperCase(), style: TextStyles.label)),
              StateChip(chip, tone: tone),
            ],
          ),
          const SizedBox(height: Space.s),
          Text(planTitle(l, plan), style: TextStyles.section),
          if (subtitle.isNotEmpty) Text(subtitle, style: TextStyles.secondary),
          if (plan.progress != null && plan.start != null && plan.end != null) ...[
            const SizedBox(height: Space.l),
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.action),
              child: LinearProgressIndicator(
                value: plan.progress,
                minHeight: 8,
                color: Palette.brick,
                backgroundColor: Palette.relief,
              ),
            ),
            const SizedBox(height: Space.s),
            Row(
              children: [
                Expanded(child: Text(apiDay(plan.start!), style: TextStyles.secondary)),
                Expanded(
                  child: Text(
                    apiDay(plan.end!),
                    textAlign: TextAlign.end,
                    style: TextStyles.secondary,
                  ),
                ),
              ],
            ),
            if (plan.daysLeft != null)
              Text(l.offersDaysLeft(plan.daysLeft!), style: TextStyles.bodyStrong),
          ],
          for (final s in plan.blockingStatuses) ...[
            const SizedBox(height: Space.s),
            Row(
              children: [
                const Icon(LucideIcons.circleAlert, size: 18, color: Palette.danger),
                const SizedBox(width: Space.s),
                Expanded(child: Text(statusText(l, s), style: TextStyles.body)),
              ],
            ),
          ],
          if (perk != null) ...[
            const Divider(height: Space.xxl, color: Palette.field),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.check, size: 18, color: Palette.success),
                const SizedBox(width: Space.m),
                Expanded(child: Text(perk, style: TextStyles.body)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// The registered card, masked, with its change button.
class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.info, required this.busy, required this.onChange});

  final PaymentMethodInfo? info;
  final bool busy;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final card = info;
    final valid = card != null && card.isValid;
    final last4 = card?.cardLast4;
    final expiry = card?.cardExpiration;
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 56,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Palette.relief,
              borderRadius: BorderRadius.circular(Radii.tile),
            ),
            child: Text(l.offersCardLabel, style: TextStyles.bodyStrong.copyWith(fontSize: 13)),
          ),
          const SizedBox(width: Space.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  valid && last4 != null
                      ? l.offersCardMasked(last4)
                      // A valid method without card number: a SEPA mandate, a partner.
                      : valid
                      ? l.offersCardOther
                      : (card?.maskedCardNumber == null ? l.offersCardNone : l.offersCardInvalid),
                  style: TextStyles.rowTitle.merge(TextStyles.tabular),
                ),
                if (valid && expiry != null)
                  Text(
                    l.offersCardExpires(DateFormat('dd/MM/y', 'fr').format(expiry)),
                    style: TextStyles.secondary,
                  ),
              ],
            ),
          ),
          if (busy)
            const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2))
          else
            TextButton(
              onPressed: onChange,
              child: Text(valid ? l.offersCardChange : l.offersCardAdd),
            ),
        ],
      ),
    );
  }
}

/// One offer of the list: title, price, summary, and a link to its detail.
class OfferCard extends StatelessWidget {
  const OfferCard({super.key, required this.entry, required this.currency, required this.onTap});

  final OfferEntry entry;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final o = entry.offer;
    final summary = plainText(o.shortDescription);
    final ineligible = entry.eligibility?.eligible == false && !entry.owned;
    return Material(
      color: Palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: entry.owned ? const BorderSide(color: Palette.brick) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(o.title ?? l.offersPlanUnknown, style: TextStyles.rowTitle)),
                  const SizedBox(width: Space.s),
                  if (entry.owned)
                    StateChip(l.offersYourOffer, tone: ChipTone.brick)
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.offersDetails,
                          style: TextStyles.bodyStrong.copyWith(color: Palette.brickLight),
                        ),
                        const Icon(LucideIcons.chevronRight, size: 18, color: Palette.brickLight),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Text(
                offerPrice(l, o, currency),
                style: TextStyles.figureSmall.copyWith(fontSize: 20),
              ),
              if (summary != null) ...[
                const SizedBox(height: Space.s),
                Text(
                  summary,
                  style: TextStyles.secondary,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (ineligible) ...[
                const SizedBox(height: Space.s),
                Text(
                  eligibilityText(l, entry.eligibility!),
                  style: TextStyles.secondary.copyWith(color: Palette.warning),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
