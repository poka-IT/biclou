// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sign_out.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(webLoginCookies)
final webLoginCookiesProvider = WebLoginCookiesProvider._();

final class WebLoginCookiesProvider
    extends
        $FunctionalProvider<WebLoginCookies, WebLoginCookies, WebLoginCookies>
    with $Provider<WebLoginCookies> {
  WebLoginCookiesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'webLoginCookiesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$webLoginCookiesHash();

  @$internal
  @override
  $ProviderElement<WebLoginCookies> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WebLoginCookies create(Ref ref) {
    return webLoginCookies(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WebLoginCookies value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WebLoginCookies>(value),
    );
  }
}

String _$webLoginCookiesHash() => r'dc6aec4247029a68040ba14c3364ab35de4acd06';
