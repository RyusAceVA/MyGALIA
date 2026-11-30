import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';

/// Profils de mouvement Material 3 Expressive (portage d'Expressive Android Kit).
enum ExpressiveMotionProfile {
  /// Physique à ressorts M3 Expressive complète avec léger rebond spatial.
  expressive('Expressif', 'Ressorts organiques M3E'),

  /// Mouvement Material 3 Standard, plus sobre pour les interfaces denses.
  standard('Standard', 'Transitions équilibrées'),

  /// Mode léger : conserve le retour tactile essentiel, coupe les révélations.
  lite('Léger', 'Économie de batterie'),

  /// Mouvement réduit : transitions instantanées (accessibilité).
  reduced('Réduit', 'Sans animations');

  const ExpressiveMotionProfile(this.label, this.description);

  final String label;
  final String description;
}

/// Configuration de mouvement immuable propagée dans l'arbre via
/// [ExpressiveMotionScope].
///
/// Suit la règle d'or M3E :
/// - **Spatial** (`fastSpatial`, `defaultSpatial`, `slowSpatial`) : position,
///   échelle, taille, forme — ressort organique avec léger overshoot.
/// - **Effects** (`fastEffects`, `defaultEffects`, `slowEffects`) : couleur,
///   opacité, fondu plein écran — amorti sans rebond.
@immutable
class ExpressiveMotionConfig {
  const ExpressiveMotionConfig({
    this.profile = ExpressiveMotionProfile.expressive,
    this.systemReducedMotion = false,
  });

  final ExpressiveMotionProfile profile;
  final bool systemReducedMotion;

  /// Vrai si les animations décoratives / en cascade doivent être ignorées.
  bool get isCalm =>
      systemReducedMotion ||
      profile == ExpressiveMotionProfile.reduced ||
      profile == ExpressiveMotionProfile.lite;

  /// Vrai si toutes les animations doivent basculer instantanément.
  bool get isInstant =>
      systemReducedMotion || profile == ExpressiveMotionProfile.reduced;

  /// Ressort spatial rapide (press squash, micro-interactions, icônes).
  SpringDescription get fastSpatial => profile == ExpressiveMotionProfile.expressive
      ? SpringDescription.withDampingRatio(mass: 1, stiffness: 1400, ratio: 0.65)
      : SpringDescription.withDampingRatio(mass: 1, stiffness: 1400, ratio: 0.90);

  /// Ressort spatial par défaut (dock, morphing de formes, cartes).
  SpringDescription get defaultSpatial => profile == ExpressiveMotionProfile.expressive
      ? SpringDescription.withDampingRatio(mass: 1, stiffness: 420, ratio: 0.68)
      : SpringDescription.withDampingRatio(mass: 1, stiffness: 520, ratio: 0.90);

  /// Ressort spatial lent (révélations, grandes transitions).
  SpringDescription get slowSpatial => profile == ExpressiveMotionProfile.expressive
      ? SpringDescription.withDampingRatio(mass: 1, stiffness: 240, ratio: 0.78)
      : SpringDescription.withDampingRatio(mass: 1, stiffness: 320, ratio: 0.92);

  /// Durées Effects (amorties, jamais de rebond sur couleur/opacité).
  Duration get fastEffectsDuration =>
      isInstant ? Duration.zero : const Duration(milliseconds: 160);
  Duration get defaultEffectsDuration =>
      isInstant ? Duration.zero : const Duration(milliseconds: 240);
  Duration get slowEffectsDuration =>
      isInstant ? Duration.zero : const Duration(milliseconds: 380);

  Curve get effectsCurve => Curves.easeOutCubic;

  /// Résout la configuration active dans [context] en tenant compte de la
  /// préférence système `MediaQuery.disableAnimations`.
  static ExpressiveMotionConfig of(BuildContext context) {
    final bool sysReduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final ExpressiveMotionScope? scope =
        context.dependOnInheritedWidgetOfExactType<ExpressiveMotionScope>();
    final ExpressiveMotionConfig base = scope?.config ?? const ExpressiveMotionConfig();
    if (sysReduced && !base.systemReducedMotion) {
      return ExpressiveMotionConfig(
        profile: base.profile,
        systemReducedMotion: true,
      );
    }
    return base;
  }

  @override
  bool operator ==(Object other) =>
      other is ExpressiveMotionConfig &&
      other.profile == profile &&
      other.systemReducedMotion == systemReducedMotion;

  @override
  int get hashCode => Object.hash(profile, systemReducedMotion);
}

/// Propage [ExpressiveMotionConfig] dans l'arbre de widgets.
class ExpressiveMotionScope extends InheritedWidget {
  const ExpressiveMotionScope({
    super.key,
    required this.config,
    required super.child,
  });

  final ExpressiveMotionConfig config;

  @override
  bool updateShouldNotify(covariant ExpressiveMotionScope oldWidget) =>
      config != oldWidget.config;
}

/// Conteneur interactif Material 3 Expressive (portage de
/// `Modifier.expressiveClickable()` d'Expressive Android Kit) :
/// - Squash-on-press interruptible (`0.94`) sur ressort `fastSpatial` en phase
///   de peinture (`Transform.scale` + `RepaintBoundary`, zéro relayout) ;
/// - Élévation au focus clavier/D-pad (`1.03`) + anneau de focus `primary` ;
/// - Ripple `InkSparkle` découpé proprement selon [borderRadius] ;
/// - Retour haptique sémantique synchronisé.
class ExpressiveClickable extends StatefulWidget {
  const ExpressiveClickable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = ExpressiveShapes.cardRadius,
    this.pressedScale = 0.96,
    this.focusedScale = 1.02,
    this.haptic = HapticFeedbackKind.selection,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final double pressedScale;
  final double focusedScale;
  final HapticFeedbackKind? haptic;
  final bool enabled;

  @override
  State<ExpressiveClickable> createState() => _ExpressiveClickableState();
}

class _ExpressiveClickableState extends State<ExpressiveClickable>
    with SingleTickerProviderStateMixin {
  AnimationController? _scaleController;
  ExpressiveMotionConfig _motion = const ExpressiveMotionConfig();
  bool _pressed = false;
  bool _focused = false;

  AnimationController _ensureController() =>
      _scaleController ??= AnimationController.unbounded(vsync: this, value: 1.0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion = ExpressiveMotionConfig.of(context);
  }

  void _animateTo(double target) {
    if (!mounted) return;
    if (_motion.isCalm || !widget.enabled) {
      _scaleController?.value = 1.0;
      return;
    }
    final AnimationController controller = _ensureController();
    controller.animateWith(
      SpringSimulation(
        _motion.fastSpatial,
        controller.value,
        target,
        controller.velocity,
      ),
    );
  }

  void _syncScale() {
    final double target = _pressed
        ? widget.pressedScale
        : (_focused ? widget.focusedScale : 1.0);
    _animateTo(target);
  }

  @override
  void dispose() {
    _scaleController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool interactive =
        widget.enabled && (widget.onTap != null || widget.onLongPress != null);
    if (!interactive) return widget.child;

    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Widget ink = Material(
      type: MaterialType.transparency,
      borderRadius: widget.borderRadius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: widget.borderRadius,
        onHighlightChanged: (bool highlighted) {
          if (!mounted || _pressed == highlighted) return;
          _pressed = highlighted;
          _syncScale();
        },
        onFocusChange: (bool focused) {
          if (!mounted || _focused == focused) return;
          setState(() => _focused = focused);
          _syncScale();
        },
        onTap: widget.onTap == null
            ? null
            : () {
                if (widget.haptic != null) {
                  ExpressiveHaptics.perform(widget.haptic!);
                }
                widget.onTap!();
              },
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                ExpressiveHaptics.perform(HapticFeedbackKind.medium);
                widget.onLongPress!();
              },
        child: widget.child,
      ),
    );

    final Widget decorated = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        borderRadius: widget.borderRadius,
        border: _focused ? Border.all(color: scheme.primary, width: 2.5) : null,
      ),
      child: ink,
    );

    final AnimationController controller = _ensureController();
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: controller,
        child: decorated,
        builder: (BuildContext context, Widget? child) {
          final double scale = controller.value.clamp(0.85, 1.12);
          return Transform.scale(scale: scale, child: child);
        },
      ),
    );
  }
}

/// Révélation en cascade (montée + fondu) pour les premiers éléments d'une
/// liste (`index <= maxAnimatedIndex`).
///
/// - Ne s'exécute qu'une fois ;
/// - Ignorée automatiquement en mode Réduit / Léger (`isCalm`) ou au-delà de
///   `maxAnimatedIndex` pour ne jamais freiner un défilement rapide.
class StaggeredReveal extends StatefulWidget {
  const StaggeredReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.maxAnimatedIndex = 8,
    this.staggerDelay = const Duration(milliseconds: 42),
    this.travelDistance = 22,
  });

  final Widget child;
  final int index;
  final int maxAnimatedIndex;
  final Duration staggerDelay;
  final double travelDistance;

  @override
  State<StaggeredReveal> createState() => _StaggeredRevealState();
}

class _StaggeredRevealState extends State<StaggeredReveal>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Timer? _delayTimer;
  bool _started = false;
  bool _skip = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final ExpressiveMotionConfig motion = ExpressiveMotionConfig.of(context);
    if (motion.isCalm || widget.index > widget.maxAnimatedIndex) {
      _skip = true;
      return;
    }
    _controller = AnimationController.unbounded(vsync: this, value: 0);
    final Duration delay = widget.staggerDelay * widget.index.clamp(0, widget.maxAnimatedIndex);
    if (delay == Duration.zero) {
      _run(motion);
    } else {
      _delayTimer = Timer(delay, () {
        if (mounted) _run(motion);
      });
    }
  }

  void _run(ExpressiveMotionConfig motion) {
    _controller?.animateWith(SpringSimulation(motion.slowSpatial, 0, 1, 0));
  }

  @override
  void deactivate() {
    _delayTimer?.cancel();
    _delayTimer = null;
    super.deactivate();
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AnimationController? controller = _controller;
    if (_skip || controller == null) return widget.child;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: controller,
        child: widget.child,
        builder: (BuildContext context, Widget? child) {
          final double v = controller.value;
          return Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, (1.0 - v) * widget.travelDistance),
              child: child,
            ),
          );
        },
      ),
    );
  }
}
