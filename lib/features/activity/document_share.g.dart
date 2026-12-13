// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'document_share.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The share sheet; widget tests replace it, a plugin call never ends in
/// the simulated clock.
// keepAlive: stateless service.

@ProviderFor(documentSharer)
final documentSharerProvider = DocumentSharerProvider._();

/// The share sheet; widget tests replace it, a plugin call never ends in
/// the simulated clock.
// keepAlive: stateless service.

final class DocumentSharerProvider
    extends $FunctionalProvider<ShareDocument, ShareDocument, ShareDocument>
    with $Provider<ShareDocument> {
  /// The share sheet; widget tests replace it, a plugin call never ends in
  /// the simulated clock.
  // keepAlive: stateless service.
  DocumentSharerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'documentSharerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$documentSharerHash();

  @$internal
  @override
  $ProviderElement<ShareDocument> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ShareDocument create(Ref ref) {
    return documentSharer(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShareDocument value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShareDocument>(value),
    );
  }
}

String _$documentSharerHash() => r'f7ff69a1d07a0e6f79ff876f2dd07ff155383168';
