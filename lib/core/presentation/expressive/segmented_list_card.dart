import 'package:flutter/material.dart';

import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/presentation/expressive/expressive_motion.dart';
import 'package:mygalia/core/theme/expressive_color_mode.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';

/// Élément de liste segmentée Material 3 Expressive (portage de
/// `SegmentedListCard` d'Expressive Android Kit).
///
/// - Coins extérieurs `20dp` sur le premier et le dernier élément ;
/// - Coins intérieurs `4dp` séparés par un écart de `2dp` ;
/// - Lorsque [selected] est vrai, tous les coins s'arrondissent à `20dp` et la
///   surface passe à `secondaryContainer` en douceur ;
/// - Repose sur [Material] (et non `DecoratedBox`) pour que les `ListTile`,
///   `SwitchListTile` et `InkWell` internes peignent leurs ripples sans
///   masquage.
class SegmentedListCard extends StatelessWidget {
  const SegmentedListCard({
    super.key,
    required this.index,
    required this.count,
    required this.child,
    this.selected = false,
    this.outerRadius = ExpressiveShapes.segmentedOuter,
    this.innerRadius = ExpressiveShapes.segmentedInner,
    this.containerColor,
    this.selectedContainerColor,
    this.borderColor,
    this.onTap,
    this.onLongPress,
  });

  final int index;
  final int count;
  final Widget child;
  final bool selected;
  final double outerRadius;
  final double innerRadius;
  final Color? containerColor;
  final Color? selectedContainerColor;
  final Color? borderColor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final ExpressiveMotionConfig motion = ExpressiveMotionConfig.of(context);
    final bool isDark = scheme.brightness == Brightness.dark;
    final bool isOled = scheme.isOled;

    final double topRadius = (index <= 0 || selected) ? outerRadius : innerRadius;
    final double bottomRadius =
        (index >= count - 1 || selected) ? outerRadius : innerRadius;
    final BorderRadius radius = BorderRadius.vertical(
      top: Radius.circular(topRadius),
      bottom: Radius.circular(bottomRadius),
    );

    final Color restingColor = containerColor ??
        (isDark ? scheme.surfaceContainerLow : scheme.surface);
    final Color bgColor = selected
        ? (selectedContainerColor ?? scheme.secondaryContainer)
        : restingColor;

    final BorderSide side = borderColor != null
        ? BorderSide(color: borderColor!, width: 1.5)
        : (isOled
            ? BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4))
            : BorderSide.none);

    final Widget surface = Material(
      color: bgColor,
      animationDuration: motion.fastEffectsDuration,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius, side: side),
      child: child,
    );

    return Padding(
      padding: EdgeInsets.only(
        bottom: index < count - 1 ? ExpressiveSpacing.segmentedGap : 0,
      ),
      child: (onTap != null || onLongPress != null)
          ? ExpressiveClickable(
              borderRadius: radius,
              pressedScale: 0.98,
              haptic: HapticFeedbackKind.selection,
              onTap: onTap,
              onLongPress: onLongPress,
              child: surface,
            )
          : surface,
    );
  }
}

/// Groupe de cartes segmentées M3E assemblées verticalement avec un écart de 2dp.
class SegmentedListGroup extends StatelessWidget {
  const SegmentedListGroup({
    super.key,
    required this.children,
    this.containerColor,
  });

  final List<Widget> children;
  final Color? containerColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++)
          SegmentedListCard(
            index: i,
            count: children.length,
            containerColor: containerColor,
            child: children[i],
          ),
      ],
    );
  }
}
