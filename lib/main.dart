import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'core/log/log.dart';
import 'l10n/generated/app_localizations.dart';
import 'platform/app_updater.dart';
import 'platform/geolocation.dart';
import 'platform/ride_alerts.dart';
import 'platform/screen_wake.dart';
import 'platform/store_update_lookup.dart';
import 'platform/stores.dart';
import 'platform/url_session.dart';
import 'state/environment.dart';
import 'state/provider_log_observer.dart';
import 'ui/ride_alert_text.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorHandlers();
  final boot = await bootstrap();
  // The notifications speak French, as the app (lib/app/app.dart).
  final alerts = LocalRideAlerts(wording: L10nRideAlertWording(lookupL10n(const Locale('fr'))));
  await alerts.init();
  // On iOS every HTTPS request goes through URLSession, the operating
  // system's encryption (docs/publication.md §5.2). Android keeps dart:io.
  final http = Platform.isIOS
      ? const HttpStack(
          name: 'URLSession',
          adapter: UrlSessionAdapter.new,
          client: urlSessionClient,
        )
      : HttpStack.io;
  log.i('app', 'http stack', {'name': http.name});
  runApp(
    ProviderScope(
      // The composition root: the platform adapters plug into the seams
      // declared in lib/state/environment.dart.
      overrides: [
        appEnvironmentProvider.overrideWithValue(boot.env),
        httpStackProvider.overrideWithValue(http),
        preferencesProvider.overrideWithValue(boot.prefs),
        secretStoreProvider.overrideWithValue(const SecureSecretStore()),
        locationSourceProvider.overrideWithValue(const GeolocatorLocationSource()),
        screenWakeProvider.overrideWithValue(const WakelockScreenWake()),
        rideAlertsProvider.overrideWithValue(alerts),
        appUpdaterProvider.overrideWithValue(const PlatformAppUpdater()),
        storeUpdateLookupProvider.overrideWithValue(
          UpgraderStoreUpdateLookup(clientFactory: http.client),
        ),
      ],
      // Every network call has its own bounded retry policy (ApiClient);
      // providers must not multiply it.
      retry: (_, _) => null,
      observers: const [ProviderLogObserver()],
      child: const BiclouApp(),
    ),
  );
}
