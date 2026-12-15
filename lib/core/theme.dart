import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// Warm bronze-on-shadow palette for Talos.
///
/// The identity is built from the bronze giant of Crete: a dark, warm
/// background, a single bronze accent, and type that leans inscriptional
/// for headings and plain for body text.
class TalosPalette {
  const TalosPalette({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.accentDeep,
    required this.outline,
  });

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color ink;
  final Color inkMuted;
  final Color accent;
  final Color accentDeep;
  final Color outline;

  static const TalosPalette dark = TalosPalette(
    background: Color(0xFF161311),
    surface: Color(0xFF1E1A17),
    surfaceRaised: Color(0xFF28231F),
    ink: Color(0xFFEDE6DA),
    inkMuted: Color(0xFFA79C8E),
    accent: Color(0xFFD09A5B),
    accentDeep: Color(0xFF8A5A2B),
    outline: Color(0xFF3A342E),
  );

  /// True-black variant for AMOLED displays: pure black background with
  /// near-black surfaces so dark pixels stay off.
  static const TalosPalette amoled = TalosPalette(
    background: Color(0xFF000000),
    surface: Color(0xFF0B0B0B),
    surfaceRaised: Color(0xFF171717),
    ink: Color(0xFFEDE6DA),
    inkMuted: Color(0xFFA79C8E),
    accent: Color(0xFFD09A5B),
    accentDeep: Color(0xFF8A5A2B),
    outline: Color(0xFF262626),
  );

  static const TalosPalette light = TalosPalette(
    background: Color(0xFFF5F1E8),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFECE7DB),
    ink: Color(0xFF241F1A),
    inkMuted: Color(0xFF6F665B),
    accent: Color(0xFF9C6B30),
    accentDeep: Color(0xFF6E4A1F),
    outline: Color(0xFFD8D2C4),
  );
}

/// Motion tokens for the intro sequence only. General UI motion lives in
/// `core/motion.dart`, which also handles reduced-motion settings.
abstract final class TalosIntroMotion {
  static const Curve entering = Curves.easeOutCubic;

  static const Duration introEntrance = Duration(milliseconds: 1000);
  static const Duration introHold = Duration(milliseconds: 480);
  static const Duration introExit = Duration(milliseconds: 300);
}

/// Selectable accent hues. Persisted by name in settings.
enum TalosAccent {
  bronze(Color(0xFFD09A5B), Color(0xFF8A5A2B)),
  laurel(Color(0xFF7A9B57), Color(0xFF4C6131)),
  aegean(Color(0xFF5E8FB9), Color(0xFF2F4E6B)),
  oxblood(Color(0xFFC46B6B), Color(0xFF6B2C2C)),
  marble(Color(0xFFB9B3A4), Color(0xFF6E675A));

  const TalosAccent(this.dark, this.deep);
  final Color dark;
  final Color deep;
}

class TalosTheme {
  const TalosTheme._();

  static ThemeData build({
    required Brightness brightness,
    required TalosAccent accent,
    bool amoled = false,
  }) {
    final palette = brightness == Brightness.dark
        ? (amoled ? TalosPalette.amoled : TalosPalette.dark)
        : TalosPalette.light;
    final base = ThemeData(brightness: brightness, useMaterial3: true);
    final accentMain = brightness == Brightness.dark
        ? accent.dark
        : accent.deep;
    // Guarantee readable text on filled accent buttons for every accent hue.
    final onAccent =
        ThemeData.estimateBrightnessForColor(accentMain) == Brightness.dark
        ? const Color(0xFFFFFFFF)
        : const Color(0xFF161311);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TalosRadius.button),
    );
    final colorScheme = ColorScheme.fromSeed(
      seedColor: accentMain,
      brightness: brightness,
      primary: accentMain,
      surface: palette.surface,
    );

    final textTheme = buildTextTheme(palette.ink, palette.inkMuted);

    return base.copyWith(
      // Fade-through for pushed routes: the outgoing page fades while the
      // incoming one fades in, which reads better than a platform slide on
      // desktop and matches Material 3 guidance on mobile.
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      colorScheme: colorScheme.copyWith(
        surface: palette.surface,
        onSurface: palette.ink,
        onPrimary: onAccent,
        surfaceContainerHighest: palette.surfaceRaised,
        outlineVariant: palette.outline,
      ),
      scaffoldBackgroundColor: palette.background,
      // Visible keyboard focus on desktop, tinted from the accent so it
      // matches the selected states instead of the platform default.
      focusColor: accentMain.withValues(alpha: TalosOpacity.focus),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        indicatorColor: accentMain.withValues(alpha: 0.22),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? accentMain
                : palette.inkMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'Inter',
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? accentMain : palette.inkMuted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: palette.surface,
        indicatorColor: accentMain.withValues(alpha: 0.22),
        selectedIconTheme: IconThemeData(color: accentMain),
        unselectedIconTheme: IconThemeData(color: palette.inkMuted),
        selectedLabelTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: accentMain,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          color: palette.inkMuted,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TalosRadius.card),
          side: BorderSide(color: palette.outline),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: DividerThemeData(color: palette.outline, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceRaised,
        hintStyle: TextStyle(color: palette.inkMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TalosRadius.input),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TalosRadius.input),
          borderSide: BorderSide(color: palette.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TalosRadius.input),
          borderSide: BorderSide(color: accentMain, width: 1.6),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: palette.surfaceRaised,
        side: BorderSide(color: palette.outline),
        labelStyle: TextStyle(color: palette.ink),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surfaceRaised,
        contentTextStyle: TextStyle(color: palette.ink),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TalosRadius.button),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.inkMuted,
        textColor: palette.ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentMain,
          foregroundColor: onAccent,
          shape: buttonShape,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accentMain,
          side: BorderSide(color: palette.outline),
          shape: buttonShape,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentMain,
          shape: buttonShape,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TalosRadius.dialog),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        // Matches the dialog radius token; the platform default (28)
        // was the one surface not following the shared radius scale.
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TalosRadius.sheet),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accentMain),
    );
  }

  static TextTheme buildTextTheme(Color ink, Color muted) {
    // Complete scale from TalosTypeScale. Every role is defined so a screen
    // asking for headlineSmall or labelMedium gets a deliberate style
    // instead of a platform default that clashes with the palette.
    TextStyle display(double size) => TextStyle(
      fontFamily: 'Marcellus',
      fontSize: size,
      color: ink,
      height: 1.12,
      letterSpacing: 0.2,
    );
    TextStyle headline(double size) => TextStyle(
      fontFamily: 'Marcellus',
      fontSize: size,
      color: ink,
      height: 1.2,
      letterSpacing: 0.15,
    );
    return TextTheme(
      displayLarge: display(TalosTypeScale.displayLarge),
      displayMedium: display(TalosTypeScale.displayMedium),
      displaySmall: display(TalosTypeScale.displaySmall),
      headlineLarge: headline(TalosTypeScale.headlineLarge),
      headlineMedium: headline(TalosTypeScale.headlineMedium),
      headlineSmall: headline(TalosTypeScale.headlineSmall),
      titleLarge: TextStyle(
        fontFamily: 'Marcellus',
        fontSize: TalosTypeScale.titleLarge,
        color: ink,
        height: 1.25,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: TalosTypeScale.titleMedium,
        fontWeight: FontWeight.w600,
        color: ink,
        height: 1.3,
      ),
      titleSmall: TextStyle(
        fontFamily: 'Inter',
        fontSize: TalosTypeScale.titleSmall,
        fontWeight: FontWeight.w600,
        color: ink,
        height: 1.35,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: TalosTypeScale.bodyLarge,
        color: ink,
        height: 1.45,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: TalosTypeScale.bodyMedium,
        color: ink,
        height: 1.45,
      ),
      // Tabular figures in the small text styles: progress percentages,
      // speeds, ETAs, and timestamps keep a fixed digit width instead of
      // jittering sideways on every tick.
      bodySmall: TextStyle(
        fontFamily: 'Inter',
        fontSize: TalosTypeScale.bodySmall,
        color: muted,
        height: 1.4,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      labelLarge: TextStyle(
        fontFamily: 'Inter',
        fontSize: TalosTypeScale.labelLarge,
        fontWeight: FontWeight.w600,
        color: ink,
        height: 1.3,
      ),
      labelMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: TalosTypeScale.labelMedium,
        fontWeight: FontWeight.w600,
        color: ink,
        height: 1.3,
        letterSpacing: 0.2,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      labelSmall: TextStyle(
        fontFamily: 'Inter',
        fontSize: TalosTypeScale.labelSmall,
        fontWeight: FontWeight.w600,
        color: muted,
        height: 1.3,
        letterSpacing: 0.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
