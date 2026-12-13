import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../domain/account_summary.dart';
import 'account.dart';
import 'services.dart';

part 'account_home.g.dart';

/// The subscription card of the account home.
final class CurrentPlan {
  const CurrentPlan({this.title, this.validUntil, required this.active});

  /// The offer's title (`1 an Essentiel`), null when the offer could not
  /// be read.
  final String? title;
  final DateTime? validUntil;

  /// Usable for a ride (not locked, no locking status).
  final bool active;
}

/// The subscription in force for the signed-in account
/// ([currentSubscription]), with its offer's title: two requests,
/// `GET .../subscriptions` (current ones) and `GET /offers/{id}`. Null
/// when signed out or without a current subscription.
@riverpod
Future<CurrentPlan?> currentPlan(Ref ref) async {
  final api = ref.watch(accountApiProvider);
  if (api == null) return null;
  final content = ref.watch(contractContentApiProvider(api.contract));
  final current = currentSubscription(await api.subscriptions(), clock.now());
  if (current == null) return null;
  String? title;
  final offerId = current.offerId;
  if (offerId != null) {
    try {
      title = (await content.offer(offerId)).title;
    } on AppFailure catch (f) {
      log.failure('account', f, 'offer of the current plan unreadable');
    }
  }
  return CurrentPlan(title: title, validUntil: current.validUntil, active: current.usable);
}
