import 'package:biclou/data/account/models/rewards.dart';
import 'package:biclou/domain/account_rewards.dart';
import 'package:flutter_test/flutter_test.dart';

RewardRule _rule(String name, {String type = 'RULE', bool enable = true, int reward = 10}) =>
    RewardRule.fromJson({'name': name, 'type': type, 'enable': enable, 'reward': reward});

/// Toulouse's programme (docs/api.md §7.4).
final _toulouse = RewardsConfiguration([
  _rule('START_STATION_FULL'),
  _rule('END_STATION_EMPTY'),
  _rule('RATE_BIKE', reward: 5),
  _rule('TRIP_BONUS', enable: false),
  _rule('START_TRIP_OVERFLOW', enable: false, reward: 0),
  _rule('CURRENCY', type: 'VALUATION', reward: 1),
  _rule('PROMOCODE', type: 'VALUATION', reward: 50),
  _rule('BIKE_BOOKING', type: 'VALUATION', reward: 10),
]);

void main() {
  group('pointsProgress', () {
    test('20 points: booking reached, 30 more for the friend ticket', () {
      final p = pointsProgress(20, _toulouse);
      expect(
        [for (final m in p.milestones) (m.goal, m.cost, m.reached)],
        [(PointsGoal.booking, 10, true), (PointsGoal.friendTicket, 50, false)],
      );
      expect(p.next?.goal, PointsGoal.friendTicket);
      expect(p.remaining, 30);
      expect(p.fraction, closeTo(0.4, 1e-9));
    });

    test('above every goal: full bar, nothing next', () {
      final p = pointsProgress(80, _toulouse);
      expect(p.next, isNull);
      expect(p.remaining, isNull);
      expect(p.fraction, 1.0);
    });

    test('a disabled valuation is not a goal', () {
      final config = RewardsConfiguration([
        _rule('PROMOCODE', type: 'VALUATION', reward: 50, enable: false),
      ]);
      final p = pointsProgress(20, config);
      expect(p.milestones, isEmpty);
      expect(p.fraction, isNull);
    });

    test('without a programme there is no goal', () {
      expect(pointsProgress(20, null).milestones, isEmpty);
    });

    test('a negative balance counts as zero', () {
      expect(pointsProgress(-5, _toulouse).fraction, 0.0);
    });
  });

  group('earningRules', () {
    test('enabled earning rules with a reward, largest first', () {
      final rules = earningRules(_toulouse);
      expect(
        [for (final r in rules) r.name],
        [RewardRuleName.startStationFull, RewardRuleName.endStationEmpty, RewardRuleName.rateBike],
      );
    });
  });

  group('pointValueCents', () {
    test('the CURRENCY valuation, else null', () {
      expect(pointValueCents(_toulouse), 1);
      expect(pointValueCents(const RewardsConfiguration([])), isNull);
    });
  });
}
