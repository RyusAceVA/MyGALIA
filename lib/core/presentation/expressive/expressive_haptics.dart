import 'package:flutter/services.dart';

/// Événements haptiques sémantiques alignés sur Expressive Android Kit.
enum HapticFeedbackKind {
  /// Micro-clic sec : onglets, filtres, choix segmentés.
  selection,

  /// Impact doux : actions secondaires, changements subtils.
  light,

  /// Confirmation équilibrée : actions principales (CTA), appui long.
  medium,

  /// Impact prononcé : actions engageantes (déconnexion, suppression).
  heavy,

  /// Confirmation positive.
  success,

  /// Alerte / prudence.
  warning,

  /// Erreur / rejet.
  error,
}

/// Moteur haptique non bloquant avec anti-rebond (40 ms) sur les micro-clics
/// rapides (`selection` / `light`), inspiré de `AndroidExpressiveHaptics`.
class ExpressiveHaptics {
  ExpressiveHaptics._();

  static const Duration _throttle = Duration(milliseconds: 40);
  static DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);
  static bool enabled = true;

  /// Déclenche un retour haptique sémantique si activé.
  static void perform(HapticFeedbackKind kind) {
    if (!enabled) return;

    if (kind == HapticFeedbackKind.selection || kind == HapticFeedbackKind.light) {
      final DateTime now = DateTime.now();
      if (now.difference(_lastTick) < _throttle) return;
      _lastTick = now;
    }

    switch (kind) {
      case HapticFeedbackKind.selection:
        HapticFeedback.selectionClick();
      case HapticFeedbackKind.light:
        HapticFeedback.lightImpact();
      case HapticFeedbackKind.medium:
        HapticFeedback.mediumImpact();
      case HapticFeedbackKind.heavy:
        HapticFeedback.heavyImpact();
      case HapticFeedbackKind.success:
        HapticFeedback.mediumImpact();
      case HapticFeedbackKind.warning:
        HapticFeedback.lightImpact();
      case HapticFeedbackKind.error:
        HapticFeedback.vibrate();
    }
  }
}
