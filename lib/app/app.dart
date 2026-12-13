import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/log/log.dart';
import '../l10n/generated/app_localizations.dart';
import '../state/activity.dart';
import '../state/appearance.dart';
import '../state/services.dart';
import '../ui/theme/palette_scope.dart';
import '../ui/theme/theme.dart';
import '../ui/theme/tokens.dart';
import 'router.dart';

class BiclouApp extends ConsumerStatefulWidget {
  const BiclouApp({super.key});

  @override
  ConsumerState<BiclouApp> createState() => _BiclouAppState();
}

class _BiclouAppState extends ConsumerState<BiclouApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (s) => log.i('app', 'lifecycle ${s.name}'),
      // Back in the foreground: renew the session before the user needs
      // it, and restart Keycloak's idle timer.
      onResume: () => ref.read(identityStoreProvider).warmUp(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    // Clears the cached trips of an account as soon as it signs out, even
    // if the activity tab was never opened.
    ref.watch(activityCacheJanitorProvider);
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
