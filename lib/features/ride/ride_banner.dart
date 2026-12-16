import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../domain/ride.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/city.dart';
import '../../state/ride.dart';
import '../../state/ride_booking.dart';
import '../../state/ride_unlock.dart';
import '../../state/stations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/countdown.dart';
import '../../ui/widgets/layout.dart';
import 'booking.dart';
import 'elsewhere_banner.dart';

/// One line on the map for what the account has going on, by priority: an
/// unlock not yet settled, the ride in progress, a booking (being verified,
/// then running), then the last trip waiting for a rating, which the user
/// may close. Signed out or
/// idle here: what another signed-in city has going on
/// ([ElsewhereBanner]), else nothing. Each banner opens its screen.
///
/// Watching the unlock controller here also resumes, at start, the
/// verification of an unlock left unsettled by a previous run.
class RideBanner extends ConsumerWidget {
  const RideBanner({super.key, required this.contract});

  final String contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    if (ref.watch(accountApiProvider) == null) return const ElsewhereBanner();

    final unlock = ref.watch(unlockControllerProvider);
    switch (unlock) {
      case UnlockSending(:final write) || UnlockReleased(:final write):
        return TintedBanner(
          icon: LucideIcons.lockOpen,
          color: Palette.success,
          title: l.rideBannerReleased,
          subtitle: l.rideBannerReleasedBody(
            write.bikeNumber,
            write.standNumber?.toString().padLeft(2, '0') ?? '',
          ),
          onTap: () => context.push('/unlock/${write.stationNumber}?bike=${write.bikeNumber}'),
        );
      case UnlockVerifying(:final write):
        return TintedBanner(
          icon: LucideIcons.hourglass,
          color: Palette.warning,
          title: l.rideBannerVerifying,
          subtitle: l.rideBannerVerifyingBody(
            write.bikeNumber,
            _stationName(ref, write.stationNumber),
          ),
          onTap: () => context.push('/unlock/${write.stationNumber}?bike=${write.bikeNumber}'),
        );
      default:
    }

    final ride = ref.watch(currentRideProvider).value;
    if (ride != null) {
      final started = ride.startedAt;
      return TintedBanner(
        icon: LucideIcons.bike,
        color: Palette.success,
        title: l.rideBannerRiding,
        subtitle: ride.bikeNumber == null ? null : l.rideBannerRidingBody(ride.bikeNumber!),
        trailing: started == null
            ? null
            : ElapsedText(
                since: started,
                style: TextStyles.figureSmall.copyWith(color: Palette.success),
              ),
        onTap: () => context.push('/ride'),
      );
    }

    final bookingFlow = ref.watch(bookingControllerProvider);
    if (bookingFlow case BookingVerifying(:final write)) {
      return TintedBanner(
        icon: LucideIcons.hourglass,
        color: Palette.warning,
        title: l.bookingVerifyingTitle,
        subtitle: l.bookingVerifyingBody(write.bikeNumber),
      );
    }

    final offered = contractOffersBooking(
      ref.watch(currentContractProvider)?.feature('bike.booking.duration'),
    );
    final booking = ref.watch(rideBookingProvider(offered)).value;
    if (booking != null && booking.stationNumber != null) {
      return BookingBanner(
        contract: contract,
        booking: booking,
        onTap: () => context.push('/unlock/${booking.stationNumber}'),
      );
    }

    final toRate = ref.watch(rideRatingInvitationProvider).value;
    if (toRate != null && toRate.bikeNumber != null) {
      final ended = toRate.endedAt;
      void dismiss() => ref.read(rideRatingInvitationProvider.notifier).dismiss();
      // Closed by its cross or swiped away, for this trip only.
      return Dismissible(
        key: ValueKey('ride.rating.${toRate.id}'),
        onDismissed: (_) => dismiss(),
        child: TintedBanner(
          icon: LucideIcons.star,
          title: l.rideBannerRate(toRate.bikeNumber!),
          subtitle: ended == null ? null : l.rideBannerRateBody(Fmt.time(ended)),
          trailing: IconButton(
            key: const Key('ride.rating.dismiss'),
            onPressed: dismiss,
            tooltip: l.rideBannerRateDismiss,
            constraints: const BoxConstraints.tightFor(width: Space.touch, height: Space.touch),
            padding: EdgeInsets.zero,
            icon: Icon(LucideIcons.x, size: 20, color: Palette.text2),
          ),
          onTap: () => context.push('/ride/end/${toRate.id}'),
        ),
      );
    }
    return const ElsewhereBanner();
  }

  String _stationName(WidgetRef ref, int number) =>
      ref.watch(
        stationsProvider(contract)
            .select((v) => v.stations.firstWhereOrNull((s) => s.number == number)?.name),
      ) ??
      '$number';
}
