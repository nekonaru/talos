import 'package:flutter/material.dart';

/// Shared visual tokens. Values are intentionally small in number so every
/// screen can use the same rhythm without inventing new spacing or radii.
abstract final class TalosSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Android guidance is 48dp, iOS is 44pt. Use the larger value by default.
  static const double touchTarget = 48;
}

abstract final class TalosRadius {
  // A softer, more modern scale: cards, sheets and dialogs share one
  // generous radius, controls sit between the chips and the cards.
  static const double chip = 12;
  static const double button = 16;
  static const double card = 20;
  static const double sheet = 24;
  static const double dialog = 24;
  static const double input = 16;
  // Small radii for tracks, thumbnails and chart bars. These match the
  // values the screens already used so the swap stays visually neutral.
  static const double progress = 4;
  static const double thumbnail = 10;
  static const double chart = 6;
}

/// Width breakpoints in logical pixels, shared by the shell and screens so
/// layout switches happen at the same widths everywhere.
abstract final class TalosBreakpoints {
  static const double medium = 600;
  static const double expanded = 900;
  static const double large = 1240;
}

/// Type scale (font sizes in logical pixels). Headings lean on Marcellus;
/// body and labels stay in Inter. `theme.dart` builds its TextTheme from
/// these values so screens never invent their own sizes.
abstract final class TalosTypeScale {
  static const double displayLarge = 44;
  static const double displayMedium = 38;
  static const double displaySmall = 34;
  static const double headlineLarge = 30;
  static const double headlineMedium = 26;
  static const double headlineSmall = 22;
  static const double titleLarge = 20;
  static const double titleMedium = 16;
  static const double titleSmall = 14;
  static const double bodyLarge = 16;
  static const double bodyMedium = 14;
  static const double bodySmall = 12;
  static const double labelLarge = 14;
  static const double labelMedium = 12;
  static const double labelSmall = 11;
}

// No elevation token class: surfaces are flat (tonal cards without
// outline sides, tonal containers) and Material elevation handles what
// little shadow exists, so a hand-rolled shadow scale would only drift
// from the theme.

abstract final class TalosOpacity {
  static const double disabled = 0.38;
  static const double secondary = 0.7;
  static const double hover = 0.08;
  static const double focus = 0.12;
}

abstract final class TalosFocus {
  static const double width = 2;
  static const double radius = 4;
}

/// Status colors. The base values pass WCAG AA on light surfaces; the
/// `OnDark` variants are lighter so status text also passes AA on the dark
/// surface (the base values measured only 3.0-4.1:1 there). Always pick
/// through the `*For` helpers with the current brightness. The contrast
/// test in the suite recomputes every pairing from these constants.
abstract final class TalosStatusColors {
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFF995B00);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF3F6FA8);
  static const Color waiting = Color(0xFF7A6A55);

  static const Color successOnDark = Color(0xFF81C784);
  static const Color warningOnDark = Color(0xFFFFCA28);
  static const Color errorOnDark = Color(0xFFEF9A9A);
  static const Color infoOnDark = Color(0xFF90CAF9);
  static const Color waitingOnDark = Color(0xFFB8A88F);

  static Color successFor(Brightness brightness) =>
      brightness == Brightness.dark ? successOnDark : success;
  static Color warningFor(Brightness brightness) =>
      brightness == Brightness.dark ? warningOnDark : warning;
  static Color errorFor(Brightness brightness) =>
      brightness == Brightness.dark ? errorOnDark : error;
  static Color infoFor(Brightness brightness) =>
      brightness == Brightness.dark ? infoOnDark : info;
  static Color waitingFor(Brightness brightness) =>
      brightness == Brightness.dark ? waitingOnDark : waiting;
}
