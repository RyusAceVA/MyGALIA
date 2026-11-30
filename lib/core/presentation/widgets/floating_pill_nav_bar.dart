import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/presentation/expressive/expressive_motion.dart';
import 'package:mygalia/core/presentation/expressive/material_shapes.dart';
import 'package:mygalia/core/presentation/expressive/shape_badge.dart';
import 'package:mygalia/core/settings/expressive_preferences_controller.dart';
import 'package:mygalia/core/theme/expressive_color_mode.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';

/// Une destination de la barre de navigation.
@immutable
class PillNavItem {
  const PillNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Dock flottant Material 3 Expressive (portage de `FloatingExpressiveDock`
/// d'Expressive Android Kit) :
/// - 4 styles : [ExpressiveDockStyle.pill], [ExpressiveDockStyle.labels],
///   [ExpressiveDockStyle.shapes] (polygones M3E qui se transforment) et
///   [ExpressiveDockStyle.toolbar] ;
/// - Micro-animation « pop » de l'icône active (`0.72 → 1.0` sur ressort) ;
/// - Masquage fluide au défilement (`visible`) en phase de peinture ;
/// - Bordure OLED dédiée en mode noir pur.
class FloatingPillNavBar extends StatelessWidget {
  const FloatingPillNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.style = ExpressiveDockStyle.pill,
    this.visible = true,
  });

  static const Duration duration = Duration(milliseconds: 340);
  static const Curve curve = Curves.easeOutCubic;

  static final List<MaterialShape> _dockShapes = <MaterialShape>[
    MaterialShapes.cookie9,
    MaterialShapes.clover4,
    MaterialShapes.sunny,
    MaterialShapes.flower,
    MaterialShapes.gem,
    MaterialShapes.pentagon,
  ];

  final List<PillNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final ExpressiveDockStyle style;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final ExpressiveMotionConfig motion = ExpressiveMotionConfig.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final bool isOled = scheme.isOled;

    final ShapeBorder dockShape = style == ExpressiveDockStyle.labels
        ? RoundedRectangleBorder(
            borderRadius: ExpressiveShapes.dockRadius,
            side: BorderSide(
              color: isOled
                  ? scheme.outline.withValues(alpha: 0.5)
                  : scheme.outlineVariant.withValues(alpha: dark ? 0.45 : 0.25),
            ),
          )
        : StadiumBorder(
            side: BorderSide(
              color: isOled
                  ? scheme.outline.withValues(alpha: 0.5)
                  : scheme.outlineVariant.withValues(alpha: dark ? 0.45 : 0.25),
            ),
          );

    final Color dockColor = isOled
        ? Colors.black
        : (dark ? scheme.surfaceContainerHigh : scheme.surface);

    final Widget dock = SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: dockColor,
            shape: dockShape,
            shadows: motion.isCalm
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.22 : 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: dark ? 0.36 : 0.11),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: _buildRow(context, motion),
          ),
        ),
      ),
    );

    return RepaintBoundary(
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 1.35),
        duration: motion.isInstant ? Duration.zero : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        child: IgnorePointer(
          ignoring: !visible,
          child: dock,
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, ExpressiveMotionConfig motion) {
    void handleTap(int index) {
      if (index == selectedIndex) return;
      ExpressiveHaptics.perform(HapticFeedbackKind.selection);
      onSelected(index);
    }

    if (style == ExpressiveDockStyle.pill) {
      return LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double maxLabelWidth = (constraints.maxWidth -
                  (items.length - 1) * _PillNavButton.collapsedWidth -
                  _PillNavButton.expandedChromeWidth)
              .clamp(0, 140)
              .toDouble();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (int i = 0; i < items.length; i++)
                _PillNavButton(
                  item: items[i],
                  selected: i == selectedIndex,
                  maxLabelWidth: maxLabelWidth,
                  motion: motion,
                  onTap: () => handleTap(i),
                ),
            ],
          );
        },
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (int i = 0; i < items.length; i++)
          switch (style) {
            ExpressiveDockStyle.labels => Expanded(
                child: _LabelNavButton(
                  item: items[i],
                  selected: i == selectedIndex,
                  motion: motion,
                  onTap: () => handleTap(i),
                ),
              ),
            ExpressiveDockStyle.shapes => _ShapeNavButton(
                item: items[i],
                selected: i == selectedIndex,
                activeShape: _dockShapes[i % _dockShapes.length],
                onTap: () => handleTap(i),
              ),
            ExpressiveDockStyle.toolbar => _ToolbarNavButton(
                item: items[i],
                selected: i == selectedIndex,
                motion: motion,
                onTap: () => handleTap(i),
              ),
            ExpressiveDockStyle.pill => const SizedBox.shrink(),
          },
      ],
    );
  }
}

/// Micro-animation « pop » de l'icône lors de la sélection (`0.72 → 1.0`).
class _PopNavIcon extends StatefulWidget {
  const _PopNavIcon({
    required this.item,
    required this.selected,
    required this.color,
    this.size = 24,
  });

  final PillNavItem item;
  final bool selected;
  final Color color;
  final double size;

  @override
  State<_PopNavIcon> createState() => _PopNavIconState();
}

class _PopNavIconState extends State<_PopNavIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scale =
      AnimationController.unbounded(vsync: this, value: 1.0);

  @override
  void didUpdateWidget(covariant _PopNavIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected && !oldWidget.selected) {
      final ExpressiveMotionConfig motion = ExpressiveMotionConfig.of(context);
      if (!motion.isCalm) {
        _scale
          ..value = 0.72
          ..animateWith(SpringSimulation(motion.fastSpatial, 0.72, 1.0, 0));
      }
    }
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (BuildContext context, Widget? child) =>
          Transform.scale(scale: _scale.value.clamp(0.65, 1.25), child: child),
      child: Icon(
        widget.selected ? widget.item.selectedIcon : widget.item.icon,
        size: widget.size,
        color: widget.color,
      ),
    );
  }
}

class _PillNavButton extends StatelessWidget {
  const _PillNavButton({
    required this.item,
    required this.selected,
    required this.maxLabelWidth,
    required this.motion,
    required this.onTap,
  });

  static const double _iconSize = 24;
  static const double _collapsedPadding = 14;
  static const double _expandedPadding = 16;
  static const double _labelGap = 8;

  static const double collapsedWidth = _iconSize + 2 * _collapsedPadding;
  static const double expandedChromeWidth = _iconSize + _labelGap + 2 * _expandedPadding;

  final PillNavItem item;
  final bool selected;
  final double maxLabelWidth;
  final ExpressiveMotionConfig motion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color foreground =
        selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    final Duration animDuration =
        motion.isInstant ? Duration.zero : FloatingPillNavBar.duration;
    const StadiumBorder shape = StadiumBorder();

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        triggerMode: TooltipTriggerMode.longPress,
        child: AnimatedContainer(
          duration: animDuration,
          curve: FloatingPillNavBar.curve,
          decoration: ShapeDecoration(
            shape: shape,
            color: selected
                ? scheme.secondaryContainer
                : scheme.secondaryContainer.withValues(alpha: 0),
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              customBorder: shape,
              onTap: onTap,
              child: AnimatedPadding(
                duration: animDuration,
                curve: FloatingPillNavBar.curve,
                padding: EdgeInsets.symmetric(
                  horizontal: selected ? _expandedPadding : _collapsedPadding,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PopNavIcon(
                      item: item,
                      selected: selected,
                      color: foreground,
                      size: _iconSize,
                    ),
                    AnimatedSwitcher(
                      duration: animDuration,
                      switchInCurve: FloatingPillNavBar.curve,
                      switchOutCurve: FloatingPillNavBar.curve.flipped,
                      layoutBuilder: (Widget? current, List<Widget> previous) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [...previous, if (current != null) current],
                      ),
                      transitionBuilder: (Widget child, Animation<double> animation) =>
                          FadeTransition(
                        opacity: animation,
                        child: SizeTransition(
                          sizeFactor: animation,
                          axis: Axis.horizontal,
                          alignment: AlignmentDirectional.centerStart,
                          fixedCrossAxisSizeFactor: 1,
                          child: child,
                        ),
                      ),
                      child: selected
                          ? Padding(
                              key: const ValueKey<String>('label'),
                              padding: const EdgeInsets.only(left: _labelGap),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(maxWidth: maxLabelWidth),
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: foreground,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(key: ValueKey<String>('none')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LabelNavButton extends StatelessWidget {
  const _LabelNavButton({
    required this.item,
    required this.selected,
    required this.motion,
    required this.onTap,
  });

  final PillNavItem item;
  final bool selected;
  final ExpressiveMotionConfig motion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color fg = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: ExpressiveShapes.cardRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: motion.fastEffectsDuration,
                curve: motion.effectsCurve,
                width: 56,
                height: 30,
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  color: selected ? scheme.secondaryContainer : Colors.transparent,
                ),
                alignment: Alignment.center,
                child: _PopNavIcon(item: item, selected: selected, color: fg, size: 22),
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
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

class _ShapeNavButton extends StatelessWidget {
  const _ShapeNavButton({
    required this.item,
    required this.selected,
    required this.activeShape,
    required this.onTap,
  });

  final PillNavItem item;
  final bool selected;
  final MaterialShape activeShape;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color fg = selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: ShapeBadge(
            shape: selected ? activeShape : MaterialShapes.circle,
            size: 50,
            color: selected ? scheme.secondaryContainer : Colors.transparent,
            child: _PopNavIcon(item: item, selected: selected, color: fg),
          ),
        ),
      ),
    );
  }
}

class _ToolbarNavButton extends StatelessWidget {
  const _ToolbarNavButton({
    required this.item,
    required this.selected,
    required this.motion,
    required this.onTap,
  });

  final PillNavItem item;
  final bool selected;
  final ExpressiveMotionConfig motion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color fg = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    final BorderRadius radius = selected
        ? const BorderRadius.all(Radius.circular(16))
        : ExpressiveShapes.pillRadius;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: AnimatedContainer(
              duration: motion.fastEffectsDuration,
              curve: motion.effectsCurve,
              width: 52,
              height: 48,
              decoration: BoxDecoration(
                color: selected ? scheme.primary : Colors.transparent,
                borderRadius: radius,
              ),
              alignment: Alignment.center,
              child: _PopNavIcon(item: item, selected: selected, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
