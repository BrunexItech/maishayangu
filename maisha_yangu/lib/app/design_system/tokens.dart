import 'package:flutter/material.dart';

/// Design tokens — spec §3. Nothing in the UI hard-codes a colour, radius or
/// spacing value; everything references one of these so the design system
/// stays a single source of truth (docs/design/design_system.md).
class AppColors {
  AppColors._();

  // Official Maisha Yangu UI Color & Design System (Nov 2026). Every value
  // here is taken verbatim from that spec — nothing sampled, guessed or
  // substituted. Do not add a color here, or anywhere in the app, that
  // isn't in that document.

  // Primary brand colors
  static const primary = Color(0xFF6C4CE4); // Primary Purple
  static const deepPurple = Color(0xFF4932A8);
  static const softLavender = Color(0xFFEEE9FF);
  static const lavenderTint = Color(0xFFF4F0FF);

  // Secondary brand colors
  static const secondary = Color(0xFF20B8A6); // Wellness Teal
  static const softTeal = Color(0xFFDDF7F1);
  static const growthGreen = Color(0xFFE7F5E7);

  // Neutral colors
  static const backgroundLight = Color(0xFFF8F7FC); // Main Background
  static const backgroundDark = Color(0xFF14181A); // dark mode isn't in the spec; kept as the prior neutral until one is authorized
  static const cardWhite = Color(0xFFFFFFFF);
  static const cardDark = Color(0xFF1E2328); // dark mode card surface, one step up from backgroundDark so cards stay visually distinct
  static const textLight = Color(0xFF303044); // Main Text
  static const textDark = Color(0xFFEDEFEC); // dark mode counterpart, not in the spec
  static const textSecondary = Color(0xFF666680);
  static const textSecondaryDark = Color(0xFF9A9FAE); // dark mode counterpart for secondary text
  static const border = Color(0xFFE8E5F2);
  static const borderDark = Color(0xFF2E343B); // dark mode counterpart for hairline borders

  /// Every widget that used to hard-code [cardWhite]/[textLight]/[border]
  /// regardless of theme (the cause of invisible text in dark mode — a dark
  /// background combined with a light-mode-only color) should go through
  /// these instead, so it automatically flips with the active brightness.
  static bool _isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;
  static Color card(BuildContext context) => _isDark(context) ? cardDark : cardWhite;
  static Color borderFor(BuildContext context) => _isDark(context) ? borderDark : border;
  static Color textPrimary(BuildContext context) => _isDark(context) ? textDark : textLight;
  static Color textSecondaryFor(BuildContext context) => _isDark(context) ? textSecondaryDark : textSecondary;

  // Module-specific accent colors — card backgrounds and subtle highlights
  // only (§3 of the spec); purple stays the primary action color everywhere.
  static const financeAccent = Color(0xFFE2EEFF);
  static const healthAccent = Color(0xFFDDF7F1);
  static const menstrualAccent = Color(0xFFFCE7EF);
  static const mentalWellnessAccent = Color(0xFFE1F7E9);
  static const fitnessAccent = Color(0xFFE8E9FF);
  static const goalsAccent = Color(0xFFFFF0DB);
  static const habitsAccent = Color(0xFFE7F5E7);

  // Not in the brand doc (which gives menstrualAccent only as a pale
  // background tint, §2), but the period/blood droplet indicator needs a
  // saturated color of its own to read clearly against that tint and on the
  // calendar — centralized here as the one deliberate exception, rather than
  // inlining an ad-hoc Material shade on individual screens.
  static const periodIndicator = Color(0xFFE23D6B);
  static const periodIndicatorLight = Color(0xFFF7A8C2);

  // Menstrual & Cycle Tracking submodule palette (docs/menstrual_cycle_spec,
  // §2.2) — layered on top of the brand palette above, never replacing it.
  // Recorded menstruation uses menstrualAccent (#FCE7EF) as its background
  // tint and periodIndicator (#E23D6B, the existing exception above) as its
  // saturated marker so it reads clearly on both cards and the calendar.
  static const menstrualAccentStrong = Color(0xFFE88BAE); // Menstrual Accent
  static const fertileWindow = Color(0xFFDDF7F1); // same value as softTeal
  static const ovulationHighlight = Color(0xFF20B8A6); // same value as secondary
  static const predictedPeriod = Color(0xFFF4F0FF); // same value as lavenderTint
  static const follicularPhase = Color(0xFFEEE9FF); // same value as softLavender
  static const lutealPhase = Color(0xFF8C7AC9); // muted purple, spec §2.2

  // Status colours are always paired with an icon or label in the UI, never
  // colour alone (§3 UI rules — accessibility). Not part of the brand
  // palette doc (which has no error/warning colors), kept as the prior
  // semantic values since they're functional, not decorative.
  static const statusPositive = Color(0xFF2E7D53);
  static const statusWarning = Color(0xFFB4790E);
  static const statusNegative = Color(0xFFB3261E);
}

class AppRadius {
  AppRadius._();

  static const card = 20.0; // spec §4: 16-24dp
  static const control = 16.0;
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
