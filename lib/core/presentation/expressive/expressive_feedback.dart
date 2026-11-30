import 'package:flutter/material.dart';

import 'package:mygalia/core/presentation/expressive/expressive_buttons.dart';
import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/presentation/expressive/expressive_motion.dart';
import 'package:mygalia/core/presentation/expressive/material_shapes.dart';
import 'package:mygalia/core/presentation/expressive/shape_badge.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';

/// Squelette de chargement pulsant respectueux du mode Calme / Réduit
/// (portage de `ExpressiveSkeleton`).
class ExpressiveSkeleton extends StatefulWidget {
  const ExpressiveSkeleton({
    super.key,
    this.width,
    this.height = 72,
    this.borderRadius = ExpressiveShapes.cardRadius,
  });

  final double? width;
  final double height;
  final BorderRadius borderRadius;

  @override
  State<ExpressiveSkeleton> createState() => _ExpressiveSkeletonState();
}

class _ExpressiveSkeletonState extends State<ExpressiveSkeleton>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool calm = ExpressiveMotionConfig.of(context).isCalm;
    if (calm) {
      _controller?.dispose();
      _controller = null;
    } else {
      _controller ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 900),
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color fill = Theme.of(context).colorScheme.surfaceContainerHighest;
    final AnimationController? controller = _controller;
    final Widget box = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: widget.borderRadius,
      ),
    );
    if (controller == null) {
      return Opacity(opacity: 0.65, child: box);
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: controller,
        child: box,
        builder: (BuildContext context, Widget? child) {
          final double alpha = 0.45 + 0.45 * controller.value;
          return Opacity(opacity: alpha, child: child);
        },
      ),
    );
  }
}

/// Bloc d'état expressif (vide, erreur, succès) avec badge polygonal M3E et CTA
/// facultatif (portage de `ExpressiveStateView`).
class ExpressiveStateView extends StatelessWidget {
  const ExpressiveStateView({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.shape,
    this.isError = false,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? description;
  final MaterialShape? shape;
  final bool isError;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color containerColor =
        isError ? scheme.errorContainer : scheme.secondaryContainer;
    final Color iconColor =
        isError ? scheme.onErrorContainer : scheme.onSecondaryContainer;
    final MaterialShape resolvedShape =
        shape ?? (isError ? MaterialShapes.cookie6 : MaterialShapes.cookie9);

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: ExpressiveSpacing.huge,
        horizontal: ExpressiveSpacing.extraLarge,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ShapeBadge(
            shape: resolvedShape,
            initialShape: MaterialShapes.circle,
            size: 92,
            color: containerColor,
            child: Icon(icon, size: 40, color: iconColor),
          ),
          const SizedBox(height: ExpressiveSpacing.standard),
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          if (description != null) ...[
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              description!,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            ExpressiveCtaButton(
              label: actionLabel!,
              icon: actionIcon,
              tonal: !isError,
              expanded: false,
              minHeight: 48,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}

/// Affiche un SnackBar expressif inspiré de `ExpressiveSnackbarCard`
/// (badge polygonal M3E, teinte tonale, bouton de fermeture).
void showExpressiveSnackBar(
  BuildContext context,
  String message, {
  IconData icon = Icons.info_outline_rounded,
  bool isError = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final ThemeData theme = Theme.of(context);
  final ColorScheme scheme = theme.colorScheme;
  final Color bg = isError ? scheme.errorContainer : scheme.primaryContainer;
  final Color fg = isError ? scheme.onErrorContainer : scheme.onPrimaryContainer;
  final Color badgeBg = isError ? scheme.error : scheme.primary;
  final Color badgeFg = isError ? scheme.onError : scheme.onPrimary;

  ExpressiveHaptics.perform(
    isError ? HapticFeedbackKind.error : HapticFeedbackKind.light,
  );

  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
        elevation: 6,
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        shape: ExpressiveShapes.heroCardShape,
        content: Row(
          children: [
            ShapeBadge(
              shape: MaterialShapes.cookie9,
              size: 36,
              color: badgeBg,
              child: Icon(icon, size: 18, color: badgeFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null)
              TextButton(
                onPressed: () {
                  messenger.hideCurrentSnackBar();
                  onAction();
                },
                style: TextButton.styleFrom(foregroundColor: badgeBg),
                child: Text(actionLabel),
              ),
            IconButton(
              tooltip: 'Fermer',
              onPressed: messenger.hideCurrentSnackBar,
              icon: Icon(Icons.close_rounded, size: 18, color: fg),
            ),
          ],
        ),
      ),
    );
}
