// v3.10.0 Winter Wonderland: preset palette, persistence, snowfall
// overlay aur snow-cap widget tests.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/theme/theme_presets.dart';
import 'package:kadakstore_oss/core/winter/winter_snow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Winter Wonderland preset', () {
    test('end mein appended hai, purana order nahi badla', () {
      expect(ThemePresetId.values.length, 38);
      expect(ThemePresetId.values.last, ThemePresetId.winterWonderland);
      expect(ThemePresetId.values[36], ThemePresetId.kadakTvPremium);
      expect(ThemePresetId.winterWonderland.label, 'Winter Wonderland');
      expect(PremiumColorTheme.values.first, PremiumColorTheme.liquidGlass);
    });

    test('palette spec ke rang deta hai (snowy blue glass + lime)', () {
      final p = paletteForPreset(
        ThemePresetId.winterWonderland,
        targetBrightness: Brightness.dark,
      );
      expect(p.bgTop, const Color(0xFF07182B));
      expect(p.bgBottom, const Color(0xFF0B2542));
      expect(p.primary, const Color(0xFF65D9FF)); // ice
      expect(p.accent, const Color(0xFFA7F000)); // lime accent
      expect(p.textPrimary, const Color(0xFFF5FAFF));
      expect(p.textSecondary, const Color(0xFFBBD0E5));
      expect(p.border, const Color(0x668BE6FF)); // border glow
      expect(p.suggestedCard, CardAppearance.glass);
      expect(p.suggestedButtonShape, ButtonChipShape.pill);
      expect(p.useGlow, isTrue);

      final premium = paletteForPremiumTheme(
        PremiumColorTheme.liquidGlass,
      );
      expect(premium.bgTop, const Color(0xFF312E81));
      expect(premium.accent, const Color(0xFFEC4899));
      expect(
        premiumThemeForLegacyPreset(ThemePresetId.winterWonderland),
        PremiumColorTheme.liquidGlass,
      );
    });

    test('name se persist hota hai, winter config pehchana jaata hai', () {
      const cfg = ThemeStudioConfig(preset: ThemePresetId.winterWonderland);
      final back = ThemeStudioConfig.fromJson(cfg.toJson());
      expect(back.preset, ThemePresetId.winterWonderland);
      expect(isWinterConfig(cfg), isFalse);
      expect(isWinterConfig(const ThemeStudioConfig()), isFalse);
      expect(
        isWinterConfig(
          const ThemeStudioConfig(
            premiumColorTheme: PremiumColorTheme.liquidGlass,
          ),
        ),
        isFalse,
      );
      // Legacy winter preset naye Liquid Glass theme par migrate hota hai
      // (v3.11.0: default variant Heavy Frost ka bg).
      final theme = buildKadakTheme(cfg, platformBrightness: Brightness.dark);
      final tokens = theme.extension<KadakDesignTokens>()!;
      expect(tokens.isWinter, isFalse);
      expect(tokens.winterVariant, WinterVariant.heavyFrost);
      expect(tokens.bgTop, const Color(0xFF07071A));
    });

    test('flake count variant+size based hai, cap 130/70', () {
      expect(winterFlakeCountForSize(const Size(0, 0)), 0);
      // Heavy Frost 400px par 75, Snowstorm sabse zyada, Soft sabse kam.
      expect(winterFlakeCountForSize(const Size(400, 800)), 75);
      expect(
        winterFlakeCountForSize(
          const Size(400, 800),
          variant: WinterVariant.snowstorm,
        ),
        125,
      );
      expect(
        winterFlakeCountForSize(
          const Size(400, 800),
          variant: WinterVariant.softFrost,
        ),
        40,
      );
      expect(winterFlakeCountForSize(const Size(2000, 1200)), 130);
      // Balanced (perfFactor 0.5) cap 70.
      expect(
        winterFlakeCountForSize(
          const Size(2000, 1200),
          variant: WinterVariant.snowstorm,
          perfFactor: 0.5,
        ),
        70,
      );
    });
  });

  group('Winter widgets', () {
    testWidgets('SnowCap enabled par painter, disabled par sirf child', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SnowCap(
              enabled: true,
              seed: 3,
              child: SizedBox(width: 200, height: 60, child: Text('Card')),
            ),
          ),
        ),
      );
      expect(find.text('Card'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SnowCap),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(milliseconds: 1200));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SnowCap(
              enabled: false,
              child: SizedBox(width: 200, height: 60, child: Text('Card')),
            ),
          ),
        ),
      );
      expect(find.text('Card'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SnowCap),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    });

    // CODEX QA v3.10.0 regression: theme badal kar winter ON karne
    // par pehle se bane cards (state bacha hua) par bhi barf jamni
    // chahiye — pehle progress 0 par atka rehta tha.
    testWidgets('SnowCap disabled->enabled par barf jamti hai', (tester) async {
      Widget cap(bool enabled) => MaterialApp(
        home: Scaffold(
          body: SnowCap(
            enabled: enabled,
            seed: 3,
            child: const SizedBox(width: 200, height: 60, child: Text('Card')),
          ),
        ),
      );
      await tester.pumpWidget(cap(false));
      await tester.pumpWidget(cap(true));
      await tester.pump(const Duration(milliseconds: 1300));
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(SnowCap),
          matching: find.byType(CustomPaint),
        ),
      );
      // Painter private hai; progress hi asal saboot hai.
      final progress = (paint.painter as dynamic).progress as double;
      expect(progress, greaterThan(0.9), reason: 'progress=$progress');
    });

    test('scroll wind snap nahi karta, dheere shaant hota hai', () {
      final wind = WinterWindSmoother();
      // Ek frame mein poora jump nahi.
      expect(wind.step(1 / 60, 1), lessThan(0.2));
      for (var i = 0; i < 60; i++) {
        wind.step(1 / 60, 1);
      }
      expect(wind.shown, closeTo(1, 0.01));
      // ScrollEnd (target 0) par bhi ek frame mein 0 nahi.
      expect(wind.step(1 / 60, 0), greaterThan(0.8));
      for (var i = 0; i < 90; i++) {
        wind.step(1 / 60, 0);
      }
      expect(wind.shown, closeTo(0, 0.01));
    });

    testWidgets('WinterOverlay sirf active par snowfall dikhata hai', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: WinterOverlay(active: false, child: Text('Home')),
        ),
      );
      expect(find.byType(SnowfallEngine), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(
          home: WinterOverlay(active: true, child: Text('Home')),
        ),
      );
      expect(find.byType(SnowfallEngine), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      // Snowfall tap nahi rokta: IgnorePointer ke andar hai.
      final ignorePointers = tester.widgetList<IgnorePointer>(
        find.ancestor(
          of: find.byType(SnowfallEngine),
          matching: find.byType(IgnorePointer),
        ),
      );
      expect(ignorePointers.any((w) => w.ignoring), isTrue);
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('reduced-motion par snowfall static, crash nahi', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: WinterOverlay(active: true, child: Text('Home')),
          ),
        ),
      );
      expect(find.byType(SnowfallEngine), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });
  });
}
