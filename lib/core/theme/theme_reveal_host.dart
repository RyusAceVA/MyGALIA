import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Contrôleur déclenchant une transition circulaire à la demande lors d'un
/// changement de thème (portage de `ThemeRevealHost` d'Expressive Android Kit).
///
/// Zéro coût au repos : aucune capture ni couche offscreen n'est maintenue tant
/// qu'un changement de thème n'est pas déclenché.
class ThemeRevealController {
  ThemeRevealController._(this._trigger);

  final Future<void> Function(Offset centerInRoot, VoidCallback onThemeChange) _trigger;

  /// Exécute [onThemeChange] à travers un cercle expansif depuis [centerInRoot].
  Future<void> trigger(Offset centerInRoot, VoidCallback onThemeChange) =>
      _trigger(centerInRoot, onThemeChange);

  /// Calcule le centre global du widget associé à [context] et déclenche la
  /// transition circulaire, ou applique directement [onThemeChange] hors hôte.
  static Future<void> triggerFromContext(
    BuildContext context,
    VoidCallback onThemeChange,
  ) async {
    final ThemeRevealController? controller = ThemeRevealHost.maybeOf(context);
    if (controller == null) {
      onThemeChange();
      return;
    }
    final RenderObject? renderObject = context.findRenderObject();
    Offset center = Offset.zero;
    if (renderObject is RenderBox && renderObject.hasSize) {
      center = renderObject.localToGlobal(renderObject.size.center(Offset.zero));
    }
    await controller.trigger(center, onThemeChange);
  }
}

class _ThemeRevealScope extends InheritedWidget {
  const _ThemeRevealScope({
    required this.controller,
    required super.child,
  });

  final ThemeRevealController controller;

  @override
  bool updateShouldNotify(covariant _ThemeRevealScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Enveloppe la racine de l'application pour animer les changements de thème
/// via un cercle expansif fluide (`slowEffects` amorti, sans rebond).
class ThemeRevealHost extends StatefulWidget {
  const ThemeRevealHost({
    super.key,
    this.reducedMotion = false,
    required this.child,
  });

  final bool reducedMotion;
  final Widget child;

  static ThemeRevealController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ThemeRevealScope>()?.controller;

  @override
  State<ThemeRevealHost> createState() => _ThemeRevealHostState();
}

class _ThemeRevealHostState extends State<ThemeRevealHost>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  AnimationController? _controller;
  Animation<double>? _progress;
  late final ThemeRevealController _revealController =
      ThemeRevealController._(_handleTrigger);

  ui.Image? _snapshot;
  Offset _origin = Offset.zero;
  double _pixelRatio = 1;
  bool _busy = false;

  AnimationController _ensureController() {
    final AnimationController? existing = _controller;
    if (existing != null) return existing;
    final AnimationController created = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _controller = created;
    _progress = CurvedAnimation(
      parent: created,
      curve: Curves.easeOutCubic,
    );
    return created;
  }

  Future<void> _handleTrigger(Offset centerInRoot, VoidCallback onThemeChange) async {
    final bool disableAnim =
        widget.reducedMotion || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (disableAnim || _busy) {
      onThemeChange();
      return;
    }

    final RenderObject? boundary = _boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.hasSize) {
      onThemeChange();
      return;
    }

    _busy = true;
    try {
      final AnimationController controller = _ensureController();
      final double dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
      // On capture à une résolution raisonnable pour garantir 120 Hz sur l'overlay.
      final double captureRatio = dpr.clamp(1.0, 2.0);
      final ui.Image captured = await boundary.toImage(pixelRatio: captureRatio);
      if (!mounted) {
        captured.dispose();
        return;
      }
      setState(() {
        _snapshot?.dispose();
        _snapshot = captured;
        _origin = centerInRoot;
        _pixelRatio = captureRatio;
      });
      onThemeChange();
      await controller.forward(from: 0);
    } on Object {
      // En cas d'échec de capture (ex. tests headless), on applique sans bloquer.
      onThemeChange();
    } finally {
      if (mounted) {
        setState(() {
          _snapshot?.dispose();
          _snapshot = null;
        });
      }
      _busy = false;
    }
  }

  @override
  void dispose() {
    _snapshot?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui.Image? captured = _snapshot;
    final Animation<double>? progress = _progress;
    return _ThemeRevealScope(
      controller: _revealController,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            key: _boundaryKey,
            child: widget.child,
          ),
          if (captured != null && progress != null)
            IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: progress,
                  builder: (BuildContext context, _) => CustomPaint(
                    painter: _CircularCutoutPainter(
                      image: captured,
                      pixelRatio: _pixelRatio,
                      origin: _origin,
                      progress: progress.value,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CircularCutoutPainter extends CustomPainter {
  const _CircularCutoutPainter({
    required this.image,
    required this.pixelRatio,
    required this.origin,
    required this.progress,
  });

  final ui.Image image;
  final double pixelRatio;
  final Offset origin;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final double maxRadius = math.sqrt(size.width * size.width + size.height * size.height) * 1.05;
    final double radius = progress * maxRadius;
    final Path outer = Path()..addRect(Offset.zero & size);
    final Path hole = Path()..addOval(Rect.fromCircle(center: origin, radius: radius));
    final Path diff = Path.combine(PathOperation.difference, outer, hole);

    canvas.save();
    canvas.clipPath(diff);
    final Rect src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    final Rect dst = Rect.fromLTWH(
      0,
      0,
      image.width / pixelRatio,
      image.height / pixelRatio,
    );
    canvas.drawImageRect(image, src, dst, Paint());
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CircularCutoutPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.image != image ||
      oldDelegate.origin != origin;
}
