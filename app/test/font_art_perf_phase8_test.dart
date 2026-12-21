import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/logic/catalog_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/responsive/kadak_performance_mode.dart';
import 'package:kadakstore_oss/core/theme/kadak_fonts.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/font_picker/font_picker_screen.dart';

StoreApp _app(String id) => StoreApp(
  id: id,
  githubOwner: 'o',
  githubRepo: id,
  fullName: 'o/$id',
  name: id,
  tagline: '',
  description: '',
  category: 'tools',
  developerName: 'dev',
  developerUrl: '',
  repoUrl: '',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 8 bundled fonts', () {
    test('7 font bundle hain, Orbitron RFN naam se', () {
      expect(kadakBundledFontFamilies.length, 7);
      expect(kadakBundledFontFamily(FontFamilyChoice.sora), 'Sora');
      expect(kadakBundledFontFamily(FontFamilyChoice.inter), 'Inter');
      expect(
        kadakBundledFontFamily(FontFamilyChoice.plusJakartaSans),
        'Plus Jakarta Sans',
      );
      expect(
        kadakBundledFontFamily(FontFamilyChoice.spaceGrotesk),
        'Space Grotesk',
      );
      expect(kadakBundledFontFamily(FontFamilyChoice.poppins), 'Poppins');
      // Reserved Font Name: subset KadakOrbitron naam se hai.
      expect(
        kadakBundledFontFamily(FontFamilyChoice.orbitron),
        'KadakOrbitron',
      );
      expect(kadakBundledFontFamily(FontFamilyChoice.rajdhani), 'Rajdhani');
      expect(kadakBundledFontFamily(FontFamilyChoice.montserrat), isNull);
      expect(
        kadakFontAvailabilityLabel(FontFamilyChoice.sora),
        'Offline ready',
      );
      expect(
        kadakFontAvailabilityLabel(FontFamilyChoice.montserrat),
        'Pehli baar internet chahiye',
      );
      expect(
        kadakFontAvailabilityLabel(FontFamilyChoice.system),
        'Phone ka font',
      );
    });

    test('har bundled weight ki file asal mein bundle mein hai', () async {
      var total = 0;
      for (final entry in kadakBundledFontWeights.entries) {
        final family = kadakBundledFontFamily(entry.key)!;
        final fileFamily = family.replaceAll(' ', '');
        for (final weight in entry.value) {
          final data = await rootBundle.load(
            'assets/fonts/$fileFamily-$weight.ttf',
          );
          expect(
            data.lengthInBytes,
            greaterThan(10000),
            reason: '$fileFamily-$weight',
          );
          total += data.lengthInBytes;
        }
      }
      // Poora font bundle 1MB se neeche rehna chahiye (halka app).
      expect(total, lessThan(1024 * 1024));
    });

    test('OFL license bundle mein hai', () async {
      final text = await rootBundle.loadString('assets/fonts/OFL-LICENSES.txt');
      expect(text, contains('SIL OPEN FONT LICENSE'));
      expect(text, contains('Sora'));
      expect(text, contains('Rajdhani'));
    });

    test('default theme: Sora heading + Inter body, bina download', () {
      final theme = buildKadakTheme(
        const ThemeStudioConfig(),
        platformBrightness: Brightness.dark,
      );
      expect(theme.textTheme.headlineLarge?.fontFamily, 'Sora');
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Inter');
    });

    test('anime font jodi bundled family par jaati hai', () {
      final theme = buildKadakTheme(
        const ThemeStudioConfig(
          headingFont: FontFamilyChoice.orbitron,
          fontFamily: FontFamilyChoice.plusJakartaSans,
        ),
        platformBrightness: Brightness.dark,
      );
      expect(theme.textTheme.titleLarge?.fontFamily, 'KadakOrbitron');
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Plus Jakarta Sans');
    });

    test('font picker preview bundled font offline dikhata hai', () {
      expect(fontPreviewStyle(FontFamilyChoice.poppins).fontFamily, 'Poppins');
      expect(
        fontPreviewStyle(FontFamilyChoice.rajdhani).fontFamily,
        'Rajdhani',
      );
    });
  });

  group('Phase 8 anime art', () {
    test('9 theme ki original art bundle mein, halki WebP', () async {
      var total = 0;
      for (final anime in AnimeTheme.values) {
        expect(anime.artAsset, endsWith('.webp'));
        final data = await rootBundle.load(anime.artAsset);
        expect(data.lengthInBytes, greaterThan(5000), reason: anime.label);
        expect(data.lengthInBytes, lessThan(90000), reason: anime.label);
        total += data.lengthInBytes;
      }
      expect(total, lessThan(400 * 1024));
    });

    test('hero decoration art + overlay deta hai', () {
      final image = AnimeTheme.violetGym.heroDecorationImage;
      expect(image, isNotNull);
      expect(image!.fit, BoxFit.cover);
    });
  });

  group('Phase 8 halka/tez', () {
    test('performance profile cache seema + decorative gate', () {
      const media = MediaQueryData(size: Size(360, 640));
      final max = KadakPerformanceProfile.resolve(
        KadakPerformanceMode.maximumPerformance,
        media,
      );
      expect(max.maxImageCacheBytes, 32 << 20);
      expect(max.maxImageCacheCount, 120);
      expect(max.allowDecorativeAnimation, isFalse);
      expect(max.allowBackdropBlur, isFalse);

      final balanced = KadakPerformanceProfile.resolve(
        KadakPerformanceMode.balanced,
        media,
      );
      expect(balanced.maxImageCacheBytes, 64 << 20);
      expect(balanced.allowDecorativeAnimation, isTrue);

      final high = KadakPerformanceProfile.resolve(
        KadakPerformanceMode.high,
        media,
      );
      expect(high.maxImageCacheBytes, 96 << 20);
      expect(high.maxImageCacheCount, 400);
    });

    test('Maximum Performance sajawati band, kaam ka feedback chalu', () {
      bool allowed(PremiumAnimationStyle style) => kadakAnimationStyleAllowed(
        style: style,
        disabledStyles: const {},
        area: AnimationEffectArea.everywhere,
        intensityScale: 1,
        reduceMotion: false,
        performanceAllowsDecorative: false,
      );
      expect(allowed(PremiumAnimationStyle.shimmerSweep), isFalse);
      expect(allowed(PremiumAnimationStyle.auroraFlow), isFalse);
      expect(allowed(PremiumAnimationStyle.neonPulse), isFalse);
      expect(allowed(PremiumAnimationStyle.elasticBounce), isTrue);
      expect(allowed(PremiumAnimationStyle.smoothSlide), isTrue);
    });

    testWidgets('scope image cache seema asal mein laagu karta hai', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: KadakPerformanceScope(
            mode: KadakPerformanceMode.maximumPerformance,
            child: SizedBox.shrink(),
          ),
        ),
      );
      final cache = PaintingBinding.instance.imageCache;
      expect(cache.maximumSizeBytes, 32 << 20);
      expect(cache.maximumSize, 120);
    });

    test('firstOccurrenceIndexes duplicate id ek hi baar', () {
      final apps = [_app('a'), _app('b'), _app('a'), _app('c'), _app('b')];
      expect(firstOccurrenceIndexes(apps), {0, 1, 3});
      expect(firstOccurrenceIndexes(const []), isEmpty);
    });

    test('bundled daily-radar halka hai, 90 apps bane hain', () async {
      final raw = await rootBundle.loadString('assets/daily-radar.json');
      expect(raw.length, lessThan(600 * 1024));
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final apps = decoded['apps'] as List;
      expect(apps.length, 90);
      for (final app in apps.cast<Map<String, dynamic>>()) {
        expect(
          (app['description'] as String? ?? '').length,
          lessThanOrEqualTo(700),
        );
        expect(
          (app['releases'] as List? ?? const []).length,
          lessThanOrEqualTo(1),
        );
      }
    });

    test('bundled catalog minified, 278 apps', () async {
      final raw = await rootBundle.loadString('assets/app-catalog.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect((decoded['apps'] as List).length, 278);
    });
  });
}
