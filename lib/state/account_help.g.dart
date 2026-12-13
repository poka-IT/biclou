// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'account_help.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The FAQ entries of one topic of a contract (`POST /faqs/search`), by
/// rank.

@ProviderFor(faqTopic)
final faqTopicProvider = FaqTopicFamily._();

/// The FAQ entries of one topic of a contract (`POST /faqs/search`), by
/// rank.

final class FaqTopicProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Faq>>,
          List<Faq>,
          FutureOr<List<Faq>>
        >
    with $FutureModifier<List<Faq>>, $FutureProvider<List<Faq>> {
  /// The FAQ entries of one topic of a contract (`POST /faqs/search`), by
  /// rank.
  FaqTopicProvider._({
    required FaqTopicFamily super.from,
    required ({String contract, FaqTopic topic}) super.argument,
  }) : super(
         retry: null,
         name: r'faqTopicProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$faqTopicHash();

  @override
  String toString() {
    return r'faqTopicProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<Faq>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<Faq>> create(Ref ref) {
    final argument = this.argument as ({String contract, FaqTopic topic});
    return faqTopic(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is FaqTopicProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$faqTopicHash() => r'8f44f3c4ea0cbca55a5a24e1ba64cc3ea0529484';

/// The FAQ entries of one topic of a contract (`POST /faqs/search`), by
/// rank.

final class FaqTopicFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<List<Faq>>,
          ({String contract, FaqTopic topic})
        > {
  FaqTopicFamily._()
    : super(
        retry: null,
        name: r'faqTopicProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The FAQ entries of one topic of a contract (`POST /faqs/search`), by
  /// rank.

  FaqTopicProvider call(({String contract, FaqTopic topic}) key) =>
      FaqTopicProvider._(argument: key, from: this);

  @override
  String toString() => r'faqTopicProvider';
}

/// The terms of use in force for bike sharing (`GET /cgau/VLS/valid`).

@ProviderFor(validTerms)
final validTermsProvider = ValidTermsFamily._();

/// The terms of use in force for bike sharing (`GET /cgau/VLS/valid`).

final class ValidTermsProvider
    extends $FunctionalProvider<AsyncValue<Cgau>, Cgau, FutureOr<Cgau>>
    with $FutureModifier<Cgau>, $FutureProvider<Cgau> {
  /// The terms of use in force for bike sharing (`GET /cgau/VLS/valid`).
  ValidTermsProvider._({
    required ValidTermsFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'validTermsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$validTermsHash();

  @override
  String toString() {
    return r'validTermsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Cgau> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Cgau> create(Ref ref) {
    final argument = this.argument as String;
    return validTerms(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ValidTermsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$validTermsHash() => r'c551e7229d985ef53f12cf748e9ab61a29152496';

/// The terms of use in force for bike sharing (`GET /cgau/VLS/valid`).

final class ValidTermsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Cgau>, String> {
  ValidTermsFamily._()
    : super(
        retry: null,
        name: r'validTermsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The terms of use in force for bike sharing (`GET /cgau/VLS/valid`).

  ValidTermsProvider call(String contract) =>
      ValidTermsProvider._(argument: contract, from: this);

  @override
  String toString() => r'validTermsProvider';
}

/// Sends messages to customer service. The state is true while sending.

@ProviderFor(SupportSender)
final supportSenderProvider = SupportSenderProvider._();

/// Sends messages to customer service. The state is true while sending.
final class SupportSenderProvider
    extends $NotifierProvider<SupportSender, bool> {
  /// Sends messages to customer service. The state is true while sending.
  SupportSenderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'supportSenderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$supportSenderHash();

  @$internal
  @override
  SupportSender create() => SupportSender();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$supportSenderHash() => r'7c64287e01fd4f8b25219208def3d30beeed6f96';

/// Sends messages to customer service. The state is true while sending.

abstract class _$SupportSender extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
