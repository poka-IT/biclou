import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/log/log.dart';
import '../../data/stations/bike.dart';
import '../../data/stations/station.dart';
import '../../domain/bike_actions.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/ride.dart';
import '../../state/ride_booking.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/layout.dart';
import '../../ui/widgets/swipe_actions.dart';
import '../ride/booking.dart';
import '../ride/defect_picker.dart';
import '../ride/unlock_screen.dart';
import 'station_panel.dart';

enum _BikeMenu { release, book, report }

/// A bike of a station's list with its actions ([bikeListActions]): drag
/// right releases it, drag left books it, and the three dots list both
/// with the problem report. A tap keeps [onTap].
///
/// The release opens the unlock screen on the bike with [ReleaseAtOnce]:
/// the screen sends the unlock at once, with its own checks and controller,
/// when it has nothing to show first ([releasesAtOnce]), else it says why. The booking runs
/// the flow of the station's booking button ([bookBike]), confirmation
/// included.
class BikeTile extends ConsumerWidget {
  const BikeTile({
    super.key,
    required this.contract,
    required this.station,
    required this.bike,
    this.recommended = false,
    this.onTap,
  });

  final String contract;
  final Station station;
  final Bike bike;
  final bool recommended;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final signedIn = ref.watch(accountApiProvider) != null;
    final offered = signedIn && cityOffersBooking(ref);
    final cost = offered ? ref.watch(rideRewardsRulesProvider(contract)).value?.bookingCost : null;
    final booking = offered ? ref.watch(rideBookingProvider(true)).value : null;
    final flow = signedIn ? ref.watch(bookingControllerProvider) : null;
    final actions = bikeListActions(
      signedIn: signedIn,
      station: station,
      bike: bike,
      bookingOffered: cost != null,
      booking: booking,
      bookingBusy: flow is BookingSending || flow is BookingVerifying,
      now: clock.now(),
    );
    return SwipeActions(
      right: actions.release
          ? SwipeAction(
              label: l.bikeSwipeRelease,
              icon: LucideIcons.lockKeyholeOpen,
              color: Palette.take,
              tint: Palette.takeTint,
              ink: Palette.ink,
              onTriggered: () => _release(context),
            )
          : null,
      left: actions.book && cost != null
          ? SwipeAction(
              label: l.bikeSwipeBook,
              icon: LucideIcons.bookmarkPlus,
              color: Palette.book,
              tint: Palette.bookTint,
              ink: Palette.bookInk,
              onTriggered: () => _book(context, ref, cost),
            )
          : null,
      child: BikeRow(
        bike: bike,
        recommended: recommended,
        onTap: onTap,
        trailing: actions.any
            ? IconButton(
                onPressed: () => _menu(context, ref, actions, cost),
                tooltip: l.bikeActions(bike.number),
                icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
                color: Palette.text2,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: Space.touch, minHeight: Space.touch),
              )
            : null,
      ),
    );
  }

  void _release(BuildContext context) {
    log.i('station', 'release asked from the list', {
      'station': station.number,
      'bike': bike.number,
    });
    context.push(unlockPath(station.number, bike: bike.number), extra: ReleaseAtOnce());
  }

  Future<void> _book(BuildContext context, WidgetRef ref, int cost) {
    log.i('station', 'booking asked from the list', {
      'station': station.number,
      'bike': bike.number,
    });
    return bookBike(context, ref, contract: contract, station: station, bike: bike, cost: cost);
  }

  void _report(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => DefectReportSheet(contract: contract, bike: bike),
  );

  Future<void> _menu(
    BuildContext context,
    WidgetRef ref,
    BikeListActions actions,
    int? cost,
  ) async {
    final l = L10n.of(context);
    final chosen = await showModalBottomSheet<_BikeMenu>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l.bikeNumber(bike.number), style: TextStyles.section),
              const SizedBox(height: Space.m),
              InfoList(
                children: [
                  if (actions.release)
                    InfoRow(
                      icon: LucideIcons.lockKeyholeOpen,
                      iconColor: Palette.take,
                      title: l.bikeActionRelease,
                      subtitle: l.bikeActionReleaseHint,
                      onTap: () => Navigator.pop(sheet, _BikeMenu.release),
                    ),
                  if (actions.book && cost != null)
                    InfoRow(
                      icon: LucideIcons.bookmarkPlus,
                      iconColor: Palette.book,
                      title: l.bikeActionBook,
                      subtitle: l.bikeActionBookHint(cost),
                      onTap: () => Navigator.pop(sheet, _BikeMenu.book),
                    ),
                  if (actions.report)
                    InfoRow(
                      icon: LucideIcons.flag,
                      title: l.unlockReportProblem,
                      onTap: () => Navigator.pop(sheet, _BikeMenu.report),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || !context.mounted) return;
    switch (chosen) {
      case _BikeMenu.release:
        _release(context);
      case _BikeMenu.book:
        if (cost != null) await _book(context, ref, cost);
      case _BikeMenu.report:
        _report(context);
    }
  }
}
