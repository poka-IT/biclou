import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/account/models/process.dart';
import '../../data/contract/contract.dart';
import '../../domain/purchase.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../state/offers.dart';
import '../../ui/widgets/failure_view.dart';

/// What the checkout route receives.
final class CheckoutArgs {
  const CheckoutArgs({required this.url, required this.returnUrl});

  /// The hosted Worldline page.
  final Uri url;

  /// Where Worldline sends the browser back, card typed or not
  /// (docs/api.md §6.5).
  final Uri returnUrl;
}

/// The 3-D Secure "browser" values of this device (docs/api.md §6).
BrowserInfo browserInfoOf(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return BrowserInfo(
    screenWidth: size.width.round(),
    screenHeight: size.height.round(),
    timeZoneOffset: BrowserInfo.jsTimeZoneOffset(clock.now()),
  );
}

/// Registers or changes the card: opens a hosted page, shows it, then
/// confirms with `REGISTER_PAYMENT_METHOD` once the page came back to the
/// return URL (docs/api.md §6.5). Closing the page sends nothing.
Future<void> startCardRegistration(BuildContext context, WidgetRef ref, Contract? city) async {
  final l = L10n.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final returnUrl = Uri.tryParse(city?.url ?? '');
  if (returnUrl == null || !returnUrl.hasScheme || returnUrl.host.isEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(l.payCardNoSite)));
    return;
  }
  final flow = ref.read(cardRegistrationProvider.notifier);
  final session = await flow.open(returnUrl.toString());
  if (!context.mounted) return;
  if (session == null) {
    final failure = ref.read(cardRegistrationProvider).failure;
    if (failure != null) showFailureSnack(context, failure, brand: city?.displayName);
    flow.reset();
    return;
  }
  final page = Uri.tryParse(session.redirectUrl);
  if (page == null) {
    flow.abandon();
    return;
  }
  final cameBack = await context.push<bool>(
    '/offers/checkout',
    extra: CheckoutArgs(url: page, returnUrl: returnUrl),
  );
  if (!context.mounted) return;
  if (cameBack != true) {
    flow.abandon();
    return;
  }
  final result = await flow.confirm(session, browserInfoOf(context));
  if (!context.mounted) return;
  final failure = ref.read(cardRegistrationProvider).failure;
  switch (result) {
    case CardResult.registered:
      messenger.showSnackBar(SnackBar(content: Text(l.payCardRegistered)));
    case CardResult.cancelled:
      messenger.showSnackBar(SnackBar(content: Text(l.payCardCancelled)));
    case CardResult.refused:
      if (failure != null) showFailureSnack(context, failure, brand: city?.displayName);
    case CardResult.uncertain:
      messenger.showSnackBar(SnackBar(content: Text(l.payCardUncertain)));
  }
  flow.reset();
}
