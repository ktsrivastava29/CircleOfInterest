import 'package:flutter/material.dart';

/// Brand palette. Screens read live colors from the theme's ColorScheme so
/// light and dark modes both work; these are the brand and category tokens.
abstract final class AppColors {
  static const brand = Color(0xFF4F46E5); // indigo 600
  static const brandDeep = Color(0xFF1E1B4B); // indigo 950
  static const brandSoft = Color(0xFF818CF8); // indigo 400
  static const accent = Color(0xFFF59E0B); // amber 500
  static const success = Color(0xFF059669); // emerald 600
  static const danger = Color(0xFFE11D48); // rose 600

  // Light surfaces (slate)
  static const canvasLight = Color(0xFFF6F7FB);
  static const borderLight = Color(0xFFE4E7EF);

  // Dark surfaces (slate)
  static const canvasDark = Color(0xFF0B1020);
  static const surfaceDark = Color(0xFF141B2D);
  static const borderDark = Color(0xFF263047);
}

/// Category accent colors (deeper tones read well on both themes).
abstract final class CategoryColors {
  static const bookClub = Color(0xFFB45309);
  static const workshop = Color(0xFFC2410C);
  static const study = Color(0xFF1D4ED8);
  static const art = Color(0xFFBE185D);
  static const tech = Color(0xFF4338CA);
  static const outdoor = Color(0xFF047857);
  static const music = Color(0xFF6D28D9);
  static const sports = Color(0xFF0369A1);
}

abstract final class AppGradients {
  static const hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.brandDeep, AppColors.brand, Color(0xFF7C3AED)],
  );

  static LinearGradient forColor(Color c) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [c, Color.lerp(c, AppColors.brandDeep, 0.45)!],
      );
}
