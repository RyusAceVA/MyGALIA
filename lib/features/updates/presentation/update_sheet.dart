import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mygalia/core/presentation/expressive/expressive_buttons.dart';
import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/core/presentation/expressive/loading_indicator.dart';
import 'package:mygalia/core/presentation/expressive/material_shapes.dart';
import 'package:mygalia/core/presentation/expressive/shape_badge.dart';
import 'package:mygalia/core/presentation/expressive/wavy_progress_indicator.dart';
import 'package:mygalia/core/theme/expressive_tokens.dart';
import 'package:mygalia/features/updates/domain/app_update.dart';
import 'package:mygalia/features/updates/presentation/update_controller.dart';

/// Ouvre la feuille modale Material 3 Expressive de mise à jour intégrée.
Future<void> showUpdateSheet(BuildContext context, {bool autoCheck = false}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (BuildContext context) => UpdateBottomSheet(autoCheck: autoCheck),
  );
}

/// Feuille modale M3E pilotant tout le cycle de mise à jour GitHub :
/// vérification → téléchargement (vague animée) → installation (morphing) →
/// proposition de nettoyage de l'APK téléchargé.
class UpdateBottomSheet extends ConsumerStatefulWidget {
  const UpdateBottomSheet({super.key, this.autoCheck = false});

  final bool autoCheck;

  @override
  ConsumerState<UpdateBottomSheet> createState() => _UpdateBottomSheetState();
}

class _UpdateBottomSheetState extends ConsumerState<UpdateBottomSheet> {
  @override
  void initState() {
    super.initState();
    if (widget.autoCheck) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final UpdateState current = ref.read(updateControllerProvider);
        if (current is UpdateIdle ||
            current is UpdateUpToDate ||
            current is UpdateError ||
            current is UpdateCleaned) {
          ref.read(updateControllerProvider.notifier).checkForUpdate();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final UpdateState state = ref.watch(updateControllerProvider);
    final UpdateController controller = ref.read(updateControllerProvider.notifier);

    final (MaterialShape shape, Color fill, Color ink, IconData icon) = switch (state) {
      UpdateChecking() => (
          MaterialShapes.circle,
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
          Icons.sync_rounded,
        ),
      UpdateAvailable() => (
          MaterialShapes.softBurst,
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
          Icons.system_update_rounded,
        ),
      UpdateDownloading() => (
          MaterialShapes.clover4,
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
          Icons.downloading_rounded,
        ),
      UpdatePermissionRequired() => (
          MaterialShapes.pentagon,
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer,
          Icons.admin_panel_settings_outlined,
        ),
      UpdateInstalling() => (
          MaterialShapes.cookie9,
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
          Icons.install_mobile_rounded,
        ),
      UpdateCleaned() || UpdateUpToDate() => (
          MaterialShapes.sunny,
          scheme.tertiaryContainer,
          scheme.onTertiaryContainer,
          Icons.verified_rounded,
        ),
      UpdateError() => (
          MaterialShapes.cookie6,
          scheme.errorContainer,
          scheme.onErrorContainer,
          Icons.cloud_off_rounded,
        ),
      UpdateIdle() => (
          MaterialShapes.cookie7,
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
          Icons.system_update_alt_rounded,
        ),
    };

    return Padding(
      padding: EdgeInsets.fromLTRB(
        ExpressiveSpacing.extraLarge,
        ExpressiveSpacing.small,
        ExpressiveSpacing.extraLarge,
        ExpressiveSpacing.extraLarge + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                ShapeBadge(
                  shape: shape,
                  initialShape: MaterialShapes.circle,
                  size: 88,
                  color: fill,
                  child: state is UpdateChecking
                      ? ExpressiveLoadingIndicator(
                          size: 40,
                          color: ink,
                          semanticsLabel: 'Vérification des mises à jour',
                        )
                      : Icon(icon, size: 38, color: ink),
                ),
              ],
            ),
          ),
          const SizedBox(height: ExpressiveSpacing.standard),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: KeyedSubtree(
              key: ValueKey<Type>(state.runtimeType),
              child: _buildBody(context, state, controller),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    UpdateState state,
    UpdateController controller,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final Color muted = scheme.onSurfaceVariant;

    return switch (state) {
      UpdateIdle() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Mises à jour GitHub',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              'Vérifiez si une nouvelle version de MyGalia est disponible.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            ExpressiveCtaButton(
              label: 'Vérifier maintenant',
              icon: Icons.refresh_rounded,
              onPressed: () => controller.checkForUpdate(),
            ),
          ],
        ),
      UpdateChecking() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Vérification en cours…',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              'Consultation de la dernière release GitHub.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: ExpressiveSpacing.large),
            const WavyLinearProgressIndicator(
              semanticsLabel: 'Recherche de mise à jour',
            ),
          ],
        ),
      UpdateUpToDate(:final AppVersion currentVersion, :final int cachedApkBytes) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'MyGalia est à jour',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              'Version installée : v$currentVersion',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            if (cachedApkBytes > 0) ...[
              ExpressiveCtaButton(
                label: 'Nettoyer l\'APK (${formatBytesFr(cachedApkBytes)})',
                icon: Icons.cleaning_services_rounded,
                tonal: true,
                onPressed: controller.cleanupApk,
              ),
              const SizedBox(height: ExpressiveSpacing.small),
            ],
            ExpressiveCtaButton(
              label: 'Fermer',
              tonal: cachedApkBytes == 0,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      UpdateAvailable(:final AppVersion currentVersion, :final GitHubRelease release) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Mise à jour disponible',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'v$currentVersion → v${release.version}'
              '${release.apkSize > 0 ? ' · ${formatBytesFr(release.apkSize)}' : ''}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (release.body.isNotEmpty) ...[
              const SizedBox(height: ExpressiveSpacing.standard),
              Container(
                constraints: const BoxConstraints(maxHeight: 160),
                padding: const EdgeInsets.all(ExpressiveSpacing.medium),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: ExpressiveShapes.cardRadius,
                ),
                child: SingleChildScrollView(
                  child: Text(
                    release.body,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ),
              ),
            ],
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            ExpressiveCtaButton(
              label: 'Télécharger et installer',
              icon: Icons.download_rounded,
              onPressed: controller.downloadAndInstall,
            ),
          ],
        ),
      UpdateDownloading(
        :final GitHubRelease release,
        :final int receivedBytes,
        :final int totalBytes,
        :final double? progress,
      ) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Téléchargement v${release.version}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              progress != null
                  ? '${formatBytesFr(receivedBytes)} / ${formatBytesFr(totalBytes)} '
                      '· ${(progress * 100).round()} %'
                  : formatBytesFr(receivedBytes),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: ExpressiveSpacing.large),
            WavyLinearProgressIndicator(
              value: progress,
              semanticsLabel: 'Téléchargement de la mise à jour',
            ),
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            OutlinedButton(
              onPressed: () {
                ExpressiveHaptics.perform(HapticFeedbackKind.light);
                controller.cancelDownload();
              },
              child: const Text('Annuler'),
            ),
          ],
        ),
      UpdatePermissionRequired(:final GitHubRelease release) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Autorisation requise',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              'Autorisez MyGalia à installer des applications inconnues dans les '
              'réglages Android pour installer v${release.version}.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            ExpressiveCtaButton(
              label: 'Ouvrir les réglages',
              icon: Icons.settings_outlined,
              onPressed: controller.openInstallSettings,
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            ExpressiveCtaButton(
              label: 'Installer maintenant',
              icon: Icons.install_mobile_rounded,
              tonal: true,
              onPressed: controller.retryInstall,
            ),
          ],
        ),
      UpdateInstalling(:final GitHubRelease release, :final int apkSize) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Installation de v${release.version}',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              'Suivez l\'invite Android pour terminer la mise à jour. '
              'Une fois terminée, vous pouvez nettoyer le fichier APK pour libérer de l\'espace.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: ExpressiveSpacing.large),
            const Center(
              child: ExpressiveLoadingIndicator(
                size: 40,
                semanticsLabel: 'Installation en cours',
              ),
            ),
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            ExpressiveCtaButton(
              label: 'Nettoyer l\'APK (${formatBytesFr(apkSize)})',
              icon: Icons.cleaning_services_rounded,
              onPressed: controller.cleanupApk,
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            TextButton.icon(
              onPressed: controller.retryInstall,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Relancer l\'installateur'),
            ),
          ],
        ),
      UpdateCleaned(:final int freedBytes) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'APK nettoyé',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              freedBytes > 0
                  ? '${formatBytesFr(freedBytes)} libérés sur votre appareil.'
                  : 'Aucun fichier APK restant.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            ExpressiveCtaButton(
              label: 'Terminer',
              tonal: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      UpdateError(:final String message) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Mise à jour impossible',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: ExpressiveSpacing.small),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: ExpressiveSpacing.extraLarge),
            ExpressiveCtaButton(
              label: 'Réessayer',
              icon: Icons.refresh_rounded,
              onPressed: () => controller.checkForUpdate(),
            ),
          ],
        ),
    };
  }
}
