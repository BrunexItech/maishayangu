import 'package:flutter/material.dart';

/// Design tokens — spec §3. Nothing in the UI hard-codes a colour, radius or
/// spacing value; everything references one of these so the design system
/// stays a single source of truth (docs/design/design_system.md).
class AppColors {
  AppColors._();

  static const primary = Color(0xFF174D3A); // deep forest green
  static const secondary = Color(0xFF4F7C70); // muted teal / sage
  static const accent = Color(0xFFC79A3E); // restrained warm gold

  static const backgroundLight = Color(0xFFFBF8F2); // warm ivory
  static const backgroundDark = Color(0xFF14181A);

  static const textLight = Color(0xFF1E2420); // charcoal, not pure black
  static const textDark = Color(0xFFEDEFEC);

  // Status colours are always paired with an icon or label in the UI, never
  // colour alone (§3 UI rules — accessibility).
  static const statusPositive = Color(0xFF2E7D53);
  static const statusWarning = Color(0xFFB4790E);
  static const statusNegative = Color(0xFFB3261E);
}

class AppRadius {
  AppRadius._();

  static const card = 16.0;
  static const control = 12.0;
}

class AppSpacing {
  AppSpacing._();

  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

class AppTouchTarget {
  AppTouchTarget._();

  // §3: at least 48x48 dp for every tappable control.
  static const minimum = 48.0;
}
