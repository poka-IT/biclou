// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_bookmarks.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Favourite stations of the signed-in account (the `stations` of the
/// profile, docs/api.md §5.5), null when signed out.
///
/// A toggle shows at once. A success re-reads the profile (one request);
/// a certain failure puts the list back; an uncertain one re-reads the
/// profile, which settles it (docs/api.md §4.4).

@ProviderFor(StationBookmarks)
final stationBookmarksProvider = StationBookmarksProvider._();

/// Favourite stations of the signed-in account (the `stations` of the
/// profile, docs/api.md §5.5), null when signed out.
///
/// A toggle shows at once. A success re-reads the profile (one request);
/// a certain failure puts the list back; an uncertain one re-reads the
/// profile, which settles it (docs/api.md §4.4).
final class StationBookmarksProvider
    extends $AsyncNotifierProvider<StationBookmarks, List<int>?> {
  /// Favourite stations of the signed-in account (the `stations` of the
  /// profile, docs/api.md §5.5), null when signed out.
  ///
  /// A toggle shows at once. A success re-reads the profile (one request);
  /// a certain failure puts the list back; an uncertain one re-reads the
  /// profile, which settles it (docs/api.md §4.4).
  StationBookmarksProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stationBookmarksProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stationBookmarksHash();

  @$internal
  @override
  StationBookmarks create() => StationBookmarks();
}

String _$stationBookmarksHash() => r'614bda46d29a561eaa291cd63011d0a9f00786dc';

/// Favourite stations of the signed-in account (the `stations` of the
/// profile, docs/api.md §5.5), null when signed out.
///
/// A toggle shows at once. A success re-reads the profile (one request);
/// a certain failure puts the list back; an uncertain one re-reads the
/// profile, which settles it (docs/api.md §4.4).

abstract class _$StationBookmarks extends $AsyncNotifier<List<int>?> {
  FutureOr<List<int>?> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<int>?>, List<int>?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<int>?>, List<int>?>,
              AsyncValue<List<int>?>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
