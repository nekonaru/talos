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
  static const double chip = 8;
  static const double card = 12;
  static const double sheet = 16;
}

abstract final class TalosElevation {
  static const List<BoxShadow> none = [];
  static const List<BoxShadow> low = [
    BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> medium = [
    BoxShadow(color: Color(0x1F000000), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static const List<BoxShadow> high = [
    BoxShadow(color: Color(0x29000000), blurRadius: 24, offset: Offset(0, 8)),
  ];
}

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

abstract final class TalosStatusColors {
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFB26A00);
  static const Color error = Color(0xFFC62828);
  static const Color info = Color(0xFF3F6FA8);
  static const Color waiting = Color(0xFF7A6A55);
}
