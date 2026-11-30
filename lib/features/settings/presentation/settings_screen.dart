import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mygalia/core/constants/app_constants.dart';
import 'package:mygalia/core/debug/debug_tools_screen.dart';
import 'package:mygalia/core/presentation/expressive/expressive_buttons.dart';
import 'package:mygalia/core/presentation/expressive/expressive_feedback.dart';
import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/presentation/expressive/expressive_motion.dart';
import 'package:mygalia/core/presentation/expressive/material_shapes.dart';
import 'package:mygalia/core/presentation/expressive/segmented_list_card.dart';
import 'package:mygalia/core/presentation/expressive/shape_badge.dart';
import 'package:mygalia/core/presentation/widgets/profile_shape.dart';
import 'package:mygalia/core/presentation/widgets/section_title.dart';
import 'package:mygalia/core/settings/expressive_preferences_controller.dart';
import 'package:mygalia/core/settings/theme_mode_controller.dart';
import 'package:mygalia/core/storage/cache_store.dart';
import 'package:mygalia/core/theme/expressive_color_mode.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';
import 'package:mygalia/core/theme/theme_reveal_host.dart';
import 'package:mygalia/features/auth/presentation/auth_controller.dart';
import 'package:mygalia/features/auth/presentation/sign_out_dialog.dart';
import 'package:mygalia/features/grades/presentation/grades_controller.dart';
import 'package:mygalia/features/notifications/domain/notification_state.dart';
import 'package:mygalia/features/notifications/presentation/notification_settings_controller.dart';
import 'package:mygalia/features/schedule/presentation/schedule_controller.dart';
import 'package:mygalia/features/updates/domain/app_update.dart';
import 'package:mygalia/features/updates/presentation/update_controller.dart';
import 'package:mygalia/features/updates/presentation/update_sheet.dart';

/// Paramètres Material 3 Expressive : profil, apparence (Clair / Sombre /
/// Crépuscule / OLED + style du dock + profil de mouvement + haptique),
/// notifications et données.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final AuthState auth = ref.watch(authControllerProvider);
    final String email = auth is AuthSignedIn ? auth.email : '';
    final ExpressiveColorMode colorMode = ref.watch(expressiveColorModeProvider);
    final ExpressiveDockStyle dockStyle = ref.watch(dockStyleProvider);
    final ExpressiveMotionProfile motionProfile = ref.watch(motionProfileProvider);
    final bool hapticsEnabled = ref.watch(hapticsEnabledProvider);
    final Color danger = scheme.error;

    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ReadableContentWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            ExpressiveSpacing.standard,
            ExpressiveSpacing.small,
            ExpressiveSpacing.standard,
            ExpressiveSpacing.extraLarge + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            const SectionTitle('Profil'),
            SegmentedListCard(
              index: 0,
              count: 1,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: ProfileShape(email: email, size: 52),
                title: const Text('Étudiant SC-Form'),
                subtitle: Text(email),
              ),
            ),
            const SizedBox(height: ExpressiveSpacing.standard),
            const SectionTitle('Apparence'),
            SegmentedListGroup(
              children: [
                // --- Mode de surface (Clair / Sombre / Crépuscule / OLED / Auto)
                Padding(
                  padding: const EdgeInsets.all(ExpressiveSpacing.standard),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _SettingShape(
                            shape: MaterialShapes.sunny,
                            icon: Icons.palette_outlined,
                            fill: scheme.tertiaryContainer,
                            ink: scheme.onTertiaryContainer,
                          ),
                          const SizedBox(width: ExpressiveSpacing.standard),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Thème de l\'application',
                                  style: theme.textTheme.bodyLarge
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  'Suivi dynamique du fond d\'écran sur Android 12+',
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: ExpressiveSpacing.medium),
                      Wrap(
                        spacing: ExpressiveSpacing.small,
                        runSpacing: ExpressiveSpacing.small,
                        children: [
                          for (final ExpressiveColorMode mode in ExpressiveColorMode.values)
                            Builder(
                              builder: (BuildContext itemContext) => ExpressiveToggleChoice(
                                selected: colorMode == mode,
                                label: mode.label,
                                icon: _iconForColorMode(mode),
                                onTap: () {
                                  if (colorMode == mode) return;
                                  ThemeRevealController.triggerFromContext(
                                    itemContext,
                                    () => ref
                                        .read(expressiveColorModeProvider.notifier)
                                        .select(mode),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                // --- Style du dock flottant M3E
                Padding(
                  padding: const EdgeInsets.all(ExpressiveSpacing.standard),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _SettingShape(
                            shape: MaterialShapes.cookie7,
                            icon: Icons.dock_rounded,
                            fill: scheme.primaryContainer,
                            ink: scheme.onPrimaryContainer,
                          ),
                          const SizedBox(width: ExpressiveSpacing.standard),
                          Expanded(
                            child: Text(
                              'Style de navigation',
                              style: theme.textTheme.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: ExpressiveSpacing.medium),
                      Wrap(
                        spacing: ExpressiveSpacing.small,
                        runSpacing: ExpressiveSpacing.small,
                        children: [
                          for (final ExpressiveDockStyle style in ExpressiveDockStyle.values)
                            ExpressiveToggleChoice(
                              selected: dockStyle == style,
                              label: style.label,
                              onTap: () => ref.read(dockStyleProvider.notifier).select(style),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                // --- Profil de mouvement M3E
                Padding(
                  padding: const EdgeInsets.all(ExpressiveSpacing.standard),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _SettingShape(
                            shape: MaterialShapes.softBurst,
                            icon: Icons.animation_rounded,
                            fill: scheme.secondaryContainer,
                            ink: scheme.onSecondaryContainer,
                          ),
                          const SizedBox(width: ExpressiveSpacing.standard),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Animations M3 Expressive',
                                  style: theme.textTheme.bodyLarge
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                Text(
                                  motionProfile.description,
                                  style: theme.textTheme.bodySmall
                                      ?.copyWith(color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: ExpressiveSpacing.medium),
                      Wrap(
                        spacing: ExpressiveSpacing.small,
                        runSpacing: ExpressiveSpacing.small,
                        children: [
                          for (final ExpressiveMotionProfile profile
                              in ExpressiveMotionProfile.values)
                            ExpressiveToggleChoice(
                              selected: motionProfile == profile,
                              label: profile.label,
                              onTap: () =>
                                  ref.read(motionProfileProvider.notifier).select(profile),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                // --- Retour haptique sémantique
                SwitchListTile(
                  secondary: _SettingShape(
                    shape: MaterialShapes.flower,
                    icon: Icons.vibration_rounded,
                    fill: scheme.tertiaryContainer,
                    ink: scheme.onTertiaryContainer,
                  ),
                  title: const Text('Retour haptique'),
                  subtitle: const Text('Micro-vibrations tactiles synchronisées'),
                  value: hapticsEnabled,
                  onChanged: (bool value) {
                    ref.read(hapticsEnabledProvider.notifier).setEnabled(value);
                    if (value) ExpressiveHaptics.perform(HapticFeedbackKind.selection);
                  },
                ),
              ],
            ),
            const SizedBox(height: ExpressiveSpacing.standard),
            const SectionTitle('Notifications'),
            const _NotificationCard(),
            const SizedBox(height: ExpressiveSpacing.standard),
            const SectionTitle('Mises à jour'),
            const _UpdatesCard(),
            const SizedBox(height: ExpressiveSpacing.standard),
            const SectionTitle('Données'),
            SegmentedListGroup(
              children: [
                ListTile(
                  leading: _SettingShape(
                    shape: MaterialShapes.clover4,
                    icon: Icons.cleaning_services_outlined,
                    fill: scheme.secondaryContainer,
                    ink: scheme.onSecondaryContainer,
                  ),
                  title: const Text('Vider le cache local'),
                  subtitle: const Text('Planning et notes enregistrés'),
                  onTap: () => _clearCache(context, ref),
                ),
                ListTile(
                  leading: _SettingShape(
                    shape: MaterialShapes.cookie4,
                    icon: Icons.logout_rounded,
                    fill: scheme.errorContainer,
                    ink: scheme.onErrorContainer,
                  ),
                  title: Text('Se déconnecter', style: TextStyle(color: danger)),
                  onTap: () {
                    ExpressiveHaptics.perform(HapticFeedbackKind.heavy);
                    confirmSignOut(context, ref);
                  },
                ),
              ],
            ),
            // Constante à la compilation : absent (et retiré) en release.
            if (kDebugMode) ...[
              const SizedBox(height: ExpressiveSpacing.standard),
              const SectionTitle('Diagnostic'),
              SegmentedListCard(
                index: 0,
                count: 1,
                child: ListTile(
                  leading: _SettingShape(
                    shape: MaterialShapes.gem,
                    icon: Icons.bug_report_outlined,
                    fill: scheme.tertiaryContainer,
                    ink: scheme.onTertiaryContainer,
                  ),
                  title: const Text('Diagnostic (debug)'),
                  subtitle: const Text('Journal, invalider la session'),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const DebugToolsScreen()),
                  ),
                ),
              ),
            ],
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            Text(
              '${AppConstants.appName} · client non officiel de SC Form',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _iconForColorMode(ExpressiveColorMode mode) => switch (mode) {
        ExpressiveColorMode.system => Icons.brightness_auto_outlined,
        ExpressiveColorMode.light => Icons.light_mode_outlined,
        ExpressiveColorMode.dark => Icons.dark_mode_outlined,
        ExpressiveColorMode.dusk => Icons.nights_stay_outlined,
        ExpressiveColorMode.oled => Icons.contrast_rounded,
      };

  Future<void> _clearCache(BuildContext context, WidgetRef ref) async {
    await ref.read(cacheStoreProvider).clear();
    // Les écrans déjà ouverts repartent du serveur, pas de leur mémoire.
    ref
      ..invalidate(scheduleControllerProvider)
      ..invalidate(gradesControllerProvider);
    if (!context.mounted) return;
    showExpressiveSnackBar(
      context,
      'Cache local vidé.',
      icon: Icons.cleaning_services_rounded,
    );
  }
}

/// Interrupteurs des notifications. Vérification en arrière-plan quelques
/// fois par jour : une note est annoncée dans les heures qui suivent.
class _NotificationCard extends ConsumerWidget {
  const _NotificationCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final NotificationState state =
        ref.watch(notificationSettingsProvider).valueOrNull ?? const NotificationState();
    final NotificationSettingsController controller =
        ref.read(notificationSettingsProvider.notifier);

    Future<void> change(Future<bool> Function() apply) async {
      ExpressiveHaptics.perform(HapticFeedbackKind.selection);
      if (await apply()) return;
      if (!context.mounted) return;
      showExpressiveSnackBar(
        context,
        'Notifications refusées. Autorisez-les pour MyGalia dans les '
        'réglages Android.',
        icon: Icons.notifications_off_outlined,
        isError: true,
      );
    }

    return SegmentedListGroup(
      children: [
        SwitchListTile(
          secondary: _SettingShape(
            shape: MaterialShapes.cookie9,
            icon: Icons.school_outlined,
            fill: scheme.primaryContainer,
            ink: scheme.onPrimaryContainer,
          ),
          title: const Text('Nouvelles notes'),
          subtitle: const Text('Prévenir quand une note est publiée'),
          value: state.newGrades,
          onChanged: (bool value) => change(() => controller.setNewGrades(value)),
        ),
        SwitchListTile(
          secondary: _SettingShape(
            shape: MaterialShapes.pentagon,
            icon: Icons.event_repeat_outlined,
            fill: scheme.secondaryContainer,
            ink: scheme.onSecondaryContainer,
          ),
          title: const Text('Rappel du vendredi'),
          subtitle: const Text("Cours à l'école la semaine suivante"),
          value: state.fridayReminder,
          onChanged: (bool value) => change(() => controller.setFridayReminder(value)),
        ),
      ],
    );
  }
}

/// Icône de réglage dans une petite forme Material 3 Expressive.
class _SettingShape extends StatelessWidget {
  const _SettingShape({
    required this.shape,
    required this.icon,
    required this.fill,
    required this.ink,
  });

  final MaterialShape shape;
  final IconData icon;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) => ShapeBadge(
        shape: shape,
        size: 40,
        color: fill,
        child: Icon(icon, size: 20, color: ink),
      );
}

/// Carte de gestion des mises à jour GitHub et du nettoyage d'APK.
class _UpdatesCard extends ConsumerWidget {
  const _UpdatesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppVersion? version = ref.watch(currentAppVersionProvider).valueOrNull;
    final UpdateState updateState = ref.watch(updateControllerProvider);
    final int cachedBytes = ref.watch(cachedApksBytesProvider).valueOrNull ?? 0;

    final String subtitle = switch (updateState) {
      UpdateAvailable(:final GitHubRelease release) =>
        'Nouvelle version v${release.version} disponible !',
      UpdateUpToDate(:final AppVersion currentVersion) =>
        'À jour · v$currentVersion',
      UpdateDownloading(:final double? progress) => progress != null
          ? 'Téléchargement ${(progress * 100).round()} %…'
          : 'Téléchargement en cours…',
      UpdateChecking() => 'Vérification sur GitHub…',
      _ => version != null
          ? 'Version installée : v$version'
          : 'Vérifier les releases GitHub',
    };

    return SegmentedListGroup(
      children: [
        ListTile(
          leading: _SettingShape(
            shape: updateState is UpdateAvailable
                ? MaterialShapes.softBurst
                : MaterialShapes.sunny,
            icon: Icons.system_update_rounded,
            fill: updateState is UpdateAvailable
                ? scheme.primaryContainer
                : scheme.secondaryContainer,
            ink: updateState is UpdateAvailable
                ? scheme.onPrimaryContainer
                : scheme.onSecondaryContainer,
          ),
          title: const Text('Vérifier les mises à jour'),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => showUpdateSheet(context, autoCheck: true),
        ),
        if (cachedBytes > 0)
          ListTile(
            leading: _SettingShape(
              shape: MaterialShapes.cookie6,
              icon: Icons.delete_sweep_outlined,
              fill: scheme.tertiaryContainer,
              ink: scheme.onTertiaryContainer,
            ),
            title: const Text('Nettoyer l\'APK téléchargé'),
            subtitle: Text('${formatBytesFr(cachedBytes)} dans le cache de mise à jour'),
            onTap: () async {
              await ref.read(updateControllerProvider.notifier).cleanupApk();
              if (!context.mounted) return;
              showExpressiveSnackBar(
                context,
                'APK nettoyé (${formatBytesFr(cachedBytes)} libérés).',
                icon: Icons.cleaning_services_rounded,
              );
            },
          ),
      ],
    );
  }
}
