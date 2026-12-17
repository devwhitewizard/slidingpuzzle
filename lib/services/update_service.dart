import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Represents a semantic app version (major.minor.patch).
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// Parses versions like `1.2.3`, `v1.2.3`, `1.2.3+4`, `v1.2.3-beta`.
  /// Returns null when the version cannot be parsed.
  static AppVersion? tryParse(String? raw) {
    if (raw == null) return null;
    var value = raw.trim();
    if (value.isEmpty) return null;

    // Remove common prefixes like "v" or "V".
    if (value.startsWith('v') || value.startsWith('V')) {
      value = value.substring(1);
    }

    // Drop build metadata / prerelease suffix for numeric comparison.
    final plusIndex = value.indexOf('+');
    if (plusIndex >= 0) {
      value = value.substring(0, plusIndex);
    }
    final dashIndex = value.indexOf('-');
    if (dashIndex >= 0) {
      value = value.substring(0, dashIndex);
    }

    final parts = value.split('.');
    if (parts.isEmpty || parts.length > 3) return null;

    final numbers = <int>[0, 0, 0];
    for (var i = 0; i < parts.length; i++) {
      final parsed = int.tryParse(parts[i]);
      if (parsed == null || parsed < 0) return null;
      numbers[i] = parsed;
    }

    return AppVersion(numbers[0], numbers[1], numbers[2]);
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  String toString() => '$major.$minor.$patch';

  @override
  bool operator ==(Object other) {
    return other is AppVersion &&
        other.major == major &&
        other.minor == minor &&
        other.patch == patch;
  }

  @override
  int get hashCode => Object.hash(major, minor, patch);
}

/// Information about an available app update.
class UpdateInfo {
  const UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.releaseTag,
    required this.releaseName,
    required this.releaseNotes,
    required this.releaseUrl,
    required this.downloadUrl,
    required this.hasApkAsset,
  });

  final String currentVersion;
  final String latestVersion;
  final String releaseTag;
  final String releaseName;
  final String releaseNotes;
  final String releaseUrl;
  final String downloadUrl;
  final bool hasApkAsset;
}

/// Service that checks GitHub releases for a newer Android APK.
class UpdateService {
  UpdateService({
    http.Client? httpClient,
    DateTime Function()? now,
    this.owner = 'devwhitewizard',
    this.repo = 'slidingpuzzle',
  })  : _httpClient = httpClient ?? http.Client(),
        _now = now ?? DateTime.now;

  final http.Client _httpClient;
  final DateTime Function() _now;
  final String owner;
  final String repo;

  static const String _dismissedVersionKey = 'update_dismissed_version';
  static const String _lastCheckAtKey = 'update_last_check_at';
  static const Duration _checkInterval = Duration(hours: 24);

  /// In-memory guard so the same session doesn't show multiple prompts.
  static bool _checkedThisSession = false;

  /// Visible for tests to reset session state.
  static void resetSessionFlag() {
    _checkedThisSession = false;
  }

  Uri get latestReleaseUri =>
      Uri.parse('https://api.github.com/repos/$owner/$repo/releases/latest');

  Future<String> getInstalledVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

  /// Checks GitHub for a newer release.
  ///
  /// Returns [UpdateInfo] when a newer release is available, otherwise null.
  /// Throws on network/parse errors so callers can handle/log as needed.
  Future<UpdateInfo?> checkForUpdate({String? installedVersion}) async {
    final currentVersion = installedVersion ?? await getInstalledVersion();
    final response = await _httpClient
        .get(
          latestReleaseUri,
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': 'SlidingPuzzle-UpdateChecker',
          },
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw HttpExceptionStatus(response.statusCode);
    }

    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Invalid GitHub release response.');
    }

    return parseLatestRelease(
      json,
      currentVersion: currentVersion,
    );
  }

  /// Pure parsing logic for the GitHub "latest release" response.
  static UpdateInfo? parseLatestRelease(
    Map<String, dynamic> json, {
    required String currentVersion,
  }) {
    final draft = json['draft'] == true;
    final prerelease = json['prerelease'] == true;
    if (draft || prerelease) return null;

    final tagName = (json['tag_name'] as String?)?.trim() ?? '';
    final latest = AppVersion.tryParse(tagName);
    final current = AppVersion.tryParse(currentVersion);
    if (latest == null || current == null) return null;
    if (!latest.isNewerThan(current)) return null;

    final releaseUrl = (json['html_url'] as String?)?.trim() ??
        'https://github.com/devwhitewizard/slidingpuzzle/releases';
    final releaseName = (json['name'] as String?)?.trim();
    final body = (json['body'] as String?)?.trim() ?? '';
    final assets = json['assets'];

    final apkUrl = selectApkDownloadUrl(assets);
    final hasApkAsset = apkUrl != null;

    return UpdateInfo(
      currentVersion: current.toString(),
      latestVersion: latest.toString(),
      releaseTag: tagName,
      releaseName: (releaseName == null || releaseName.isEmpty)
          ? tagName
          : releaseName,
      releaseNotes: body,
      releaseUrl: releaseUrl,
      downloadUrl: apkUrl ?? releaseUrl,
      hasApkAsset: hasApkAsset,
    );
  }

  /// Selects the best APK download URL from GitHub release assets.
  ///
  /// Prefers ARM64 APKs, then other APKs.
  static String? selectApkDownloadUrl(dynamic assets) {
    if (assets is! List) return null;

    final apkAssets = <Map<String, dynamic>>[];
    for (final item in assets) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final name = (map['name'] as String?)?.toLowerCase() ?? '';
      final url = (map['browser_download_url'] as String?)?.trim() ?? '';
      if (name.endsWith('.apk') && url.isNotEmpty) {
        apkAssets.add(map);
      }
    }

    if (apkAssets.isEmpty) return null;

    int score(Map<String, dynamic> asset) {
      final name = ((asset['name'] as String?) ?? '').toLowerCase();
      if (name.contains('arm64') || name.contains('aarch64') || name.contains('v8a')) {
        return 0;
      }
      if (name.contains('armeabi') || name.contains('v7a')) {
        return 1;
      }
      if (name.contains('x86_64')) {
        return 2;
      }
      if (name.contains('universal')) {
        return 3;
      }
      return 4;
    }

    apkAssets.sort((a, b) => score(a).compareTo(score(b)));
    return (apkAssets.first['browser_download_url'] as String?)?.trim();
  }

  /// Returns true when we should perform a network check now.
  Future<bool> shouldCheckForUpdate({bool force = false}) async {
    if (_checkedThisSession && !force) return false;

    final prefs = await SharedPreferences.getInstance();
    final lastCheckMillis = prefs.getInt(_lastCheckAtKey);
    if (lastCheckMillis == null) return true;

    final lastCheck = DateTime.fromMillisecondsSinceEpoch(lastCheckMillis);
    return _now().difference(lastCheck) >= _checkInterval;
  }

  /// Returns true if the user dismissed this specific release version.
  Future<bool> isVersionDismissed(String releaseTagOrVersion) async {
    final prefs = await SharedPreferences.getInstance();
    final dismissed = prefs.getString(_dismissedVersionKey);
    return dismissed != null && dismissed == releaseTagOrVersion;
  }

  Future<void> markCheckedNow() async {
    _checkedThisSession = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastCheckAtKey, _now().millisecondsSinceEpoch);
  }

  Future<void> dismissVersion(String releaseTagOrVersion) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dismissedVersionKey, releaseTagOrVersion);
  }

  /// High-level helper for app startup.
  ///
  /// Returns an [UpdateInfo] only when a dialog should be shown.
  /// Returns null on any failure or when no update is needed.
  Future<UpdateInfo?> getAvailableUpdateIfNeeded() async {
    try {
      if (!await shouldCheckForUpdate()) return null;

      final currentVersion = await getInstalledVersion();
      final info = await checkForUpdate(installedVersion: currentVersion);
      await markCheckedNow();

      if (info == null) return null;
      if (await isVersionDismissed(info.releaseTag)) return null;
      return info;
    } catch (e) {
      debugPrint('Update check skipped: $e');
      return null;
    }
  }
}

class HttpExceptionStatus implements Exception {
  const HttpExceptionStatus(this.statusCode);
  final int statusCode;

  @override
  String toString() => 'HttpExceptionStatus($statusCode)';
}
