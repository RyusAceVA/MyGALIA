import 'package:flutter/material.dart';

import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/presentation/expressive/expressive_motion.dart';
import 'package:mygalia/core/presentation/expressive/loading_indicator.dart';
import 'package:mygalia/core/presentation/expressive/material_shapes.dart';
import 'package:mygalia/core/presentation/expressive/shape_badge.dart';
import 'package:mygalia/core/theme/expressive_color_mode.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';

/// Bouton CTA principal ou tonal Material 3 Expressive (hauteur 56dp, forme
/// pilule, [ExpressiveLoadingIndicator] intégré et retour haptique).
class ExpressiveCtaButton extends StatelessWidget {
  const ExpressiveCtaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tonal = false,
    this.loading = false,
    this.loadingSemanticsLabel,
    this.minHeight = 56,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool tonal;
  final bool loading;
  final String? loadingSemanticsLabel;
  final double minHeight;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? effectiveOnPressed = (loading || onPressed == null)
        ? null
        : () {
            ExpressiveHaptics.perform(HapticFeedbackKind.medium);
            onPressed!();
          };

    final Widget content = loading
        ? ExpressiveLoadingIndicator(
            size: 28,
            semanticsLabel: loadingSemanticsLabel ?? label,
          )
        : Row(
            mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: ExpressiveSpacing.small),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final ButtonStyle style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll<Size>(
        expanded ? Size.fromHeight(minHeight) : Size(0, minHeight),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
        EdgeInsets.symmetric(horizontal: ExpressiveSpacing.extraLarge),
      ),
      shape: const WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder()),
    );

    return tonal
        ? FilledButton.tonal(
            onPressed: effectiveOnPressed,
            style: style,
            child: content,
          )
        : FilledButton(
            onPressed: effectiveOnPressed,
            style: style,
            child: content,
          );
  }
}

/// Bouton de choix / filtre adaptatif Material 3 Expressive (portage de
/// `ExpressiveToggleChoice`).
class ExpressiveToggleChoice extends StatelessWidget {
  const ExpressiveToggleChoice({
    super.key,
    required this.selected,
    required this.label,
    required this.onTap,
    this.icon,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final ExpressiveMotionConfig motion = ExpressiveMotionConfig.of(context);
    final bool wide = WindowWidthClass.of(context).isWide;

    final Color bg = selected ? scheme.secondaryContainer : scheme.surfaceContainerHigh;
    final Color fg = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    final BorderRadius radius = selected
        ? const BorderRadius.all(Radius.circular(ExpressiveShapes.large))
        : ExpressiveShapes.pillRadius;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExpressiveClickable(
        borderRadius: radius,
        pressedScale: 0.94,
        haptic: HapticFeedbackKind.selection,
        onTap: onTap,
        child: AnimatedContainer(
          duration: motion.fastEffectsDuration,
          curve: motion.effectsCurve,
          constraints: BoxConstraints(minHeight: wide ? 48 : 42),
          padding: EdgeInsets.symmetric(
            horizontal: wide ? 18 : 14,
            vertical: wide ? 10 : 8,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: selected
                ? null
                : Border.all(color: scheme.outlineVariant.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: wide ? 20 : 18, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (wide ? theme.textTheme.titleSmall : theme.textTheme.labelLarge)
                    ?.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Badge d'icône tonal dérivé automatiquement d'une couleur d'accent arbitraire
/// (contraste WCAG garanti en clair, sombre, crépuscule et OLED).
class TonalIconBadge extends StatelessWidget {
  const TonalIconBadge({
    super.key,
    required this.icon,
    required this.accentColor,
    this.size = 40,
    this.shape,
  });

  final IconData icon;
  final Color accentColor;
  final double size;
  final MaterialShape? shape;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg) = scheme.tonalPair(accentColor);
    final Widget iconWidget = Icon(icon, size: size * 0.52, color: fg);

    if (shape != null) {
      return ShapeBadge(
        shape: shape!,
        size: size,
        color: bg,
        child: iconWidget,
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: iconWidget,
    );
  }
}
