// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/network/github_api_service.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';

void main() {
  test('compareSemVer handles v prefixes and multi-digit segments', () {
    expect(compareSemVer('v1.2.10', '1.2.2'), greaterThan(0));
    expect(compareSemVer('2.0.0', 'v1.9.9'), greaterThan(0));
    expect(compareSemVer('v1.0.0', '1.0.0'), equals(0));
    expect(compareSemVer('1.0.0', '1.0.1'), lessThan(0));
  });

  test('GitHubApiService.parseReleaseApks prioritizes arm64 and extracts SHA-256', () {
    final shaArm = 'a' * 64;
    final shaUni = 'b' * 64;
    final parsed = GitHubApiService.parseReleaseApks({
      'body': 'Checksums:\n$shaUni  universal-release.apk',
      'assets': [
        {'name': 'x86-release.apk', 'size': 1000, 'browser_download_url': 'https://example.com/x86.apk'},
        {
          'name': 'arm64-v8a-release.apk',
          'size': 2000,
          'browser_download_url': 'https://example.com/arm64.apk',
          'digest': 'sha256:$shaArm',
        },
        {'name': 'universal-release.apk', 'size': 3000, 'browser_download_url': 'https://example.com/uni.apk'},
      ],
    });

    expect(parsed.allApks.length, 3);
    expect(parsed.primary?.name, 'arm64-v8a-release.apk');
    expect(parsed.primary?.sha256, shaArm);
    expect(parsed.allApks.firstWhere((e) => e.name == 'universal-release.apk').sha256, shaUni);
  });

  test('GitHubApiService.parseMedia filters shields and resolves relative paths', () {
    const md = '''
![CI](https://img.shields.io/badge/ci-ok-green)
![Shot](./docs/shot1.png)
Demo video: https://github.com/user-attachments/assets/preview.mp4
''';
    final media = GitHubApiService.parseMedia(md, 'techkadak', 'demo', 'main');
    expect(media.screenshots, ['https://raw.githubusercontent.com/techkadak/demo/main/docs/shot1.png']);
    expect(media.videoUrl, 'https://github.com/user-attachments/assets/preview.mp4');
  });

  test('All 16 Theme Studio presets build cleanly and round-trip JSON', () {
    expect(ThemePresetId.values.length, 16);
    for (final preset in ThemePresetId.values) {
      final cfg = ThemeStudioConfig(
        preset: preset,
        cardAppearance: CardAppearance.brutalist,
        navBarStyle: NavBarStyle.floatingGlass,
        iconShape: AppIconShape.squircle,
        fontFamily: FontFamilyChoice.system,
        spotlightStyle: SpotlightMotionStyle.editorialDeck,
        cornerRadius: 18,
      );
      final restored = ThemeStudioConfig.fromJson(cfg.toJson());
      expect(restored.preset, preset);
      expect(restored.spotlightStyle, SpotlightMotionStyle.editorialDeck);
      expect(restored.cornerRadius, 18);

      final theme = buildKadakTheme(restored, platformBrightness: Brightness.dark);
      final tokens = theme.extension<KadakDesignTokens>();
      expect(tokens, isNotNull);
      expect(tokens!.cardRadius, 18);
    }
  });

  test('Bundled daily-radar.json asset loads 50+ real GitHub & Play Store OSS apps', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final svc = GitHubApiService(readPat: () async => null);
    final apps = await svc.loadBundledSeedApps();
    expect(apps.length, greaterThanOrEqualTo(50));
    expect(apps.any((a) => a.downloadAvailable), isTrue);
    expect(apps.any((a) => a.playStoreUrl != null), isTrue);
  });
}
