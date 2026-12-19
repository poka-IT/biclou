import 'dart:async';

import 'package:clock/clock.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/log/log.dart';
import '../core/ride_alerts.dart';
import '../domain/ride_alerts.dart';
import '../l10n/generated/app_localizations.dart';
import '../state/activity.dart';
import '../state/app_lifecycle.dart';
import '../state/app_update.dart';
import '../state/appearance.dart';
import '../state/environment.dart';
import '../state/ride_alerts.dart';
import '../state/services.dart';
import '../ui/shown_location.dart';
import '../ui/theme/palette_scope.dart';
import '../ui/theme/theme.dart';
import '../ui/theme/tokens.dart';
import 'live_scan_runner.dart';
import 'router.dart';

class BiclouApp extends ConsumerStatefulWidget {
  const BiclouApp({super.key});

  @override
  ConsumerState<BiclouApp> createState() => _BiclouAppState();
}

class _BiclouAppState extends ConsumerState<BiclouApp> {
  late final AppLifecycleListener _lifecycle;
  StreamSubscription<RideAlertTap>? _taps;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (s) {
        // Out of the front, the process may die without warning: each line
        // goes to the file at once.
        log
          ..writeThrough = s != AppLifecycleState.resumed
          ..i('app', 'lifecycle ${s.name}');
        // `inactive` (a system dialog, the app switcher) changes nothing.
        if (s == AppLifecycleState.resumed) {
          ref.read(appForegroundProvider.notifier).set(true);
          _openDueEnd();
        } else if (s != AppLifecycleState.inactive) {
          ref.read(appForegroundProvider.notifier).set(false);
        }
      },
      // Back in the foreground: renew the session before the user needs
      // it, and restart Keycloak's idle timer.
      onResume: () {
        ref.read(identityStoreProvider).warmUp();
        unawaited(ref.read(appUpdateControllerProvider.notifier).onAppResumed());
      },
    );
    final alerts = ref.read(rideAlertsProvider);
    _taps = alerts.taps.listen(_openTap);
    // Launched by a tap on a ride notification: open it once the router
    // has its first page.
    unawaited(
      alerts.launchTap().then((tap) {
        if (tap == null || !mounted) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openTap(tap);
        });
      }),
    );
    // Debug builds started with --dart-define=BICLOU_LIVE_SCAN=true only.
    unawaited(runLiveScanIfAsked(ref));
    // Non-blocking GitHub APK update check (Android GitHub APK builds only).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(appUpdateControllerProvider.notifier).checkOnStartup());
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _taps?.cancel();
    super.dispose();
  }

  void _openTap(RideAlertTap tap) {
    log.i('app', 'ride notification opened', {'kind': tap.kind.name});
    _open(switch (tap.kind) {
      RideAlertKind.unlocking => _unlockTapPath(tap.tripId),
      RideAlertKind.riding => '/ride',
      RideAlertKind.docked => '/ride/end/${tap.tripId}',
    });
  }

  static String _unlockTapPath(String raw) {
    final parts = raw.split('/');
    final station = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    if (station == null) return '/map';
    final bike = parts.length > 1 ? int.tryParse(parts[1]) : null;
    return bike == null ? '/unlock/$station' : '/unlock/$station?bike=$bike';
  }

  /// Pushes [path] over the current page, unless it is the current page.
  void _open(String path) {
    final router = ref.read(routerProvider);
    if (shownLocation(router).path == path) return;
    router.push(path);
  }

  /// A ride just ended, the app is in front: its end screen opens, unless
  /// the ride screen is open (it opens it itself) or the end is old.
  void _openDueEnd() {
    final watch = ref.read(rideWatcherProvider);
    final id = watch.endScreenDue;
    if (id == null || !ref.read(appForegroundProvider)) return;
    final ended = watch.ended[id];
    if (ended == null || !opensEndScreen(ended, clock.now())) return;
    final path = shownLocation(ref.read(routerProvider)).path;
    if (path == '/ride' || path.startsWith('/ride/end/')) return;
    log.i('app', 'end of ride opened by itself');
    _open('/ride/end/$id');
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    // Clears the cached trips of an account as soon as it signs out, even
    // if the activity tab was never opened.
    ref.watch(activityCacheJanitorProvider);
    // Follows the rides for the whole session, whatever the screen, and
    // keeps their notifications in step (lib/state/ride_alerts.dart).
    ref.listen(rideWatcherProvider.select((w) => w.endScreenDue), (_, due) {
      if (due != null) _openDueEnd();
    });
    // The preferences are loaded before the first frame (bootstrap), so the
    // first frame already has the chosen theme.
    final systemDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final dark = ref.watch(darkThemeProvider(systemDark));
    return PaletteScope(
      scheme: dark ? PaletteScheme.dark : PaletteScheme.light,
      builder: (context) => MaterialApp.router(
        title: 'Biclou',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // The tokens switch at once; Material colours must not cross-fade.
        themeAnimationDuration: Duration.zero,
        routerConfig: router,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: systemBarsStyle(),
          child: child ?? const SizedBox.shrink(),
        ),
        locale: const Locale('fr'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: const [
          L10n.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
