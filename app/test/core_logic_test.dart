// ignore: deprecated_member_use
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kadakstore_oss/core/config/app_config.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/network/github_api_service.dart';
import 'package:kadakstore_oss/core/services/kadak_power_features.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/theme/theme_presets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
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

  test('Legacy Theme Studio presets migrate and round-trip JSON and round-trip JSON', () {
    expect(ThemePresetId.values.length, 38);
    expect(DownloadAnimStyle.values.length, 15);
    for (final preset in ThemePresetId.values) {
      final cfg = ThemeStudioConfig(
        preset: preset,
        cardAppearance: CardAppearance.brutalist,
        navBarStyle: NavBarStyle.floatingGlass,
        iconShape: AppIconShape.squircle,
        fontFamily: FontFamilyChoice.system,
        headingFont: FontFamilyChoice.system,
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

  test('Preset applyTo restyles full UI and preserves unrelated prefs', () {
    const base = ThemeStudioConfig(
      customGreetingName: 'Aaku',
      startupTabIndex: 2,
      animationIntensity: AnimationIntensity.expressive,
    );
    final brutal = paletteForPreset(
      ThemePresetId.neoBrutalistLime,
      targetBrightness: Brightness.light,
    ).applyTo(base, ThemePresetId.neoBrutalistLime);
    expect(brutal.buttonChipShape, ButtonChipShape.sharpBrutalist);
    expect(brutal.glassBlurSigma, 0);
    expect(brutal.borderThickness, greaterThan(2));
    expect(brutal.homeLayout, HomeLayoutStyle.bentoGrid);
    expect(brutal.customGreetingName, 'Aaku');
    expect(brutal.startupTabIndex, 2);
    expect(brutal.animationIntensity, AnimationIntensity.expressive);

    final noorLight = paletteForPreset(
      ThemePresetId.noorRamadanGold,
      targetBrightness: Brightness.light,
    ).applyTo(base, ThemePresetId.noorRamadanGold);
    expect(noorLight.themeMode, ThemeModeChoice.light);
    expect(noorLight.cornerRadius, 26);
    final noorDark = paletteForPreset(
      ThemePresetId.noorRamadanGold,
      targetBrightness: Brightness.dark,
    ).applyTo(base, ThemePresetId.noorRamadanGold);
    expect(noorDark.themeMode, ThemeModeChoice.dark);
  });

  test('v2.6 presets appended, brand default for new users, saved choice preserved', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Existing 28 keep their indices; new presets only append at the end.
    expect(ThemePresetId.values[0], ThemePresetId.liquidGlass);
    expect(ThemePresetId.values[27], ThemePresetId.noorRamadanGold);
    expect(ThemePresetId.values.sublist(28, 34), [
      ThemePresetId.techKadak,
      ThemePresetId.retroPixel,
      ThemePresetId.animeWorld,
      ThemePresetId.oceanBlue,
      ThemePresetId.crimson,
      ThemePresetId.emerald,
    ]);
    // New users (and Reset All) get the Tech Kadak brand theme.
    const fresh = ThemeStudioConfig();
    expect(fresh.preset, ThemePresetId.techKadak);
    expect(fresh.cardAppearance, CardAppearance.outlined);
    expect(fresh.navBarStyle, NavBarStyle.neonRail);
    final brand = paletteForPreset(ThemePresetId.techKadak, targetBrightness: Brightness.dark);
    expect(brand.primary, const Color(0xFFA8FF00));
    expect(brand.bgTop, const Color(0xFF000000));
    expect(brand.textPrimary, const Color(0xFFFFFFFF));
    // A saved choice from before v2.6 still loads as-is (persist by name).
    final saved = ThemeStudioConfig.fromJson(const ThemeStudioConfig(preset: ThemePresetId.liquidGlass).toJson());
    expect(saved.preset, ThemePresetId.liquidGlass);
    // Each new preset applies its full character and round-trips.
    for (final preset in ThemePresetId.values.sublist(28)) {
      final applied = paletteForPreset(preset, targetBrightness: Brightness.dark).applyTo(fresh, preset);
      expect(applied.preset, preset);
      expect(ThemeStudioConfig.fromJson(applied.toJson()).preset, preset);
    }
    final pixel = paletteForPreset(ThemePresetId.retroPixel, targetBrightness: Brightness.dark)
        .applyTo(fresh, ThemePresetId.retroPixel);
    expect(pixel.fontFamily, FontFamilyChoice.jetbrainsMono);
    expect(pixel.buttonChipShape, ButtonChipShape.sharpBrutalist);
    expect(pixel.cornerRadius, 8);
  });

  test('Bundled daily-radar.json asset loads 50+ real GitHub & Play Store OSS apps', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final svc = GitHubApiService(readPat: () async => null);
    final apps = await svc.loadBundledSeedApps();
    expect(apps.length, greaterThanOrEqualTo(50));
    expect(apps.any((a) => a.downloadAvailable), isTrue);
    expect(apps.any((a) => a.playStoreUrl != null), isTrue);
  });

  test('ThemeStudioConfig share codes round-trip all C1-C8 customizations', () {
    const cfg = ThemeStudioConfig(
      preset: ThemePresetId.neoBrutalistLime,
      homeLayout: HomeLayoutStyle.bentoGrid,
      canvasEffect: CanvasEffectStyle.cyberGrid,
      pageTransition: PageTransitionStyle.flip3d,
      buttonChipShape: ButtonChipShape.sharpBrutalist,
      showNavLabels: false,
      startupTabIndex: 1,
      customGreetingName: 'Rohit',
      compactHeader: true,
    );
    final code = cfg.toShareCode();
    expect(code.startsWith('KADAKTHEME:'), isTrue);
    final decoded = ThemeStudioConfig.tryParseShareCode(code);
    expect(decoded, isNotNull);
    expect(decoded!.homeLayout, HomeLayoutStyle.bentoGrid);
    expect(decoded.canvasEffect, CanvasEffectStyle.cyberGrid);
    expect(decoded.pageTransition, PageTransitionStyle.flip3d);
    expect(decoded.buttonChipShape, ButtonChipShape.sharpBrutalist);
    expect(decoded.showNavLabels, isFalse);
    expect(decoded.startupTabIndex, 1);
    expect(decoded.customGreetingName, 'Rohit');
    expect(decoded.compactHeader, isTrue);
  });

  test('Power feature helpers summarize changelogs, pick ABI, mirror URLs & match queries', () {
    final summary = summarizeChangelog('''
- Added 16 new UI themes
- Fixed crash on Android 15 startup
- Improved security encryption verification
''');
    expect(summary.features, isNotEmpty);
    expect(summary.fixes, isNotEmpty);
    expect(summary.security, isNotEmpty);

    final picked = pickBestAbiAsset(
      const [
        ReleaseAsset(name: 'app-x86.apk', downloadUrl: 'u1', sizeBytes: 1),
        ReleaseAsset(name: 'app-arm64-v8a.apk', downloadUrl: 'u2', sizeBytes: 2),
      ],
      const ['arm64-v8a'],
    );
    expect(picked?.name, 'app-arm64-v8a.apk');

    expect(
      applyDownloadMirror('https://github.com/a/b/releases/download/v1/x.apk', 'ghproxy'),
      startsWith('https://mirror.ghproxy.com/'),
    );

    final backupJson = encodeSetupBackup(
      favoriteIds: ['a'],
      watchedRepos: ['ImranR98/Obtainium'],
      installedIds: ['a'],
    );
    final parsedBackup = decodeSetupBackup(backupJson);
    expect(parsedBackup?.watchedRepos, ['ImranR98/Obtainium']);
    expect(StarterPack.defaults.length, 4);
  });

  test('v1.4.0 helpers find OSS alternatives, health, form-factor & collection codes', () {
    final sample = const StoreApp(
      id: 'bitwarden-android',
      githubOwner: 'bitwarden',
      githubRepo: 'android',
      fullName: 'bitwarden/android',
      name: 'Bitwarden',
      tagline: 'Open source password manager vault',
      description: 'Password vault with 2FA',
      category: 'security',
      developerName: 'Bitwarden',
      developerUrl: 'https://github.com/bitwarden',
      repoUrl: 'https://github.com/bitwarden/android',
      stars: 16000,
    );
    final alts = findOpenSourceAlternatives('lastpass', [sample]);
    expect(alts.map((a) => a.id), contains('bitwarden-android'));
    expect(evaluateRepoHealth(sample).level, greaterThanOrEqualTo(1));
    expect(matchesFormFactor(sample, 'all'), isTrue);

    const col = UserCollection(id: '1', name: 'Privacy', appIds: ['bitwarden-android']);
    final decoded = decodeCollectionShareCode(encodeCollectionShareCode(col));
    expect(decoded?.name, 'Privacy');
    expect(decoded?.appIds, ['bitwarden-android']);
  });

  test('Bundled promo banner assets load cleanly and social URLs are valid', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final ig = await rootBundle.load('assets/images/banner_instagram.webp');
    final yt = await rootBundle.load('assets/images/banner_youtube.webp');
    expect(ig.lengthInBytes, greaterThan(10000));
    expect(yt.lengthInBytes, greaterThan(10000));
    expect(Uri.parse(AppConfig.instagramUrl).host, contains('instagram.com'));
    expect(Uri.parse(AppConfig.youtubeUrl).host, contains('youtube.com'));
    expect(Uri.parse(AppConfig.telegramUrl).host, contains('t.me'));
  });
}
