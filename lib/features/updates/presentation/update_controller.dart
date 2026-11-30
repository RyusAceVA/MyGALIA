import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mygalia/core/presentation/expressive/expressive_haptics.dart';
import 'package:mygalia/features/updates/data/apk_installer_gateway.dart';
import 'package:mygalia/features/updates/data/github_release_service.dart';
import 'package:mygalia/features/updates/domain/app_update.dart';

/// Version installée de l'application (lue depuis Android `PackageInfo`).
final currentAppVersionProvider = FutureProvider<AppVersion>((ref) {
  return ref.read(apkInstallerGatewayProvider).currentVersion();
});

/// Taille totale des APK déjà téléchargés dans le cache local.
final cachedApksBytesProvider = FutureProvider<int>((ref) {
  return ref.read(apkInstallerGatewayProvider).cachedApksTotalBytes();
});

/// Contrôleur de vérification, téléchargement, installation et nettoyage d'APK.
final updateControllerProvider =
    NotifierProvider<UpdateController, UpdateState>(UpdateController.new);

class UpdateController extends Notifier<UpdateState> {
  CancelToken? _cancelToken;
  bool _autoChecked = false;

  @override
  UpdateState build() {
    ref.onDispose(() {
      _cancelToken?.cancel();
      _cancelToken = null;
    });
    return const UpdateIdle();
  }

  /// Vérification silencieuse lancée une seule fois au démarrage.
  Future<void> checkOnStartup() async {
    if (_autoChecked) return;
    _autoChecked = true;
    await checkForUpdate(silent: true);
  }

  /// Interroge GitHub Releases et compare à la version installée.
  Future<void> checkForUpdate({bool silent = false}) async {
    if (state is UpdateDownloading || state is UpdateChecking) return;
    if (!silent) state = const UpdateChecking();

    final ApkInstallerGateway gateway = ref.read(apkInstallerGatewayProvider);
    final GitHubReleaseService service = ref.read(githubReleaseServiceProvider);

    try {
      final AppVersion current = await gateway.currentVersion();
      final GitHubRelease? latest = await service.fetchLatestRelease();
      final int cachedBytes = await gateway.cachedApksTotalBytes();
      ref.invalidate(cachedApksBytesProvider);

      if (latest != null && latest.version > current) {
        state = UpdateAvailable(currentVersion: current, release: latest);
        if (!silent) ExpressiveHaptics.perform(HapticFeedbackKind.light);
      } else {
        if (!silent) {
          state = UpdateUpToDate(
            currentVersion: current,
            checkedAt: DateTime.now(),
            cachedApkBytes: cachedBytes,
          );
          ExpressiveHaptics.perform(HapticFeedbackKind.success);
        } else {
          state = UpdateIdle(cachedApkBytes: cachedBytes);
        }
      }
    } on Object {
      if (!silent) {
        state = const UpdateError(
          'Impossible de joindre GitHub pour vérifier les mises à jour.',
        );
        ExpressiveHaptics.perform(HapticFeedbackKind.error);
      }
    }
  }

  /// Télécharge l'APK de la release disponible puis déclenche l'installateur.
  Future<void> downloadAndInstall() async {
    final UpdateState current = state;
    final GitHubRelease? release = switch (current) {
      UpdateAvailable(:final GitHubRelease release) => release,
      UpdatePermissionRequired(:final GitHubRelease release) => release,
      UpdateInstalling(:final GitHubRelease release) => release,
      _ => null,
    };
    if (release == null) return;

    final ApkInstallerGateway gateway = ref.read(apkInstallerGatewayProvider);
    final GitHubReleaseService service = ref.read(githubReleaseServiceProvider);

    _cancelToken?.cancel();
    final CancelToken token = CancelToken();
    _cancelToken = token;

    state = UpdateDownloading(
      release: release,
      receivedBytes: 0,
      totalBytes: release.apkSize,
    );

    try {
      final Directory dir = await gateway.updatesDirectory();
      final String safeName = release.apkName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final String path = '${dir.path}${Platform.pathSeparator}$safeName';

      final File file = await service.downloadApk(
        release,
        destinationPath: path,
        cancelToken: token,
        onProgress: (int received, int total) {
          if (state is UpdateDownloading) {
            state = UpdateDownloading(
              release: release,
              receivedBytes: received,
              totalBytes: total,
            );
          }
        },
      );

      final int finalSize = await file.length();
      ref.invalidate(cachedApksBytesProvider);
      await _launchInstaller(release, file.path, finalSize);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        final AppVersion ver = await gateway.currentVersion();
        state = UpdateAvailable(currentVersion: ver, release: release);
        return;
      }
      state = const UpdateError('Téléchargement interrompu. Vérifiez votre connexion.');
      ExpressiveHaptics.perform(HapticFeedbackKind.error);
    } on Object {
      state = const UpdateError('Impossible de télécharger la mise à jour.');
      ExpressiveHaptics.perform(HapticFeedbackKind.error);
    } finally {
      if (identical(_cancelToken, token)) _cancelToken = null;
    }
  }

  /// Annule un téléchargement en cours.
  void cancelDownload() {
    _cancelToken?.cancel();
    _cancelToken = null;
  }

  /// Ouvre les réglages Android « Sources inconnues » pour MyGalia.
  Future<void> openInstallSettings() =>
      ref.read(apkInstallerGatewayProvider).openInstallSettings();

  /// Relance l'installateur sur l'APK déjà téléchargé.
  Future<void> retryInstall() async {
    final UpdateState current = state;
    switch (current) {
      case UpdatePermissionRequired(
          :final GitHubRelease release,
          :final String apkPath,
          :final int apkSize,
        ):
      case UpdateInstalling(
          :final GitHubRelease release,
          :final String apkPath,
          :final int apkSize,
        ):
        await _launchInstaller(release, apkPath, apkSize);
      default:
        break;
    }
  }

  /// Supprime les APK téléchargés du cache local et libère l'espace.
  Future<void> cleanupApk() async {
    final ApkInstallerGateway gateway = ref.read(apkInstallerGatewayProvider);
    final int freed = await gateway.clearDownloadedApks();
    ref.invalidate(cachedApksBytesProvider);
    ExpressiveHaptics.perform(HapticFeedbackKind.success);
    state = UpdateCleaned(freedBytes: freed);
  }

  Future<void> _launchInstaller(
    GitHubRelease release,
    String apkPath,
    int apkSize,
  ) async {
    final ApkInstallerGateway gateway = ref.read(apkInstallerGatewayProvider);
    final bool allowed = await gateway.canRequestPackageInstalls();
    if (!allowed) {
      ExpressiveHaptics.perform(HapticFeedbackKind.warning);
      state = UpdatePermissionRequired(
        release: release,
        apkPath: apkPath,
        apkSize: apkSize,
      );
      return;
    }

    state = UpdateInstalling(
      release: release,
      apkPath: apkPath,
      apkSize: apkSize,
    );
    ExpressiveHaptics.perform(HapticFeedbackKind.medium);

    try {
      await gateway.installApk(apkPath);
    } on Object {
      state = const UpdateError(
        'Impossible d\'ouvrir l\'installateur Android pour cet APK.',
      );
      ExpressiveHaptics.perform(HapticFeedbackKind.error);
    }
  }
}
