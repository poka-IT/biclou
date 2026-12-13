import 'dart:async';

import 'package:biclou/data/account/account_deletion.dart';

/// An [AccountDeletion] that answers what the test sets, counts the
/// requests and the read backs, and holds a request in flight on [gate].
class FakeAccountDeletion implements AccountDeletion {
  DeletionOutcome sendOutcome = const AccountDeleted();
  DeletionOutcome checkOutcome = const AccountDeleted();
  Completer<void>? gate;
  int sends = 0;
  int checks = 0;

  @override
  Future<DeletionOutcome> send() async {
    sends++;
    await gate?.future;
    return sendOutcome;
  }

  @override
  Future<DeletionOutcome> check() async {
    checks++;
    return checkOutcome;
  }
}
