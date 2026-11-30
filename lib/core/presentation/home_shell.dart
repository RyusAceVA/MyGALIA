import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mygalia/core/lifecycle/app_lifecycle_watcher.dart';
import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/presentation/expressive/expressive_motion.dart';
import 'package:mygalia/core/presentation/home_tabs.dart';
import 'package:mygalia/core/presentation/widgets/floating_pill_nav_bar.dart';
import 'package:mygalia/core/settings/expressive_preferences_controller.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';
import 'package:mygalia/features/grades/presentation/grades_screen.dart';
import 'package:mygalia/features/home/presentation/home_screen.dart';
import 'package:mygalia/features/schedule/presentation/schedule_screen.dart';
import 'package:mygalia/features/settings/presentation/settings_screen.dart';
import 'package:mygalia/features/updates/presentation/update_controller.dart';

/// Coque de navigation adaptative Material 3 Expressive (portage d'
/// `AdaptiveNavigationScaffold` d'Expressive Android Kit) :
/// - **Compact (< 600dp)** : dock flottant [FloatingPillNavBar] dans le style
///   choisi (Pilule / Libellés / Formes / Compact), qui s'efface en douceur au
///   défilement vers le bas et réapparaît dès que l'on remonte ;
/// - **Medium / Expanded (>= 600dp)** : `NavigationRail` latéral à gauche.
///
/// Les onglets restent en mémoire (pile indexée) : changer d'onglet ne
/// recharge rien et conserve la position de défilement ; le bouton retour
/// d'Android ramène d'abord à l'accueil.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  static const List<PillNavItem> _items = [
    PillNavItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Accueil',
    ),
    PillNavItem(
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
      label: 'Planning',
    ),
    PillNavItem(
      icon: Icons.school_outlined,
      selectedIcon: Icons.school_rounded,
      label: 'Notes',
    ),
    PillNavItem(
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      label: 'Paramètres',
    ),
  ];

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  bool _dockVisible = true;
  double _scrollDeltaAccum = 0;

  @override
  void initState() {
    super.initState();
    // Vérifie silencieusement les mises à jour GitHub au démarrage.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(updateControllerProvider.notifier).checkOnStartup();
      }
    });
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollUpdateNotification) {
      final double delta = notification.scrollDelta ?? 0;
      if (delta == 0) return false;
      // Toujours visible en haut de page.
      if (notification.metrics.pixels <= 12) {
        if (!_dockVisible) setState(() => _dockVisible = true);
        _scrollDeltaAccum = 0;
        return false;
      }
      if ((delta > 0 && _scrollDeltaAccum < 0) ||
          (delta < 0 && _scrollDeltaAccum > 0)) {
        _scrollDeltaAccum = 0;
      }
      _scrollDeltaAccum += delta;
      if (_scrollDeltaAccum > 24 && _dockVisible) {
        setState(() => _dockVisible = false);
        _scrollDeltaAccum = 0;
      } else if (_scrollDeltaAccum < -16 && !_dockVisible) {
        setState(() => _dockVisible = true);
        _scrollDeltaAccum = 0;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final HomeTab tab = ref.watch(homeTabProvider);
    final ExpressiveDockStyle dockStyle = ref.watch(dockStyleProvider);
    final bool useRail = WindowWidthClass.of(context).isWide;

    void select(HomeTab next) {
      if (!_dockVisible) setState(() => _dockVisible = true);
      ref.read(homeTabProvider.notifier).state = next;
    }

    final Widget tabStack = NotificationListener<ScrollNotification>(
      onNotification: useRail ? null : _onScroll,
      child: _TabStack(
        index: tab.index,
        children: const [
          HomeScreen(),
          ScheduleScreen(),
          GradesScreen(),
          SettingsScreen(),
        ],
      ),
    );

    return AppLifecycleWatcher(
      child: PopScope(
        canPop: tab == HomeTab.home,
        onPopInvokedWithResult: (bool didPop, Object? result) {
          if (!didPop) select(HomeTab.home);
        },
        child: useRail
            ? Scaffold(
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: tab.index,
                      labelType: NavigationRailLabelType.all,
                      groupAlignment: 0,
                      onDestinationSelected: (int index) {
                        if (index == tab.index) return;
                        ExpressiveHaptics.perform(HapticFeedbackKind.selection);
                        select(HomeTab.values[index]);
                      },
                      destinations: [
                        for (final PillNavItem item in HomeShell._items)
                          NavigationRailDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: Text(item.label),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: tabStack),
                  ],
                ),
              )
            : Scaffold(
                extendBody: true,
                body: tabStack,
                bottomNavigationBar: FloatingPillNavBar(
                  items: HomeShell._items,
                  selectedIndex: tab.index,
                  style: dockStyle,
                  visible: _dockVisible,
                  onSelected: (int index) => select(HomeTab.values[index]),
                ),
              ),
      ),
    );
  }
}

/// Pile d'onglets : seul l'onglet actif est affiché et animé ; les autres
/// restent en mémoire, animations suspendues.
class _TabStack extends StatelessWidget {
  const _TabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: index,
      children: [
        for (int i = 0; i < children.length; i++)
          _TabFadeIn(
            active: i == index,
            child: TickerMode(enabled: i == index, child: children[i]),
          ),
      ],
    );
  }
}

class _TabFadeIn extends StatefulWidget {
  const _TabFadeIn({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_TabFadeIn> createState() => _TabFadeInState();
}

class _TabFadeInState extends State<_TabFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
    value: widget.active ? 1 : 0,
  );
  late final Animation<double> _curve =
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  late final Animation<Offset> _slide =
      Tween<Offset>(begin: const Offset(0, 0.015), end: Offset.zero).animate(_curve);

  @override
  void didUpdateWidget(covariant _TabFadeIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      final ExpressiveMotionConfig motion = ExpressiveMotionConfig.of(context);
      if (motion.isInstant) {
        _controller.value = 1;
      } else {
        _controller.duration = motion.defaultEffectsDuration;
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}
