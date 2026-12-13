// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ride_booking.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The booking of the signed-in account: sent once, an uncertain outcome
/// kept on disk and settled by `GET /bookings` (docs/api.md §4.4, §6.2).
/// There is no cancel endpoint.

@ProviderFor(BookingController)
final bookingControllerProvider = BookingControllerProvider._();

/// The booking of the signed-in account: sent once, an uncertain outcome
/// kept on disk and settled by `GET /bookings` (docs/api.md §4.4, §6.2).
/// There is no cancel endpoint.
final class BookingControllerProvider
    extends $NotifierProvider<BookingController, BookingFlow> {
  /// The booking of the signed-in account: sent once, an uncertain outcome
  /// kept on disk and settled by `GET /bookings` (docs/api.md §4.4, §6.2).
  /// There is no cancel endpoint.
  BookingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bookingControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bookingControllerHash();

  @$internal
  @override
  BookingController create() => BookingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BookingFlow value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BookingFlow>(value),
    );
  }
}

String _$bookingControllerHash() => r'8ad836baa49fb2d8b9dcab0ddd960d0a76c3f4a3';

/// The booking of the signed-in account: sent once, an uncertain outcome
/// kept on disk and settled by `GET /bookings` (docs/api.md §4.4, §6.2).
/// There is no cancel endpoint.

abstract class _$BookingController extends $Notifier<BookingFlow> {
  BookingFlow build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<BookingFlow, BookingFlow>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<BookingFlow, BookingFlow>,
              BookingFlow,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
