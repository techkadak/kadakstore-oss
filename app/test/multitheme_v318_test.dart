// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/ui_themes/theme_components.dart';
import 'package:kadakstore_oss/core/widgets/glass_surface.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';

KadakDesignTokens tokensFor(ThemeStudioConfig cfg) => buildKadakTheme(
  cfg,
  platformBrightness: Brightness.dark,
).extension<KadakDesignTokens>()!;

void main() {
  test('har theme ke bg/surface/primary/nav/icon asal mein alag hain', () {
    final seen = <String>{};
    for (final theme in PremiumColorTheme.values) {
      final cfg = const ThemeStudioConfig().applyUiTheme(theme);
      final t = tokensFor(cfg);
      // Natural mode: light theme halka bg, dark theme gehra bg.
      if (theme.isLight) {
        expect(t.bgTop.computeLuminance(), greaterThan(0.6), reason: '$theme');
      } else {
        expect(t.bgTop.computeLuminance(), lessThan(0.25), reason: '$theme');
      }
      final key =
          '${t.bgTop.toARGB32()}-${t.surface.toARGB32()}-'
          '${t.primary.toARGB32()}-${t.cardRadius}-${t.navDesign.name}-'
          '${theme.iconStyle.name}';
      expect(seen.add(key), isTrue, reason: '$theme dusre jaisa hai: $key');
    }
    expect(seen.length, PremiumColorTheme.values.length);
    // Pehchan wale exact rang.
    expect(
      tokensFor(
        const ThemeStudioConfig().applyUiTheme(
          PremiumColorTheme.cupertinoStore,
        ),
      ).bgTop,
      const Color(0xFFF5F5F7),
    );
    expect(
      tokensFor(
        const ThemeStudioConfig().applyUiTheme(PremiumColorTheme.paperCraft),
      ).bgTop,
      const Color(0xFFF7EDD4),
    );
    expect(
      tokensFor(
        const ThemeStudioConfig().applyUiTheme(
          PremiumColorTheme.claymorphism,
        ),
      ).primary,
      const Color(0xFFEC7FA8),
    );
  });

  test('applyUiTheme masking saaf karta hai (v3.17 bug)', () {
    const dirty = ThemeStudioConfig(
      premiumColorTheme: PremiumColorTheme.neonArena,
      appearanceMode: AppearanceMode.dark,
      navUseThemeDefault: false,
      navDesign: NavDesign.centerFab,
      customPrimaryArgb: 0xFF00FF00,
      customBackgroundArgb: 0xFF111111,
      customAccentArgb: 0xFFFF0000,
      effects: KadakEffectsConfig(accentPalette: AccentPalette.ember),
    );
    final clean = dirty.applyUiTheme(PremiumColorTheme.cupertinoStore);
    expect(clean.appearanceMode, AppearanceMode.light);
    expect(clean.navUseThemeDefault, isTrue);
    expect(clean.effectiveNavDesign, NavDesign.minimalClean);
    expect(clean.customPrimaryArgb, isNull);
    expect(clean.customBackgroundArgb, isNull);
    expect(clean.customAccentArgb, isNull);
    expect(clean.effects.accentPalette, AccentPalette.kadakLime);
    final t = tokensFor(clean);
    expect(t.bgTop, const Color(0xFFF5F5F7)); // custom bg mask nahi
    expect(t.primary, const Color(0xFF007AFF)); // custom primary mask nahi
  });

  test('purani saved pasand migration: masking saaf, baaki pasand safe', () {
    final legacy = ThemeStudioConfig.fromJson({
      'premiumColorTheme': 'cupertinoStore',
      'appearanceMode': 'dark',
      'navUseThemeDefault': false,
      'customPrimaryArgb': 0xFF00FF00,
      'customBackgroundArgb': 0xFF111111,
      'fontFamily': 'poppins',
      'cardAnimationStyle': 'rainbowSnake',
      'effects': {'accentPalette': 'ember', 'liquidGlass': true},
    });
    expect(legacy.appearanceMode, AppearanceMode.light);
    expect(legacy.navUseThemeDefault, isTrue);
    expect(legacy.customPrimaryArgb, isNull);
    expect(legacy.customBackgroundArgb, isNull);
    expect(legacy.effects.accentPalette, AccentPalette.kadakLime);
    expect(legacy.fontFamily, FontFamilyChoice.poppins);
    expect(legacy.cardAnimationStyle, CardAnimationStyle.rainbowSnake);
    // Dobara save/load par migration dobara nahi chalti: user ka
    // baad mein chuna Dark mode bana rehta hai.
    final userDark = legacy.copyWith(appearanceMode: AppearanceMode.dark);
    final restored = ThemeStudioConfig.fromJson(userDark.toJson());
    expect(restored.appearanceMode, AppearanceMode.dark);
  });

  test('purana claymorphism naam naye Clay theme par jaata hai', () {
    expect(
      PremiumColorTheme.fromSavedName('claymorphism'),
      PremiumColorTheme.claymorphism,
    );
    expect(
      PremiumColorTheme.paperCraft.defaultNavDesign,
      NavDesign.outlineIcons,
    );
    expect(
      PremiumColorTheme.claymorphism.defaultNavDesign,
      NavDesign.neumorphism,
    );
  });

  testWidgets(
    'legacy glass FX ke saath bhi card decoration theme ki hai, mask nahi',
    (tester) async {
      Future<BoxDecoration> cardDecoration(PremiumColorTheme theme) async {
        // Purana default effects: liquidGlass on + frosted card FX.
        final cfg = const ThemeStudioConfig(
          effects: KadakEffectsConfig(
            liquidGlass: true,
            cardFxStyle: CardFxStyle.frostedGlass,
          ),
        ).applyUiTheme(theme);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
            home: KadakEffectsScope(
              config: cfg.effects,
              child: const Scaffold(
                body: KadakSurface(
                  key: Key('probe-card'),
                  padding: EdgeInsets.all(16),
                  child: Text('App'),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        final container = tester.widgetList<Container>(
          find.descendant(
            of: find.byKey(const Key('probe-card')),
            matching: find.byType(Container),
          ),
        ).firstWhere((c) => c.decoration is BoxDecoration);
        return container.decoration! as BoxDecoration;
      }

      final paper = await cardDecoration(PremiumColorTheme.paperCraft);
      expect(paper.color, const Color(0xFFFFFBEC));
      expect(paper.gradient, isNull);
      final clay = await cardDecoration(PremiumColorTheme.claymorphism);
      expect(clay.gradient, isNotNull);
      expect(clay.borderRadius, BorderRadius.circular(32));
      final cupertino = await cardDecoration(
        PremiumColorTheme.cupertinoStore,
      );
      expect(cupertino.color, const Color(0xFFFFFFFF));
      final neon = await cardDecoration(PremiumColorTheme.neonArena);
      expect(neon.color, const Color(0xFF121230));
    },
  );

  testWidgets('Cupertino GET pill, Paper/Clay install button alag', (
    tester,
  ) async {
    Future<void> pump(PremiumColorTheme theme) async {
      final cfg = const ThemeStudioConfig().applyUiTheme(theme);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
          home: Scaffold(
            body: UiInstallButton(label: 'Install', onPressed: () {}),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
    }

    await pump(PremiumColorTheme.cupertinoStore);
    expect(find.text('GET'), findsOneWidget);
    await pump(PremiumColorTheme.paperCraft);
    expect(find.text('Install'), findsOneWidget);
  });

  testWidgets('nav icons theme style mein render hote hain (360px)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final theme in PremiumColorTheme.values) {
      final cfg = const ThemeStudioConfig().applyUiTheme(theme);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
          home: Scaffold(
            bottomNavigationBar: KadakBottomNav(
              currentIndex: 0,
              onSelect: (_) {},
              destinations: const [
                KadakNavDestination(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Apps',
                ),
                KadakNavDestination(
                  icon: Icons.grid_view_outlined,
                  activeIcon: Icons.grid_view_rounded,
                  label: 'Categories',
                ),
                KadakNavDestination(
                  icon: Icons.language_outlined,
                  activeIcon: Icons.language_rounded,
                  label: 'Browser',
                ),
                KadakNavDestination(
                  icon: Icons.cleaning_services_outlined,
                  activeIcon: Icons.cleaning_services_rounded,
                  label: 'Cleaner',
                ),
                KadakNavDestination(
                  icon: Icons.more_horiz_rounded,
                  activeIcon: Icons.more_horiz_rounded,
                  label: 'More',
                ),
              ],
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(UiThemeIcon), findsWidgets, reason: '$theme');
      expect(tester.takeException(), isNull, reason: '$theme');
    }
  });
}
