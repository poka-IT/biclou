import 'package:flutter_riverpod/flutter_riverpod.dart'
    show ProviderObserver, ProviderObserverContext;

import '../core/error/failure.dart';
import '../core/log/log.dart';

/// Writes every provider failure to the log with the provider's name, so a
/// bug report can be traced to the state that broke.
final class ProviderLogObserver extends ProviderObserver {
  const ProviderLogObserver();

  @override
  void providerDidFail(ProviderObserverContext context, Object error, StackTrace stackTrace) {
    final name = context.provider.name ?? context.provider.runtimeType.toString();
    final arg = context.provider.argument;
    if (error is AppFailure) {
      // Already logged where it was raised; note which state it reached.
      log.d('state', '$name failed: ${error.kind.name}', {
        'ref': error.ref,
        'arg': ?arg?.toString(),
      });
      return;
    }
    log.e(
      'state',
      '$name failed',
      data: {'arg': ?arg?.toString()},
      error: error,
      stack: stackTrace,
    );
  }
}
