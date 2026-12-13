import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/account/models/account.dart';
import '../data/api/api_client.dart';
import '../domain/account_profile.dart';
import 'account.dart';

part 'account_profile_edit.g.dart';

/// Saves profile changes. The state is true while a save is under way.
@riverpod
class ProfileSaver extends _$ProfileSaver {
  @override
  bool build() => false;

  /// Sends [patch] (`PATCH /accounts/{id}`, idempotent). An uncertain
  /// outcome is settled by reading the profile back ([patchApplied],
  /// docs/api.md §4.4). On success the profile is read again.
  Future<WriteResult<Account>> save(AccountPatch patch) async {
    final api = ref.read(accountApiProvider);
    if (api == null) {
      return WriteFailed(
        AppFailure(FailureKind.sessionExpired, operation: 'account.update'),
        certain: true,
      );
    }
    if (patch.isEmpty) {
      final current = await ref.read(accountProfileProvider.future);
      if (current != null) return WriteOk(current);
    }
    state = true;
    try {
      var result = await api.updateAccount(patch);
      if (result case WriteFailed(certain: false)) {
        try {
          final now = await api.account();
          if (patchApplied(now, patch)) result = WriteOk(now);
        } on AppFailure catch (f) {
          log.failure('account', f, 'profile re-read failed');
        }
      }
      // Field names only: the values are personal data.
      log.i('account', 'profile update', {
        'fields': patch.toJson().keys.toList(),
        'ok': result is WriteOk,
      });
      if (result is WriteOk && ref.mounted) ref.invalidate(accountProfileProvider);
      return result;
    } finally {
      if (ref.mounted) state = false;
    }
  }
}
