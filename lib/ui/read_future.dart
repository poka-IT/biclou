import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

extension ReadFuture on WidgetRef {
  /// The value of [provider] for an event handler, with the provider kept
  /// alive until it settles.
  ///
  /// A bare `ref.read(p.future)` on an auto-dispose provider that no widget
  /// watches lets Riverpod dispose it at the next frame. A future provider
  /// still completes its pending future, a stream provider fails it with a
  /// `ProviderDisposedException` (riverpod 3.5 `ElementWithFuture.dispose`;
  /// seen on the city screen, 2026-12-12).
  Future<T> readFuture<T>(ProviderListenable<Future<T>> provider) async {
    final sub = listenManual(provider, (_, _) {});
    try {
      return await sub.read();
    } finally {
      sub.close();
    }
  }
}
