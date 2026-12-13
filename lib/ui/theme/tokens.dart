import 'package:flutter/widgets.dart';

/// The colours of one theme. Both schemes give each colour the same
/// meaning; the light one is darkened where needed so that every text
/// colour keeps a WCAG AA contrast (4.5:1) on the backgrounds, sheets and
/// cards (test/ui/tokens_test.dart).
final class PaletteScheme {
  const PaletteScheme({
    required this.brightness,
    required this.background,
    required this.sheet,
    required this.card,
    required this.field,
    required this.fieldHigh,
    required this.relief,
    required this.outline,
    required this.text,
    required this.text2,
    required this.muted,
    required this.brick,
    required this.brickLight,
    required this.ink,
    required this.mechanical,
    required this.electric,
    required this.electricInk,
    required this.docks,
    required this.success,
    required this.danger,
    required this.takeTint,
    required this.dropTint,
    required this.friend,
    required this.friendTint,
    required this.friendInk,
    required this.book,
    required this.bookTint,
    required this.bookInk,
    required this.chipSuccess,
    required this.chipWarning,
    required this.chipDanger,
    required this.chipBrick,
    required this.chipInfo,
    required this.shadow,
    required this.scrim,
  });

  final Brightness brightness;
  final Color background;
  final Color sheet;
  final Color card;
  final Color field;
  final Color fieldHigh;
  final Color relief;
  final Color outline;
  final Color text;
  final Color text2;
  final Color muted;
  final Color brick;
  final Color brickLight;
  final Color ink;
  final Color mechanical;
  final Color electric;
  final Color electricInk;
  final Color docks;
  final Color success;
  final Color danger;
  final Color takeTint;
  final Color dropTint;
  final Color friend;
  final Color friendTint;
  final Color friendInk;
  final Color book;
  final Color bookTint;
  final Color bookInk;
  final Color chipSuccess;
  final Color chipWarning;
  final Color chipDanger;
  final Color chipBrick;
  final Color chipInfo;
  final Color shadow;
  final Color scrim;

  /// The mockup's design system page.
  static const dark = PaletteScheme(
    brightness: Brightness.dark,
    background: Color(0xFF0E0F12),
    sheet: Color(0xFF121418),
    card: Color(0xFF17191E),
    field: Color(0xFF1F2228),
    fieldHigh: Color(0xFF262A31),
    relief: Color(0xFF2B2F37),
    outline: Color(0xFF343843),
    text: Color(0xFFF3EFEA),
    text2: Color(0xFFABA59D),
    muted: Color(0xFF918B83),
    brick: Color(0xFFE8643A),
    brickLight: Color(0xFFFF8659),
    ink: Color(0xFF1A0B05),
    mechanical: Color(0xFFF07B47),
    electric: Color(0xFFF6C552),
    electricInk: Color(0xFF1A1405),
    docks: Color(0xFF62A6FF),
    success: Color(0xFF5FD18E),
    danger: Color(0xFFFF7468),
    takeTint: Color(0x29E8643A),
    dropTint: Color(0x2962A6FF),
    friend: Color(0xFFB79CFF),
    friendTint: Color(0x29B79CFF),
    friendInk: Color(0xFF140B2B),
    book: Color(0xFF3CCFC4),
    bookTint: Color(0x293CCFC4),
    bookInk: Color(0xFF032220),
    chipSuccess: Color(0xFF15281E),
    chipWarning: Color(0xFF2A2413),
    chipDanger: Color(0xFF2E1718),
    chipBrick: Color(0xFF2E1912),
    chipInfo: Color(0xFF14223A),
    shadow: Color(0x66000000),
    scrim: Color(0xCC000000),
  );

  /// Warm off-white surfaces, white cards. The data and role colours are
  /// the dark ones, deepened: a burnt orange to take, a deep blue to drop,
  /// a dark gold for electric bikes, a deep violet for friends. Inks turn
  /// white on them.
  static const light = PaletteScheme(
    brightness: Brightness.light,
    background: Color(0xFFF2F0EC),
    sheet: Color(0xFFF8F7F4),
    card: Color(0xFFFFFFFF),
    field: Color(0xFFEAE7E2),
    fieldHigh: Color(0xFFE2DED8),
    relief: Color(0xFFDCD7D0),
    outline: Color(0xFFC8C2B9),
    text: Color(0xFF1C1B19),
    text2: Color(0xFF57524B),
    muted: Color(0xFF6B665F),
    brick: Color(0xFFB9441A),
    brickLight: Color(0xFFA3370F),
    ink: Color(0xFFFFFFFF),
    mechanical: Color(0xFFB44A17),
    electric: Color(0xFF896200),
    electricInk: Color(0xFFFFFFFF),
    docks: Color(0xFF1C64C4),
    success: Color(0xFF187A43),
    danger: Color(0xFFC2312B),
    takeTint: Color(0x1FB9441A),
    dropTint: Color(0x1F1C64C4),
    friend: Color(0xFF6B45CC),
    friendTint: Color(0x1F6B45CC),
    friendInk: Color(0xFFFFFFFF),
    book: Color(0xFF0A7069),
    bookTint: Color(0x1F0A7069),
    bookInk: Color(0xFFFFFFFF),
    chipSuccess: Color(0xFFE3EFE8),
    chipWarning: Color(0xFFF1ECE0),
    chipDanger: Color(0xFFF8E6E6),
    chipBrick: Color(0xFFF4E7E2),
    chipInfo: Color(0xFFE4ECF8),
    shadow: Color(0x29000000),
    scrim: Color(0x80000000),
  );
}

/// Design tokens from the mockup's design system page (one colour per
/// datum, brick reserved for action), read from the scheme in use.
///
/// The app root picks the scheme ([PaletteScope] in theme.dart) and
/// rebuilds the whole tree when it changes, so widgets read these getters
/// in `build` like constants, but never in a `const` expression.
abstract final class Palette {
  static PaletteScheme _scheme = PaletteScheme.dark;

  /// The scheme in use.
  static PaletteScheme get scheme => _scheme;

  static bool get isDark => _scheme.brightness == Brightness.dark;

  /// Switches every token to [scheme]. Called by [PaletteScope], which
  /// then rebuilds the tree; tests may call it directly.
  static void use(PaletteScheme scheme) => _scheme = scheme;

  // Backgrounds, from deepest to most raised.
  static Color get background => _scheme.background;
  static Color get sheet => _scheme.sheet;
  static Color get card => _scheme.card;
  static Color get field => _scheme.field;
  static Color get fieldHigh => _scheme.fieldHigh;
  static Color get relief => _scheme.relief;
  static Color get outline => _scheme.outline;

  // Text.
  static Color get text => _scheme.text;
  static Color get text2 => _scheme.text2;
  static Color get muted => _scheme.muted;

  // Action.
  static Color get brick => _scheme.brick;

  /// Brick for text and icons on a surface: lighter than [brick] in the
  /// dark theme, deeper in the light one.
  static Color get brickLight => _scheme.brickLight;

  /// Text and icons on a [brick] fill.
  static Color get ink => _scheme.ink;

  // Data: mechanical bikes, electric bikes, free docks.
  static Color get mechanical => _scheme.mechanical;
  static Color get electric => _scheme.electric;
  static Color get electricInk => _scheme.electricInk;
  static Color get docks => _scheme.docks;

  // States.
  static Color get success => _scheme.success;
  static Color get danger => _scheme.danger;
  static Color get warning => _scheme.electric;

  // Roles: what the user does with a piece of information. One hue per
  // role, the same on the map, in the planner and in the ride screens, so
  // that "where I take a bike" never looks like "where I leave it".

  /// Taking a bike: the departure station, its bikes, "Réserver",
  /// "Déverrouiller", the ride line.
  static Color get take => _scheme.brick;
  static Color get takeTint => _scheme.takeTint;

  /// Leaving the bike: the arrival station, its docks, the destination.
  static Color get drop => _scheme.docks;
  static Color get dropTint => _scheme.dropTint;

  /// A friend's bike: renting for someone else, tickets for the group.
  static Color get friend => _scheme.friend;
  static Color get friendTint => _scheme.friendTint;
  static Color get friendInk => _scheme.friendInk;

  /// Booking a bike for later from a station's list: the drag-left side of
  /// a bike and its menu entry. Kept far in hue from [take], which releases
  /// the bike now from the other side of the same row.
  static Color get book => _scheme.book;
  static Color get bookTint => _scheme.bookTint;
  static Color get bookInk => _scheme.bookInk;

  // Backgrounds of the state chips (StateChip), one per tone.
  static Color get chipSuccess => _scheme.chipSuccess;
  static Color get chipWarning => _scheme.chipWarning;
  static Color get chipDanger => _scheme.chipDanger;
  static Color get chipBrick => _scheme.chipBrick;
  static Color get chipInfo => _scheme.chipInfo;

  /// Drop shadow of the sheets and the pins drawn over the map.
  static Color get shadow => _scheme.shadow;
  static Color get scrim => _scheme.scrim;
}

abstract final class Radii {
  static const action = 999.0;
  static const card = 20.0;
  static const tile = 12.0;
  static const chip = 999.0;
}

abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;

  /// Horizontal padding of screens and sheets.
  static const page = 20.0;

  /// Minimum touch target.
  static const touch = 44.0;
}

abstract final class Fonts {
  static const display = 'BricolageGrotesque';
  static const body = 'Inter';
}

/// Text styles of the mockup. Bricolage for titles and figures (tabular),
/// Inter for everything read. The coloured ones take their colour from the
/// [Palette] in use.
abstract final class TextStyles {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle get screenTitle => _screenTitle.copyWith(color: Palette.text);
  static const _screenTitle = TextStyle(
    fontFamily: Fonts.display,
    fontSize: 30,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
  );

  static TextStyle get section => _section.copyWith(color: Palette.text);
  static const _section = TextStyle(
    fontFamily: Fonts.display,
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  static TextStyle get figure => _figure.copyWith(color: Palette.text);
  static const _figure = TextStyle(
    fontFamily: Fonts.display,
    fontSize: 34,
    height: 1.0,
    fontWeight: FontWeight.w800,
    fontFeatures: _tabular,
  );

  static TextStyle get figureSmall => _figureSmall.copyWith(color: Palette.text);
  static const _figureSmall = TextStyle(
    fontFamily: Fonts.display,
    fontSize: 22,
    height: 1.0,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );

  static TextStyle get rowTitle => _rowTitle.copyWith(color: Palette.text);
  static const _rowTitle = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get body => _body.copyWith(color: Palette.text);
  static const _body = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get bodyStrong => _bodyStrong.copyWith(color: Palette.text);
  static const _bodyStrong = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get secondary => _secondary.copyWith(color: Palette.text2);
  static const _secondary = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 13,
    height: 1.35,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get label => _label.copyWith(color: Palette.muted);
  static const _label = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.1,
  );

  static const button = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );

  static const tabular = TextStyle(fontFeatures: _tabular);
}
