import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/state/account_rewards.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/account/fakes.dart';
import '../support/fakes.dart';

RewardMovement _move(String id, int amount) => RewardMovement(
  id: id,
  amount: amount,
  nature: RewardNature.ruleAchieved,
  direction: Direction.credit,
);

void main() {
  test('the balance is null when signed out', () async {
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(session: FakeSessionController(const SignedOut())),
      ],
    );
    addTearDown(c.dispose);
    expect(await c.read(rewardsBalanceControllerProvider.future), isNull);
  });

  test('auto-spend: a success shows the answered balance', () async {
    final api = FakeAccountApi(points: const RewardsBalance(balance: 20));
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(rewardsBalanceControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(rewardsBalanceControllerProvider.future);

    final r = await c.read(rewardsBalanceControllerProvider.notifier).setAutoSpend(true);

    expect(r, isA<WriteOk<RewardsBalance>>());
    expect(c.read(rewardsBalanceControllerProvider).value?.autoSpend, isTrue);
    expect(api.calls, ['rewards', 'autoSpend true']);
  });

  test('auto-spend: a certain failure restores the previous value', () async {
    final api = FakeAccountApi(points: const RewardsBalance(balance: 20))
      ..autoSpendResult = WriteFailed(AppFailure(FailureKind.offline), certain: true);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(rewardsBalanceControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(rewardsBalanceControllerProvider.future);

    await c.read(rewardsBalanceControllerProvider.notifier).setAutoSpend(true);

    expect(c.read(rewardsBalanceControllerProvider).value?.autoSpend, isFalse);
    expect(api.calls.where((x) => x == 'rewards').length, 1, reason: 'nothing to re-read');
  });

  test('auto-spend: an uncertain failure re-reads the balance (docs/api.md §4.4)', () async {
    final api = FakeAccountApi(points: const RewardsBalance(balance: 20))
      ..autoSpendResult = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(rewardsBalanceControllerProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(rewardsBalanceControllerProvider.future);

    api.points = const RewardsBalance(balance: 20, autoSpend: true);
    await c.read(rewardsBalanceControllerProvider.notifier).setAutoSpend(true);
    final after = await c.read(rewardsBalanceControllerProvider.future);

    expect(after?.autoSpend, isTrue);
    expect(api.calls.where((x) => x == 'rewards').length, 2);
  });

  test('inviting a friend spends the points once and refreshes balance and history', () async {
    final api = FakeAccountApi(points: const RewardsBalance(balance: 60));
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(rewardsBalanceControllerProvider, (_, _) {});
    final hist = c.listen(rewardsHistoryProvider, (_, _) {});
    addTearDown(sub.close);
    addTearDown(hist.close);
    await c.read(rewardsBalanceControllerProvider.future);
    await c.read(rewardsHistoryProvider.future);

    api.points = const RewardsBalance(balance: 10);
    final r = await c.read(rewardsBalanceControllerProvider.notifier).inviteFriend();

    expect((r as WriteOk<PromocodeReward>).value.promoCode, 'AMI-4242');
    expect((await c.read(rewardsBalanceControllerProvider.future))?.balance, 10);
    await c.read(rewardsHistoryProvider.future);
    expect(api.calls.where((x) => x == 'promocode').length, 1);
    expect(api.calls.where((x) => x == 'history 0').length, 2);
  });

  test('history: first page, then more until the last one', () async {
    final api = FakeAccountApi()
      ..historyPages = [
        ApiPage(items: [_move('a', 10), _move('b', 5)], number: 0, isLast: false),
        ApiPage(items: [_move('c', 10)], number: 1),
      ];
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(rewardsHistoryProvider, (_, _) {});
    addTearDown(sub.close);

    final first = await c.read(rewardsHistoryProvider.future);
    expect([for (final m in first!.items) m.id], ['a', 'b']);
    expect(first.complete, isFalse);

    await c.read(rewardsHistoryProvider.notifier).loadMore();
    final all = c.read(rewardsHistoryProvider).value!;
    expect([for (final m in all.items) m.id], ['a', 'b', 'c']);
    expect(all.complete, isTrue);

    await c.read(rewardsHistoryProvider.notifier).loadMore();
    expect(
      api.calls.where((x) => x.startsWith('history')).length,
      2,
      reason: 'nothing after the last page',
    );
  });

  test('the programme is read from the contract content', () async {
    final content = FakeContentApi(
      config: RewardsConfiguration([
        RewardRule.fromJson(const {
          'name': 'BIKE_BOOKING',
          'type': 'VALUATION',
          'enable': true,
          'reward': 10,
        }),
      ]),
    );
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(content: content),
      ],
    );
    addTearDown(c.dispose);
    final config = await c.read(rewardsProgramProvider('toulouse').future);
    expect(config.bookingCost, 10);
  });
}
