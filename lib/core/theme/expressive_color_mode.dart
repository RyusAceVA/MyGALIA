import 'package:flutter/material.dart';

/// Modes de surface supportés par MyGalia (alignés sur Expressive Android Kit).
enum ExpressiveColorMode {
  /// Suit automatiquement le mode clair/sombre système.
  system('Auto'),

  /// Surfaces claires Material 3 standard.
  light('Clair'),

  /// Surfaces sombres Material 3 standard.
  dark('Sombre'),

  /// Variante sombre douce (surfaces légèrement relevées vers `onSurface`).
  dusk('Crépuscule'),

  /// Noir pur `#000000` sur les surfaces de fond pour écrans AMOLED.
  oled('OLED');

  const ExpressiveColorMode(this.label);

  final String label;

  /// Mode Flutter équivalent pour `MaterialApp.themeMode`.
  ThemeMode toThemeMode() => switch (this) {
        ExpressiveColorMode.system => ThemeMode.system,
        ExpressiveColorMode.light => ThemeMode.light,
        ExpressiveColorMode.dark ||
        ExpressiveColorMode.dusk ||
        ExpressiveColorMode.oled =>
          ThemeMode.dark,
      };

  /// Convertit un ancien `ThemeMode` stocké en `ExpressiveColorMode`.
  static ExpressiveColorMode fromThemeMode(ThemeMode mode) => switch (mode) {
        ThemeMode.system => ExpressiveColorMode.system,
        ThemeMode.light => ExpressiveColorMode.light,
        ThemeMode.dark => ExpressiveColorMode.dark,
      };
}

/// Extensions de transformation tonale pour Dusk, OLED et paires accessibles.
extension ExpressiveColorSchemeExt on ColorScheme {
  /// Vrai si la luminance perçue de la surface est claire.
  bool get isLightSurface => brightness == Brightness.light;

  /// Vrai si le schéma utilise un fond noir pur OLED.
  bool get isOled => surface == Colors.black && surfaceContainerLowest == Colors.black;

  /// Convertit un schéma sombre en variante **Crépuscule (Dusk)** :
  /// relève doucement les surfaces vers `onSurface` pour réduire la dureté.
  ColorScheme toDuskScheme() {
    Color lift(Color c, double factor) => Color.lerp(c, onSurface, factor)!;
    return copyWith(
      surface: lift(surface, 0.07),
      surfaceDim: lift(surfaceDim, 0.07),
      surfaceContainerLowest: lift(surfaceContainerLowest, 0.05),
      surfaceContainerLow: lift(surfaceContainerLow, 0.08),
      surfaceContainer: lift(surfaceContainer, 0.08),
      surfaceContainerHigh: lift(surfaceContainerHigh, 0.09),
      surfaceContainerHighest: lift(surfaceContainerHighest, 0.10),
      surfaceBright: lift(surfaceBright, 0.10),
    );
  }

  /// Convertit un schéma sombre en variante **OLED** noir pur (`#000000`).
  ColorScheme toOledScheme() => copyWith(
        surface: Colors.black,
        surfaceDim: Colors.black,
        surfaceContainerLowest: Colors.black,
        surfaceContainerLow: Color.lerp(Colors.black, surfaceContainerLow, 0.55)!,
        surfaceContainer: Color.lerp(Colors.black, surfaceContainer, 0.72)!,
        surfaceContainerHigh: Color.lerp(Colors.black, surfaceContainerHigh, 0.82)!,
      );

  /// Dérive une paire tonale `(container, onContainer)` accessible depuis une
  /// couleur d'accent arbitraire (ex. couleur de matière) en respectant la
  /// luminosité du thème actif.
  (Color container, Color onContainer) tonalPair(Color accent) {
    if (isLightSurface) {
      final Color container = Color.lerp(accent, Colors.white, 0.82)!;
      final Color onContainer = Color.lerp(accent, Colors.black, 0.42)!;
      return (container, onContainer);
    }
    final Color container = Color.lerp(accent, Colors.black, 0.68)!;
    final Color onContainer = Color.lerp(accent, Colors.white, 0.62)!;
    return (container, onContainer);
  }
}
