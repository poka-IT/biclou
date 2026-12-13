import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// The single, dark theme of Biclou. Widgets read tokens directly for data
/// colours; Material components get their defaults from here.
ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Palette.brick,
    onPrimary: Palette.ink,
    secondary: Palette.docks,
    onSecondary: Palette.background,
    tertiary: Palette.electric,
    onTertiary: Palette.electricInk,
    error: Palette.danger,
    onError: Palette.background,
    surface: Palette.background,
    onSurface: Palette.text,
    onSurfaceVariant: Palette.text2,
    surfaceContainerLowest: Palette.background,
    surfaceContainerLow: Palette.sheet,
    surfaceContainer: Palette.card,
    surfaceContainerHigh: Palette.field,
    surfaceContainerHighest: Palette.relief,
    outline: Palette.outline,
    outlineVariant: Palette.relief,
    inverseSurface: Palette.text,
    onInverseSurface: Palette.background,
    scrim: Color(0xCC000000),
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: Brightness.dark,
    fontFamily: Fonts.body,
    scaffoldBackgroundColor: Palette.background,
    canvasColor: Palette.background,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
  );

  final text = base.textTheme.apply(
    fontFamily: Fonts.body,
    bodyColor: Palette.text,
    displayColor: Palette.text,
  );

  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: TextStyles.screenTitle,
      headlineMedium: TextStyles.section,
      titleLarge: TextStyles.section,
      titleMedium: TextStyles.rowTitle,
      bodyLarge: TextStyles.body,
      bodyMedium: TextStyles.body,
      bodySmall: TextStyles.secondary,
      labelSmall: TextStyles.label,
      labelLarge: TextStyles.button,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.background,
      foregroundColor: Palette.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: Fonts.display,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: Palette.text,
      ),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Palette.background,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Palette.brick,
        foregroundColor: Palette.ink,
        disabledBackgroundColor: Palette.relief,
        disabledForegroundColor: Palette.muted,
        minimumSize: const Size(Space.touch, 56),
        padding: const EdgeInsets.symmetric(horizontal: Space.xxl),
        shape: const StadiumBorder(),
        textStyle: TextStyles.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Palette.text,
        side: const BorderSide(color: Palette.outline),
        minimumSize: const Size(Space.touch, 52),
        padding: const EdgeInsets.symmetric(horizontal: Space.xl),
        shape: const StadiumBorder(),
        textStyle: TextStyles.button.copyWith(fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: Palette.text,
        minimumSize: const Size(Space.touch, Space.touch),
        shape: const StadiumBorder(),
        textStyle: TextStyles.button.copyWith(fontSize: 15),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: Palette.text,
        minimumSize: const Size(Space.touch, Space.touch),
      ),
    ),
    cardTheme: const CardThemeData(
      color: Palette.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.card))),
    ),
    dividerTheme: const DividerThemeData(color: Palette.relief, thickness: 1, space: 1),
    listTileTheme: const ListTileThemeData(
      iconColor: Palette.text2,
      textColor: Palette.text,
      minVerticalPadding: Space.m,
      contentPadding: EdgeInsets.symmetric(horizontal: Space.page),
      titleTextStyle: TextStyles.bodyStrong,
      subtitleTextStyle: TextStyles.secondary,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Palette.field,
      hintStyle: TextStyle(color: Palette.muted),
      contentPadding: EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.l),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.tile)),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.tile)),
        borderSide: BorderSide(color: Palette.brick, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.tile)),
        borderSide: BorderSide(color: Palette.danger),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.relief,
      contentTextStyle: TextStyle(color: Palette.text, fontSize: 15),
      actionTextColor: Palette.brickLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.tile))),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Palette.sheet,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: Palette.relief,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card + 8)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Palette.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(Radii.card))),
      titleTextStyle: TextStyles.section,
      contentTextStyle: TextStyles.body,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.ink : Palette.text2,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Palette.brick : Palette.relief,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Palette.brick,
      linearTrackColor: Palette.relief,
      circularTrackColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Palette.background,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: Fonts.body,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected) ? Palette.text : Palette.text2,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 24,
          color: s.contains(WidgetState.selected) ? Palette.brick : Palette.text2,
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Palette.relief : Palette.field,
        ),
        foregroundColor: const WidgetStatePropertyAll(Palette.text),
        side: const WidgetStatePropertyAll(BorderSide.none),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
