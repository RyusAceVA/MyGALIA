import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import 'package:mygalia/core/clock.dart';
import 'package:mygalia/core/lifecycle/app_lifecycle_watcher.dart';
import 'package:mygalia/core/presentation/data_state.dart';
import 'package:mygalia/core/presentation/expressive/expressive_motion.dart';
import 'package:mygalia/core/presentation/expressive/segmented_list_card.dart';
import 'package:mygalia/core/presentation/home_shell.dart';
import 'package:mygalia/core/presentation/widgets/floating_pill_nav_bar.dart';
import 'package:mygalia/core/settings/expressive_preferences_controller.dart';
import 'package:mygalia/core/settings/theme_mode_controller.dart';
import 'package:mygalia/core/storage/secure_storage_service.dart';
import 'package:mygalia/core/theme/app_colors.dart';
import 'package:mygalia/core/theme/app_theme.dart';
import 'package:mygalia/core/theme/expressive_color_mode.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';
import 'package:mygalia/features/grades/domain/grade.dart';
import 'package:mygalia/features/grades/presentation/grades_controller.dart';
import 'package:mygalia/features/schedule/domain/course.dart';
import 'package:mygalia/features/schedule/presentation/schedule_controller.dart';

import '../support/fake_connectivity.dart';
import '../support/hive_test_utils.dart';
import '../support/in_memory_secure_store.dart';

class _StubSchedule extends ScheduleController {
  @override
  DataState<WeekSchedule> build(DateTime monday) => DataSuccess<WeekSchedule>(
        WeekSchedule(monday: monday, courses: const <Course>[]),
        DateTime(2026, 10, 12, 9),
      );

  @override
  Future<void> refresh() async {}
}

class _StubGrades extends GradesController {
  @override
  DataState<GradesSnapshot> build(String period) => DataSuccess<GradesSnapshot>(
        const GradesSnapshot(periods: [], selectedPeriod: null, grades: []),
        DateTime(2026, 10, 12, 9),
      );

  @override
  Future<void> refresh() async {}
}

void main() {
  group('ExpressiveColorMode & AppTheme', () {
    test('OLED produit un fond noir pur et Dusk relève les surfaces sombres', () {
      final ColorScheme dark = AppColors.dark();
      final ColorScheme oled = AppColors.oled();
      final ColorScheme dusk = AppColors.dusk();

      expect(oled.surface, Colors.black);
      expect(oled.surfaceContainerLowest, Colors.black);
      expect(oled.isOled, isTrue);
      expect(dark.isOled, isFalse);

      // Dusk relève légèrement la luminance par rapport au sombre standard.
      expect(dusk.surface.computeLuminance(), greaterThan(dark.surface.computeLuminance()));
      expect(dusk.surfaceContainerHigh.computeLuminance(),
          greaterThan(dark.surfaceContainerHigh.computeLuminance()));
    });

    test('AppTheme mémorise les instances ThemeData par mode et accent', () {
      final ThemeData a = AppTheme.dark(const Color(0xFF006E9C), ExpressiveColorMode.oled);
      final ThemeData b = AppTheme.dark(const Color(0xFF006E9C), ExpressiveColorMode.oled);
      final ThemeData c = AppTheme.dark(const Color(0xFF006E9C), ExpressiveColorMode.dusk);

      expect(identical(a, b), isTrue);
      expect(identical(a, c), isFalse);
    });
  });

  group('ExpressiveMotionConfig', () {
    test('isCalm et isInstant respectent les profils M3E', () {
      const ExpressiveMotionConfig expressive =
          ExpressiveMotionConfig(profile: ExpressiveMotionProfile.expressive);
      const ExpressiveMotionConfig lite =
          ExpressiveMotionConfig(profile: ExpressiveMotionProfile.lite);
      const ExpressiveMotionConfig reduced =
          ExpressiveMotionConfig(profile: ExpressiveMotionProfile.reduced);

      expect(expressive.isCalm, isFalse);
      expect(expressive.isInstant, isFalse);

      expect(lite.isCalm, isTrue);
      expect(lite.isInstant, isFalse);

      expect(reduced.isCalm, isTrue);
      expect(reduced.isInstant, isTrue);
      expect(reduced.fastEffectsDuration, Duration.zero);
    });
  });

  group('Préférences Expressive (persistance Hive)', () {
    late Box<dynamic> box;

    setUp(() async {
      box = await openTestBox();
    });

    tearDown(() => deleteTestBox(box));

    test('mémorise couleur OLED, style du dock, profil de mouvement et haptique', () async {
      final ProviderContainer first = ProviderContainer(
        overrides: [settingsBoxProvider.overrideWithValue(box)],
      );
      await first.read(expressiveColorModeProvider.notifier).select(ExpressiveColorMode.oled);
      await first.read(dockStyleProvider.notifier).select(ExpressiveDockStyle.shapes);
      await first.read(motionProfileProvider.notifier).select(ExpressiveMotionProfile.lite);
      await first.read(hapticsEnabledProvider.notifier).setEnabled(false);
      first.dispose();

      final ProviderContainer second = ProviderContainer(
        overrides: [settingsBoxProvider.overrideWithValue(box)],
      );
      expect(second.read(expressiveColorModeProvider), ExpressiveColorMode.oled);
      expect(second.read(themeModeProvider), ThemeMode.dark);
      expect(second.read(dockStyleProvider), ExpressiveDockStyle.shapes);
      expect(second.read(motionProfileProvider), ExpressiveMotionProfile.lite);
      expect(second.read(hapticsEnabledProvider), isFalse);
      second.dispose();
    });
  });

  group('Composants M3E', () {
    testWidgets('SegmentedListGroup applique 20dp aux extrémités et 4dp au milieu',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SegmentedListGroup(
              children: [
                ListTile(title: Text('Un')),
                ListTile(title: Text('Deux')),
                ListTile(title: Text('Trois')),
              ],
            ),
          ),
        ),
      );

      final List<Material> materials = tester
          .widgetList<Material>(
            find.descendant(
              of: find.byType(SegmentedListCard),
              matching: find.byType(Material),
            ),
          )
          .toList();
      expect(materials.length, 3);

      final RoundedRectangleBorder firstShape = materials[0].shape! as RoundedRectangleBorder;
      final RoundedRectangleBorder middleShape = materials[1].shape! as RoundedRectangleBorder;
      final RoundedRectangleBorder lastShape = materials[2].shape! as RoundedRectangleBorder;

      expect(
        firstShape.borderRadius,
        const BorderRadius.vertical(
          top: Radius.circular(ExpressiveShapes.segmentedOuter),
          bottom: Radius.circular(ExpressiveShapes.segmentedInner),
        ),
      );
      expect(
        middleShape.borderRadius,
        const BorderRadius.vertical(
          top: Radius.circular(ExpressiveShapes.segmentedInner),
          bottom: Radius.circular(ExpressiveShapes.segmentedInner),
        ),
      );
      expect(
        lastShape.borderRadius,
        const BorderRadius.vertical(
          top: Radius.circular(ExpressiveShapes.segmentedInner),
          bottom: Radius.circular(ExpressiveShapes.segmentedOuter),
        ),
      );
    });

    testWidgets('FloatingPillNavBar rend les 4 styles sans erreur', (tester) async {
      const List<PillNavItem> items = [
        PillNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Accueil'),
        PillNavItem(icon: Icons.event_outlined, selectedIcon: Icons.event_rounded, label: 'Planning'),
        PillNavItem(icon: Icons.school_outlined, selectedIcon: Icons.school_rounded, label: 'Notes'),
        PillNavItem(icon: Icons.settings_outlined, selectedIcon: Icons.settings_rounded, label: 'Paramètres'),
      ];

      for (final ExpressiveDockStyle style in ExpressiveDockStyle.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              bottomNavigationBar: FloatingPillNavBar(
                items: items,
                selectedIndex: 1,
                style: style,
                onSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'style=$style');
      }
    });

    testWidgets('HomeShell bascule en NavigationRail sur tablette (>= 600dp)', (tester) async {
      tester.view
        ..physicalSize = const Size(900, 1200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(() => DateTime(2026, 10, 12, 10)),
            secureKeyValueStoreProvider.overrideWithValue(InMemorySecureKeyValueStore()),
            settingsBoxProvider.overrideWithValue(null),
            connectivityProvider.overrideWithValue(FakeConnectivity()),
            scheduleControllerProvider.overrideWith(_StubSchedule.new),
            gradesControllerProvider.overrideWith(_StubGrades.new),
          ],
          child: const MaterialApp(home: HomeShell()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(FloatingPillNavBar), findsNothing);
    });
  });
}
