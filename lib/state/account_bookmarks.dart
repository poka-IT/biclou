import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../core/error/failure.dart';
import '../core/log/log.dart';
import '../data/api/api_client.dart';
import 'account.dart';

part 'account_bookmarks.g.dart';

/// Favourite stations of the signed-in account (the `stations` of the
/// profile, docs/api.md §5.5), null when signed out.
///
/// A toggle shows at once. A success re-reads the profile (one request);
/// a certain failure puts the list back; an uncertain one re-reads the
/// profile, which settles it (docs/api.md §4.4).
@riverpod
class StationBookmarks extends _$StationBookmarks {
  final _pending = <int>{};

  @override
  Future<List<int>?> build() async {
    if (ref.watch(accountApiProvider) == null) return null;
    final account = await ref.watch(accountProfileProvider.future);
    return account?.stationBookmarks ?? const [];
  }

  /// Whether a write on [station] is under way.
  bool isPending(int station) => _pending.contains(station);

  /// Adds or removes [station]. Null when nothing was sent: signed out,
  /// list not loaded, or a write on this station already under way.
  Future<WriteResult<void>?> toggle(int station) async {
    final api = ref.read(accountApiProvider);
    final before = state.value;
    if (api == null || before == null || !_pending.add(station)) return null;
    final adding = !before.contains(station);
    state = AsyncData(
      adding
          ? [...before, station]
          : [
              for (final n in before)
                if (n != station) n,
            ],
    );
    try {
      final result = adding
          ? await api.addStationBookmark(station)
          : await api.removeStationBookmark(station);
      log.i('account', adding ? 'bookmark added' : 'bookmark removed', {
        'station': station,
        'ok': result is WriteOk,
      });
      if (!ref.mounted) return result;
      if (result case WriteFailed(certain: true)) {
        state = AsyncData(before);
        return result;
      }
      ref.invalidate(accountProfileProvider);
      if (result is WriteOk) return result;
      // Uncertain: the re-read profile says whether the write applied, and
      // only a write that did not apply is reported (docs/api.md §4.4).
      final fresh = ref.read(accountProfileProvider.future);
      try {
        final present = (await fresh)?.stationBookmarks.contains(station) ?? false;
        final applied = present == adding;
        log.i('account', 'bookmark settled by re-read', {'station': station, 'applied': applied});
        return applied ? const WriteOk(null) : result;
      } on AppFailure catch (e) {
        log.failure('account', e);
        return result;
      }
    } on AppFailure {
      if (ref.mounted) state = AsyncData(before);
      rethrow;
    } finally {
      _pending.remove(station);
    }
  }
}
