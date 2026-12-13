import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../domain/ride_pending.dart';
import 'environment.dart';
import 'session.dart';

part 'ride_pending.g.dart';

/// The writes of the signed-in account sent without a known outcome
/// (docs/api.md §4.4), mirrored from the preference `writes.pending`. The
/// unlock and booking controllers are its only writers: each change is
/// applied in memory first, synchronously, so that a second tap in the
/// same frame already sees it, then saved.
///
/// The controllers listen to it, so it lives as long as one of them does
/// (and they hold themselves alive while a write is in flight). Without
/// them, it is rebuilt from the preference, which then holds every change.
@riverpod
class RidePendingWrites extends _$RidePendingWrites {
  PendingWriteStore get _store => PendingWriteStore(ref.read(preferencesProvider));

  @override
  List<PendingWrite> build() {
    final key = ref.watch(accountKeyProvider);
    ref.watch(preferencesProvider);
    if (key == null) return const [];
    return _store.forAccount(key.contract, key.accountId);
  }

  /// The record blocking a new [kind] write of this account, if any.
  PendingWrite? blocking(PendingWriteKind kind) {
    for (final w in state) {
      if (w.kind == kind) return w;
    }
    return null;
  }

  /// Throws when the preference cannot be written: the caller must then
  /// not send the write.
  Future<void> add(PendingWrite write) async {
    state = [...state.where((w) => w.id != write.id), write];
    await _store.add(write);
  }

  Future<void> replace(PendingWrite write) async {
    state = [for (final w in state) w.id == write.id ? write : w];
    await _store.replace(write);
  }

  Future<void> remove(String id) async {
    state = [...state.where((w) => w.id != id)];
    await _store.remove(id);
  }
}
