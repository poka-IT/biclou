import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'platform/geolocation.dart';
import 'platform/screen_wake.dart';
import 'platform/stores.dart';
import 'state/environment.dart';
import 'state/provider_log_observer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  final boot = await bootstrap();
  runApp(
    ProviderScope(
      // The composition root: the platform adapters plug into the seams
      // declared in lib/state/environment.dart.
      overrides: [
        appEnvironmentProvider.overrideWithValue(boot.env),
        preferencesProvider.overrideWithValue(boot.prefs),
        secretStoreProvider.overrideWithValue(const SecureSecretStore()),
        locationSourceProvider.overrideWithValue(const GeolocatorLocationSource()),
        screenWakeProvider.overrideWithValue(const WakelockScreenWake()),
      ],
      // Every network call has its own bounded retry policy (ApiClient);
      // providers must not multiply it.
      retry: (_, _) => null,
      observers: const [ProviderLogObserver()],
      child: const BiclouApp(),
    ),
  );
}
