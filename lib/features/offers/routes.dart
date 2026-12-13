import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../city/city_scoped.dart';
import 'card_flow.dart';
import 'checkout_screen.dart';
import 'offer_detail_screen.dart';
import 'offers_screen.dart';

/// Routes of the offers tab (branch 3 of the shell). Owned by the offers
/// feature; sub-screens go under `/offers/...` as child routes.
final offersRoutes = <RouteBase>[
  GoRoute(
    path: '/offers',
    builder: (_, _) => CityScoped(builder: (contract) => OffersScreen(contract: contract)),
    routes: [
      GoRoute(
        path: 'offer/:id',
        builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          return CityScoped(
            builder: (contract) => id == null
                ? const SizedBox.shrink()
                : OfferDetailScreen(contract: contract, offerId: id),
          );
        },
      ),
      // Reached only from the card flow, which passes the hosted page.
      GoRoute(
        path: 'checkout',
        builder: (_, state) {
          final args = state.extra;
          return args is CheckoutArgs ? CheckoutScreen(args: args) : const SizedBox.shrink();
        },
      ),
    ],
  ),
];
