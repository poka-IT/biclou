import 'package:clock/clock.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/models/process.dart';
import '../data/account/models/rewards.dart';
import '../data/api/api_client.dart';
import '../domain/group_ride.dart';
import '../domain/purchase.dart';
import 'account.dart';
import 'account_rewards.dart';
import 'city.dart';
import 'ride.dart';
import 'session.dart';

part 'group_ride.g.dart';

// Renting a bike for a friend on the same account (docs/api.md §6.7): the
// ticket that pays for it, and the "inviter un ami" points turned into a
// ticket. The unlock itself is the ordinary one (ride_unlock.dart) with
// the friend's ticket.

/// What can pay for a friend's bike now. Null when signed out.
@riverpod
Future<FriendTicket?> friendTicketView(Ref ref, String contract) async {
  final usable = await ref.watch(rideSubscriptionsProvider.future);
  if (usable == null) return null;
  final ongoing = await ref.watch(ongoingRidesProvider.future) ?? const [];
  final offerId = ref.watch(currentContractProvider)?.defaultShortTermOfferId;

  // Secondary facts: a failure leaves the option out rather than the
  // whole screen.
  Future<T?> optional<T>(Future<T> f, String what) async {
    try {
      return await f;
    } catch (e, st) {
      log.failure('group', AppFailure.from(e, st, what), '$what unavailable');
      return null;
    }
  }

  final offers = await optional(ref.watch(rideOffersProvider(contract).future), 'offers');
  final rules = await optional(ref.watch(rideRewardsRulesProvider(contract).future), 'rules');
  final balance = await optional(ref.watch(rideRewardsBalanceProvider.future), 'balance');
  return friendTicket(
    usable: usable,
    ongoing: ongoing,
    now: clock.now(),
    ticketOffer: offerId == null ? null : offers?[offerId],
    promocodeCost: rules?.promocodeCost,
    balance: balance?.balance,
  );
}

/// Where turning points into a friend's ticket stands.
sealed class FriendPoints {
  const FriendPoints();
}

final class FriendPointsIdle extends FriendPoints {
  const FriendPointsIdle();
}

final class FriendPointsWorking extends FriendPoints {
  const FriendPointsWorking();
}

/// The ticket is on the account.
final class FriendPointsDone extends FriendPoints {
  const FriendPointsDone();
}

/// Nothing was spent.
final class FriendPointsFailed extends FriendPoints {
  const FriendPointsFailed(this.failure);
  final AppFailure failure;
}

/// The points were spent (or may have been) but the ticket is not on the
/// account: [code], when known, lets the service client apply it.
final class FriendPointsStuck extends FriendPoints {
  const FriendPointsStuck(this.failure, {this.code});
  final AppFailure failure;
  final String? code;
}

/// "Inviter un ami" with points, as the official app does it (DC §5.8,
/// docs/api.md §6.7): `rewards/consume/promocode` debits the points and
/// returns a code, offer and badge, then `SHORT_TERM_SUBSCRIPTION_V2` with
/// that code puts a one-trip ticket on the account, which releases the
/// friend's bike. Each write is sent once; nothing is resent.
@riverpod
class FriendPointsTicket extends _$FriendPointsTicket {
  @override
  FriendPoints build() {
    ref.watch(accountKeyProvider);
    return const FriendPointsIdle();
  }

  Future<void> run(BrowserInfo browser) async {
    if (state is FriendPointsWorking) return;
    final api = ref.read(accountApiProvider);
    if (api == null) return;
    state = const FriendPointsWorking();
    final keep = ref.keepAlive();
    try {
      final spent = await ref.read(rewardsBalanceControllerProvider.notifier).inviteFriend();
      if (!ref.mounted) return;
      if (spent is! WriteFailed<PromocodeReward> || !spent.certain) {
        ref.invalidate(rideRewardsBalanceProvider);
      }
      final PromocodeReward reward;
      switch (spent) {
        case WriteOk(:final value):
          reward = value;
        case WriteFailed(:final failure, certain: true):
          state = FriendPointsFailed(failure);
          return;
        case WriteFailed(:final failure):
          state = FriendPointsStuck(failure);
          return;
      }
      final offerId = reward.offerId;
      final badgeId = reward.badgeId;
      final badgeType = reward.badgeType;
      if (offerId == null || badgeId == null || badgeType == null) {
        final f = AppFailure(
          FailureKind.badResponse,
          operation: 'rewards.promocode',
          cause: 'promocode without offer or badge',
        );
        log.failure('group', f, 'friend code without offer or badge');
        state = FriendPointsStuck(f, code: reward.promoCode);
        return;
      }
      final outcome = classifyProcess(
        await api.runProcess(
          ProcessRequest.shortTermSubscription(
            offerId: offerId,
            badgeId: badgeId,
            badgeType: badgeType,
            browser: browser,
            startDate: clock.now(),
            promocode: reward.promoCode,
          ),
        ),
        'friend.ticket',
      );
      log.i('group', 'friend ticket from points', {'offer': offerId, 'outcome': _name(outcome)});
      if (!ref.mounted) return;
      ref.invalidate(rideSubscriptionsProvider);
      state = switch (outcome) {
        ProcessSucceeded() => const FriendPointsDone(),
        ProcessRefused(:final failure) => FriendPointsStuck(failure, code: reward.promoCode),
        ProcessUncertain(:final failure) => FriendPointsStuck(failure, code: reward.promoCode),
      };
    } finally {
      keep.close();
    }
  }

  void reset() => state = const FriendPointsIdle();
}

String _name(ProcessOutcome o) => switch (o) {
  ProcessSucceeded() => 'succeeded',
  ProcessRefused() => 'refused',
  ProcessUncertain() => 'uncertain',
};
