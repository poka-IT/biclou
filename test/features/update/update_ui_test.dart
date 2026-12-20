import 'dart:io';

import 'package:biclou/core/app_updater.dart';
import 'package:biclou/data/update/github_releases.dart';
import 'package:biclou/domain/app_update.dart';
import 'package:biclou/features/account/settings_screen.dart';
import 'package:biclou/features/update/update_banner.dart';
import 'package:biclou/l10n/generated/app_localizations.dart';
import 'package:biclou/state/app_update.dart';
import 'package:biclou/state/environment.dart';
import 'package:biclou/ui/theme/theme.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fakes.dart';

const _eligibleInstall = AppInstallInfo(
  isAndroid: true,
  compileEnabled: true,
  isReleaseBuild: true,
  signingCertSha256: uploadCertSha256,
);

final _release = AppRelease(
  version: '1.0.12',
  tagName: 'v1.0.12',
  notes: '- Stations favorites dans la recherche\n- Mise à jour automatique APK',
  htmlUrl: Uri.parse('https://github.com/poka-IT/biclou/releases/tag/v1.0.12'),
  apkUrl: Uri.parse('https://github.com/poka-IT/biclou/releases/download/v1.0.12/Biclou-1.0.12.apk'),
  apkName: 'Biclou-1.0.12.apk',
  apkSize: 71 * 1024 * 1024,
);

Widget _app(Widget home) => MaterialApp(
  theme: buildTheme(),
  locale: const Locale('fr'),
  supportedLocales: L10n.supportedLocales,
  localizationsDelegates: const [
    L10n.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  home: home,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  late Directory tempDir;

  setUp(() => tempDir = Directory.systemTemp.createTempSync('biclou-upd-ui-'));
  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  AppEnvironment env() => AppEnvironment(
    supportDir: tempDir,
    cacheDir: Directory('${tempDir.path}/cache')..createSync(recursive: true),
    logDir: Directory('${tempDir.path}/logs')..createSync(recursive: true),
    appVersion: '1.0.11',
    buildNumber: '12',
    userAgent: 'Biclou/1.0.11',
    device: const {},
  );

  testWidgets('banner opens update sheet, shows changelog, downloads and installs', (tester) async {
    addTearDown(() => tester.pump(const Duration(seconds: 2)));
    final updater = FakeAppUpdater(info: _eligibleInstall);
    final github = FakeGitHubReleasesClient(fetchResult: GitHubReleaseFetched(_release));

    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(env: env(), updater: updater, githubReleases: github),
        retry: (_, _) => null,
        child: _app(const Scaffold(body: UpdateBanner())),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(UpdateBanner)));
    await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
    await tester.pump();

    expect(find.text('Mise à jour disponible · 1.0.12'), findsOneWidget);
    await tester.tap(find.byKey(const Key('update.banner')));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle version disponible'), findsOneWidget);
    expect(find.text('1.0.11 → 1.0.12 · 71 Mo'), findsOneWidget);
    expect(find.text('Stations favorites dans la recherche'), findsOneWidget);

    await tester.tap(find.byKey(const Key('update.download')));
    await tester.pumpAndSettle();
    expect(updater.installedPaths, hasLength(1));
    expect(find.text('Installer maintenant'), findsOneWidget);
  });

  testWidgets('banner dismisses for current version', (tester) async {
    addTearDown(() => tester.pump(const Duration(seconds: 2)));
    final updater = FakeAppUpdater(info: _eligibleInstall);
    final github = FakeGitHubReleasesClient(fetchResult: GitHubReleaseFetched(_release));

    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(env: env(), updater: updater, githubReleases: github),
        retry: (_, _) => null,
        child: _app(const Scaffold(body: UpdateBanner())),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(UpdateBanner)));
    await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
    await tester.pump();

    await tester.tap(find.byKey(const Key('update.banner.dismiss')));
    await tester.pump();
    expect(find.text('Mise à jour disponible · 1.0.12'), findsNothing);
  });

  testWidgets('settings shows update row only on eligible APK installs', (tester) async {
    addTearDown(() => tester.pump(const Duration(seconds: 2)));
    GoRouter router() => GoRouter(
      initialLocation: '/settings',
      routes: [GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen())],
    );
    Widget routedApp(GoRouter r) => MaterialApp.router(
      routerConfig: r,
      theme: buildTheme(),
      locale: const Locale('fr'),
      supportedLocales: L10n.supportedLocales,
      localizationsDelegates: const [
        L10n.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );

    // Ineligible (e.g. Play Store / iOS): row absent.
    final r1 = router();
    addTearDown(r1.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(env: env(), updater: FakeAppUpdater()),
        retry: (_, _) => null,
        child: routedApp(r1),
      ),
    );
    final c1 = ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
    await c1.read(appUpdateControllerProvider.notifier).checkOnStartup();
    await tester.pump();
    expect(find.byKey(const Key('settings.update')), findsNothing);

    // Eligible GitHub APK: row visible with available version.
    final r2 = router();
    addTearDown(r2.dispose);
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('eligible'),
        overrides: testOverrides(
          env: env(),
          updater: FakeAppUpdater(info: _eligibleInstall),
          githubReleases: FakeGitHubReleasesClient(fetchResult: GitHubReleaseFetched(_release)),
        ),
        retry: (_, _) => null,
        child: routedApp(r2),
      ),
    );
    final c2 = ProviderScope.containerOf(tester.element(find.byType(SettingsScreen)));
    await c2.read(appUpdateControllerProvider.notifier).checkOnStartup();
    await tester.pump();
    expect(find.byKey(const Key('settings.update')), findsOneWidget);
    expect(find.text('Version 1.0.12 disponible'), findsOneWidget);
  });

  testWidgets('Google Play banner opens store sheet with Google Play action', (tester) async {
    addTearDown(() => tester.pump(const Duration(seconds: 2)));
    const playInstall = AppInstallInfo(
      isAndroid: true,
      compileEnabled: false,
      isReleaseBuild: true,
      installerPackage: 'com.android.vending',
    );
    final storeLookup = FakeStoreUpdateLookup(
      result: StoreUpdateInfo(
        version: '1.0.13',
        notes: '• Planificateur plus rapide',
        storeUrl: Uri.parse('https://play.google.com/store/apps/details?id=legal.p2p.biclou'),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          env: env(),
          updater: FakeAppUpdater(info: playInstall),
          storeUpdateLookup: storeLookup,
        ),
        retry: (_, _) => null,
        child: _app(const Scaffold(body: UpdateBanner())),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(UpdateBanner)));
    await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
    await tester.pump();

    expect(find.text('Mise à jour disponible · 1.0.13'), findsOneWidget);
    await tester.tap(find.byKey(const Key('update.banner')));
    await tester.pumpAndSettle();

    expect(find.text('1.0.11 → 1.0.13'), findsOneWidget);
    expect(find.text('Planificateur plus rapide'), findsOneWidget);
    expect(find.text('Mettre à jour sur Google Play'), findsOneWidget);
    expect(find.byKey(const Key('update.download')), findsNothing);
  });

  testWidgets('iOS App Store banner opens store sheet with App Store action', (tester) async {
    addTearDown(() => tester.pump(const Duration(seconds: 2)));
    const iosInstall = AppInstallInfo(
      isAndroid: false,
      isIOS: true,
      compileEnabled: false,
      isReleaseBuild: true,
    );
    final storeLookup = FakeStoreUpdateLookup(
      result: StoreUpdateInfo(
        version: '1.0.13',
        notes: '• Nouveau correctif iOS',
        storeUrl: Uri.parse('https://apps.apple.com/fr/app/id6847208932'),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(
          env: env(),
          updater: FakeAppUpdater(info: iosInstall),
          storeUpdateLookup: storeLookup,
        ),
        retry: (_, _) => null,
        child: _app(const Scaffold(body: UpdateBanner())),
      ),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(UpdateBanner)));
    await container.read(appUpdateControllerProvider.notifier).checkOnStartup();
    await tester.pump();

    expect(find.text('Mise à jour disponible · 1.0.13'), findsOneWidget);
    await tester.tap(find.byKey(const Key('update.banner')));
    await tester.pumpAndSettle();

    expect(find.text("Mettre à jour sur l'App Store"), findsOneWidget);
    expect(find.text('Nouveau correctif iOS'), findsOneWidget);
  });
}
