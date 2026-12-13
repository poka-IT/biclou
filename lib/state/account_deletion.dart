import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/account_api.dart';
import '../data/account/account_deletion.dart';
import 'services.dart';
import 'session.dart';

part 'account_deletion.g.dart';

/// An account of one city: what a deletion names.
typedef CityAccount = ({String contract, String accountId});

/// Where the deletion of an account stands.
final class DeletionProgress {
  const DeletionProgress({this.sending = false, this.outcome});

  /// A request or a read back is under way.
  final bool sending;

  /// The last settled answer; null before the first request.
  final DeletionOutcome? outcome;

  /// Whether a new request may leave now.
  bool get canSend => !sending && (outcome?.allowsNewRequest ?? true);

  /// Whether the last request may have been applied: only a read back may
  /// settle it.
  bool get mustCheck => !sending && outcome is DeletionUnknown;
}

/// The deletion service of [account]'s city.
@riverpod
AccountDeletion accountDeletionService(Ref ref, CityAccount account) => AccountDeletion(
  AccountApi(
    ref.watch(apiClientProvider),
    contract: account.contract,
    accountId: account.accountId,
  ),
);

/// Deletes [account], from the confirmed request to its settled answer
/// (docs/api.md §6.6). Once the operator confirms, that city is signed out
/// here; the other cities keep their sessions.
///
/// Built on the account itself, not on the session on screen: the result
/// stays shown after the sign-out it causes.
@riverpod
class AccountDeletionFlow extends _$AccountDeletionFlow {
  /// Releases the hold [_run] keeps on this provider.
  void Function()? _release;

  @override
  DeletionProgress build(CityAccount account) => const DeletionProgress();

  /// Sends the request, once. Does nothing while one is under way, or when
  /// the last one may have been applied.
  Future<void> delete() async {
    if (!state.canSend) return;
    await _run((service) => service.send());
  }

  /// Reads the account back after an unknown outcome. Sends nothing.
  Future<void> check() async {
    if (!state.mustCheck) return;
    await _run((service) => service.check());
  }

  Future<void> _run(Future<DeletionOutcome> Function(AccountDeletion service) step) async {
    // Read before the first await: the screen may be gone by the answer,
    // and the city of a deleted account is signed out all the same.
    final service = ref.read(accountDeletionServiceProvider(account));
    final sessions = ref.read(citySessionsProvider.notifier);
    // keepAlive: a request that may have been applied stays known while the
    // app runs, so that coming back to the screen reads it back rather than
    // sending a second one (docs/api.md §4.4).
    _release ??= ref.keepAlive().close;
    state = DeletionProgress(sending: true, outcome: state.outcome);
    final outcome = await step(service);
    if (outcome is AccountDeleted) {
      try {
        await sessions.signOut(account.contract);
      } catch (e, st) {
        log.failure('account', AppFailure.from(e, st, 'account.delete.signOut'));
      }
    }
    if (ref.mounted) state = DeletionProgress(outcome: outcome);
    if (outcome is! DeletionUnknown) {
      _release?.call();
      _release = null;
    }
  }
}
