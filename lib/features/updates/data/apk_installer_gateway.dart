import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'package:mygalia/features/updates/domain/app_update.dart';

/// Passerelle plateforme pour connaître la version installée, lancer
/// l'installateur APK Android et nettoyer les APK téléchargés.
abstract class ApkInstallerGateway {
  Future<AppVersion> currentVersion();
  Future<Directory> updatesDirectory();
  Future<bool> canRequestPackageInstalls();
  Future<void> openInstallSettings();
  Future<void> installApk(String filePath);
  Future<int> cachedApksTotalBytes();
  Future<int> clearDownloadedApks();
}

/// Implémentation Android appuyée sur `MethodChannel('mygalia/updater')` et
/// le répertoire temporaire `updates/` déclaré dans `update_file_paths.xml`.
class AndroidApkInstallerGateway implements ApkInstallerGateway {
  static const MethodChannel _channel = MethodChannel('mygalia/updater');
  static const AppVersion fallbackVersion = AppVersion(1, 1, 0);

  @override
  Future<AppVersion> currentVersion() async {
    try {
      final Map<Object?, Object?>? map =
          await _channel.invokeMapMethod<Object?, Object?>('appVersion');
      final String? name = map?['versionName'] as String?;
      if (name != null) {
        final AppVersion? parsed = AppVersion.tryParse(name);
        if (parsed != null) return parsed;
      }
    } on Object {
      // Hors Android ou en test : repli propre sur la version embarquée.
    }
    return fallbackVersion;
  }

  @override
  Future<Directory> updatesDirectory() async {
    final Directory temp = await getTemporaryDirectory();
    final Directory dir = Directory('${temp.path}${Platform.pathSeparator}updates');
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ?? true;
    } on Object {
      return true;
    }
  }

  @override
  Future<void> openInstallSettings() async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openInstallSettings');
  }

  @override
  Future<void> installApk(String filePath) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Installation APK disponible uniquement sur Android.');
    }
    await _channel.invokeMethod<void>('installApk', <String, Object>{'path': filePath});
  }

  @override
  Future<int> cachedApksTotalBytes() async {
    try {
      final Directory dir = await updatesDirectory();
      int total = 0;
      await for (final FileSystemEntity entity in dir.list()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
          total += await entity.length();
        }
      }
      return total;
    } on Object {
      return 0;
    }
  }

  @override
  Future<int> clearDownloadedApks() async {
    try {
      final Directory dir = await updatesDirectory();
      int freed = 0;
      await for (final FileSystemEntity entity in dir.list()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
          freed += await entity.length();
          await entity.delete();
        }
      }
      return freed;
    } on Object {
      return 0;
    }
  }
}

final apkInstallerGatewayProvider = Provider<ApkInstallerGateway>(
  (ref) => AndroidApkInstallerGateway(),
);
