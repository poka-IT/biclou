import 'package:biclou/core/json.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/account/models/common.dart';
import 'package:biclou/data/account/models/subscription.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';

void main() {
  group('Account', () {
    late Account account;

    setUp(() => account = Account.fromJson(fixtureJson('account.json')! as Json));

    test('reads the profile', () {
      expect(account.id, '11111111-1111-4111-8111-111111111111');
      expect(account.type, AccountType.endUser);
      expect(account.firstName, 'Camille');
      expect(account.address, const PostalAddress(name: "1 rue de l'Exemple", complement: ''));
      expect(account.zipCode, '31000');
      expect(account.birthDate, '1990-01-01');
      expect(account.optInSystem, OptIn.seen);
      expect(account.isComplete, isTrue);
      expect(account.isLocked, isFalse);
      expect(account.createdAt, DateTime.utc(2019, 4, 2, 10, 20, 34, 345));
    });

    test('maps an unknown opt-in value to unknown', () {
      expect(account.optInPartner, OptIn.unknown);
    });

    test('reads bookmarks of mixed shapes, without duplicates', () {
      expect(account.stationBookmarks, [2002, 45, 12, 7]);
    });

    test('compares by value', () {
      final again = Account.fromJson(fixtureJson('account.json')! as Json);
      expect(again, account);
      expect(again.hashCode, account.hashCode);
      final changed = fixtureJson('account.json')! as Json;
      changed['stations'] = [2002];
      expect(Account.fromJson(changed), isNot(account));
    });

    test('a minimal profile still parses, with defaults', () {
      final a = Account.fromJson({'id': 'x'});
      expect(a.type, AccountType.unknown);
      expect(a.stationBookmarks, isEmpty);
      expect(a.isComplete, isFalse);
      expect(a.address, isNull);
    });

    test('a profile without id is rejected', () {
      expect(() => Account.fromJson({'email': 'a@b.c'}), throwsFormatException);
    });
  });

  test('AccountPatch sends only the fields set', () {
    expect(const AccountPatch().isEmpty, isTrue);
    expect(
      const AccountPatch(
        phoneNumber: '+33600000000',
        address: PostalAddress(name: '1 rue de test'),
      ).toJson(),
      {
        'phoneNumber': '+33600000000',
        'address': {'name': '1 rue de test', 'complement': ''},
      },
    );
  });

  test('alerts: blocking flag from either field, unknown values kept, bad items skipped', () {
    final alerts = parseList(fixtureJson('alerts.json'), AccountAlert.fromJson, 'alert');
    expect(alerts, hasLength(3));
    expect(alerts[0].kind, AlertKind.noValidSubscriptions);
    expect(alerts[0].isBlockingStatus, isTrue);
    expect(alerts[1].kind, AlertKind.expiringCard);
    expect(alerts[1].isBlockingStatus, isFalse);
    expect(alerts[2].kind, AlertKind.unknown);
    expect(alerts[2].value, 'A_FUTURE_ALERT');
    expect(alerts[2].isBlockingStatus, isTrue);
  });

  test('cgau state', () {
    final s = AccountCgauState.fromJson({
      'vlsCgauValidated': true,
      'parkingCgauValidated': 'false',
    });
    expect(s.vls, isTrue);
    expect(s.vld, isFalse);
    expect(s.parking, isFalse);
  });

  group('Subscription', () {
    late List<Subscription> subs;

    setUp(() => subs = parseList(fixtureJson('subscriptions.json'), Subscription.fromJson, 's'));

    test('skips the item without id', () => expect(subs, hasLength(2)));

    test('reads a ticket', () {
      final s = subs[0];
      expect(s.type, PlanType.st);
      expect(s.displayRef, 'S0AB');
      expect(s.badgeId, 1100401);
      expect(s.periods.single.offerId, 1100801);
      expect(s.periods.single.platform, Platform.mobile);
      expect(s.periods.single.validityEnd, DateTime.utc(2026, 3, 2, 10, 13));
      expect(s.hasStatus(SubscriptionStatus.badgeWaitingAssociation), isTrue);
      expect(s.isUsable, isTrue);
      expect(s.periodAt(DateTime.utc(2026, 3, 1, 12)), isNotNull);
      expect(s.periodAt(DateTime.utc(2026, 3, 3)), isNull);
    });

    test('reads offerId from subscriptionOptions, keeps unknown statuses, honours locking', () {
      final s = subs[1];
      expect(s.type, PlanType.lt);
      expect(s.periods.first.offerId, 1101353);
      expect(s.lastPeriod!.id, '33333333-3333-4333-8333-333333333335');
      expect(s.lastPeriod!.renewalDetails!.autoRenewalButton, isTrue);
      expect(s.statuses.map((e) => e.status), [
        SubscriptionStatus.incompleteFile,
        SubscriptionStatus.unknown,
      ]);
      expect(s.statuses[1].value, 'A_NEW_STATUS');
      expect(s.isUsable, isFalse);
    });
  });
}
