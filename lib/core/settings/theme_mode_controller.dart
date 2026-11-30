import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import 'package:mygalia/core/constants/app_constants.dart';
import 'package:mygalia/core/theme/expressive_color_mode.dart';

/// Boîte Hive des préférences (`null` si elle n'est pas ouverte, ex. tests).
final settingsBoxProvider = Provider<Box<dynamic>?>((ref) {
  try {
    return Hive.box<dynamic>(AppConstants.settingsBox);
  } on Object {
    return null;
  }
});

/// Mode de surface M3E choisi par l'utilisateur (Auto / Clair / Sombre /
/// Crépuscule / OLED), mémorisé dans Hive.
final expressiveColorModeProvider =
    NotifierProvider<ExpressiveColorModeController, ExpressiveColorMode>(
  ExpressiveColorModeController.new,
);

class ExpressiveColorModeController extends Notifier<ExpressiveColorMode> {
  static const String _key = 'color_mode';
  static const String _legacyKey = 'theme_mode';

  @override
  ExpressiveColorMode build() {
    final Box<dynamic>? box = ref.watch(settingsBoxProvider);
    final Object? stored = box?.get(_key);
    final ExpressiveColorMode? match = ExpressiveColorMode.values
        .where((ExpressiveColorMode mode) => mode.name == stored)
        .firstOrNull;
    if (match != null) return match;

    // Migration douce depuis l'ancienne clé `theme_mode`.
    final Object? legacy = box?.get(_legacyKey);
    final ThemeMode? legacyMode = ThemeMode.values
        .where((ThemeMode mode) => mode.name == legacy)
        .firstOrNull;
    if (legacyMode != null) return ExpressiveColorMode.fromThemeMode(legacyMode);

    return ExpressiveColorMode.system;
  }

  Future<void> select(ExpressiveColorMode mode) async {
    state = mode;
    final Box<dynamic>? box = ref.read(settingsBoxProvider);
    try {
      await box?.put(_key, mode.name);
      await box?.put(_legacyKey, mode.toThemeMode().name);
    } on Object {
      // Préférence non mémorisée : le choix reste valable jusqu'au redémarrage.
    }
  }
}

/// Thème Flutter dérivé de [expressiveColorModeProvider] (conservé pour
/// rétrocompatibilité avec `MaterialApp.themeMode` et les tests existants).
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(expressiveColorModeProvider).toThemeMode();

  Future<void> select(ThemeMode mode) => ref
      .read(expressiveColorModeProvider.notifier)
      .select(ExpressiveColorMode.fromThemeMode(mode));
}
