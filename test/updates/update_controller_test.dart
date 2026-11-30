import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mygalia/features/updates/data/apk_installer_gateway.dart';
import 'package:mygalia/features/updates/data/github_release_service.dart';
import 'package:mygalia/features/updates/domain/app_update.dart';
import 'package:mygalia/features/updates/presentation/update_controller.dart';
import 'package:mygalia/features/updates/presentation/update_sheet.dart';

class _FakeGateway implements ApkInstallerGateway {
  _FakeGateway({
    this.version = const AppVersion(1, 0, 0),
    this.canInstall = true,
  });

  final AppVersion version;
  bool canInstall;
  String? lastInstalledPath;
  bool openedSettings = false;
  Directory? _tempDir;

  @override
  Future<AppVersion> currentVersion() async => version;

  @override
  Future<Directory> updatesDirectory() async {
    _tempDir ??= await Directory.systemTemp.createTemp('mygalia_update_test_');
    return _tempDir!;
  }

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<void> openInstallSettings() async {
    openedSettings = true;
  }

  @override
  Future<void> installApk(String filePath) async {
    lastInstalledPath = filePath;
  }

  @override
  Future<int> cachedApksTotalBytes() async {
    final Directory dir = await updatesDirectory();
    int total = 0;
    await for (final FileSystemEntity entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.apk')) {
        total += await entity.length();
      }
    }
    return total;
  }

  @override
  Future<int> clearDownloadedApks() async {
    final Directory dir = await updatesDirectory();
    int freed = 0;
    await for (final FileSystemEntity entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.apk')) {
        freed += await entity.length();
        await entity.delete();
      }
    }
    return freed;
  }

  Future<void> disposeDir() async {
    final Directory? dir = _tempDir;
    if (dir != null && dir.existsSync()) {
      await dir.delete(recursive: true);
    }
  }
}

class _FakeReleaseService extends GitHubReleaseService {
  _FakeReleaseService(this.latest);

  final GitHubRelease? latest;

  @override
  Future<GitHubRelease?> fetchLatestRelease() async => latest;

  @override
  Future<File> downloadApk(
    GitHubRelease release, {
    required String destinationPath,
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    onProgress(512, 1024);
    final File file = File(destinationPath);
    await file.writeAsBytes(List<int>.filled(1024, 42));
    onProgress(1024, 1024);
    return file;
  }
}

const GitHubRelease _release110 = GitHubRelease(
  tagName: 'v1.1.0',
  name: 'MyGalia v1.1.0',
  body: 'Refonte Material 3 Expressive + mise à jour intégrée.',
  version: AppVersion(1, 1, 0),
  apkUrl: 'https://github.com/RyusAceVA/MyGALIA/releases/download/v1.1.0/MyGalia-1.1.0.apk',
  apkName: 'MyGalia-1.1.0.apk',
  apkSize: 1024,
);

void main() {
  group('AppVersion & GitHubRelease', () {
    test('parse et compare les versions SemVer', () {
      expect(AppVersion.tryParse('1.0.0'), const AppVersion(1, 0, 0));
      expect(AppVersion.tryParse('v1.1.0'), const AppVersion(1, 1, 0));
      expect(AppVersion.tryParse('1.2.3+5'), const AppVersion(1, 2, 3));
      expect(const AppVersion(1, 1, 0) > const AppVersion(1, 0, 0), isTrue);
      expect(const AppVersion(1, 0, 0) < const AppVersion(1, 0, 1), isTrue);
    });

    test('extrait l\'asset APK depuis le JSON GitHub', () {
      final GitHubRelease? release = GitHubRelease.fromJson(<String, dynamic>{
        'tag_name': 'v1.1.0',
        'name': 'Release 1.1.0',
        'body': 'Nouveautés M3E',
        'assets': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'MyGalia-1.1.0.apk',
            'size': 57000000,
            'browser_download_url': 'https://example.test/MyGalia-1.1.0.apk',
          },
        ],
      });

      expect(release, isNotNull);
      expect(release!.version, const AppVersion(1, 1, 0));
      expect(release.apkName, 'MyGalia-1.1.0.apk');
      expect(release.apkSize, 57000000);
    });
  });

  group('UpdateController', () {
    test('détecte une mise à jour, télécharge, lance l\'installation et nettoie l\'APK',
        () async {
      final _FakeGateway gateway = _FakeGateway(version: const AppVersion(1, 0, 0));
      addTearDown(gateway.disposeDir);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          apkInstallerGatewayProvider.overrideWithValue(gateway),
          githubReleaseServiceProvider.overrideWithValue(_FakeReleaseService(_release110)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(updateControllerProvider.notifier).checkForUpdate();
      expect(container.read(updateControllerProvider), isA<UpdateAvailable>());

      await container.read(updateControllerProvider.notifier).downloadAndInstall();
      expect(container.read(updateControllerProvider), isA<UpdateInstalling>());
      expect(gateway.lastInstalledPath, isNotNull);
      expect(await gateway.cachedApksTotalBytes(), 1024);

      await container.read(updateControllerProvider.notifier).cleanupApk();
      final UpdateState cleaned = container.read(updateControllerProvider);
      expect(cleaned, isA<UpdateCleaned>());
      expect((cleaned as UpdateCleaned).freedBytes, 1024);
      expect(await gateway.cachedApksTotalBytes(), 0);
    });

    test('signale « à jour » quand la version installée >= dernière release', () async {
      final _FakeGateway gateway = _FakeGateway(version: const AppVersion(1, 1, 0));
      addTearDown(gateway.disposeDir);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          apkInstallerGatewayProvider.overrideWithValue(gateway),
          githubReleaseServiceProvider.overrideWithValue(_FakeReleaseService(_release110)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(updateControllerProvider.notifier).checkForUpdate();
      expect(container.read(updateControllerProvider), isA<UpdateUpToDate>());
    });

    test('demande l\'autorisation si Sources inconnues est désactivé', () async {
      final _FakeGateway gateway =
          _FakeGateway(version: const AppVersion(1, 0, 0), canInstall: false);
      addTearDown(gateway.disposeDir);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          apkInstallerGatewayProvider.overrideWithValue(gateway),
          githubReleaseServiceProvider.overrideWithValue(_FakeReleaseService(_release110)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(updateControllerProvider.notifier).checkForUpdate();
      await container.read(updateControllerProvider.notifier).downloadAndInstall();
      expect(container.read(updateControllerProvider), isA<UpdatePermissionRequired>());
      expect(gateway.lastInstalledPath, isNull);

      gateway.canInstall = true;
      await container.read(updateControllerProvider.notifier).retryInstall();
      expect(container.read(updateControllerProvider), isA<UpdateInstalling>());
      expect(gateway.lastInstalledPath, isNotNull);
    });

    testWidgets('UpdateBottomSheet affiche le cycle complet jusqu\'au nettoyage de l\'APK',
        (tester) async {
      final _FakeGateway gateway = _FakeGateway(version: const AppVersion(1, 0, 0));
      addTearDown(gateway.disposeDir);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          apkInstallerGatewayProvider.overrideWithValue(gateway),
          githubReleaseServiceProvider.overrideWithValue(_FakeReleaseService(_release110)),
        ],
      );
      addTearDown(container.dispose);

      await tester.runAsync(
        () => container.read(updateControllerProvider.notifier).checkForUpdate(),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: UpdateBottomSheet()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Mise à jour disponible'), findsOneWidget);
      expect(find.text('Télécharger et installer'), findsOneWidget);

      await tester.runAsync(
        () => container.read(updateControllerProvider.notifier).downloadAndInstall(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Installation de v1.1.0'), findsOneWidget);
      expect(find.textContaining('Nettoyer l\'APK'), findsOneWidget);

      await tester.runAsync(
        () => container.read(updateControllerProvider.notifier).cleanupApk(),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('APK nettoyé'), findsOneWidget);
      expect(find.textContaining('1 Ko libérés'), findsOneWidget);
    });
  });
}
