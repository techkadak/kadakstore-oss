// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/ui_themes/appearance_screen.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';

void main() {
  test('exactly 8 UI themes + 12 anime themes and 11 nav styles', () {
    expect(
        PremiumColorTheme.values.where((e) => !e.isAnime).map((e) => e.label), [
      'Liquid Glass',
      'Cupertino Store',
      'Play Material',
      'Neon Arena',
      'Aurora Pop',
      'Soft Cloud',
      'Paper Craft',
      'Claymorphism',
    ]);
    expect(PremiumColorTheme.values.where((e) => e.isAnime).length, 12);
    expect(NavDesign.values.map((e) => e.label), [
      'Minimal Clean',
      'Glassmorphism',
      'Floating Detached',
      'Neumorphism',
      'Pill Highlight',
      'Center FAB',
      'Gradient Bold',
      'Outline Icons',
      'Tab with Indicator',
      'Curved Background',
      'Dock Style iOS',
    ]);
  });

  test('old saved theme/nav migrate safely', () {
    expect(PremiumColorTheme.fromSavedName('cyberPurple'),
        PremiumColorTheme.neonArena);
    expect(PremiumColorTheme.fromSavedName('winterWonderland'),
        PremiumColorTheme.liquidGlass);
    expect(PremiumColorTheme.fromSavedName('unknown-old'),
        PremiumColorTheme.neonArena);
    expect(NavDesign.fromSavedName('liquidGlass'), NavDesign.glassmorphism);
    expect(NavDesign.fromSavedName('unknown-old'), NavDesign.tabIndicator);
  });

  test('appearance, glass, nav default and persistence roundtrip', () {
    const cfg = ThemeStudioConfig(
      premiumColorTheme: PremiumColorTheme.liquidGlass,
      appearanceMode: AppearanceMode.amoled,
      glassQuality: GlassQuality.off,
      navUseThemeDefault: true,
    );
    expect(cfg.effectiveNavDesign, NavDesign.glassmorphism);
    final restored = ThemeStudioConfig.fromJson(cfg.toJson());
    expect(restored.premiumColorTheme, PremiumColorTheme.liquidGlass);
    expect(restored.appearanceMode, AppearanceMode.amoled);
    expect(restored.glassQuality, GlassQuality.off);
    expect(restored.navUseThemeDefault, isTrue);

    final chosen = cfg.copyWith(
      navDesign: NavDesign.centerFab,
      navUseThemeDefault: false,
    );
    expect(chosen.effectiveNavDesign, NavDesign.centerFab);
  });

  test('every theme builds light dark and amoled tokens', () {
    for (final theme in PremiumColorTheme.values) {
      for (final mode in AppearanceMode.values) {
        final built = buildKadakTheme(
          ThemeStudioConfig(premiumColorTheme: theme, appearanceMode: mode),
          platformBrightness: Brightness.dark,
        );
        final tokens = built.extension<KadakDesignTokens>();
        expect(tokens, isNotNull, reason: '$theme $mode');
        expect(tokens!.premiumColorTheme, theme);
        expect(tokens.appearanceMode, mode);
        if (mode == AppearanceMode.amoled && !theme.isAnime) {
          expect(tokens.bgTop, Colors.black);
        }
      }
    }
  });

  testWidgets('Appearance screen renders 8 previews and selects theme',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final cfg = ref.watch(settingsProvider).theme;
            return MaterialApp(
              theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
              home: const AppearanceScreen(),
            );
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('UI Theme (8)'), findsOneWidget);
    expect(find.text('Liquid Glass'), findsWidgets);
    await tester.tap(find.text('Liquid Glass').first);
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(settingsProvider).theme.premiumColorTheme,
        PremiumColorTheme.liquidGlass);
    expect(tester.takeException(), isNull);
  });

  testWidgets('all 11 nav styles render at 360 and 430 without overflow',
      (tester) async {
    for (final width in [360.0, 430.0]) {
      for (final design in NavDesign.values) {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        final cfg = ThemeStudioConfig(
          navDesign: design,
          navUseThemeDefault: false,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
            home: Scaffold(
              bottomNavigationBar: KadakBottomNav(
                currentIndex: 2,
                onSelect: (_) {},
                destinations: const [
                  KadakNavDestination(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Apps'),
                  KadakNavDestination(
                      icon: Icons.grid_view_outlined,
                      activeIcon: Icons.grid_view_rounded,
                      label: 'Categories'),
                  KadakNavDestination(
                      icon: Icons.language_outlined,
                      activeIcon: Icons.language_rounded,
                      label: 'Browser'),
                  KadakNavDestination(
                      icon: Icons.cleaning_services_outlined,
                      activeIcon: Icons.cleaning_services_rounded,
                      label: 'Cleaner'),
                  KadakNavDestination(
                      icon: Icons.more_horiz_rounded,
                      activeIcon: Icons.more_horiz_rounded,
                      label: 'More',
                      badgeCount: 2),
                ],
              ),
              body: const SizedBox.expand(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(tester.takeException(), isNull, reason: '$design $width');
      }
    }
    addTearDown(tester.view.reset);
  });
}
