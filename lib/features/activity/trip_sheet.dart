import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/geo.dart';
import '../../data/account/models/trip.dart';
import '../../domain/activity.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/layout.dart';
import 'trips_list.dart';
import 'widgets.dart';

/// Opens the detail of a trip in a bottom sheet.
Future<void> showTripSheet(
  BuildContext context, {
  required Trip trip,
  required TripCharge charge,
  required String currency,
  required ({String? start, String? end}) stations,
  LatLng? startPosition,
  LatLng? endPosition,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: Palette.sheet,
  builder: (_) => TripSheet(
    trip: trip,
    charge: charge,
    currency: currency,
    stations: stations,
    startPosition: startPosition,
    endPosition: endPosition,
  ),
);

/// Everything the API says about one trip.
class TripSheet extends StatelessWidget {
  const TripSheet({
    super.key,
    required this.trip,
    required this.charge,
    required this.currency,
    required this.stations,
    this.startPosition,
    this.endPosition,
  });

  final Trip trip;
  final TripCharge charge;
  final String currency;
  final ({String? start, String? end}) stations;
  final LatLng? startPosition;
  final LatLng? endPosition;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final start = trip.startedAt;
    final end = trip.endedAt;
    final duration = tripDuration(trip);
    final electric = trip.bikeType == TripBikeType.electric;
    final straight =
        startPosition != null && endPosition != null && trip.startStation != trip.endStation
        ? metresBetween(startPosition!, endPosition!)
        : null;
    String money(int cents) => Fmt.money(cents, currency: currency);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.page, 0, Space.page, Space.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              start == null ? l.activityTripDetailTitle : Fmt.day(start),
              style: TextStyles.section,
            ),
            if (start != null && end != null) ...[
              const SizedBox(height: Space.xs),
              Text(
                l.activityTripTimes(Fmt.time(start), Fmt.time(end)),
                style: TextStyles.body.copyWith(color: Palette.text2).merge(TextStyles.tabular),
              ),
            ],
            const SizedBox(height: Space.l),
            InfoList(
              children: [
                InfoRow(
                  icon: LucideIcons.mapPin,
                  iconColor: Palette.success,
                  title: stations.start ?? l.activityStationHidden,
                  subtitle: l.activityTripFrom,
                ),
                InfoRow(
                  icon: LucideIcons.flag,
                  iconColor: Palette.brick,
                  title: stations.end ?? l.activityStationHidden,
                  subtitle: l.activityTripTo,
                ),
              ],
            ),
            if (trip.isStripped) ...[
              const SizedBox(height: Space.s),
              Text(l.activityTripStripped, style: TextStyles.secondary),
            ],
            const SizedBox(height: Space.l),
            InfoList(
              children: [
                if (duration != null)
                  InfoRow(
                    icon: LucideIcons.clock,
                    title: duration,
                    subtitle: l.activityTripDuration,
                  ),
                InfoRow(
                  icon: electric ? LucideIcons.zap : LucideIcons.bike,
                  iconColor: electric ? Palette.electric : Palette.mechanical,
                  title: trip.bikeNumber == null
                      ? bikeLabel(l, trip.bikeType)
                      : l.activityBikeNumber(bikeLabel(l, trip.bikeType), trip.bikeNumber!),
                  subtitle: l.activityTripBike,
                ),
                if (straight != null)
                  InfoRow(
                    icon: LucideIcons.route,
                    title: Fmt.distance(straight),
                    subtitle: l.activityTripStraightLine,
                  ),
                InfoRow(
                  icon: LucideIcons.receipt,
                  title: charge.amount == null ? l.activityTripCostUnknown : money(charge.amount!),
                  subtitle: _costDetail(l, money),
                  trailing: ChargeChip(charge.state),
                ),
                if ((trip.rewardsEarned ?? 0) > 0 || (trip.rewardsSpent ?? 0) > 0)
                  InfoRow(
                    icon: LucideIcons.star,
                    iconColor: Palette.electric,
                    title: l.activityTripPoints(trip.rewardsEarned ?? 0, trip.rewardsSpent ?? 0),
                    subtitle: l.activityTripPointsLabel,
                  ),
                if (trip.status == TripStatus.error ||
                    trip.status == TripStatus.reversed ||
                    trip.litigious)
                  InfoRow(
                    icon: LucideIcons.circleAlert,
                    iconColor: Palette.danger,
                    title: trip.litigious
                        ? l.activityTripLitigious
                        : trip.status == TripStatus.reversed
                        ? l.activityTripReversed
                        : l.activityTripError,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// "Prix 1 €, réduction 0,02 €" when the API gives both.
  String? _costDetail(L10n l, String Function(int) money) {
    final price = trip.price;
    final discount =
        trip.discount ??
        (price != null && trip.reducedPrice != null ? price - trip.reducedPrice! : null);
    if (price == null) return l.activityTripCost;
    if (discount == null || discount == 0) return l.activityTripCostPrice(money(price));
    return l.activityTripCostDiscount(money(price), money(discount));
  }
}
