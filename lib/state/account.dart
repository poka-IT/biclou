import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/account/account_api.dart';
import '../data/account/models/account.dart';
import 'services.dart';
import 'session.dart';

part 'account.g.dart';

/// The account API of the signed-in user, or null when signed out.
///
/// Every account-scoped provider starts from this one: it watches
/// [accountKeyProvider], so signing out or switching account rebuilds (and
/// empties) all of them, with no invalidation list to maintain.
@riverpod
AccountApi? accountApi(Ref ref) {
  final key = ref.watch(accountKeyProvider);
  if (key == null) return null;
  return AccountApi(ref.watch(apiClientProvider), contract: key.contract, accountId: key.accountId);
}

/// The profile of the signed-in user. Null when signed out.
@riverpod
Future<Account?> accountProfile(Ref ref) async {
  final api = ref.watch(accountApiProvider);
  return api?.account();
}
