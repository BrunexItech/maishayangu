import 'package:flutter/material.dart';
import 'tokens.dart';

/// Light and dark themes built entirely from [AppColors]/[AppRadius] tokens.
/// Dark mode is required by spec §3, not an afterthought.
class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      primary: AppColors.primary,
      secondary: AppColors.secondary,
      // No tertiary override: the brand spec defines no third brand color, so
      // this is left to derive from the seed rather than guessing one.
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      textTheme: Typography.material2021(platform: TargetPlatform.android).black.apply(
            displayColor: isDark ? AppColors.textDark : AppColors.textLight,
            bodyColor: isDark ? AppColors.textDark : AppColors.textLight,
          ),
      // Spec §4: subtle borders, restrained shadows — a hairline border reads
      // as "defined" without the heavier drop shadow a higher elevation adds.
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? AppColors.cardDark : AppColors.cardWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: isDark ? AppColors.borderDark : AppColors.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(AppTouchTarget.minimum),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.control)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.control)),
      ),
      // System font scaling up to 200% (§3) is a MediaQuery concern, handled in
      // app/navigation root with MediaQuery.textScaler clamping at the high end
      // only to avoid unusable layouts, never below the user's chosen size.
    );
  }
}
