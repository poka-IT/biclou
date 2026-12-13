import 'package:flutter/widgets.dart';

/// Design tokens from the mockup's design system page (dark theme, one
/// colour per datum, brick reserved for action).
abstract final class Palette {
  // Backgrounds, from deepest to most raised.
  static const background = Color(0xFF0E0F12);
  static const sheet = Color(0xFF121418);
  static const card = Color(0xFF17191E);
  static const field = Color(0xFF1F2228);
  static const fieldHigh = Color(0xFF262A31);
  static const relief = Color(0xFF2B2F37);
  static const outline = Color(0xFF343843);

  // Text.
  static const text = Color(0xFFF3EFEA);
  static const text2 = Color(0xFFABA59D);
  static const muted = Color(0xFF918B83);

  // Action.
  static const brick = Color(0xFFE8643A);
  static const brickLight = Color(0xFFFF8659);
  static const ink = Color(0xFF1A0B05);

  // Data: mechanical bikes, electric bikes, free docks.
  static const mechanical = Color(0xFFF07B47);
  static const electric = Color(0xFFF6C552);
  static const electricInk = Color(0xFF1A1405);
  static const docks = Color(0xFF62A6FF);

  // States.
  static const success = Color(0xFF5FD18E);
  static const danger = Color(0xFFFF7468);
  static const warning = electric;

  // Roles: what the user does with a piece of information. One hue per
  // role, the same on the map, in the planner and in the ride screens, so
  // that "where I take a bike" never looks like "where I leave it".

  /// Taking a bike: the departure station, its bikes, "Réserver",
  /// "Déverrouiller", the ride line.
  static const take = brick;
  static const takeTint = Color(0x29E8643A);

  /// Leaving the bike: the arrival station, its docks, the destination.
  static const drop = docks;
  static const dropTint = Color(0x2962A6FF);

  /// A friend's bike: renting for someone else, tickets for the group.
  static const friend = Color(0xFFB79CFF);
  static const friendTint = Color(0x29B79CFF);
  static const friendInk = Color(0xFF140B2B);

  /// Booking a bike for later from a station's list: the drag-left side of
  /// a bike and its menu entry. Kept far in hue from [take], which releases
  /// the bike now from the other side of the same row.
  static const book = Color(0xFF3CCFC4);
  static const bookTint = Color(0x293CCFC4);
  static const bookInk = Color(0xFF032220);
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
/// Inter for everything read.
abstract final class TextStyles {
  static const _tabular = [FontFeature.tabularFigures()];

  static const screenTitle = TextStyle(
    fontFamily: Fonts.display,
    fontSize: 30,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: Palette.text,
  );

  static const section = TextStyle(
    fontFamily: Fonts.display,
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: Palette.text,
  );

  static const figure = TextStyle(
    fontFamily: Fonts.display,
    fontSize: 34,
    height: 1.0,
    fontWeight: FontWeight.w800,
    fontFeatures: _tabular,
    color: Palette.text,
  );

  static const figureSmall = TextStyle(
    fontFamily: Fonts.display,
    fontSize: 22,
    height: 1.0,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
    color: Palette.text,
  );

  static const rowTitle = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w600,
    color: Palette.text,
  );

  static const body = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: Palette.text,
  );

  static const bodyStrong = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: Palette.text,
  );

  static const secondary = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 13,
    height: 1.35,
    fontWeight: FontWeight.w400,
    color: Palette.text2,
  );

  static const label = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.1,
    color: Palette.muted,
  );

  static const button = TextStyle(
    fontFamily: Fonts.body,
    fontSize: 17,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );

  static const tabular = TextStyle(fontFeatures: _tabular);
}
