// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  group('Premium design system (2026-12-21)', () {
    test('16 colour themes, 9 anime themes, 15+15 designs, 10 animations', () {
      expect(PremiumColorTheme.values.length, 16);
      expect(AnimeTheme.values.length, 9);
      expect(NavDesign.values.length, 11);
      expect(HeadlineDesign.values.length, 15);
      expect(PremiumAnimationStyle.values.length, 10);
    });

    test(
      'defaults: Neon Dark, iOS Liquid Glass, Classic Marquee, zabardast',
      () {
        const config = ThemeStudioConfig();
        expect(config.premiumColorTheme, PremiumColorTheme.neonDark);
        expect(config.navDesign, NavDesign.liquidCapsule);
        expect(config.headlineDesign, HeadlineDesign.classicMarquee);
        expect(config.animationIntensity, AnimationIntensity.expressive);
        expect(config.headingFont, FontFamilyChoice.sora);
        expect(config.fontFamily, FontFamilyChoice.inter);
      },
    );

    test('har premium theme ka palette banta hai, text padhne layak', () {
      for (final theme in PremiumColorTheme.values) {
        final palette = paletteForPremiumTheme(theme);
        final bgLum = palette.bgTop.computeLuminance();
        final textLum = palette.textPrimary.computeLuminance();
        expect(
          (bgLum - textLum).abs(),
          greaterThan(0.35),
          reason: '${theme.label} contrast kam hai',
        );
      }
      expect(
        paletteForPremiumTheme(PremiumColorTheme.amoledBlack).bgTop,
        const Color(0xFF000000),
      );
      expect(PremiumColorTheme.pureLight.isLight, isTrue);
    });

    test('purana preset nearest premium theme par migrate hota hai', () {
      final migrated = ThemeStudioConfig.fromJson({'preset': 'crimson'});
      expect(migrated.premiumColorTheme, PremiumColorTheme.crimsonRed);
      final migrated2 = ThemeStudioConfig.fromJson({'preset': 'techKadak'});
      expect(migrated2.premiumColorTheme, PremiumColorTheme.neonDark);
      final migrated3 = ThemeStudioConfig.fromJson({'preset': 'lightMinimal'});
      expect(migrated3.premiumColorTheme, PremiumColorTheme.pureLight);
      // Har purana preset bina crash migrate ho.
      for (final preset in ThemePresetId.values) {
        expect(premiumThemeForLegacyPreset(preset), isNotNull);
      }
    });

    test('config json round-trip naye fields ke saath', () {
      const config = ThemeStudioConfig(
        premiumColorTheme: PremiumColorTheme.cyberPurple,
        animeTheme: AnimeTheme.redLibrary,
        navDesign: NavDesign.blueGlassGlow,
        headlineDesign: HeadlineDesign.typewriterReveal,
        animationSpeed: AnimationSpeed.fast,
      );
      final restored = ThemeStudioConfig.fromJson(config.toJson());
      expect(restored.premiumColorTheme, PremiumColorTheme.cyberPurple);
      expect(restored.animeTheme, AnimeTheme.redLibrary);
      expect(restored.navDesign, NavDesign.blueGlassGlow);
      expect(restored.headlineDesign, HeadlineDesign.typewriterReveal);
      expect(restored.animationSpeed, AnimationSpeed.fast);
    });

    test('anime theme ka paired colour aur font jodi hai', () {
      for (final anime in AnimeTheme.values) {
        expect(anime.sceneColors.length, greaterThanOrEqualTo(2));
        expect(anime.label, isNotEmpty);
      }
      expect(
        AnimeTheme.redLibrary.pairedColorTheme,
        PremiumColorTheme.crimsonRed,
      );
    });

    test('buildKadakTheme premium palette use karta hai', () {
      final theme = buildKadakTheme(
        const ThemeStudioConfig(
          premiumColorTheme: PremiumColorTheme.cyberPurple,
        ),
        platformBrightness: Brightness.dark,
      );
      final tokens = theme.extension<KadakDesignTokens>()!;
      expect(tokens.premiumColorTheme, PremiumColorTheme.cyberPurple);
      expect(
        tokens.primary,
        paletteForPremiumTheme(PremiumColorTheme.cyberPurple).primary,
      );
      expect(theme.brightness, Brightness.dark);

      final light = buildKadakTheme(
        const ThemeStudioConfig(premiumColorTheme: PremiumColorTheme.pureLight),
        platformBrightness: Brightness.dark,
      );
      expect(light.brightness, Brightness.light);
    });
  });
}
