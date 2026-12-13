import 'package:biclou/data/account/models/subscription.dart';
import 'package:biclou/domain/account_summary.dart';
import 'package:flutter_test/flutter_test.dart';

Subscription _sub(
  String id, {
  DateTime? start,
  DateTime? end,
  bool locked = false,
  int? offerId = 7,
}) => Subscription.fromJson({
  'id': id,
  'type': 'LT',
  'isLocked': locked,
  'periods': [
    {
      'id': 'p-$id',
      'offerId': offerId,
      if (start != null) 'validityStart': start.toIso8601String(),
      if (end != null) 'validityEnd': end.toIso8601String(),
    },
  ],
});

void main() {
  group('initials', () {
    test('first letters of first and last name, upper case', () {
      expect(initials('etienne', 'Bouche', null), 'EB');
      expect(
        initials('Élodie', "d'Arc", null),
        'ÉA',
        reason: 'the particle does not give the initial',
      );
    });

    test('one name alone gives one letter', () {
      expect(initials('Ana', null, null), 'A');
      expect(initials(' ', 'Martin', null), 'M');
    });

    test('falls back to the e-mail, then to nothing', () {
      expect(initials(null, null, 'zoe@example.org'), 'Z');
      expect(initials(null, null, null), '');
    });
  });

  group('maskEmail', () {
    test('keeps the first letter and the domain', () {
      expect(maskEmail('etienne@example.com'), 'e••••••@example.com');
    });

    test('a one-letter local part is fully hidden', () {
      expect(maskEmail('a@b.fr'), '•@b.fr');
    });

    test('a value without @ is hidden but its ends', () {
      expect(maskEmail('jdupont42'), 'j•••••••2');
    });
  });

  group('maskPhone', () {
    test('keeps the dial prefix and the last four digits', () {
      expect(maskPhone('+33612343417'), '+336 •••• 3417');
    });

    test('a short value is fully hidden', () {
      expect(maskPhone('1234'), '••••');
    });
  });

  group('currentSubscription', () {
    final now = DateTime.utc(2026, 12, 12, 10);

    test('none when the list is empty or nothing covers now', () {
      expect(currentSubscription(const [], now), isNull);
      final past = _sub('a', start: DateTime.utc(2025), end: DateTime.utc(2026));
      expect(currentSubscription([past], now), isNull);
    });

    test('the period covering now, with its offer and end', () {
      final s = _sub('a', start: DateTime.utc(2026, 7, 2), end: DateTime.utc(2027, 7, 2));
      final c = currentSubscription([s], now)!;
      expect(c.subscription.id, 'a');
      expect(c.offerId, 7);
      expect(c.validUntil, DateTime.utc(2027, 7, 2));
      expect(c.usable, isTrue);
    });

    test('prefers a usable subscription, then the one ending last', () {
      final locked = _sub(
        'locked',
        start: DateTime.utc(2026),
        end: DateTime.utc(2028),
        locked: true,
      );
      final short = _sub(
        'short',
        start: DateTime.utc(2026, 12, 12),
        end: DateTime.utc(2026, 12, 13),
      );
      final long = _sub('long', start: DateTime.utc(2026, 7, 2), end: DateTime.utc(2027, 7, 2));
      expect(currentSubscription([locked, short, long], now)!.subscription.id, 'long');
      expect(currentSubscription([locked], now)!.usable, isFalse);
    });
  });
}
