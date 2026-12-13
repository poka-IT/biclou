import 'package:biclou/data/account/models/offer.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/state/account_home.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/account/fakes.dart';
import '../support/fakes.dart';

Subscription _sub({int offerId = 1100201}) => Subscription.fromJson({
  'id': 'sub-1',
  'type': 'LT',
  'periods': [
    {'id': 'p1', 'offerId': offerId, 'validityStart': '2026-07-02', 'validityEnd': '2027-07-02'},
  ],
});

void main() {
  final now = DateTime.utc(2026, 12, 12, 10);

  test('the current plan with its offer title', () async {
    final api = FakeAccountApi(subscriptionList: [_sub()]);
    final content = FakeContentApi()
      ..offersById = {
        1100201: Offer.fromJson(const {'id': 1100201, 'title': '1 an Essentiel'}),
      };
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api, content: content),
      ],
    );
    addTearDown(c.dispose);

    final plan = await withClock(Clock.fixed(now), () => c.read(currentPlanProvider.future));

    expect(plan?.title, '1 an Essentiel');
    expect(plan?.validUntil, DateTime.utc(2027, 7, 2));
    expect(plan?.active, isTrue);
  });

  test('an offer that cannot be read leaves the title empty', () async {
    final api = FakeAccountApi(subscriptionList: [_sub(offerId: 9)]);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api, content: FakeContentApi()),
      ],
    );
    addTearDown(c.dispose);

    final plan = await withClock(Clock.fixed(now), () => c.read(currentPlanProvider.future));

    expect(plan, isNotNull);
    expect(plan!.title, isNull);
  });

  test('no plan without a current subscription', () async {
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(content: FakeContentApi()),
      ],
    );
    addTearDown(c.dispose);
    expect(await withClock(Clock.fixed(now), () => c.read(currentPlanProvider.future)), isNull);
  });
}
