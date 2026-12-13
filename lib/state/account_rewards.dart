import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/models/rewards.dart';
import '../data/api/api_client.dart';
import 'account.dart';
import 'services.dart';

part 'account_rewards.g.dart';

/// The loyalty programme of [contract] (`GET /rewards/configurations`):
/// what earns points and what they buy.
@riverpod
Future<RewardsConfiguration> rewardsProgram(Ref ref, String contract) =>
    ref.watch(contractContentApiProvider(contract)).rewardsConfiguration();

/// The points balance of the signed-in account, null when signed out, and
/// the two writes that change it.
@riverpod
class RewardsBalanceController extends _$RewardsBalanceController {
  @override
  Future<RewardsBalance?> build() async {
    final api = ref.watch(accountApiProvider);
    return api?.rewards();
  }

  /// Turns "payer le temps en plus avec les points" on or off. Shown at
  /// once; a certain failure restores the previous value, an uncertain one
  /// re-reads the balance (docs/api.md §4.4).
  Future<WriteResult<RewardsBalance>> setAutoSpend(bool on) async {
    final api = ref.read(accountApiProvider);
    if (api == null) {
      return WriteFailed(
        AppFailure(FailureKind.sessionExpired, operation: 'rewards.autoSpend'),
        certain: true,
      );
    }
    final previous = state.value;
    if (previous != null) state = AsyncData(_withAutoSpend(previous, on));
    final result = await api.setAutoSpend(on);
    log.i('account', 'auto spend', {'on': on, 'result': _outcome(result)});
    if (!ref.mounted) return result;
    switch (result) {
      case WriteOk(:final value):
        state = AsyncData(value);
      case WriteFailed(certain: true):
        if (previous != null) state = AsyncData(previous);
      case WriteFailed():
        ref.invalidateSelf();
    }
    return result;
  }

  /// Spends the `PROMOCODE` points for an "inviter un ami" code
  /// (docs/api.md §5.9). Debits the account: sent once, never resent.
  /// Whatever the outcome, balance and history are read again; an
  /// uncertain outcome shows there as a `PROMOCODE` debit or not
  /// (docs/api.md §4.4).
  Future<WriteResult<PromocodeReward>> inviteFriend() async {
    final api = ref.read(accountApiProvider);
    if (api == null) {
      return WriteFailed(
        AppFailure(FailureKind.sessionExpired, operation: 'rewards.promocode'),
        certain: true,
      );
    }
    final result = await api.consumePromocode();
    log.i('account', 'friend code', {'result': _outcome(result)});
    if (!ref.mounted) return result;
    if (result is! WriteFailed<PromocodeReward> || !result.certain) {
      ref.invalidateSelf();
      ref.invalidate(rewardsHistoryProvider);
    }
    return result;
  }

  static RewardsBalance _withAutoSpend(RewardsBalance b, bool on) => RewardsBalance(
    contractName: b.contractName,
    accountId: b.accountId,
    balance: b.balance,
    autoSpend: on,
    total: b.total,
    friendsInvitedCount: b.friendsInvitedCount,
  );
}

String _outcome(WriteResult<Object?> r) => switch (r) {
  WriteOk() => 'ok',
  WriteFailed(certain: true, :final failure) => 'failed ${failure.ref}',
  WriteFailed(:final failure) => 'uncertain ${failure.ref}',
};

/// Points movements read so far, newest first.
typedef RewardsHistoryPage = ({List<RewardMovement> items, bool complete, int nextPage});

/// The points history of the signed-in account, page by page (200
/// movements a page, docs/api.md §5.9). Null when signed out.
@riverpod
class RewardsHistory extends _$RewardsHistory {
  bool _loading = false;

  @override
  Future<RewardsHistoryPage?> build() async {
    final api = ref.watch(accountApiProvider);
    if (api == null) return null;
    final page = await api.rewardsHistory();
    return (
      items: page.items,
      complete: page.isLast || page.items.isEmpty,
      nextPage: page.number + 1,
    );
  }

  /// Appends the next page. Does nothing once the last page is read or
  /// while a page is loading. A failure keeps what was shown and is thrown.
  Future<void> loadMore() async {
    final current = state.value;
    final api = ref.read(accountApiProvider);
    if (current == null || current.complete || _loading || api == null) return;
    _loading = true;
    try {
      final page = await api.rewardsHistory(page: current.nextPage);
      if (!ref.mounted) return;
      final seen = {for (final m in current.items) m.id};
      state = AsyncData((
        items: [...current.items, ...page.items.where((m) => !seen.contains(m.id))],
        complete: page.isLast || page.items.isEmpty,
        nextPage: page.number + 1,
      ));
    } finally {
      _loading = false;
    }
  }
}
