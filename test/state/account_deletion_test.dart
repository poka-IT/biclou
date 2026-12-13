import 'dart:async';

import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/account_deletion.dart';
import 'package:biclou/state/account_deletion.dart';
import 'package:biclou/state/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_account_deletion.dart';
import '../support/fakes.dart';

const _toulouse = (contract: 'toulouse', accountId: 'acc-1');

void main() {
  late FakeAccountDeletion service;
  late FakeCitySessions cities;
  late ProviderContainer c;

  setUp(() {
    service = FakeAccountDeletion();
    cities = FakeCitySessions(signedInCities({'toulouse': 'acc-1', 'lyon': 'acc-2'}));
    c = testContainer(
      overrides: [
        ...testOverrides(),
        citySessionsProvider.overrideWith(() => cities),
        accountDeletionServiceProvider.overrideWith((ref, _) => service),
      ],
    );
    addTearDown(c.dispose);
  });

  AccountDeletionFlow flow() => c.read(accountDeletionFlowProvider(_toulouse).notifier);
  DeletionProgress progress() => c.read(accountDeletionFlowProvider(_toulouse));

  test('a deleted account signs out its city only', () async {
    final sub = c.listen(accountDeletionFlowProvider(_toulouse), (_, _) {});
    addTearDown(sub.close);
    expect(progress().canSend, isTrue);

    await flow().delete();

    expect(progress().outcome, isA<AccountDeleted>());
    expect(progress().canSend, isFalse);
    expect(cities.signOuts, ['toulouse']);
    expect(c.read(citySessionsProvider).byContract.keys, ['lyon']);
  });

  test('a tap during the request sends nothing more', () async {
    final sub = c.listen(accountDeletionFlowProvider(_toulouse), (_, _) {});
    addTearDown(sub.close);
    service.gate = Completer();

    final first = flow().delete();
    expect(progress().sending, isTrue);
    await flow().delete();
    service.gate!.complete();
    await first;

    expect(service.sends, 1);
  });

  test('a refusal keeps the session and allows a new request', () async {
    final sub = c.listen(accountDeletionFlowProvider(_toulouse), (_, _) {});
    addTearDown(sub.close);
    service.sendOutcome = DeletionRefused(
      AppFailure(FailureKind.business, code: 'x', operation: 'test'),
    );

    await flow().delete();

    expect(progress().outcome, isA<DeletionRefused>());
    expect(cities.signOuts, isEmpty);
    expect(progress().canSend, isTrue);
  });

  test('an unknown outcome is read back, never sent again', () async {
    final sub = c.listen(accountDeletionFlowProvider(_toulouse), (_, _) {});
    addTearDown(sub.close);
    service
      ..sendOutcome = DeletionUnknown(AppFailure(FailureKind.timeout, operation: 'test'))
      ..checkOutcome = DeletionUnknown(AppFailure(FailureKind.offline, operation: 'test'));

    await flow().delete();
    expect(progress().mustCheck, isTrue);
    await flow().delete();
    expect(service.sends, 1, reason: 'the first request may have been applied');

    await flow().check();
    expect(service.checks, 1);
    expect(progress().outcome, isA<DeletionUnknown>());
    expect(cities.signOuts, isEmpty);

    service.checkOutcome = const AccountDeleted();
    await flow().check();
    expect(progress().outcome, isA<AccountDeleted>());
    expect(cities.signOuts, ['toulouse']);
    expect(service.sends, 1);
  });

  test('an unknown outcome outlives the screen', () async {
    service.sendOutcome = DeletionUnknown(AppFailure(FailureKind.timeout, operation: 'test'));
    final sub = c.listen(accountDeletionFlowProvider(_toulouse), (_, _) {});
    await flow().delete();
    sub.close();
    await c.pump();

    expect(progress().outcome, isA<DeletionUnknown>());
    await flow().delete();
    expect(service.sends, 1);
  });
}
