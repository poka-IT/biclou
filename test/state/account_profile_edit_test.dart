import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/models/account.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:biclou/state/account.dart';
import 'package:biclou/state/account_profile_edit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/account/fakes.dart';
import '../support/fakes.dart';

void main() {
  const before = Account(id: 'acc-1', firstName: 'Ana', city: 'Toulouse');
  const after = Account(id: 'acc-1', firstName: 'Ana', city: 'Blagnac');
  const patch = AccountPatch(city: 'Blagnac');

  test('a success refreshes the profile', () async {
    final api = FakeAccountApi(profile: before);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(accountProfileProvider, (_, _) {});
    addTearDown(sub.close);
    await c.read(accountProfileProvider.future);

    api.profile = after;
    final r = await c.read(profileSaverProvider.notifier).save(patch);

    expect(r, isA<WriteOk<Account>>());
    expect(api.patches.single.toJson(), {'city': 'Blagnac'});
    expect((await c.read(accountProfileProvider.future))?.city, 'Blagnac');
  });

  test('an empty patch sends nothing', () async {
    final api = FakeAccountApi(profile: before);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);
    final r = await c.read(profileSaverProvider.notifier).save(const AccountPatch());
    expect(r, isA<WriteOk<Account>>());
    expect(api.patches, isEmpty);
  });

  test('an uncertain write the profile confirms is a success', () async {
    final api = FakeAccountApi(profile: after)
      ..updateResult = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);

    final r = await c.read(profileSaverProvider.notifier).save(patch);

    expect(r, isA<WriteOk<Account>>());
    expect(api.calls, ['updateAccount', 'account']);
  });

  test('an uncertain write the profile does not confirm stays uncertain', () async {
    final api = FakeAccountApi(profile: before)
      ..updateResult = WriteFailed(AppFailure(FailureKind.uncertain), certain: false);
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);

    final r = await c.read(profileSaverProvider.notifier).save(patch);

    expect(r, isA<WriteFailed<Account>>());
    expect((r as WriteFailed<Account>).certain, isFalse);
  });

  test('a certain refusal is returned as is, without re-read', () async {
    final api = FakeAccountApi(profile: before)
      ..updateResult = WriteFailed(
        AppFailure(FailureKind.business, code: 'accounts.exception.validation.failed', status: 400),
        certain: true,
      );
    final c = testContainer(
      overrides: [
        ...testOverrides(),
        ...accountOverrides(api: api),
      ],
    );
    addTearDown(c.dispose);

    final r = await c.read(profileSaverProvider.notifier).save(patch);

    expect((r as WriteFailed<Account>).failure.code, 'accounts.exception.validation.failed');
    expect(api.calls, ['updateAccount']);
  });
}
