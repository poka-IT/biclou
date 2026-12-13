import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/account/models/trip.dart';
import '../../domain/ride.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/city.dart';
import '../../state/ride.dart';
import '../../state/ride_rating.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';
import 'defect_picker.dart';
import 'ride_widgets.dart';

/// "Vélo bien raccroché" (mockup 06): the summary of [tripId] once the
/// history has it, then the rating of the bike (docs/api.md §6.3, §6.4).
class RideEndScreen extends ConsumerWidget {
  const RideEndScreen({super.key, required this.contract, required this.tripId});

  final String contract;
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final brand = ref.watch(currentContractProvider)?.displayName ?? '';
    final signedIn = ref.watch(accountApiProvider) != null;
    final lookup = ref.watch(endedTripProvider(tripId));
    final value = lookup.value;
    final Widget body;
    if (!signedIn) {
      body = SignInRequired(brand: brand);
    } else if (value?.trip case final trip?) {
      body = _Summary(contract: contract, trip: trip);
    } else if (value == null && lookup.hasError) {
      body = FailureView(
        failure: AppFailure.from(lookup.error!),
        brand: brand,
        onRetry: () => ref.invalidate(endedTripProvider(tripId)),
      );
    } else {
      final givenUp = value?.givenUp ?? false;
      body = SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: Space.page),
        child: StatusPanel(
          icon: LucideIcons.circleCheck,
          color: Palette.success,
          title: l.rideEndTitle,
          body: givenUp ? l.rideEndGivenUp : l.rideEndWaiting,
          children: [
            const SizedBox(height: Space.xl),
            if (givenUp)
              FilledButton(onPressed: () => context.go('/activity'), child: Text(l.rideEndReceipt))
            else
              const LinearProgressIndicator(),
          ],
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: l.rideEndTitle,
              onLeading: () => context.go('/'),
              leadingTooltip: l.close,
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.contract, required this.trip});

  final String contract;
  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final currency = ref.watch(currentContractProvider)?.currency ?? 'EUR';
    final flow = ref.watch(ratingControllerProvider(trip.id));
    final ended = trip.endedAt;
    final station =
        trip.endStationName ?? (trip.endStation == null ? '' : l.stationNumber(trip.endStation!));
    final cost = trip.chargedAmount;
    final earned = trip.rewardsEarned ?? 0;
    final showRating = canRate(trip, clock.now()) || flow is! RatingIdle;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xl),
      children: [
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Palette.success.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.circleCheck, color: Palette.success, size: 28),
            ),
            const SizedBox(width: Space.l),
            if (ended != null)
              Expanded(
                child: Text(
                  trip.endStand == null
                      ? l.rideEndWhereNoStand(station, Fmt.time(ended))
                      : l.rideEndWhere(
                          station,
                          trip.endStand!.toString().padLeft(2, '0'),
                          Fmt.time(ended),
                        ),
                  style: TextStyles.body.copyWith(color: Palette.text2),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xl),
        Wrap(
          spacing: Space.xxl,
          runSpacing: Space.l,
          children: [
            if (trip.durationMinutes != null)
              Figure(value: l.rideEndMinutes(trip.durationMinutes!), caption: l.rideEndDuration),
            if (cost != null)
              Figure(
                value: Fmt.money(cost, currency: currency),
                caption: l.rideEndCost,
              ),
            if (earned > 0)
              Figure(value: '+$earned', caption: l.rideEndPoints, color: Palette.electric),
          ],
        ),
        const SizedBox(height: Space.s),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go('/activity'),
            icon: const Icon(LucideIcons.receipt, size: 18),
            label: Text(l.rideEndReceipt),
          ),
        ),
        if (showRating) ...[
          const SizedBox(height: Space.l),
          _RatingCard(contract: contract, trip: trip),
        ],
      ],
    );
  }
}

/// "Comment était le vélo ?": recommend, or discourage with a reason.
class _RatingCard extends ConsumerStatefulWidget {
  const _RatingCard({required this.contract, required this.trip});

  final String contract;
  final Trip trip;

  @override
  ConsumerState<_RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends ConsumerState<_RatingCard> {
  bool? _recommended;
  var _defect = const DefectChoice();

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final trip = widget.trip;
    final provider = ratingControllerProvider(trip.id);
    final flow = ref.watch(provider);
    final reward = ref.watch(rideRewardsRulesProvider(widget.contract)).value?.rateBikeReward;
    final brand = ref.watch(currentContractProvider)?.displayName;

    if (flow case RatingSent()) {
      return AppCard(
        child: Row(
          children: [
            const Icon(LucideIcons.circleCheck, color: Palette.success),
            const SizedBox(width: Space.m),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(l.ratingThanks, style: TextStyles.body),
              ),
            ),
          ],
        ),
      );
    }

    final sending = flow is RatingSending;
    final uncertain = flow is RatingUncertain;
    final defectSent = flow is RatingFailed && flow.defectSent;
    final ready = switch (_recommended) {
      true => true,
      false => defectSent || _defect.isComplete,
      null => false,
    };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l.ratingQuestion(trip.bikeNumber ?? 0), style: TextStyles.section),
              ),
              if (reward != null && reward > 0)
                StateChip(l.ratingPoints(reward), tone: ChipTone.warning),
            ],
          ),
          const SizedBox(height: Space.l),
          Wrap(
            spacing: Space.s,
            runSpacing: Space.s,
            children: [
              // Once the defect is recorded, the rating that follows must
              // discourage (docs/api.md §6.4).
              if (!defectSent)
                ChoicePill(
                  label: l.ratingRecommend,
                  icon: LucideIcons.thumbsUp,
                  selected: _recommended == true,
                  onTap: () => setState(() => _recommended = true),
                ),
              ChoicePill(
                label: l.ratingDiscourage,
                icon: LucideIcons.thumbsDown,
                selected: _recommended == false,
                onTap: () => setState(() => _recommended = false),
              ),
            ],
          ),
          if (_recommended == false && !defectSent && !uncertain) ...[
            const SizedBox(height: Space.l),
            DefectPicker(
              contract: widget.contract,
              electric: trip.bikeType == TripBikeType.electric,
              value: _defect,
              onChanged: (c) => setState(() => _defect = c),
            ),
          ],
          if (flow case RatingFailed(:final failure)) ...[
            const SizedBox(height: Space.m),
            FailureBanner(failure: failure, brand: brand),
          ],
          if (flow case RatingUncertain(:final step)) ...[
            const SizedBox(height: Space.m),
            TintedBanner(
              icon: LucideIcons.hourglass,
              color: Palette.warning,
              title: step == RatingStep.defect ? l.ratingDefectUncertain : l.ratingUncertain,
            ),
          ],
          const SizedBox(height: Space.l),
          FilledButton(
            onPressed: !ready || sending || uncertain ? null : () => _send(provider),
            child: sending
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text(reward != null && reward > 0 ? l.ratingSendPoints(reward) : l.ratingSend),
          ),
          TextButton(onPressed: () => context.go('/'), child: Text(l.ratingLater)),
        ],
      ),
    );
  }

  void _send(RatingControllerProvider provider) {
    final controller = ref.read(provider.notifier);
    if (_recommended == true) {
      controller.recommend(widget.trip);
      return;
    }
    final type = _defect.type;
    if (type == null) return;
    controller.discourage(
      widget.trip,
      type: type,
      comment: _defect.comment,
      blockBike: _defect.blockBike,
    );
  }
}
