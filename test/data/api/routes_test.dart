import 'package:biclou/data/api/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiRoute.at', () {
    test('fills and encodes each placeholder', () {
      final call = Routes.accountId.at({'contract': 'toulouse', 'email': 'a b@x.fr'});
      expect(call.path, '/contracts/toulouse/accounts/a%20b%40x.fr/id');
      expect(call.route, same(Routes.accountId));
    });

    test('a missing value or an extra one is a programming error', () {
      expect(() => Routes.station.at({'contract': 'toulouse'}), throwsArgumentError);
      expect(
        () => Routes.station.at({'contract': 'toulouse', 'number': 1, 'other': 2}),
        throwsArgumentError,
      );
      expect(Routes.contracts.at().path, '/contracts');
    });
  });

  test('the writes the scan may send leave no trace by construction', () {
    final reversible = {
      for (final r in Routes.all)
        if (r.scan == Scan.reversible) r.name,
    };
    expect(reversible, {
      'faqs',
      'quote',
      'account.update',
      'bookmark.add',
      'bookmark.remove',
      'receipt',
      'rewards.autoSpend',
    });
    for (final r in Routes.all) {
      if (r.isRead) expect(r.scan, Scan.read, reason: r.name);
      if (!r.isRead) expect(r.scan, isNot(Scan.read), reason: r.name);
    }
  });
}
