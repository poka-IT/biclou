import 'package:biclou/core/error/failure.dart';
import 'package:biclou/data/account/account_api.dart';
import 'package:biclou/data/account/account_deletion.dart';
import 'package:biclou/data/account/models/process.dart';
import 'package:biclou/data/api/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_api.dart';

const _base = '/contracts/toulouse/accounts/acc-1';
const _send = 'POST $_base/processes';
const _read = 'GET $_base';

/// The answer of a process, as DC §6.5 measured it for the deletion.
FakeResponse _process({bool inError = false, bool toResume = false, String? code}) =>
    FakeResponse.json({
      'executionId': 519000010,
      'type': 'ACCOUNT_UNSUBSCRIBE',
      'inError': inError,
      'toResume': toResume,
      'results': <String, Object?>{},
      'error': code == null ? null : {'type': 'FUNCTIONAL', 'code': code},
    });

const _deletedPage = FakeResponse(
  403,
  '<html><body>HTTP Status 403</body></html>',
  contentType: 'text/html',
);

final _profile = FakeResponse.json({'id': 'acc-1', 'email': 'ana@example.org'});

FakeResponse _timeout(Recorded _) =>
    throw DioException(requestOptions: RequestOptions(), type: DioExceptionType.receiveTimeout);

void main() {
  late FakeAdapter adapter;
  late AccountDeletion deletion;
  late Responder respond;

  setUp(() {
    respond = (_) => FakeResponse.json(null);
    adapter = FakeAdapter((r) => respond(r));
    deletion = AccountDeletion(
      AccountApi(fakeClient(adapter), contract: 'toulouse', accountId: 'acc-1'),
    );
  });

  List<String> sent() => [for (final r in adapter.requests) '${r.method} ${r.path}'];

  group('send', () {
    test(
      'ACCOUNT_UNSUBSCRIBE from the mobile platform, sent once; a clean answer is final',
      () async {
        respond = routes({_send: (_) => _process()});
        expect(await deletion.send(), isA<AccountDeleted>());
        expect(sent(), [_send], reason: 'nothing to read back');
        expect(adapter.last.json, {
          'type': 'ACCOUNT_UNSUBSCRIBE',
          'parameters': {'platform': 'MOBILE'},
        });
      },
    );

    test('a process in error is a refusal, with its code', () async {
      respond = routes({_send: (_) => _process(inError: true, code: 'account.has.debt')});
      final outcome = await deletion.send();
      expect(
        outcome,
        isA<DeletionRefused>().having((o) => o.failure.code, 'code', 'account.has.debt'),
      );
      expect(sent(), [_send]);
    });

    test('a coded 4xx is a certain refusal, nothing read back', () async {
      respond = routes({_send: (_) => FakeResponse.error(400, 'process.invalid')});
      expect(
        await deletion.send(),
        isA<DeletionRefused>().having((o) => o.failure.code, 'code', 'process.invalid'),
      );
      expect(sent(), [_send]);
    });

    test('a lost answer is settled by reading the account, never by sending again', () async {
      respond = routes({_send: (_) => const FakeResponse(500, ''), _read: (_) => _deletedPage});
      expect(await deletion.send(), isA<AccountDeleted>());
      expect(sent().where((s) => s == _send), hasLength(1));
      expect(sent(), contains(_read));
    });

    test('a lost answer and the account still there: not applied', () async {
      respond = routes({_send: _timeout, _read: (_) => _profile});
      expect(await deletion.send(), isA<DeletionNotApplied>());
      expect(sent(), [_send, _read]);
    });

    test('a lost answer that the read back cannot settle stays unknown', () async {
      respond = routes({_send: (_) => const FakeResponse(502, ''), _read: _timeout});
      final outcome = await deletion.send();
      expect(
        outcome,
        isA<DeletionUnknown>().having((o) => o.failure.kind, 'kind', FailureKind.timeout),
      );
      expect(sent().where((s) => s == _send), hasLength(1));
    });

    test('a process left to resume is read back as well', () async {
      respond = routes({_send: (_) => _process(toResume: true), _read: (_) => _profile});
      expect(await deletion.send(), isA<DeletionNotApplied>());
      expect(sent(), [_send, _read]);
    });
  });

  group('check, after an unknown outcome', () {
    test('reads the account and never sends', () async {
      respond = routes({_read: (_) => _deletedPage});
      expect(await deletion.check(), isA<AccountDeleted>());

      respond = routes({_read: (_) => _profile});
      expect(await deletion.check(), isA<DeletionNotApplied>());

      respond = routes({_read: _timeout});
      expect(await deletion.check(), isA<DeletionUnknown>());

      expect(sent().where((s) => s.startsWith('POST')), isEmpty);
    });
  });

  group('deletionAnswer, the answer alone', () {
    const result = ProcessResult(type: ProcessType.accountUnsubscribe);
    final certain = WriteFailed<ProcessResult>(
      AppFailure(FailureKind.business, code: 'x', operation: 'test'),
      certain: true,
    );
    final uncertain = WriteFailed<ProcessResult>(
      AppFailure(FailureKind.serviceDown, operation: 'test'),
      certain: false,
    );

    test('settles what it can and leaves the rest to a read back', () {
      expect(deletionAnswer(const WriteOk(result)), isA<AccountDeleted>());
      expect(
        deletionAnswer(const WriteOk(ProcessResult(inError: true, error: ProcessError(code: 'c')))),
        isA<DeletionRefused>(),
      );
      expect(deletionAnswer(const WriteOk(ProcessResult(toResume: true))), isNull);
      expect(deletionAnswer(certain), isA<DeletionRefused>());
      expect(deletionAnswer(uncertain), isNull);
    });
  });

  test('a new request may leave only after a certain failure', () {
    final f = AppFailure(FailureKind.offline, operation: 'test');
    expect(const AccountDeleted().allowsNewRequest, isFalse);
    expect(DeletionUnknown(f).allowsNewRequest, isFalse, reason: 'read back first');
    expect(DeletionRefused(f).allowsNewRequest, isTrue);
    expect(const DeletionNotApplied().allowsNewRequest, isTrue);
  });
}
