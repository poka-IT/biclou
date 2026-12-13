import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/state/account_bookmarks.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/account/fakes.dart';
import '../support/fakes.dart';

void main() {
  test('null when signed out', () async {
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(session: FakeSessionController(const SignedOut())),
      ],
    );
    addTearDown(c.dispose);
    expect(await c.read(stationBookmarksProvider.future), isNull);
  });

  test('read from the profile', () async {
    final api = FakeAccountApi(
      profile: const Account(id: 'acc-1', stationBookmarks: [12, 40]),
    );
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    expect(await c.read(stationBookmarksProvider.future), [12, 40]);
  });

  test('toggling adds, then removes, and re-reads the profile after each success', () async {
    final api = FakeAccountApi(
      profile: const Account(id: 'acc-1', stationBookmarks: [12]),
    );
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(stationBookmarksProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(stationBookmarksProvider.future);

    final add = c.read(stationBookmarksProvider.notifier).toggle(40);
    expect(c.read(stationBookmarksProvider).value, [12, 40], reason: 'shown at once');
    api.profile = const Account(id: 'acc-1', stationBookmarks: [12, 40]);
    expect(await add, isA<WriteOk<void>>());
    expect(await c.read(stationBookmarksProvider.future), [12, 40]);

    api.profile = const Account(id: 'acc-1', stationBookmarks: [40]);
    await c.read(stationBookmarksProvider.notifier).toggle(12);
    expect(await c.read(stationBookmarksProvider.future), [40]);
    expect(api.calls.where((x) => x.startsWith('bookmark')), [
      'bookmark.add 40',
      'bookmark.remove 12',
    ]);
    expect(api.calls.where((x) => x == 'account').length, 3);
  });

  test('a certain failure puts the list back', () async {
    final api = FakeAccountApi(
      profile: const Account(id: 'acc-1', stationBookmarks: [12]),
    )..bookmarkResult = WriteFailed(AppFailure(FailureKind.offline), certain: true);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(stationBookmarksProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(stationBookmarksProvider.future);

    final r = await c.read(stationBookmarksProvider.notifier).toggle(40);

    expect(r, isA<WriteFailed<void>>());
    expect(c.read(stationBookmarksProvider).value, [12]);
  });

  group('an uncertain failure is settled by the re-read profile', () {
    // A Tomcat 500 on POST stationbookmarks (user report, 2026-12-13).
    final tomcat500 = WriteFailed<void>(
      AppFailure(FailureKind.serviceDown, status: 500, operation: 'bookmark.add'),
      certain: false,
    );

    test('applied after all: a success, no error to show', () async {
      final api = FakeAccountApi(
        profile: const Account(id: 'acc-1', stationBookmarks: [12]),
      )..bookmarkResult = tomcat500;
      final c = testContainer(
        overrides: [
          ...testOverrides(),
          ...accountOverrides(api: api),
        ],
      );
      addTearDown(c.dispose);
      final sub = c.listen(stationBookmarksProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(stationBookmarksProvider.future);

      final add = c.read(stationBookmarksProvider.notifier).toggle(40);
      api.profile = const Account(id: 'acc-1', stationBookmarks: [12, 40]);

      expect(await add, isA<WriteOk<void>>());
      expect(await c.read(stationBookmarksProvider.future), [12, 40]);
      expect(api.calls.where((x) => x.startsWith('bookmark')), ['bookmark.add 40']);
    });

    test('not applied: the failure is reported and the list follows the profile', () async {
      final api = FakeAccountApi(
        profile: const Account(id: 'acc-1', stationBookmarks: [12]),
      )..bookmarkResult = tomcat500;
      final c = testContainer(
        overrides: [
          ...testOverrides(),
          ...accountOverrides(api: api),
        ],
      );
      addTearDown(c.dispose);
      final sub = c.listen(stationBookmarksProvider, (_, _) {});
      addTearDown(sub.close);
      await c.read(stationBookmarksProvider.future);

      final r = await c.read(stationBookmarksProvider.notifier).toggle(40);

      expect(r, isA<WriteFailed<void>>());
      expect(await c.read(stationBookmarksProvider.future), [12]);
      expect(api.calls.where((x) => x.startsWith('bookmark')), ['bookmark.add 40']);
    });
  });

  test('a second tap on a station being written is ignored', () async {
    final api = FakeAccountApi(profile: const Account(id: 'acc-1'));
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(stationBookmarksProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(stationBookmarksProvider.future);

    final notifier = c.read(stationBookmarksProvider.notifier);
    final first = notifier.toggle(7);
    final second = await notifier.toggle(7);
    await first;

    expect(second, isNull);
    expect(api.calls.where((x) => x.startsWith('bookmark')), ['bookmark.add 7']);
  });
}
