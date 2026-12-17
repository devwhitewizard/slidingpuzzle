import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:slidingpuzzle/services/update_service.dart';

void main() {
  group('AppVersion', () {
    test('parses semantic versions with optional v prefix', () {
      expect(AppVersion.tryParse('1.2.3'), const AppVersion(1, 2, 3));
      expect(AppVersion.tryParse('v2.0.0'), const AppVersion(2, 0, 0));
      expect(AppVersion.tryParse('V3.4.5'), const AppVersion(3, 4, 5));
      expect(AppVersion.tryParse('1.2.3+7'), const AppVersion(1, 2, 3));
      expect(AppVersion.tryParse('1.2.3-beta'), const AppVersion(1, 2, 3));
    });

    test('returns null for invalid versions', () {
      expect(AppVersion.tryParse(null), isNull);
      expect(AppVersion.tryParse(''), isNull);
      expect(AppVersion.tryParse('latest'), isNull);
      expect(AppVersion.tryParse('1..2'), isNull);
      expect(AppVersion.tryParse('1.2.3.4'), isNull);
    });

    test('compares semantic versions correctly', () {
      expect(const AppVersion(2, 1, 0).isNewerThan(const AppVersion(2, 0, 0)), isTrue);
      expect(const AppVersion(2, 0, 1).isNewerThan(const AppVersion(2, 0, 0)), isTrue);
      expect(const AppVersion(3, 0, 0).isNewerThan(const AppVersion(2, 9, 9)), isTrue);
      expect(const AppVersion(2, 0, 0).isNewerThan(const AppVersion(2, 0, 0)), isFalse);
      expect(const AppVersion(1, 9, 9).isNewerThan(const AppVersion(2, 0, 0)), isFalse);
    });
  });

  group('UpdateService.parseLatestRelease', () {
    test('detects a newer release and selects ARM64 APK', () {
      final json = {
        'tag_name': 'v2.1.0',
        'name': 'Release 2.1.0',
        'body': 'Bug fixes and improvements.',
        'html_url': 'https://github.com/devwhitewizard/slidingpuzzle/releases/tag/v2.1.0',
        'draft': false,
        'prerelease': false,
        'assets': [
          {
            'name': 'app-armeabi-v7a-release.apk',
            'browser_download_url': 'https://example.com/armeabi.apk',
          },
          {
            'name': 'app-arm64-v8a-release.apk',
            'browser_download_url': 'https://example.com/arm64.apk',
          },
        ],
      };

      final info = UpdateService.parseLatestRelease(json, currentVersion: '2.0.0');

      expect(info, isNotNull);
      expect(info!.currentVersion, '2.0.0');
      expect(info.latestVersion, '2.1.0');
      expect(info.releaseTag, 'v2.1.0');
      expect(info.downloadUrl, 'https://example.com/arm64.apk');
      expect(info.hasApkAsset, isTrue);
    });

    test('returns null when no update is available', () {
      final json = {
        'tag_name': 'v2.0.0',
        'name': 'Release 2.0.0',
        'draft': false,
        'prerelease': false,
        'assets': [],
      };

      final info = UpdateService.parseLatestRelease(json, currentVersion: '2.0.0');
      expect(info, isNull);
    });

    test('returns null for draft or prerelease', () {
      final draft = {
        'tag_name': 'v2.1.0',
        'draft': true,
        'prerelease': false,
        'assets': [],
      };
      final prerelease = {
        'tag_name': 'v2.1.0',
        'draft': false,
        'prerelease': true,
        'assets': [],
      };

      expect(UpdateService.parseLatestRelease(draft, currentVersion: '2.0.0'), isNull);
      expect(UpdateService.parseLatestRelease(prerelease, currentVersion: '2.0.0'), isNull);
    });

    test('returns null for invalid response data', () {
      final json = {
        'tag_name': 'not-a-version',
        'draft': false,
        'prerelease': false,
        'assets': [],
      };

      expect(UpdateService.parseLatestRelease(json, currentVersion: '2.0.0'), isNull);
      expect(UpdateService.parseLatestRelease(json, currentVersion: 'bad-version'), isNull);
    });

    test('falls back to release page when no APK assets exist', () {
      final json = {
        'tag_name': 'v2.1.0',
        'name': 'Release 2.1.0',
        'html_url': 'https://github.com/devwhitewizard/slidingpuzzle/releases/tag/v2.1.0',
        'draft': false,
        'prerelease': false,
        'assets': [
          {
            'name': 'notes.txt',
            'browser_download_url': 'https://example.com/notes.txt',
          }
        ],
      };

      final info = UpdateService.parseLatestRelease(json, currentVersion: '2.0.0');

      expect(info, isNotNull);
      expect(info!.hasApkAsset, isFalse);
      expect(info.downloadUrl, info.releaseUrl);
    });
  });

  group('UpdateService.selectApkDownloadUrl', () {
    test('prefers arm64, then falls back to other APKs', () {
      final assets = [
        {'name': 'app-x86_64-release.apk', 'browser_download_url': 'https://example.com/x86.apk'},
        {'name': 'app-arm64-v8a-release.apk', 'browser_download_url': 'https://example.com/arm64.apk'},
        {'name': 'app-armeabi-v7a-release.apk', 'browser_download_url': 'https://example.com/v7a.apk'},
      ];

      expect(UpdateService.selectApkDownloadUrl(assets), 'https://example.com/arm64.apk');
    });

    test('returns null when no APK assets exist', () {
      final assets = [
        {'name': 'README.txt', 'browser_download_url': 'https://example.com/readme.txt'},
      ];

      expect(UpdateService.selectApkDownloadUrl(assets), isNull);
      expect(UpdateService.selectApkDownloadUrl('invalid'), isNull);
    });
  });

  group('UpdateService.checkForUpdate', () {
    test('returns update info on valid newer release response', () async {
      final client = MockClient((request) async {
        expect(request.url.toString(),
            'https://api.github.com/repos/devwhitewizard/slidingpuzzle/releases/latest');
        return http.Response(
          jsonEncode({
            'tag_name': 'v2.1.0',
            'name': 'Release 2.1.0',
            'body': 'New update',
            'html_url': 'https://github.com/devwhitewizard/slidingpuzzle/releases/tag/v2.1.0',
            'draft': false,
            'prerelease': false,
            'assets': [
              {
                'name': 'app-arm64-v8a-release.apk',
                'browser_download_url': 'https://example.com/arm64.apk',
              }
            ],
          }),
          200,
        );
      });

      final service = UpdateService(httpClient: client);
      final info = await service.checkForUpdate(installedVersion: '2.0.0');

      expect(info, isNotNull);
      expect(info!.latestVersion, '2.1.0');
    });

    test('throws on non-200 responses', () async {
      final client = MockClient((_) async => http.Response('error', 500));
      final service = UpdateService(httpClient: client);

      expect(
        () => service.checkForUpdate(installedVersion: '2.0.0'),
        throwsA(isA<HttpExceptionStatus>()),
      );
    });

    test('throws on invalid JSON', () async {
      final client = MockClient((_) async => http.Response('not-json', 200));
      final service = UpdateService(httpClient: client);

      expect(
        () => service.checkForUpdate(installedVersion: '2.0.0'),
        throwsA(isA<FormatException>()),
      );
    });

    test('propagates network errors', () async {
      final client = MockClient((_) async {
        throw http.ClientException('No internet');
      });
      final service = UpdateService(httpClient: client);

      expect(
        () => service.checkForUpdate(installedVersion: '2.0.0'),
        throwsA(isA<http.ClientException>()),
      );
    });
  });
}
