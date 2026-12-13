import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/log/log.dart';
import '../../data/account/models/common.dart';
import '../../data/account/models/offer.dart';
import '../../data/account/models/subscription.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/tokens.dart';

/// Three stars, [stars] of them lit.
class RideStars extends StatelessWidget {
  const RideStars(this.stars, {super.key, this.size = 18});

  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: L10n.of(context).unlockStars(stars),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            Icons.star_rounded,
            size: size,
            color: i < stars ? Palette.electric : Palette.relief,
          ),
      ],
    ),
  );
}

/// A centred state: a round icon, a title, a text, then [children]
/// (released, verifying, confirmed).
class StatusPanel extends StatelessWidget {
  const StatusPanel({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.body,
    this.children = const [],
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: Space.xl),
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.16), shape: BoxShape.circle),
          child: Icon(icon, size: 40, color: color),
        ),
        const SizedBox(height: Space.xl),
        Semantics(
          liveRegion: true,
          child: Text(title, style: TextStyles.screenTitle, textAlign: TextAlign.center),
        ),
        if (body != null) ...[
          const SizedBox(height: Space.m),
          Text(
            body!,
            style: TextStyles.body.copyWith(color: Palette.text2),
            textAlign: TextAlign.center,
          ),
        ],
        ...children,
      ],
    );
  }
}

/// How a subscription is named: the title of its offer when the offers
/// are known, else "Abonnement" or "Ticket" with its short reference.
String subscriptionLabel(L10n l, Subscription s, Map<int, Offer>? offers, DateTime now) {
  final offerId = (s.periodAt(now) ?? s.lastPeriod)?.offerId;
  final title = offerId == null ? null : offers?[offerId]?.title;
  if (title != null && title.trim().isNotEmpty) return title.trim();
  final ref = s.displayRef ?? '';
  return s.type == PlanType.lt ? l.unlockPlanLongTerm(ref).trim() : l.unlockPlanTicket(ref).trim();
}

/// The validity end of the period covering [now], if known.
DateTime? subscriptionEnd(Subscription s, DateTime now) =>
    (s.periodAt(now) ?? s.lastPeriod)?.validityEnd;

/// Opens the platform's map app with cycling directions to [to]. On
/// Android, `geo:` first: any installed map app answers it; the web page
/// only when none does.
Future<void> openCyclingDirections(LatLng to, String name) async {
  final lat = to.latitude;
  final lng = to.longitude;
  final google = Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=bicycling',
  );
  final apple = Uri.parse('https://maps.apple.com/?daddr=$lat,$lng');
  final geo = Uri.parse('geo:$lat,$lng?q=$lat,$lng(${Uri.encodeComponent(name)})');
  final candidates = defaultTargetPlatform == TargetPlatform.iOS ? [google, apple] : [geo, google];
  for (final uri in candidates) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        log.i('ride', 'directions opened', {'host': uri.hasAuthority ? uri.host : uri.scheme});
        return;
      }
    } catch (e) {
      log.w('ride', 'cannot open directions', data: {'uri': uri.scheme}, error: e);
    }
  }
}
