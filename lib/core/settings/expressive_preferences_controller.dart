import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/presentation/expressive/expressive_motion.dart';
import 'package:mygalia/core/settings/theme_mode_controller.dart';

/// Styles visuels du dock flottant M3E (alignés sur `FloatingExpressiveDock`).
enum ExpressiveDockStyle {
  /// Pilule flottante : l'onglet actif s'élargit pour révéler son libellé.
  pill('Pilule'),

  /// Barre flottante arrondie avec libellés persistants et pastille active.
  labels('Libellés'),

  /// Chaque destination possède une forme Material 3 Expressive qui se transforme.
  shapes('Formes'),

  /// Barre flottante compacte façon HorizontalFloatingToolbar M3E.
  toolbar('Compact');

  const ExpressiveDockStyle(this.label);

  final String label;
}

/// Profil de mouvement mémorisé (Expressif / Standard / Léger / Réduit).
final motionProfileProvider =
    NotifierProvider<MotionProfileController, ExpressiveMotionProfile>(
  MotionProfileController.new,
);

class MotionProfileController extends Notifier<ExpressiveMotionProfile> {
  static const String _key = 'motion_profile';

  @override
  ExpressiveMotionProfile build() {
    final Object? stored = ref.watch(settingsBoxProvider)?.get(_key);
    return ExpressiveMotionProfile.values
            .where((ExpressiveMotionProfile p) => p.name == stored)
            .firstOrNull ??
        ExpressiveMotionProfile.expressive;
  }

  Future<void> select(ExpressiveMotionProfile profile) async {
    state = profile;
    try {
      await ref.read(settingsBoxProvider)?.put(_key, profile.name);
    } on Object {
      // Préférence non mémorisée : reste active pour la session.
    }
  }
}

/// Style du dock flottant mémorisé (Pilule / Libellés / Formes / Compact).
final dockStyleProvider =
    NotifierProvider<DockStyleController, ExpressiveDockStyle>(
  DockStyleController.new,
);

class DockStyleController extends Notifier<ExpressiveDockStyle> {
  static const String _key = 'dock_style';

  @override
  ExpressiveDockStyle build() {
    final Object? stored = ref.watch(settingsBoxProvider)?.get(_key);
    return ExpressiveDockStyle.values
            .where((ExpressiveDockStyle s) => s.name == stored)
            .firstOrNull ??
        ExpressiveDockStyle.pill;
  }

  Future<void> select(ExpressiveDockStyle style) async {
    state = style;
    try {
      await ref.read(settingsBoxProvider)?.put(_key, style.name);
    } on Object {
      // Préférence non mémorisée : reste active pour la session.
    }
  }
}

/// Activation globale du retour haptique expressif.
final hapticsEnabledProvider = NotifierProvider<HapticsEnabledController, bool>(
  HapticsEnabledController.new,
);

class HapticsEnabledController extends Notifier<bool> {
  static const String _key = 'haptics_enabled';

  @override
  bool build() {
    final Box<dynamic>? box = ref.watch(settingsBoxProvider);
    final Object? stored = box?.get(_key);
    final bool enabled = stored is bool ? stored : true;
    ExpressiveHaptics.enabled = enabled;
    return enabled;
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    ExpressiveHaptics.enabled = enabled;
    try {
      await ref.read(settingsBoxProvider)?.put(_key, enabled);
    } on Object {
      // Préférence non mémorisée : reste active pour la session.
    }
  }
}
