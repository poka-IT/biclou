import 'dart:async';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/account/models/trip.dart';
import '../../data/stations/station.dart';
import '../../domain/ride.dart';
import '../../domain/ride_alerts.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/city.dart';
import '../../state/ride.dart';
import '../../state/ride_alerts.dart';
import '../../state/ride_rating.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';
import 'defect_picker.dart';
import 'ride_end_map.dart';

/// "Vélo bien raccroché" (mockup 06), shown the moment the trip leaves
/// `trips/ongoing`: congratulations, the ride duration as the main figure
/// (estimated from the read that saw the end until the history has the
/// trip), where and when the bike was docked, its cost or points when the
/// API gives them, the estimated route, then the rating of the bike
/// (docs/api.md §6.3, §6.4).
class RideEndScreen extends ConsumerStatefulWidget {
  const RideEndScreen({super.key, required this.contract, required this.tripId});

  final String contract;
  final String tripId;

  @override
  ConsumerState<RideEndScreen> createState() => _RideEndScreenState();
}

class _RideEndScreenState extends ConsumerState<RideEndScreen> {
  @override
  void initState() {
    super.initState();
    // On screen: the app no longer opens it by itself. After the build: a
    // provider may not change while widgets build.
    scheduleMicrotask(() {
      if (mounted) ref.read(rideWatcherProvider.notifier).endScreenShown(widget.tripId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final tripId = widget.tripId;
    final brand = ref.watch(currentContractProvider)?.displayName ?? '';
    final signedIn = ref.watch(accountApiProvider) != null;
    final lookup = ref.watch(endedTripProvider(tripId));
    final seen = ref.watch(rideWatcherProvider.select((w) => w.ended[tripId]));
    final value = lookup.value;
    final Widget body;
    if (!signedIn) {
      body = SignInRequired(brand: brand);
    } else if (value == null && lookup.hasError && seen == null) {
      body = FailureView(
        failure: AppFailure.from(lookup.error!),
        brand: brand,
        onRetry: () => ref.invalidate(endedTripProvider(tripId)),
      );
    } else {
      body = _Summary(
        contract: widget.contract,
        trip: value?.trip,
        seen: seen,
        givenUp: value?.givenUp ?? false,
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.page, Space.l, Space.page, 0),
              child: RoundIconButton(
                icon: LucideIcons.x,
                tooltip: l.close,
                onTap: () => context.go('/'),
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// The end of the ride: [trip] once the history has it, else what the ride
/// watcher [seen] of it.
class _Summary extends ConsumerWidget {
  const _Summary({required this.contract, this.trip, this.seen, this.givenUp = false});

  final String contract;
  final Trip? trip;
  final EndedRide? seen;

  /// The history did not show the trip in time.
  final bool givenUp;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final trip = this.trip;
    final currency = ref.watch(currentContractProvider)?.currency ?? 'EUR';
    final stations = ref.watch(stationsProvider(contract)).stations;
    final minutes = rideMinutes(trip: trip, seen: seen);
    final cost = trip?.chargedAmount;
    final earned = trip?.rewardsEarned ?? 0;
    final route = trip == null ? null : endedRoute(trip, stations);
    final showRating =
        trip != null &&
        (canRate(trip, clock.now()) || ref.watch(ratingControllerProvider(trip.id)) is! RatingIdle);
    final duration = minutes.minutes;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.page, Space.s, Space.page, Space.xl),
      children: [
        _Congrats(
          where: trip == null ? null : _where(l, trip, stations),
          waiting: trip == null ? (givenUp ? l.rideEndGivenUp : l.rideEndWaiting) : null,
        ),
        if (trip == null && !givenUp) ...[
          const SizedBox(height: Space.l),
          const LinearProgressIndicator(),
        ],
        if (duration != null) ...[
          const SizedBox(height: Space.xxxl),
          Text(
            Fmt.duration(Duration(minutes: duration)),
            key: const Key('rideEnd.duration'),
            style: TextStyles.figure.copyWith(fontSize: 64, color: Palette.success),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: Space.xs),
          Text(
            minutes.estimated ? l.rideEndDurationEstimated : l.rideEndDuration,
            style: TextStyles.secondary,
            textAlign: TextAlign.center,
          ),
        ],
        if (cost != null || earned > 0) ...[
          const SizedBox(height: Space.xl),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.xxl,
            runSpacing: Space.l,
            children: [
              if (cost != null)
                Figure(
                  value: Fmt.money(cost, currency: currency),
                  caption: l.rideEndCost,
                ),
              if (earned > 0)
                Figure(value: '+$earned', caption: l.rideEndPoints, color: Palette.electric),
            ],
          ),
        ],
        if (route != null && route.from != null && route.to != null) ...[
          const SizedBox(height: Space.xxl),
          RideEndMap(route: route),
        ],
        const SizedBox(height: Space.s),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go('/activity'),
            icon: const Icon(LucideIcons.receipt, size: 18),
            label: Text(l.rideEndReceipt),
          ),
        ),
        if (trip != null && showRating) ...[
          const SizedBox(height: Space.l),
          _RatingCard(contract: contract, trip: trip),
        ],
      ],
    );
  }

  /// "Capitole · borne 04 · 14:32": the name of the sale, else the
  /// catalogue's, else the number.
  String? _where(L10n l, Trip trip, List<Station> stations) {
    final ended = trip.endedAt;
    final number = trip.endStation;
    final station =
        trip.endStationName ??
        stations.firstWhereOrNull((s) => s.number == number)?.name ??
        (number == null ? null : l.stationNumber(number));
    if (ended == null || station == null) return null;
    final stand = trip.endStand;
    return stand == null
        ? l.rideEndWhereNoStand(station, Fmt.time(ended))
        : l.rideEndWhere(station, stand.toString().padLeft(2, '0'), Fmt.time(ended));
  }
}

/// The big check and the congratulations, then where the bike was docked,
/// or the wait for the history.
class _Congrats extends StatelessWidget {
  const _Congrats({this.where, this.waiting});

  final String? where;
  final String? waiting;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final line = where ?? waiting;
    final accent = Palette.success;
    return Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
          child: Icon(LucideIcons.circleCheck, size: 48, color: accent),
        ),
        const SizedBox(height: Space.xl),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(l.rideEndTitle, style: TextStyles.screenTitle, textAlign: TextAlign.center),
        ),
        if (line != null) ...[
          const SizedBox(height: Space.s),
          Text(
            line,
            style: TextStyles.body.copyWith(color: Palette.text2),
            textAlign: TextAlign.center,
          ),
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
