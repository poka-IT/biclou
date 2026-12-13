// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'offers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The registered payment method; null when signed out.

@ProviderFor(paymentMethodInfo)
final paymentMethodInfoProvider = PaymentMethodInfoProvider._();

/// The registered payment method; null when signed out.

final class PaymentMethodInfoProvider
    extends
        $FunctionalProvider<
          AsyncValue<PaymentMethodInfo?>,
          PaymentMethodInfo?,
          FutureOr<PaymentMethodInfo?>
        >
    with
        $FutureModifier<PaymentMethodInfo?>,
        $FutureProvider<PaymentMethodInfo?> {
  /// The registered payment method; null when signed out.
  PaymentMethodInfoProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paymentMethodInfoProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentMethodInfoHash();

  @$internal
  @override
  $FutureProviderElement<PaymentMethodInfo?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PaymentMethodInfo?> create(Ref ref) {
    return paymentMethodInfo(ref);
  }
}

String _$paymentMethodInfoHash() => r'27c547f0f707205a9fa57da00e32509219313ec4';

/// What the account owes or holds, cents; null when signed out.

@ProviderFor(accountBalance)
final accountBalanceProvider = AccountBalanceProvider._();

/// What the account owes or holds, cents; null when signed out.

final class AccountBalanceProvider
    extends
        $FunctionalProvider<AsyncValue<Balance?>, Balance?, FutureOr<Balance?>>
    with $FutureModifier<Balance?>, $FutureProvider<Balance?> {
  /// What the account owes or holds, cents; null when signed out.
  AccountBalanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountBalanceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountBalanceHash();

  @$internal
  @override
  $FutureProviderElement<Balance?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Balance?> create(Ref ref) {
    return accountBalance(ref);
  }
}

String _$accountBalanceHash() => r'cab0b547018fa521ad017af39645791e3a96d8f5';

/// Past, current and future subscriptions; empty when signed out.

@ProviderFor(accountSubscriptions)
final accountSubscriptionsProvider = AccountSubscriptionsProvider._();

/// Past, current and future subscriptions; empty when signed out.

final class AccountSubscriptionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<Subscription>>,
          List<Subscription>,
          FutureOr<List<Subscription>>
        >
    with
        $FutureModifier<List<Subscription>>,
        $FutureProvider<List<Subscription>> {
  /// Past, current and future subscriptions; empty when signed out.
  AccountSubscriptionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'accountSubscriptionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$accountSubscriptionsHash();

  @$internal
  @override
  $FutureProviderElement<List<Subscription>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<Subscription>> create(Ref ref) {
    return accountSubscriptions(ref);
  }
}

String _$accountSubscriptionsHash() =>
    r'e3635bbb8f38a3d17941c79ef22c6c8e75e1e9f8';

@ProviderFor(offerCatalog)
final offerCatalogProvider = OfferCatalogFamily._();

final class OfferCatalogProvider
    extends
        $FunctionalProvider<
          AsyncValue<OfferCatalog>,
          OfferCatalog,
          FutureOr<OfferCatalog>
        >
    with $FutureModifier<OfferCatalog>, $FutureProvider<OfferCatalog> {
  OfferCatalogProvider._({
    required OfferCatalogFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'offerCatalogProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$offerCatalogHash();

  @override
  String toString() {
    return r'offerCatalogProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<OfferCatalog> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<OfferCatalog> create(Ref ref) {
    final argument = this.argument as String;
    return offerCatalog(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OfferCatalogProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$offerCatalogHash() => r'f357c1269c4f6177ed5b1dc8117d655d48d27819';

final class OfferCatalogFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<OfferCatalog>, String> {
  OfferCatalogFamily._()
    : super(
        retry: null,
        name: r'offerCatalogProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  OfferCatalogProvider call(String contract) =>
      OfferCatalogProvider._(argument: contract, from: this);

  @override
  String toString() => r'offerCatalogProvider';
}

/// The user's plans, current and past; null when signed out. The offer
/// titles come from the catalogue when it loads.

@ProviderFor(accountPlans)
final accountPlansProvider = AccountPlansFamily._();

/// The user's plans, current and past; null when signed out. The offer
/// titles come from the catalogue when it loads.

final class AccountPlansProvider
    extends
        $FunctionalProvider<
          AsyncValue<({List<PlanView> current, List<PlanView> past})?>,
          ({List<PlanView> current, List<PlanView> past})?,
          FutureOr<({List<PlanView> current, List<PlanView> past})?>
        >
    with
        $FutureModifier<({List<PlanView> current, List<PlanView> past})?>,
        $FutureProvider<({List<PlanView> current, List<PlanView> past})?> {
  /// The user's plans, current and past; null when signed out. The offer
  /// titles come from the catalogue when it loads.
  AccountPlansProvider._({
    required AccountPlansFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'accountPlansProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$accountPlansHash();

  @override
  String toString() {
    return r'accountPlansProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<({List<PlanView> current, List<PlanView> past})?>
  $createElement($ProviderPointer pointer) => $FutureProviderElement(pointer);

  @override
  FutureOr<({List<PlanView> current, List<PlanView> past})?> create(Ref ref) {
    final argument = this.argument as String;
    return accountPlans(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AccountPlansProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$accountPlansHash() => r'd7a464d2be8c28fd83e2f61fae8bcf71e3c74c75';

/// The user's plans, current and past; null when signed out. The offer
/// titles come from the catalogue when it loads.

final class AccountPlansFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<({List<PlanView> current, List<PlanView> past})?>,
          String
        > {
  AccountPlansFamily._()
    : super(
        retry: null,
        name: r'accountPlansProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The user's plans, current and past; null when signed out. The offer
  /// titles come from the catalogue when it loads.

  AccountPlansProvider call(String contract) =>
      AccountPlansProvider._(argument: contract, from: this);

  @override
  String toString() => r'accountPlansProvider';
}

/// The offers on sale by section. Signed in, each offer also says whether
/// the account has it, may buy it, and is eligible; those reads are extras
/// and their failure only drops the information.

@ProviderFor(offerSectionsView)
final offerSectionsViewProvider = OfferSectionsViewFamily._();

/// The offers on sale by section. Signed in, each offer also says whether
/// the account has it, may buy it, and is eligible; those reads are extras
/// and their failure only drops the information.

final class OfferSectionsViewProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<OfferSection>>,
          List<OfferSection>,
          FutureOr<List<OfferSection>>
        >
    with
        $FutureModifier<List<OfferSection>>,
        $FutureProvider<List<OfferSection>> {
  /// The offers on sale by section. Signed in, each offer also says whether
  /// the account has it, may buy it, and is eligible; those reads are extras
  /// and their failure only drops the information.
  OfferSectionsViewProvider._({
    required OfferSectionsViewFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'offerSectionsViewProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$offerSectionsViewHash();

  @override
  String toString() {
    return r'offerSectionsViewProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<OfferSection>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<OfferSection>> create(Ref ref) {
    final argument = this.argument as String;
    return offerSectionsView(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OfferSectionsViewProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$offerSectionsViewHash() => r'1317dbec7a50dabe7cc284e15745bbf5c040072f';

/// The offers on sale by section. Signed in, each offer also says whether
/// the account has it, may buy it, and is eligible; those reads are extras
/// and their failure only drops the information.

final class OfferSectionsViewFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<OfferSection>>, String> {
  OfferSectionsViewFamily._()
    : super(
        retry: null,
        name: r'offerSectionsViewProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The offers on sale by section. Signed in, each offer also says whether
  /// the account has it, may buy it, and is eligible; those reads are extras
  /// and their failure only drops the information.

  OfferSectionsViewProvider call(String contract) =>
      OfferSectionsViewProvider._(argument: contract, from: this);

  @override
  String toString() => r'offerSectionsViewProvider';
}

/// The terms in force, whose version a purchase sends.

@ProviderFor(validTerms)
final validTermsProvider = ValidTermsFamily._();

/// The terms in force, whose version a purchase sends.

final class ValidTermsProvider
    extends $FunctionalProvider<AsyncValue<Cgau>, Cgau, FutureOr<Cgau>>
    with $FutureModifier<Cgau>, $FutureProvider<Cgau> {
  /// The terms in force, whose version a purchase sends.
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

/// The terms in force, whose version a purchase sends.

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

  /// The terms in force, whose version a purchase sends.

  ValidTermsProvider call(String contract) =>
      ValidTermsProvider._(argument: contract, from: this);

  @override
  String toString() => r'validTermsProvider';
}

/// The purchase of a ticket of [offerId] (docs/api.md §6.5), through the
/// steps of [reducePurchase]. A purchase is sent once, on the user's
/// confirmation; an uncertain one is saved before sending and settled by
/// reading `transactions` and `subscriptions` back, never by sending again
/// (§4.4). While one is unsettled, no other purchase of the account starts.

@ProviderFor(PurchaseFlow)
final purchaseFlowProvider = PurchaseFlowFamily._();

/// The purchase of a ticket of [offerId] (docs/api.md §6.5), through the
/// steps of [reducePurchase]. A purchase is sent once, on the user's
/// confirmation; an uncertain one is saved before sending and settled by
/// reading `transactions` and `subscriptions` back, never by sending again
/// (§4.4). While one is unsettled, no other purchase of the account starts.
final class PurchaseFlowProvider
    extends $NotifierProvider<PurchaseFlow, PurchaseState> {
  /// The purchase of a ticket of [offerId] (docs/api.md §6.5), through the
  /// steps of [reducePurchase]. A purchase is sent once, on the user's
  /// confirmation; an uncertain one is saved before sending and settled by
  /// reading `transactions` and `subscriptions` back, never by sending again
  /// (§4.4). While one is unsettled, no other purchase of the account starts.
  PurchaseFlowProvider._({
    required PurchaseFlowFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'purchaseFlowProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$purchaseFlowHash();

  @override
  String toString() {
    return r'purchaseFlowProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  PurchaseFlow create() => PurchaseFlow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PurchaseState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PurchaseState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is PurchaseFlowProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$purchaseFlowHash() => r'502067f2c4696173bdfbc1d43ee8a847d0ab0830';

/// The purchase of a ticket of [offerId] (docs/api.md §6.5), through the
/// steps of [reducePurchase]. A purchase is sent once, on the user's
/// confirmation; an uncertain one is saved before sending and settled by
/// reading `transactions` and `subscriptions` back, never by sending again
/// (§4.4). While one is unsettled, no other purchase of the account starts.

final class PurchaseFlowFamily extends $Family
    with
        $ClassFamilyOverride<
          PurchaseFlow,
          PurchaseState,
          PurchaseState,
          PurchaseState,
          int
        > {
  PurchaseFlowFamily._()
    : super(
        retry: null,
        name: r'purchaseFlowProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The purchase of a ticket of [offerId] (docs/api.md §6.5), through the
  /// steps of [reducePurchase]. A purchase is sent once, on the user's
  /// confirmation; an uncertain one is saved before sending and settled by
  /// reading `transactions` and `subscriptions` back, never by sending again
  /// (§4.4). While one is unsettled, no other purchase of the account starts.

  PurchaseFlowProvider call(int offerId) =>
      PurchaseFlowProvider._(argument: offerId, from: this);

  @override
  String toString() => r'purchaseFlowProvider';
}

/// The purchase of a ticket of [offerId] (docs/api.md §6.5), through the
/// steps of [reducePurchase]. A purchase is sent once, on the user's
/// confirmation; an uncertain one is saved before sending and settled by
/// reading `transactions` and `subscriptions` back, never by sending again
/// (§4.4). While one is unsettled, no other purchase of the account starts.

abstract class _$PurchaseFlow extends $Notifier<PurchaseState> {
  late final _$args = ref.$arg as int;
  int get offerId => _$args;

  PurchaseState build(int offerId);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PurchaseState, PurchaseState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PurchaseState, PurchaseState>,
              PurchaseState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// Registers or changes the card through the Worldline hosted page
/// (docs/api.md §6.5): open a checkout, let the user type the card in the
/// page, then confirm with `REGISTER_PAYMENT_METHOD`. Nothing is charged.

@ProviderFor(CardRegistration)
final cardRegistrationProvider = CardRegistrationProvider._();

/// Registers or changes the card through the Worldline hosted page
/// (docs/api.md §6.5): open a checkout, let the user type the card in the
/// page, then confirm with `REGISTER_PAYMENT_METHOD`. Nothing is charged.
final class CardRegistrationProvider
    extends $NotifierProvider<CardRegistration, CardFlowState> {
  /// Registers or changes the card through the Worldline hosted page
  /// (docs/api.md §6.5): open a checkout, let the user type the card in the
  /// page, then confirm with `REGISTER_PAYMENT_METHOD`. Nothing is charged.
  CardRegistrationProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cardRegistrationProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cardRegistrationHash();

  @$internal
  @override
  CardRegistration create() => CardRegistration();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CardFlowState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CardFlowState>(value),
    );
  }
}

String _$cardRegistrationHash() => r'b1fc34ee61e4d2846b52940dc4bcc01f8ba9f284';

/// Registers or changes the card through the Worldline hosted page
/// (docs/api.md §6.5): open a checkout, let the user type the card in the
/// page, then confirm with `REGISTER_PAYMENT_METHOD`. Nothing is charged.

abstract class _$CardRegistration extends $Notifier<CardFlowState> {
  CardFlowState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CardFlowState, CardFlowState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CardFlowState, CardFlowState>,
              CardFlowState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
