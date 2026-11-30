import 'package:flutter/material.dart';

import 'package:mygalia/core/theme/expressive_color_mode.dart';

/// Palette centrale de MyGalia, alignée sur Expressive Android Kit.
///
/// Direction artistique : tonal-first Material 3 Expressive —
/// surfaces tonales propres (`surfaceContainer*`), accent dynamique Material You
/// sur Android 12+ (ou indigo MyGalia par défaut), et 4 modes de surface
/// (`light`, `dark`, `dusk`, `oled`).
abstract final class AppColors {
  AppColors._();

  /// Couleur graine par défaut : indigo moderne.
  static const Color seed = Color(0xFF6366F1);

  /// Accent secondaire discret (violet).
  static const Color accent = Color(0xFF8B5CF6);

  // --- Neutres « encre » (mode sombre) -------------------------------------
  static const Color inkBackground = Color(0xFF0E0E11);
  static const Color inkSurface = Color(0xFF151519);
  static const Color inkSurfaceLow = Color(0xFF19191E);
  static const Color inkSurfaceContainer = Color(0xFF1E1E24);
  static const Color inkSurfaceHigh = Color(0xFF24242B);
  static const Color inkSurfaceHighest = Color(0xFF2C2C35);

  // --- Neutres clairs ------------------------------------------------------
  static const Color paperBackground = Color(0xFFF9F9FC);
  static const Color paperSurface = Color(0xFFFFFFFF);

  /// Rouge d'erreur cohérent entre les thèmes.
  static const Color danger = Color(0xFFE5484D);

  // -------------------------------------------------------------------------
  // ColorSchemes
  // -------------------------------------------------------------------------

  /// Schéma clair : neutres papier + accent tiré de [accentSeed].
  static ColorScheme light([Color? accentSeed]) => ColorScheme.fromSeed(
        seedColor: accentSeed ?? seed,
        brightness: Brightness.light,
        error: danger,
      ).copyWith(
        surface: paperSurface,
        surfaceContainerLowest: paperBackground,
      );

  /// Schéma sombre : hiérarchie tonale « encre » à 5 niveaux.
  static ColorScheme dark([Color? accentSeed]) => ColorScheme.fromSeed(
        seedColor: accentSeed ?? seed,
        brightness: Brightness.dark,
        error: danger,
      ).copyWith(
        surface: inkSurface,
        surfaceContainerLowest: inkBackground,
        surfaceContainerLow: inkSurfaceLow,
        surfaceContainer: inkSurfaceContainer,
        surfaceContainerHigh: inkSurfaceHigh,
        surfaceContainerHighest: inkSurfaceHighest,
      );

  /// Schéma Crépuscule (Dusk) : sombre adouci par relèvement tonal.
  static ColorScheme dusk([Color? accentSeed]) => dark(accentSeed).toDuskScheme();

  /// Schéma OLED : noir pur `#000000` sur les surfaces de fond.
  static ColorScheme oled([Color? accentSeed]) => dark(accentSeed).toOledScheme();

  /// Résout le [ColorScheme] sombre approprié pour [mode].
  static ColorScheme darkForMode(ExpressiveColorMode mode, [Color? accentSeed]) =>
      switch (mode) {
        ExpressiveColorMode.dusk => dusk(accentSeed),
        ExpressiveColorMode.oled => oled(accentSeed),
        ExpressiveColorMode.dark ||
        ExpressiveColorMode.system ||
        ExpressiveColorMode.light =>
          dark(accentSeed),
      };
}
