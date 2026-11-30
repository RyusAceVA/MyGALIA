import 'package:flutter/material.dart';

/// Espacements Material 3 Expressive alignés sur Expressive Android Kit.
abstract final class ExpressiveSpacing {
  ExpressiveSpacing._();

  static const double none = 0;
  static const double micro = 2;
  static const double extraSmall = 4;
  static const double small = 8;
  static const double medium = 12;
  static const double standard = 16;
  static const double large = 20;
  static const double extraLarge = 24;
  static const double section = 32;
  static const double huge = 48;

  /// Écart caractéristique entre deux éléments d'une liste segmentée M3E.
  static const double segmentedGap = 2;
}

/// Échelle complète de rayons Material 3 Expressive (Android 16 / Orion kit).
abstract final class ExpressiveShapes {
  ExpressiveShapes._();

  static const double none = 0;
  static const double extraSmall = 4;
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double largeIncreased = 20;
  static const double extraLarge = 28;
  static const double extraLargeIncreased = 32;
  static const double extraExtraLarge = 48;
  static const double pill = 999;

  /// Rayons par défaut d'une carte segmentée (extrémités 20dp, intérieur 4dp).
  static const double segmentedOuter = largeIncreased;
  static const double segmentedInner = extraSmall;

  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(largeIncreased));
  static const BorderRadius heroCardRadius = BorderRadius.all(Radius.circular(extraLarge));
  static const BorderRadius inputRadius = BorderRadius.all(Radius.circular(large));
  static const BorderRadius sheetRadius = BorderRadius.vertical(
    top: Radius.circular(extraLarge),
  );
  static const BorderRadius dockRadius = BorderRadius.all(Radius.circular(extraLarge));
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(pill));

  static const RoundedRectangleBorder cardShape =
      RoundedRectangleBorder(borderRadius: cardRadius);
  static const RoundedRectangleBorder heroCardShape =
      RoundedRectangleBorder(borderRadius: heroCardRadius);
  static const StadiumBorder pillShape = StadiumBorder();
}

/// Classe de largeur adaptative Material 3 (Compact / Medium / Expanded).
enum WindowWidthClass {
  /// Téléphones en portrait (< 600 dp).
  compact,

  /// Grands pliables ou tablettes en portrait (600..839 dp).
  medium,

  /// Tablettes paysage / bureau (>= 840 dp).
  expanded;

  bool get isWide => this != WindowWidthClass.compact;

  static WindowWidthClass of(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    if (width >= 840) return WindowWidthClass.expanded;
    if (width >= 600) return WindowWidthClass.medium;
    return WindowWidthClass.compact;
  }
}

/// Contraint la largeur de lecture sur tablettes et écrans larges (840 dp max),
/// centré horizontalement, sans impact sur téléphone compact.
class ReadableContentWidth extends StatelessWidget {
  const ReadableContentWidth({
    super.key,
    required this.child,
    this.maxWidth = 840,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
