import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:mygalia/features/updates/domain/app_update.dart';

/// Client dédié à l'API GitHub Releases (totalement isolé de la session SC Form).
class GitHubReleaseService {
  GitHubReleaseService({
    Dio? dio,
    this.owner = defaultOwner,
    this.repo = defaultRepo,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 60),
                headers: const <String, String>{
                  'Accept': 'application/vnd.github+json',
                  'User-Agent': 'MyGalia-Android-Updater',
                },
              ),
            );

  static const String defaultOwner = 'RyusAceVA';
  static const String defaultRepo = 'MyGALIA';

  final Dio _dio;
  final String owner;
  final String repo;

  /// Récupère la dernière release publiée sur GitHub.
  Future<GitHubRelease?> fetchLatestRelease() async {
    final Response<Map<String, dynamic>> response =
        await _dio.get<Map<String, dynamic>>(
      'https://api.github.com/repos/$owner/$repo/releases/latest',
    );
    final Map<String, dynamic>? body = response.data;
    if (body == null) return null;
    return GitHubRelease.fromJson(body);
  }

  /// Télécharge l'APK de [release] dans [destinationPath] avec suivi de progression.
  Future<File> downloadApk(
    GitHubRelease release, {
    required String destinationPath,
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
  }) async {
    final File target = File(destinationPath);
    if (target.existsSync()) {
      await target.delete();
    }
    await _dio.download(
      release.apkUrl,
      destinationPath,
      cancelToken: cancelToken,
      onReceiveProgress: (int received, int total) {
        final int effectiveTotal = total > 0 ? total : release.apkSize;
        onProgress(received, effectiveTotal);
      },
      options: Options(
        receiveTimeout: const Duration(minutes: 5),
        headers: const <String, String>{
          'Accept': 'application/octet-stream',
          'User-Agent': 'MyGalia-Android-Updater',
        },
      ),
    );
    return target;
  }
}

final githubReleaseServiceProvider = Provider<GitHubReleaseService>(
  (ref) => GitHubReleaseService(),
);
