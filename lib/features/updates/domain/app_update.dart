import 'package:flutter/foundation.dart';

/// Version applicative SemVer (`major.minor.patch`), comparable.
@immutable
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// Extrait une version `X.Y.Z` depuis un tag (`v1.1.0`, `1.1.0+3`, `1.0.0`).
  /// Retourne `null` si aucun numéro n'est reconnu.
  static AppVersion? tryParse(String raw) {
    final RegExpMatch? match =
        RegExp(r'(\d+)\.(\d+)(?:\.(\d+))?').firstMatch(raw.trim());
    if (match == null) return null;
    final int major = int.parse(match.group(1)!);
    final int minor = int.parse(match.group(2)!);
    final int patch = int.tryParse(match.group(3) ?? '0') ?? 0;
    return AppVersion(major, minor, patch);
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;
  bool operator <(AppVersion other) => compareTo(other) < 0;
  bool operator >=(AppVersion other) => compareTo(other) >= 0;
  bool operator <=(AppVersion other) => compareTo(other) <= 0;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Informations d'une release GitHub portant un APK Android.
@immutable
class GitHubRelease {
  const GitHubRelease({
    required this.tagName,
    required this.name,
    required this.body,
    required this.version,
    required this.apkUrl,
    required this.apkName,
    required this.apkSize,
    this.publishedAt,
  });

  final String tagName;
  final String name;
  final String body;
  final AppVersion version;
  final String apkUrl;
  final String apkName;
  final int apkSize;
  final DateTime? publishedAt;

  /// Parse la réponse JSON de `/repos/{owner}/{repo}/releases/latest`.
  static GitHubRelease? fromJson(Map<String, dynamic> json) {
    final String tag = (json['tag_name'] as String? ?? '').trim();
    final String name = (json['name'] as String? ?? tag).trim();
    final AppVersion? version = AppVersion.tryParse(tag) ?? AppVersion.tryParse(name);
    if (version == null) return null;

    final List<dynamic> assets = json['assets'] as List<dynamic>? ?? const <dynamic>[];
    Map<String, dynamic>? apkAsset;
    for (final dynamic item in assets) {
      if (item is! Map<String, dynamic>) continue;
      final String assetName = (item['name'] as String? ?? '').toLowerCase();
      if (assetName.endsWith('.apk')) {
        apkAsset = item;
        break;
      }
    }
    if (apkAsset == null) return null;

    final String url = (apkAsset['browser_download_url'] as String? ?? '').trim();
    if (url.isEmpty) return null;

    return GitHubRelease(
      tagName: tag,
      name: name.isEmpty ? 'v$version' : name,
      body: (json['body'] as String? ?? '').trim(),
      version: version,
      apkUrl: url,
      apkName: (apkAsset['name'] as String? ?? 'MyGalia-$tag.apk').trim(),
      apkSize: (apkAsset['size'] as num?)?.toInt() ?? 0,
      publishedAt: DateTime.tryParse(json['published_at'] as String? ?? ''),
    );
  }
}

/// États du cycle de vie de la mise à jour intégrée.
sealed class UpdateState {
  const UpdateState();
}

class UpdateIdle extends UpdateState {
  const UpdateIdle({this.cachedApkBytes = 0});
  final int cachedApkBytes;
}

class UpdateChecking extends UpdateState {
  const UpdateChecking();
}

class UpdateUpToDate extends UpdateState {
  const UpdateUpToDate({
    required this.currentVersion,
    required this.checkedAt,
    this.cachedApkBytes = 0,
  });

  final AppVersion currentVersion;
  final DateTime checkedAt;
  final int cachedApkBytes;
}

class UpdateAvailable extends UpdateState {
  const UpdateAvailable({
    required this.currentVersion,
    required this.release,
  });

  final AppVersion currentVersion;
  final GitHubRelease release;
}

class UpdateDownloading extends UpdateState {
  const UpdateDownloading({
    required this.release,
    required this.receivedBytes,
    required this.totalBytes,
  });

  final GitHubRelease release;
  final int receivedBytes;
  final int totalBytes;

  double? get progress =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : null;
}

class UpdatePermissionRequired extends UpdateState {
  const UpdatePermissionRequired({
    required this.release,
    required this.apkPath,
    required this.apkSize,
  });

  final GitHubRelease release;
  final String apkPath;
  final int apkSize;
}

class UpdateInstalling extends UpdateState {
  const UpdateInstalling({
    required this.release,
    required this.apkPath,
    required this.apkSize,
  });

  final GitHubRelease release;
  final String apkPath;
  final int apkSize;
}

class UpdateCleaned extends UpdateState {
  const UpdateCleaned({required this.freedBytes});

  final int freedBytes;
}

class UpdateError extends UpdateState {
  const UpdateError(this.message);

  final String message;
}

/// Formate une taille en octets lisible en français (« 57,0 Mo », « 840 Ko »).
String formatBytesFr(int bytes) {
  if (bytes <= 0) return '0 o';
  if (bytes < 1024) return '$bytes o';
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(0)} Ko';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} Mo';
}
