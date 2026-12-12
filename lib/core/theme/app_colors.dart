import 'package:flutter/material.dart';

/// Brand palette. Screens read live colors from `Theme.of(context).colorScheme`
/// so light and dark mode both work; these constants are the seeds and accents.
abstract final class AppColors {
  static const seed = Color(0xFF5B4BDB); // violet indigo
  static const ink = Color(0xFF2E2A6B); // deep indigo
  static const coral = Color(0xFFFF7A59);
  static const rose = Color(0xFFE85D9A);
  static const amber = Color(0xFFF5A623);
  static const teal = Color(0xFF14B8A6);
  static const sky = Color(0xFF3B9EFF);
  static const forest = Color(0xFF2F9E6B);
  static const lilac = Color(0xFF9D8CFF);
}

abstract final class AppGradients {
  static const hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.ink, AppColors.seed, AppColors.rose],
  );

  static LinearGradient forColor(Color c) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [c, Color.lerp(c, AppColors.ink, 0.35)!],
      );
}
