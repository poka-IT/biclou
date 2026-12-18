import 'dart:async';

import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../data/account/models/offer.dart';
import '../../data/account/models/subscription.dart';
import '../../data/stations/bike.dart';
import '../../domain/bike_actions.dart';
import '../../domain/planner.dart';
import '../../domain/ride.dart';
import '../../domain/ride_pending.dart';
import '../../domain/unlock.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/bike_preference.dart';
import '../../state/city.dart';
import '../../state/group_ride.dart';
import '../../state/location.dart';
import '../../state/plan.dart';
import '../../state/ride.dart';
import '../../state/ride_pending.dart';
import '../../state/ride_unlock.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/chips.dart';
import '../../ui/widgets/countdown.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/sign_in_required.dart';
import '../../ui/widgets/swipe_confirm.dart';
import '../station/station_panel.dart';
import 'booking.dart';
import 'defect_picker.dart';
import 'group_widgets.dart';
import 'keep_screen_on.dart';
import 'ride_widgets.dart';

/// "Libérer un vélo" (mockup 04): the bike, the conditions, then a swipe
/// that sends the unlock once. Follows the attempt until the ride starts
/// or the service says no bike left (docs/api.md §6.1).
///
/// The best free bike of [kind] is preselected, or of the kind preferred in
/// Préférences when [kind] is any. Too far from the station, the main
/// action becomes booking that bike (§6.2).
///
/// Group rental (§6.7): [riders] bikes in a row. The user's own bike
/// first; each next one is a friend's ([friend]), released with a ticket of
/// its own once the account's 60 s lock is over.
class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({
    super.key,
    required this.contract,
    required this.stationNumber,
    this.bikeNumber,
    this.kind = BikeChoice.any,
    this.riders = 1,
    this.friend = false,
    this.releaseAtOnce,
  });

  final String contract;
  final int stationNumber;

  /// The bike tapped on the station sheet. Null opens on the bike booked
  /// at this station, else on the best free bike of [kind].
  final int? bikeNumber;
  final BikeChoice kind;

  /// Bikes still to release here, this one included.
  final int riders;

  /// This bike is a friend's: it needs a ticket other than the user's own.
  final bool friend;

  /// The user asked to release [bikeNumber] from the station's list: the
  /// unlock leaves on its own if nothing stops it ([releasesAtOnce]).
  final ReleaseAtOnce? releaseAtOnce;

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

/// The route extra of a release asked from a bike of a station's list
/// (drag right, or its menu). Only an extra carries it, never a query
/// parameter, so that no link from outside the app can send an unlock. Its
/// first screen takes it ([take]); a rebuilt route does not send again.
final class ReleaseAtOnce {
  ReleaseAtOnce() : askedAt = clock.now();

  final DateTime askedAt;
  bool _taken = false;

  /// True the first time only.
  bool take() {
    if (_taken) return false;
    _taken = true;
    return true;
  }
}

/// The route of the unlock screen for [station] with these options.
String unlockPath(
  int station, {
  int? bike,
  BikeChoice kind = BikeChoice.any,
  int riders = 1,
  bool friend = false,
}) {
  final query = {
    'bike': ?bike?.toString(),
    if (kind != BikeChoice.any) 'kind': kind.name,
    if (riders > 1) 'riders': '$riders',
    if (friend) 'friend': '1',
  };
  // An empty map would still write a "?".
  return Uri(path: '/unlock/$station', queryParameters: query.isEmpty ? null : query).toString();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen> {
  late int? _bikeNumber = widget.bikeNumber;
  String? _subscriptionId;
  late int _riders = widget.riders;

  /// The bike list is open on the screen to change the chosen bike.
  bool _picking = false;

  /// When the release of the bike was asked from the station's list, until
  /// the screen decides whether it leaves on its own.
  DateTime? _releaseAskedAt;
  Timer? _releaseTimer;

  @override
  void initState() {
    super.initState();
    // An unlock already on its way: the screen shows it, and the new one
    // waits for the user's own swipe once it is settled.
    final inFlight = switch (ref.read(unlockControllerProvider)) {
      UnlockSending() || UnlockReleased() || UnlockVerifying() => true,
      _ => false,
    };
    if (widget.releaseAtOnce case final asked? when asked.take() && !inFlight) {
      _releaseAskedAt = asked.askedAt;
      // Reads too slow: the screen stops waiting and lets the user swipe.
      _releaseTimer = Timer(quickReleaseWindow, () {
        if (mounted && _releaseAskedAt != null) setState(() => _releaseAskedAt = null);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(unlockControllerProvider.notifier).prepare();
    });
  }

  @override
  void dispose() {
    _releaseTimer?.cancel();
    super.dispose();
  }

  void _onFlow(UnlockFlow? previous, UnlockFlow next) {
    if (next is UnlockReleased && previous is! UnlockReleased) HapticFeedback.heavyImpact();
    if (next is UnlockConfirmed && previous is! UnlockConfirmed) {
      HapticFeedback.mediumImpact();
      _openRide(next);
    }
  }

  void _openRide(UnlockConfirmed flow) {
    if (!mounted) return;
    if (_riders > 1) {
      // The next bike of the group: a friend's, at the same station. The
      // started trip is said in a line; the next screen starts afresh.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(L10n.of(context).unlockConfirmedBody(flow.write.bikeNumber))),
      );
      ref.read(unlockControllerProvider.notifier).prepare();
      context.pushReplacement(
        unlockPath(widget.stationNumber, kind: widget.kind, riders: _riders - 1, friend: true),
      );
    } else if (flow.rideOngoing) {
      context.pushReplacement('/ride');
    } else if (flow.tripId != null) {
      context.pushReplacement('/ride/end/${flow.tripId}');
    }
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    ref.listen(unlockControllerProvider, _onFlow);
    final brand = ref.watch(currentContractProvider)?.displayName ?? '';
    final signedIn = ref.watch(accountApiProvider) != null;
    final flow = ref.watch(unlockControllerProvider);
    final Widget body;
    if (!signedIn) {
      body = SignInRequired(brand: brand);
    } else {
      body = switch (flow) {
        UnlockReleased() => _Scroll(child: _ReleasedView(flow: flow)),
        UnlockVerifying() => _Scroll(child: _VerifyingView(flow: flow)),
        UnlockConfirmed() => _Scroll(
          child: StatusPanel(
            icon: LucideIcons.circleCheck,
            color: Palette.success,
            title: l.unlockConfirmedTitle,
            body: l.unlockConfirmedBody(flow.write.bikeNumber),
            children: [
              const SizedBox(height: Space.xl),
              FilledButton(onPressed: () => _openRide(flow), child: Text(l.unlockSeeRide)),
            ],
          ),
        ),
        _ => _prepare(context, flow),
      };
    }
    return KeepScreenOn(
      when: flow is UnlockReleased || flow is UnlockVerifying,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: widget.friend ? l.unlockFriendTitle : l.unlockTitle,
                onLeading: _close,
                leadingTooltip: l.close,
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }

  Widget _prepare(BuildContext context, UnlockFlow flow) {
    final l = L10n.of(context);
    final contract = ref.watch(currentContractProvider);
    final brand = contract?.displayName;
    final stations = ref.watch(stationsProvider(widget.contract));
    final station = stations.stations.firstWhereOrNull((s) => s.number == widget.stationNumber);
    final bikesKey = (contract: widget.contract, station: widget.stationNumber);
    final bikesAsync = ref.watch(stationBikesProvider(bikesKey));
    final subsAsync = ref.watch(rideSubscriptionsProvider);
    final offers = ref.watch(rideOffersProvider(widget.contract)).value;
    final offered = contractOffersBooking(contract?.feature('bike.booking.duration'));
    final bookingAsync = ref.watch(rideBookingProvider(offered));
    final booking = bookingAsync.value;
    final rideAsync = ref.watch(currentRideProvider);
    final ride = rideAsync.value;
    final locationAsync = ref.watch(userLocationProvider);
    final location = locationAsync.value;
    final plan = ref.watch(activePlanControllerProvider);
    ref.watch(ridePendingWritesProvider);
    final pending = ref.read(ridePendingWritesProvider.notifier).blocking(PendingWriteKind.unlock);
    final now = clock.now();

    if (station == null) {
      if (stations.isEmpty && stations.error == null) {
        return const Center(child: CircularProgressIndicator());
      }
      return EmptyState(icon: LucideIcons.mapPinOff, title: l.unlockNoStation);
    }
    final bikes = bikesAsync.value;
    final subs = subsAsync.value;
    if (bikes == null || subs == null) {
      final error = bikesAsync.hasError ? bikesAsync.error : subsAsync.error;
      if (error != null) {
        return _Scroll(
          child: FailureView(
            failure: AppFailure.from(error),
            brand: brand,
            onRetry: () {
              ref.invalidate(stationBikesProvider(bikesKey));
              ref.invalidate(rideSubscriptionsProvider);
            },
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    final friend = widget.friend;
    final bookedHere =
        !friend &&
            booking != null &&
            booking.stationNumber == station.number &&
            isBookingActive(booking, now)
        ? bikes.firstWhereOrNull((b) => sameUuid(b.id, booking.bikeId))
        : null;
    final kind = preselectedKind(widget.kind, preferred: ref.watch(preferredBikeProvider));
    final bike = _bikeNumber == null
        ? bookedHere ?? pickBike(bikes, kind: kind)
        : bikes.firstWhereOrNull((b) => b.number == _bikeNumber);
    // A friend's bike takes a spare ticket, never the user's own plan.
    final ticket = friend ? ref.watch(friendTicketViewProvider(widget.contract)) : null;
    final usable = friend ? [?ticket?.value?.owned] : subs;
    final subscription =
        usable.firstWhereOrNull((s) => s.id == _subscriptionId) ?? defaultSubscription(usable, now);
    final assessment = assessUnlock(
      signedIn: true,
      subscriptions: usable,
      station: station,
      bike: bike,
      booking: booking,
      location: location,
      releaseDistance: contract?.releaseDistance ?? 200,
      geolocationCheckDisabled: contract?.geolocationCheckDisabled ?? false,
      rideOngoing: ride != null && !friend,
      unlockPending: pending != null,
      now: now,
    );
    final lockedUntil = ref.watch(unlockLockedUntilProvider);
    final waitLock = lockedUntil != null && now.isBefore(lockedUntil);
    final sending = flow is UnlockSending;
    final arrival = plan != null && plan.contract == widget.contract
        ? stations.stations.firstWhereOrNull((s) => s.number == plan.arrivalStation)
        : null;
    final needsBike = bike == null && _bikeNumber == null;
    // No bike chosen, the chosen one gone, or the user changing it: the
    // list of the station's bikes is the screen.
    final picking = bike == null || _picking;
    final otherKind = switch (kind) {
      BikeChoice.any => false,
      BikeChoice.electric => bike != null && !bike.isElectric,
      BikeChoice.mechanical => bike != null && bike.isElectric,
    };
    final tooFar = assessment.blocks.contains(UnlockBlock.tooFar);
    final canBook = !friend && tooFar && bike != null && booking == null && cityOffersBooking(ref);

    // A release asked from the station's list: once the booking, the trips
    // and the position are read, it leaves if the screen has nothing to
    // show before its swipe; otherwise the screen stays and shows why.
    var releasing = false;
    if (_releaseAskedAt case final askedAt?
        when !bookingAsync.isLoading && !rideAsync.isLoading && !locationAsync.isLoading) {
      _releaseAskedAt = null;
      _releaseTimer?.cancel();
      // `!picking` holds a chosen bike.
      if (!friend &&
          !picking &&
          subscription != null &&
          releasesAtOnce(
            assessment: assessment,
            hasSubscription: true,
            lockedUntil: lockedUntil,
            askedAt: askedAt,
            factsRead: !bookingAsync.hasError && !rideAsync.hasError,
            now: now,
          )) {
        releasing = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ref
              .read(unlockControllerProvider.notifier)
              .send(subscription: subscription, station: station, bike: bike);
        });
      }
    }
    final deciding = releasing || _releaseAskedAt != null;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.l),
            children: [
              // The outcome of the last attempt comes first.
              if (flow case UnlockFailed(:final failure)) ...[
                FailureBanner(failure: failure, brand: brand),
                const SizedBox(height: Space.l),
              ],
              if (flow case UnlockRefuted(:final write)) ...[
                TintedBanner(
                  icon: LucideIcons.circleSlash,
                  color: Palette.warning,
                  title: l.unlockRefutedTitle,
                  subtitle: write.released
                      ? l.unlockRefutedReleasedBody(write.bikeNumber)
                      : l.unlockRefutedBody(write.bikeNumber),
                ),
                const SizedBox(height: Space.l),
              ],
              if (booking != null && assessment.bookedByMe) ...[
                BookingBanner(contract: widget.contract, booking: booking),
                const SizedBox(height: Space.l),
              ],
              if (friend) ...[
                FriendTicketCard(contract: widget.contract, ticket: ticket),
                const SizedBox(height: Space.l),
              ],
              _Note(
                icon: LucideIcons.mapPin,
                color: Palette.take,
                text: station.name,
                strong: true,
              ),
              const SizedBox(height: Space.s),
              if (picking) ...[
                Text(l.unlockChooseTitle, style: TextStyles.section),
                if (!needsBike && bike == null)
                  _Note(
                    icon: LucideIcons.circleAlert,
                    color: Palette.warning,
                    text: l.unlockBikeGone,
                  ),
                const SizedBox(height: Space.m),
                StationBikes(
                  contract: widget.contract,
                  station: station,
                  // A tap chooses here; the swipe below releases.
                  actions: false,
                  onBike: sending
                      ? null
                      : (b) => setState(() {
                          _bikeNumber = b.number;
                          _picking = false;
                        }),
                ),
              ] else ...[
                _ChosenBike(
                  bike: bike,
                  onChange: sending ? null : () => setState(() => _picking = true),
                ),
                if (otherKind) _Note(icon: LucideIcons.info, text: l.unlockOtherKind(kind.name)),
              ],
              const SizedBox(height: Space.m),
              if (!friend && !picking)
                GroupToggle(
                  riders: _riders,
                  onChanged: sending ? null : (n) => setState(() => _riders = n),
                )
              else if (friend && _riders > 1)
                _Note(
                  icon: LucideIcons.users,
                  color: Palette.friend,
                  text: l.unlockFriendsAfter(_riders - 1),
                ),
              const SizedBox(height: Space.s),
              if (subscription != null && !friend && subs.length > 1)
                _Note(
                  icon: LucideIcons.ticket,
                  text: l.unlockWith(subscriptionLabel(l, subscription, offers, now)),
                  action: TextButton(
                    onPressed: sending ? null : () => _chooseSubscription(context, subs, offers),
                    child: Text(l.unlockChange),
                  ),
                ),
              ..._distanceNotes(l, assessment),
              if (assessment.warnings.contains(UnlockWarning.rideOngoing))
                _Note(
                  icon: LucideIcons.triangleAlert,
                  color: Palette.warning,
                  text: l.unlockWarnRide,
                ),
              if (assessment.warnings.contains(UnlockWarning.otherBooking) && booking != null)
                _Note(
                  icon: LucideIcons.triangleAlert,
                  color: Palette.warning,
                  text: l.unlockWarnBooking(
                    stations.stations
                            .firstWhereOrNull((s) => s.number == booking.stationNumber)
                            ?.name ??
                        '${booking.stationNumber ?? ''}',
                    booking.standNumber?.toString().padLeft(2, '0') ?? '',
                  ),
                ),
              if (arrival != null)
                _Note(
                  icon: LucideIcons.flag,
                  color: Palette.drop,
                  text: l.unlockArrival(arrival.name, arrival.stands),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.page, Space.s, Space.page, Space.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!picking) ..._blockMessages(context, assessment, friend: friend),
              if (canBook && !picking)
                BookBikeAction(
                  contract: widget.contract,
                  station: station,
                  bike: bike,
                  prominent: true,
                )
              else ...[
                if (waitLock && !sending)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.s),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(l.unlockNextIn, style: TextStyles.secondary),
                        const SizedBox(width: Space.xs),
                        CountdownText(
                          until: lockedUntil,
                          style: TextStyles.bodyStrong.copyWith(color: Palette.friend),
                          onElapsed: () {
                            if (mounted) setState(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                SwipeToConfirm(
                  label: picking
                      ? l.unlockPickFirst
                      : friend
                      ? l.unlockSwipeFriend
                      : l.unlockSwipe,
                  enabled: !picking && assessment.canSend && subscription != null && !waitLock,
                  busy: sending || deciding,
                  onConfirmed: () => ref
                      .read(unlockControllerProvider.notifier)
                      .send(subscription: subscription!, station: station, bike: bike!),
                ),
              ],
              if (sending)
                Padding(
                  padding: const EdgeInsets.only(top: Space.s),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l.unlockSending,
                      style: TextStyles.secondary,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else if (bike != null && !picking)
                TextButton.icon(
                  onPressed: () => _reportProblem(context, bike),
                  icon: const Icon(LucideIcons.flag, size: 18),
                  label: Text(l.unlockReportProblem),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _distanceNotes(L10n l, UnlockAssessment a) {
    final metres = a.metres;
    if (a.warnings.contains(UnlockWarning.positionUnknown)) {
      return [
        _Note(icon: LucideIcons.mapPinOff, color: Palette.warning, text: l.unlockDistanceUnknown),
      ];
    }
    if (a.warnings.contains(UnlockWarning.positionImprecise)) {
      return [
        _Note(
          icon: LucideIcons.mapPin,
          color: Palette.warning,
          text: l.unlockDistanceImprecise(Fmt.distance(a.accuracy ?? metres ?? 0)),
        ),
      ];
    }
    // Close enough: nothing to say.
    return const [];
  }

  /// [friend]: the friend's ticket card already says what pays the bike.
  List<Widget> _blockMessages(BuildContext context, UnlockAssessment a, {bool friend = false}) {
    final l = L10n.of(context);
    final texts = <(String, Widget?)>[
      for (final b in a.blocks)
        if (!(friend && b == UnlockBlock.noSubscription))
          switch (b) {
            UnlockBlock.signedOut => (l.signInRequiredTitle, null),
            UnlockBlock.noSubscription => (
              l.unlockBlockNoSubscription,
              TextButton(onPressed: () => context.go('/offers'), child: Text(l.unlockSeeOffers)),
            ),
            UnlockBlock.stationCannotRent => (l.unlockBlockStation, null),
            UnlockBlock.bikeGone => (l.unlockBikeGone, null),
            UnlockBlock.bikeUnavailable => (l.unlockBlockUnavailable, null),
            UnlockBlock.bikeReserved => (l.unlockBlockReserved, null),
            UnlockBlock.tooFar => (
              l.unlockBlockTooFar(Fmt.distance(a.metres ?? 0), Fmt.distance(a.limit.toDouble())),
              null,
            ),
            UnlockBlock.pending => (l.unlockBlockPending, null),
          },
    ];
    // Right above the swipe they explain: one line each, no card.
    return [
      for (final (text, action) in texts)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: _Note(
            icon: LucideIcons.circleAlert,
            color: Palette.danger,
            text: text,
            tinted: true,
            action: action,
          ),
        ),
    ];
  }

  Future<void> _chooseSubscription(
    BuildContext context,
    List<Subscription> subs,
    Map<int, Offer>? offers,
  ) async {
    final l = L10n.of(context);
    final now = clock.now();
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.unlockPickSubscription, style: TextStyles.section),
              const SizedBox(height: Space.m),
              InfoList(
                children: [
                  for (final s in subs)
                    InfoRow(
                      icon: LucideIcons.ticket,
                      title: subscriptionLabel(l, s, offers, now),
                      subtitle: switch (subscriptionEnd(s, now)) {
                        final end? => l.unlockValidUntil(Fmt.day(end)),
                        null => null,
                      },
                      onTap: () => Navigator.pop(context, s.id),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) setState(() => _subscriptionId = chosen);
  }

  void _reportProblem(BuildContext context, Bike bike) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => DefectReportSheet(contract: widget.contract, bike: bike),
    );
  }
}

/// One line of information: a small icon in the colour of its kind and the
/// text, without a card, so that it never looks like a button. [tinted]
/// colours the text too (what blocks the unlock).
class _Note extends StatelessWidget {
  const _Note({
    required this.icon,
    required this.text,
    this.color,
    this.strong = false,
    this.tinted = false,
    this.action,
  });

  final IconData icon;
  final String text;

  /// [Palette.text2] by default.
  final Color? color;
  final bool strong;
  final bool tinted;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? Palette.text2;
    final base = strong ? TextStyles.bodyStrong : TextStyles.secondary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: Space.s),
          Expanded(
            child: Text(text, style: tinted ? base.copyWith(color: color) : base),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// The bike that will be released: its dock in large figures, its number,
/// kind, battery and rating on two lines. Tapping it changes the bike.
class _ChosenBike extends StatelessWidget {
  const _ChosenBike({required this.bike, this.onChange});

  final Bike bike;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final b = bike;
    final stand = b.standNumber;
    final kindColor = b.isElectric ? Palette.electric : Palette.mechanical;
    final details = [
      b.isElectric ? l.unlockElectric : l.unlockMechanical,
      if (b.isElectric && b.battery != null) l.unlockBattery(b.battery!),
    ].join(' · ');
    return Semantics(
      button: onChange != null,
      hint: onChange == null ? null : l.unlockChangeBike,
      child: AppCard(
        onTap: onChange,
        padding: const EdgeInsets.all(Space.m),
        child: Row(
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: Palette.takeTint,
                borderRadius: BorderRadius.circular(Radii.tile),
              ),
              child: stand == null
                  ? Icon(LucideIcons.bike, color: Palette.take, size: 32)
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          l.unlockStand.toUpperCase(),
                          style: TextStyles.label.copyWith(color: Palette.take, fontSize: 10),
                        ),
                        Text(
                          stand.toString().padLeft(2, '0'),
                          style: TextStyles.figure.copyWith(
                            fontSize: 36,
                            color: Palette.brickLight,
                            height: 1.05,
                          ),
                          semanticsLabel: l.standNumber(stand),
                        ),
                      ],
                    ),
            ),
            const SizedBox(width: Space.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        b.isElectric ? LucideIcons.zap : LucideIcons.bike,
                        size: 18,
                        color: kindColor,
                      ),
                      const SizedBox(width: 6),
                      Flexible(child: Text(l.bikeNumber(b.number), style: TextStyles.rowTitle)),
                    ],
                  ),
                  const SizedBox(height: Space.xs),
                  Text(details, style: TextStyles.secondary, maxLines: 1),
                  if (b.stars != null) ...[const SizedBox(height: Space.xs), RideStars(b.stars!)],
                ],
              ),
            ),
            if (onChange != null)
              ExcludeSemantics(
                child: Text(
                  l.unlockChange,
                  style: TextStyles.button.copyWith(color: Palette.brickLight),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Scroll extends StatelessWidget {
  const _Scroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xl),
    child: child,
  );
}

/// The dock answered OK: press its button within 60 s, then pull the bike
/// within 20 s (docs/api.md §6.1 step 7). The trips are read meanwhile.
class _ReleasedView extends StatefulWidget {
  const _ReleasedView({required this.flow});

  final UnlockReleased flow;

  @override
  State<_ReleasedView> createState() => _ReleasedViewState();
}

class _ReleasedViewState extends State<_ReleasedView> {
  late bool _late = !clock.now().isBefore(widget.flow.dockDeadline);

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final write = widget.flow.write;
    final stand = write.standNumber;
    return StatusPanel(
      icon: LucideIcons.lockOpen,
      color: Palette.success,
      title: l.unlockReleasedTitle,
      body: stand == null ? l.unlockReleasedBodyNoStand : l.unlockReleasedBody(stand),
      children: [
        if (stand != null) ...[
          const SizedBox(height: Space.l),
          Text(l.unlockStand.toUpperCase(), style: TextStyles.label),
          Text(
            stand.toString().padLeft(2, '0'),
            style: TextStyles.figure.copyWith(color: Palette.brickLight),
            semanticsLabel: l.standNumber(stand),
          ),
        ],
        const SizedBox(height: Space.l),
        if (_late)
          Text(
            l.unlockReleasedLate,
            style: TextStyles.body.copyWith(color: Palette.text2),
            textAlign: TextAlign.center,
          )
        else ...[
          Text(l.unlockDockCountdown, style: TextStyles.secondary),
          CountdownText(
            until: widget.flow.dockDeadline,
            style: TextStyles.figureSmall.copyWith(color: Palette.success),
            onElapsed: () {
              if (mounted) setState(() => _late = true);
            },
          ),
        ],
        const SizedBox(height: Space.l),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: Space.s),
            Flexible(child: Text(l.unlockWaitingTrip, style: TextStyles.secondary)),
          ],
        ),
        if (widget.flow.readFailure != null) ...[
          const SizedBox(height: Space.s),
          Text(
            l.unlockVerifyingOffline,
            style: TextStyles.secondary.copyWith(color: Palette.warning),
          ),
        ],
      ],
    );
  }
}

/// No answer from the dock: the trips are read until a verdict, and the
/// unlock is never sent again (docs/api.md §4.4).
class _VerifyingView extends StatelessWidget {
  const _VerifyingView({required this.flow});

  final UnlockVerifying flow;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final write = flow.write;
    final stand = write.standNumber;
    final failure = flow.failure;
    return StatusPanel(
      icon: LucideIcons.hourglass,
      color: Palette.warning,
      title: l.unlockVerifyingTitle,
      body: l.unlockVerifyingBody(write.bikeNumber),
      children: [
        const SizedBox(height: Space.xl),
        const LinearProgressIndicator(),
        if (stand != null) ...[
          const SizedBox(height: Space.l),
          Text(l.unlockVerifyingDock(stand), style: TextStyles.body, textAlign: TextAlign.center),
        ],
        if (flow.readFailure != null) ...[
          const SizedBox(height: Space.m),
          Text(
            l.unlockVerifyingOffline,
            style: TextStyles.secondary.copyWith(color: Palette.warning),
          ),
        ],
        const SizedBox(height: Space.m),
        Text(l.unlockVerifyingDeadline, style: TextStyles.secondary, textAlign: TextAlign.center),
        const SizedBox(height: Space.m),
        if (failure != null)
          FailureRef(failure: failure)
        else if (write.failureRef != null)
          Text(l.errorRef(write.failureRef!), style: TextStyles.secondary),
      ],
    );
  }
}
