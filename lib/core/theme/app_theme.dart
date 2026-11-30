import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:mygalia/core/theme/app_colors.dart';
import 'package:mygalia/core/theme/app_radius.dart';
import 'package:mygalia/core/theme/expressive_color_mode.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';

/// Fabrique des thèmes Material 3 Expressive de MyGalia (Clair / Sombre /
/// Crépuscule / OLED).
///
/// Les instances [ThemeData] sont mémorisées par clé `(mode, accentSeed)` pour
/// éviter toute reconstruction inutile lors des rebuilds racine (règle 120 Hz
/// d'Expressive Android Kit).
abstract final class AppTheme {
  AppTheme._();

  /// Familles déclarées dans `pubspec.yaml`.
  static const String bodyFont = 'Inter';
  static const String titleFont = 'SpaceGrotesk';

  static final Map<(ExpressiveColorMode, int?), ThemeData> _cache =
      <(ExpressiveColorMode, int?), ThemeData>{};

  /// Thème clair mémorisé.
  static ThemeData light([Color? accentSeed]) => _cached(
        ExpressiveColorMode.light,
        accentSeed,
        () => _build(AppColors.light(accentSeed)),
      );

  /// Thème sombre mémorisé (accepte [ExpressiveColorMode.dark],
  /// [ExpressiveColorMode.dusk] ou [ExpressiveColorMode.oled]).
  static ThemeData dark([
    Color? accentSeed,
    ExpressiveColorMode mode = ExpressiveColorMode.dark,
  ]) {
    final ExpressiveColorMode resolvedMode = switch (mode) {
      ExpressiveColorMode.dusk => ExpressiveColorMode.dusk,
      ExpressiveColorMode.oled => ExpressiveColorMode.oled,
      _ => ExpressiveColorMode.dark,
    };
    return _cached(
      resolvedMode,
      accentSeed,
      () => _build(AppColors.darkForMode(resolvedMode, accentSeed)),
    );
  }

  /// Style des barres système (statut + navigation) synchronisé avec le thème.
  static SystemUiOverlayStyle systemOverlayStyle(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static ThemeData _cached(
    ExpressiveColorMode mode,
    Color? accentSeed,
    ThemeData Function() create,
  ) {
    final (ExpressiveColorMode, int?) key = (mode, accentSeed?.toARGB32());
    return _cache.putIfAbsent(key, () {
      if (_cache.length > 16) _cache.clear();
      return create();
    });
  }

  static ThemeData _build(ColorScheme scheme) {
    final bool isDark = scheme.brightness == Brightness.dark;
    final bool isOled = scheme.isOled;

    final TextTheme baseText =
        (isDark ? Typography.material2021().white : Typography.material2021().black);
    TextStyle? title(TextStyle? style, FontWeight weight) =>
        style?.copyWith(fontFamily: titleFont, fontWeight: weight);
    final TextTheme body = baseText.apply(fontFamily: bodyFont);
    final TextTheme textTheme = body.copyWith(
      displayLarge: title(body.displayLarge, FontWeight.w700),
      displayMedium: title(body.displayMedium, FontWeight.w700),
      displaySmall: title(body.displaySmall, FontWeight.w600),
      headlineLarge: title(body.headlineLarge, FontWeight.w600),
      headlineMedium: title(body.headlineMedium, FontWeight.w600),
      headlineSmall: title(body.headlineSmall, FontWeight.w600),
      titleLarge: title(body.titleLarge, FontWeight.w600),
      titleMedium: body.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    );

    final Color cardColor = isDark ? scheme.surfaceContainerLow : scheme.surface;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surfaceContainerLowest,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: ZoomPageTransitionsBuilder(),
          TargetPlatform.macOS: ZoomPageTransitionsBuilder(),
          TargetPlatform.windows: ZoomPageTransitionsBuilder(),
          TargetPlatform.linux: ZoomPageTransitionsBuilder(),
        },
      ),

      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: systemOverlayStyle(scheme.brightness),
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),

      // Cartes M3E : surface tonale (sans ombre), bordure subtile en mode OLED.
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: ExpressiveShapes.cardRadius,
          side: isOled
              ? BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4))
              : BorderSide.none,
        ),
      ),

      // Champs de saisie doux.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? scheme.surfaceContainerHigh.withValues(alpha: isOled ? 0.75 : 0.65)
            : scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        hintStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        border: const OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide.none,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.input,
          borderSide: BorderSide(color: scheme.error, width: 1.5),
        ),
      ),

      // Boutons M3 Expressive : hauteur 56dp, forme pilule complète.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          textStyle: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          shape: const StadiumBorder(),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          minimumSize: const Size.fromHeight(56),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          side: BorderSide(color: scheme.outlineVariant),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: const StadiumBorder(),
        ),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.secondaryContainer,
          selectedForegroundColor: scheme.onSecondaryContainer,
          backgroundColor: scheme.surfaceContainerLow,
          foregroundColor: scheme.onSurfaceVariant,
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
          shape: const StadiumBorder(),
        ),
      ),

      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        backgroundColor: scheme.surfaceContainerHigh,
        selectedColor: scheme.secondaryContainer,
        labelStyle: textTheme.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        constraints: const BoxConstraints(maxWidth: 640),
        shape: const RoundedRectangleBorder(borderRadius: ExpressiveShapes.sheetRadius),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: scheme.onInverseSurface),
        shape: const RoundedRectangleBorder(borderRadius: ExpressiveShapes.cardRadius),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 72,
        indicatorColor: scheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      ),

      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isOled ? Colors.black : scheme.surfaceContainer,
        indicatorColor: scheme.secondaryContainer,
        selectedIconTheme: IconThemeData(color: scheme.onSecondaryContainer),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),

      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.45),
        space: 1,
        thickness: 1,
      ),
    );
  }
}
