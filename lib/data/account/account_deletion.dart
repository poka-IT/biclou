import '../../core/error/failure.dart';
import '../../core/log/log.dart';
import '../api/api_client.dart';
import 'account_api.dart';
import 'models/process.dart';

/// Where a request to delete the account stands once its answer is known
/// (docs/api.md §6.6).
sealed class DeletionOutcome {
  const DeletionOutcome();

  /// Whether the user may send a new request: only when the last one
  /// certainly changed nothing. An unknown outcome is read back first,
  /// never sent again (docs/api.md §4.4).
  bool get allowsNewRequest;
}

/// The operator deleted the account.
final class AccountDeleted extends DeletionOutcome {
  const AccountDeleted();

  @override
  bool get allowsNewRequest => false;
}

/// Certainly not deleted: the operator refused, or the request never left.
final class DeletionRefused extends DeletionOutcome {
  const DeletionRefused(this.failure);

  final AppFailure failure;

  @override
  bool get allowsNewRequest => true;
}

/// The answer was lost, and the account read back is still there: the
/// request was not applied.
final class DeletionNotApplied extends DeletionOutcome {
  const DeletionNotApplied();

  @override
  bool get allowsNewRequest => true;
}

/// The answer was lost and the read back could not settle it. [failure]
/// is the last one met.
final class DeletionUnknown extends DeletionOutcome {
  const DeletionUnknown(this.failure);

  final AppFailure failure;

  @override
  bool get allowsNewRequest => false;
}

/// What the answer to the deletion request says by itself; null when only
/// reading the account back can tell (docs/api.md §4.4).
///
/// A process answers 200 even when it fails (`inError`). A process left
/// `toResume` waits for an outside step that a deletion does not have:
/// read back as well.
DeletionOutcome? deletionAnswer(WriteResult<ProcessResult> result) => switch (result) {
  WriteOk(:final value) when value.succeeded => const AccountDeleted(),
  WriteOk(:final value) when value.inError => DeletionRefused(value.failure('account.delete')!),
  WriteOk() => null,
  WriteFailed(:final failure, certain: true) => DeletionRefused(failure),
  WriteFailed(certain: false) => null,
};

/// Deletes the account of one city: the process `ACCOUNT_UNSUBSCRIBE`
/// (DC §6.5, docs/api.md §6.6), sent once. A lost answer is settled by
/// reading the account back ([AccountApi.accountExists]), never by a second
/// request.
///
/// Not `final`: tests substitute it with `implements`.
class AccountDeletion {
  AccountDeletion(this._api);

  final AccountApi _api;

  /// Sends the request and settles its answer.
  Future<DeletionOutcome> send() async {
    final result = await _api.runProcess(ProcessRequest.accountUnsubscribe());
    final outcome = deletionAnswer(result);
    if (outcome != null) return _logged(outcome, 'answer');
    if (result case WriteFailed(:final failure)) {
      log.failure('account', failure, 'deletion answer lost, reading the account back');
    } else {
      log.w('account', 'deletion process left to resume, reading the account back');
    }
    return check();
  }

  /// Reads the account back after an unknown outcome. Sends nothing.
  Future<DeletionOutcome> check() async {
    try {
      final exists = await _api.accountExists();
      return _logged(exists ? const DeletionNotApplied() : const AccountDeleted(), 'read back');
    } on AppFailure catch (f) {
      return _logged(DeletionUnknown(f), 'read back');
    }
  }

  DeletionOutcome _logged(DeletionOutcome outcome, String from) {
    final data = {'contract': _api.contract, 'from': from};
    switch (outcome) {
      case AccountDeleted():
        log.i('account', 'account deleted', data);
      case DeletionRefused(:final failure):
        log.failure('account', failure, 'account deletion refused');
      case DeletionNotApplied():
        log.i('account', 'account deletion not applied, the account is still there', data);
      case DeletionUnknown(:final failure):
        log.failure('account', failure, 'account deletion still unknown');
    }
    return outcome;
  }
}
