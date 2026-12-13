import 'package:clock/clock.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/format.dart';
import '../../core/log/log.dart';
import '../../data/account/models/booking.dart';
import '../../data/account/models/subscription.dart';
import '../../data/stations/bike.dart';
import '../../data/stations/station.dart';
import '../../domain/ride.dart';
import '../../domain/ride_pending.dart';
import '../../domain/unlock.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/account.dart';
import '../../state/city.dart';
import '../../state/ride.dart';
import '../../state/ride_booking.dart';
import '../../state/ride_pending.dart';
import '../../state/stations.dart';
import '../../ui/read_future.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/countdown.dart';
import '../../ui/widgets/failure_view.dart';
import '../../ui/widgets/layout.dart';

/// Whether the chosen city offers bookings at all (docs/api.md §6.2, §8.1).
bool cityOffersBooking(WidgetRef ref) =>
    contractOffersBooking(ref.watch(currentContractProvider)?.feature('bike.booking.duration'));

/// "Réserver · 10 pts" for the station sheet (mockup "Fiche station"),
/// next to "Libérer". Books [bike], or the best free bike of [station]
/// when null, after a confirmation that says the points are lost if the
/// bike is not taken and that a booking cannot be cancelled.
///
/// Hidden in the contracts without bookings and when the `BIKE_BOOKING`
/// rule is off. Signed out, it leads to the login. When the account has a
/// booking at this station, it shows its countdown and opens the unlock
/// screen.
class BookBikeAction extends ConsumerWidget {
  const BookBikeAction({
    super.key,
    required this.contract,
    required this.station,
    this.bike,
    this.prominent = false,
    this.compact = false,
  });

  final String contract;
  final Station station;
  final Bike? bike;

  /// The main action of the screen (the user is too far to unlock): a
  /// filled button in the colour of taking a bike.
  final bool prominent;

  /// Beside the main button of the map's sheet: an icon over "Réserver"
  /// ([StackedAction]), in the colour of booking; the cost is read out and
  /// shown in the confirmation.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    if (!cityOffersBooking(ref)) return const SizedBox.shrink();
    final cost = ref.watch(rideRewardsRulesProvider(contract)).value?.bookingCost;
    if (cost == null) return const SizedBox.shrink();
    Widget stacked(Widget icon, Widget label, VoidCallback? onTap, {String? semantics}) =>
        StackedAction(
          icon: icon,
          label: label,
          onTap: onTap,
          color: Palette.book,
          semanticsLabel: semantics,
        );
    if (ref.watch(accountApiProvider) == null) {
      if (compact) {
        return stacked(
          const Icon(LucideIcons.bookmarkPlus),
          Text(l.bookingShort),
          () => context.push('/login'),
          semantics: l.bookingAction(cost),
        );
      }
      return TextButton(
        onPressed: () => context.push('/login'),
        child: Text(l.bookingAction(cost)),
      );
    }

    listenBookingOutcome(context, ref);

    final booking = ref.watch(rideBookingProvider(true)).value;
    if (booking != null && booking.stationNumber == station.number) {
      final end = booking.endTime;
      if (compact) {
        return stacked(
          const Icon(LucideIcons.clock),
          end == null ? Text(l.bookingShort) : CountdownText(until: end),
          () => context.push('/unlock/${station.number}'),
          semantics: l.bookingBannerTitle,
        );
      }
      return TextButton.icon(
        onPressed: () => context.push('/unlock/${station.number}'),
        icon: const Icon(LucideIcons.clock, size: 20),
        label: end == null
            ? Text(l.bookingBannerTitle)
            : CountdownText(
                until: end,
                style: TextStyles.button.copyWith(color: Palette.brickLight),
              ),
      );
    }
    final flow = ref.watch(bookingControllerProvider);
    final busy = flow is BookingSending || flow is BookingVerifying;
    if (compact) {
      return stacked(
        busy
            ? SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Palette.book),
              )
            : const Icon(LucideIcons.bookmarkPlus),
        Text(l.bookingShort),
        busy ? null : () => _book(context, ref, cost),
        semantics: l.bookingAction(cost),
      );
    }
    if (prominent) {
      return FilledButton.icon(
        onPressed: busy ? null : () => _book(context, ref, cost),
        style: FilledButton.styleFrom(
          backgroundColor: Palette.take,
          foregroundColor: Palette.ink,
          minimumSize: const Size.fromHeight(56),
        ),
        icon: busy
            ? SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Palette.ink),
              )
            : const Icon(LucideIcons.bookmarkPlus, size: 20),
        label: Text(l.bookingAction(cost)),
      );
    }
    return TextButton(
      onPressed: busy ? null : () => _book(context, ref, cost),
      child: busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
          : Text(l.bookingAction(cost)),
    );
  }

  Future<void> _book(BuildContext context, WidgetRef ref, int cost) =>
      bookBike(context, ref, contract: contract, station: station, bike: bike, cost: cost);

  static Bike? _bestFree(List<Bike> bikes) => bikes
      .where((b) => b.isFree && b.standNumber != null)
      .sorted((a, b) => b.score.compareTo(a.score))
      .firstOrNull;

  static String _blockText(L10n l, BookingAssessment a) => switch (a.blocks.firstOrNull) {
    null => l.bookingBlockSubscription,
    BookingBlock.notEnoughPoints => l.bookingBlockPoints(a.cost ?? 0, a.balance ?? 0),
    BookingBlock.alreadyBooked => l.bookingBlockActive,
    BookingBlock.noSubscription => l.bookingBlockSubscription,
    BookingBlock.bikeNotFree => l.bookingBlockBike,
    BookingBlock.pending => l.bookingBlockPending,
    BookingBlock.signedOut => l.signInRequiredTitle,
  };

  static void _snack(BuildContext context, String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Books [bike], or the best free bike of [station] when null, for [cost]
/// points: reads the plans and the points, checks [assessBooking], asks for
/// confirmation (the points are lost if the bike is not taken, a booking
/// cannot be cancelled), then sends through [BookingController]. A block is
/// said in a snack bar and nothing is sent. The outcome is said by
/// [listenBookingOutcome].
Future<void> bookBike(
  BuildContext context,
  WidgetRef ref, {
  required String contract,
  required Station station,
  Bike? bike,
  required int cost,
}) async {
  final l = L10n.of(context);
  final brand = ref.read(currentContractProvider)?.displayName;
  final List<Subscription> subscriptions;
  final List<Bike> bikes;
  try {
    subscriptions = await ref.readFuture(rideSubscriptionsProvider.future) ?? const [];
    bikes = bike == null
        ? await ref.readFuture(
            stationBikesProvider((contract: contract, station: station.number)).future,
          )
        : const [];
  } catch (e, st) {
    if (context.mounted) {
      showFailureSnack(context, AppFailure.from(e, st, 'booking'), brand: brand);
    }
    return;
  }
  int? balance;
  try {
    balance = (await ref.readFuture(rideRewardsBalanceProvider.future))?.balance;
  } catch (e, st) {
    // An unknown balance does not block: the server checks it.
    log.failure('booking', AppFailure.from(e, st, 'booking.balance'), 'balance unknown');
  }
  if (!context.mounted) return;
  final target = bike ?? BookBikeAction._bestFree(bikes);
  final assessment = assessBooking(
    contractOffersBooking: true,
    cost: cost,
    signedIn: true,
    balance: balance,
    subscriptions: subscriptions,
    activeBooking: ref.read(rideBookingProvider(true)).value,
    bike: target,
    stationNumber: station.number,
    bookingPending:
        ref.read(ridePendingWritesProvider.notifier).blocking(PendingWriteKind.booking) != null,
    now: clock.now(),
  );
  final subscription = defaultSubscription(subscriptions, clock.now());
  if (!assessment.canBook || target == null || subscription == null) {
    BookBikeAction._snack(context, BookBikeAction._blockText(l, assessment));
    return;
  }
  final minutes =
      ref.read(currentContractProvider)?.bookingDuration.inMinutes ??
      Booking.defaultDuration.inMinutes;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.bookingConfirmTitle(target.number)),
      content: Text(l.bookingConfirmBody(target.standNumber ?? 0, minutes, cost)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.bookingConfirm)),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final controller = ref.read(bookingControllerProvider.notifier)..prepare();
  await controller.send(subscription: subscription, station: station, bike: target);
}

/// Booking outcomes already said: the station sheet listens from its
/// booking button and from its bike list, and each outcome is said once.
final _said = Expando<bool>('booking outcome said');

/// Says the outcome of a booking (booked, refused, not recorded) in a snack
/// bar, once per outcome however many widgets listen. Call from a build.
void listenBookingOutcome(BuildContext context, WidgetRef ref) {
  final l = L10n.of(context);
  ref.listen(bookingControllerProvider, (previous, next) {
    if (identical(previous, next) || _said[next] == true) return;
    switch (next) {
      case BookingDone(:final booking, :final bikeNumber):
        final end = booking.endTime;
        if (end != null) BookBikeAction._snack(context, l.bookingDone(bikeNumber, Fmt.time(end)));
      case BookingFailed(:final failure):
        showFailureSnack(context, failure, brand: ref.read(currentContractProvider)?.displayName);
      case BookingRefuted(:final write):
        BookBikeAction._snack(context, l.bookingRefuted(write.bikeNumber));
      default:
        return;
    }
    _said[next] = true;
  });
}

/// "Vélo réservé pour vous 12:41" (mockup "Libérer un vélo"): the running
/// booking with its countdown.
class BookingBanner extends ConsumerWidget {
  const BookingBanner({super.key, required this.contract, required this.booking, this.onTap});

  final String contract;
  final Booking booking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final number = booking.stationNumber;
    final name = number == null
        ? null
        : ref.watch(
            stationsProvider(contract)
                .select((v) => v.stations.firstWhereOrNull((s) => s.number == number)?.name),
          );
    final end = booking.endTime;
    return TintedBanner(
      icon: LucideIcons.clock,
      title: l.bookingBannerTitle,
      subtitle: l.bookingBannerSubtitle(
        name ?? (number == null ? '' : l.stationNumber(number)),
        booking.standNumber?.toString().padLeft(2, '0') ?? '',
      ),
      trailing: end == null
          ? null
          : CountdownText(
              until: end,
              style: TextStyles.figureSmall.copyWith(color: Palette.brickLight),
              onElapsed: () => ref.invalidate(rideBookingProvider),
            ),
      onTap: onTap,
    );
  }
}
