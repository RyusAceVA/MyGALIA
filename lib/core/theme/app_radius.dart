import 'package:flutter/widgets.dart';

import 'package:mygalia/core/theme/expressive_tokens.dart';

/// Rayons d'arrondi standardisés pour toute l'application.
///
/// Délègue désormais à [ExpressiveShapes] pour rester synchronisé avec
/// l'échelle Material 3 Expressive (Expressive Android Kit).
abstract final class AppRadius {
  AppRadius._();

  static const double xs = ExpressiveShapes.small; // 8
  static const double sm = ExpressiveShapes.medium; // 12
  static const double md = ExpressiveShapes.large; // 16
  static const double lg = ExpressiveShapes.largeIncreased; // 20
  static const double xl = ExpressiveShapes.extraLarge; // 28
  static const double pill = ExpressiveShapes.pill; // 999

  static const BorderRadius input = ExpressiveShapes.inputRadius;
  static const BorderRadius card = ExpressiveShapes.cardRadius;
  static const BorderRadius sheet = BorderRadius.all(Radius.circular(xl));
}
