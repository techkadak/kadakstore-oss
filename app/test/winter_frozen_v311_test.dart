// v3.11.0 Frozen Winter: 4 variant, 3 winter nav, one-time
// migration, frozen cards, tap-poof aur contrast tests.
import 'dart:convert';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kadakstore_oss/core/responsive/kadak_performance_mode.dart';
import 'package:kadakstore_oss/core/responsive/kadak_responsive_tokens.dart';
import 'package:kadakstore_oss/core/storage/settings_controller.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/glass_surface.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';
import 'package:kadakstore_oss/core/winter/frozen_surface.dart';
import 'package:kadakstore_oss/core/winter/winter_snow.dart';
import 'package:shared_preferences/shared_preferences.dart';

ThemeData _winterTheme(WinterVariant v) => buildKadakTheme(
  ThemeStudioConfig(
    premiumColorTheme: PremiumColorTheme.winterWonderland,
    winterVariant: v,
  ),
  platformBrightness: Brightness.dark,
);

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

const _destinations = [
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
    badgeCount: 3,
  ),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('WinterVariant persistence', () {
    test('4 variant, Heavy Frost default, by-name round-trip', () {
      expect(WinterVariant.values.length, 4);
      expect(WinterVariant.values.first, WinterVariant.heavyFrost);
      expect(const ThemeStudioConfig().winterVariant, WinterVariant.heavyFrost);
      for (final v in WinterVariant.values) {
        final cfg = const ThemeStudioConfig().copyWith(winterVariant: v);
        expect(ThemeStudioConfig.fromJson(cfg.toJson()).winterVariant, v);
        final shared = ThemeStudioConfig.tryParseShareCode(cfg.toShareCode());
        expect(shared?.winterVariant, v);
      }
    });

    test('purana JSON (field nahi) aur unknown naam -> Heavy Frost', () {
      expect(
        ThemeStudioConfig.fromJson({'preset': 'techKadak'}).winterVariant,
        WinterVariant.heavyFrost,
      );
      expect(
        ThemeStudioConfig.fromJson({'winterVariant': 'garbage'}).winterVariant,
        WinterVariant.heavyFrost,
      );
    });

    test('har variant palette: lime accent, text contrast pakka', () {
      for (final v in WinterVariant.values) {
        final p = paletteForWinterVariant(v);
        expect(p.accent, const Color(0xFFA7F000), reason: v.name);
        // Surface ko bg par composite karke asal contrast napo.
        final composite = Color.alphaBlend(p.surface, p.bgBottom);
        expect(
          _contrast(p.textPrimary, composite),
          greaterThan(7),
          reason: '${v.name} textPrimary',
        );
        expect(
          _contrast(p.textSecondary, composite),
          greaterThan(4.5),
          reason: '${v.name} textSecondary',
        );
        // Tokens bhi wahi palette uthate hain.
        final tokens = _winterTheme(v).extension<KadakDesignTokens>()!;
        expect(tokens.isWinter, isTrue);
        expect(tokens.winterVariant, v);
        expect(tokens.bgTop, v.spec.bgTop);
      }
    });

    test('announcement naya frozen text', () {
      expect(winterAnnouncement, contains('Frozen Winter'));
      expect(winterAnnouncement, contains('4 Frozen Looks'));
    });
  });

  group('One-time migration (default winter on update)', () {
    test('pure transform: winter+heavy+frozenPill, baaki untouched', () {
      const before = ThemeStudioConfig(
        premiumColorTheme: PremiumColorTheme.neonDark,
        navDesign: NavDesign.liquidCapsule,
        characterTheme: CharacterThemeId.purpleGirl,
        language: KadakLanguage.hindi,
        customGreetingName: 'Aaku',
      );
      final after = frozenWinterV311Theme(before);
      expect(after.premiumColorTheme, PremiumColorTheme.winterWonderland);
      expect(after.winterVariant, WinterVariant.heavyFrost);
      expect(after.navDesign, NavDesign.frozenPill);
      expect(after.navDesignChosen, isTrue);
      expect(after.characterTheme, isNull);
      expect(after.language, KadakLanguage.hindi);
      expect(after.customGreetingName, 'Aaku');
    });

    test('fresh install: init par winter default lagta hai', () async {
      SharedPreferences.setMockInitialValues({});
      final c = SettingsController();
      await c.init();
      expect(c.current.frozenWinterV311Applied, isTrue);
      expect(
        c.current.theme.premiumColorTheme,
        PremiumColorTheme.winterWonderland,
      );
      expect(c.current.theme.navDesign, NavDesign.frozenPill);
      expect(c.current.themeUpdatedAtMs, greaterThan(0));
    });

    test('dusri launch: user ki badli pasand force nahi hoti', () async {
      // Pehli launch migration, phir user neon + liquidCapsule chunta hai.
      SharedPreferences.setMockInitialValues({});
      final c1 = SettingsController();
      await c1.init();
      await c1.updateTheme(
        c1.current.theme.copyWith(
          premiumColorTheme: PremiumColorTheme.neonDark,
          navDesign: NavDesign.liquidCapsule,
        ),
      );
      // Dusri launch wahi saved prefs padhti hai.
      final sp = await SharedPreferences.getInstance();
      SharedPreferences.setMockInitialValues({
        'kadak_theme_studio_v1': sp.getString('kadak_theme_studio_v1')!,
        'kadak_app_prefs_v1': sp.getString('kadak_app_prefs_v1')!,
      });
      final c2 = SettingsController();
      await c2.init();
      expect(c2.current.frozenWinterV311Applied, isTrue);
      expect(c2.current.theme.premiumColorTheme, PremiumColorTheme.neonDark);
      expect(c2.current.theme.navDesign, NavDesign.liquidCapsule);
    });

    test('purani pasand wala user: ek baar winter, settings bache', () async {
      const old = ThemeStudioConfig(
        premiumColorTheme: PremiumColorTheme.cyberPurple,
        navDesign: NavDesign.neonBubble,
        customGreetingName: 'Rohit',
      );
      SharedPreferences.setMockInitialValues({
        'kadak_theme_studio_v1': jsonEncode(old.toJson()),
        'kadak_app_prefs_v1': jsonEncode({
          'themeUpdatedAtMs': 12345,
          'wifiOnlyDownloads': true,
        }),
      });
      final c = SettingsController();
      await c.init();
      expect(
        c.current.theme.premiumColorTheme,
        PremiumColorTheme.winterWonderland,
      );
      expect(c.current.theme.customGreetingName, 'Rohit');
      expect(c.current.wifiOnlyDownloads, isTrue);
      expect(c.current.themeUpdatedAtMs, greaterThan(12345));
    });
  });

  group('Winter nav designs', () {
    test('3 winter design end mein appended, isWinter sahi', () {
      expect(NavDesign.values.length, 11);
      expect(NavDesign.values[8], NavDesign.frozenPill);
      expect(NavDesign.values[9], NavDesign.iceRaised);
      expect(NavDesign.values[10], NavDesign.softDock);
      expect(NavDesign.frozenPill.isWinter, isTrue);
      expect(NavDesign.liquidCapsule.isWinter, isFalse);
      // Saved naam round-trip.
      for (final d in NavDesign.values) {
        expect(NavDesign.fromSavedName(d.name), d);
      }
    });

    testWidgets('3 design x 360/390/430px: label, badge, tap, no overflow', (
      tester,
    ) async {
      for (final design in [
        NavDesign.frozenPill,
        NavDesign.iceRaised,
        NavDesign.softDock,
      ]) {
        for (final width in [360.0, 390.0, 430.0]) {
          var selected = -1;
          await tester.pumpWidget(
            MaterialApp(
              theme: _winterTheme(WinterVariant.heavyFrost),
              home: Scaffold(
                bottomNavigationBar: SizedBox(
                  width: width,
                  child: KadakBottomNav(
                    currentIndex: 0,
                    designOverride: design,
                    onSelect: (i) => selected = i,
                    destinations: _destinations,
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 600));
          expect(
            tester.takeException(),
            isNull,
            reason: '${design.name} @ $width',
          );
          // Labels dikhte hain (winter design).
          expect(find.text('Apps'), findsOneWidget, reason: design.name);
          expect(find.text('More'), findsOneWidget, reason: design.name);
          // Badge bhi.
          expect(find.text('3'), findsOneWidget, reason: design.name);
          // Tap target: Cleaner tab.
          await tester.tap(find.byIcon(Icons.cleaning_services_outlined));
          await tester.pump(const Duration(milliseconds: 300));
          expect(selected, 3, reason: '${design.name} @ $width');
          await tester.pump(const Duration(milliseconds: 800));
        }
      }
    });

    testWidgets('tap par snow poof chalta hai (progress > 0)', (tester) async {
      var selected = -1;
      await tester.pumpWidget(
        MaterialApp(
          theme: _winterTheme(WinterVariant.heavyFrost),
          home: Scaffold(
            bottomNavigationBar: KadakBottomNav(
              currentIndex: 0,
              designOverride: NavDesign.frozenPill,
              onSelect: (i) => selected = i,
              destinations: _destinations,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.byIcon(Icons.grid_view_outlined));
      expect(selected, 1, reason: 'tap select hona chahiye');
      await tester.pump(); // ticker start-time wala pehla frame
      await tester.pump(const Duration(milliseconds: 250));
      final paint = tester.widget<CustomPaint>(
        find.byKey(const ValueKey('kadak-nav-snow-poof')),
      );
      final progress = (paint.painter as SnowPoofPainter).progress;
      expect(progress, greaterThan(0), reason: 'poof progress=$progress');
      expect(progress, lessThan(1));
      await tester.pump(const Duration(milliseconds: 900));
    });

    testWidgets('Ice Raised: beech wala gola baaki icon se upar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _winterTheme(WinterVariant.iceBlock),
          home: Scaffold(
            bottomNavigationBar: SizedBox(
              width: 390,
              child: KadakBottomNav(
                currentIndex: 2,
                designOverride: NavDesign.iceRaised,
                onSelect: (_) {},
                destinations: _destinations,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      final centerTop = tester.getRect(find.byIcon(Icons.language_rounded)).top;
      final homeTop = tester.getRect(find.byIcon(Icons.home_outlined)).top;
      expect(centerTop, lessThan(homeTop - 6));
      expect(tester.takeException(), isNull);
    });

    testWidgets('reduced-motion par poof nahi, tap phir bhi chalta hai', (
      tester,
    ) async {
      var selected = -1;
      await tester.pumpWidget(
        MaterialApp(
          theme: _winterTheme(WinterVariant.heavyFrost),
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              bottomNavigationBar: KadakBottomNav(
                currentIndex: 0,
                designOverride: NavDesign.frozenPill,
                onSelect: (i) => selected = i,
                destinations: _destinations,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byIcon(Icons.grid_view_outlined));
      await tester.pump(const Duration(milliseconds: 300));
      expect(selected, 1);
      final paint = tester.widget<CustomPaint>(
        find.byKey(const ValueKey('kadak-nav-snow-poof')),
      );
      expect((paint.painter as SnowPoofPainter).progress, 0);
    });
  });

  group('Frozen cards', () {
    testWidgets('winter mein KadakSurface frozen, tap kaam karta hai', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: _winterTheme(WinterVariant.heavyFrost),
          home: Scaffold(
            body: KadakSurface(
              frozenSeed: 42,
              padding: const EdgeInsets.all(16),
              onTap: () => taps++,
              child: const Text('Frozen Card'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(FrozenOverlay), findsOneWidget);
      expect(find.byType(IcicleStrip), findsOneWidget);
      await tester.tap(find.text('Frozen Card'));
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nested surface double-frost nahi karti', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _winterTheme(WinterVariant.snowstorm),
          home: const Scaffold(
            body: KadakSurface(
              padding: EdgeInsets.all(16),
              child: KadakSurface(
                padding: EdgeInsets.all(12),
                child: Text('Inner'),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(FrozenOverlay), findsOneWidget);
    });

    testWidgets('non-winter theme par frozen layer nahi', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: const Scaffold(
            body: KadakSurface(
              padding: EdgeInsets.all(16),
              child: Text('Plain'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(FrozenOverlay), findsNothing);
    });

    testWidgets('Maximum Performance: texture/snowfall band', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _winterTheme(WinterVariant.heavyFrost),
          home: const KadakPerformanceScope(
            mode: KadakPerformanceMode.maximumPerformance,
            child: WinterOverlay(
              active: true,
              child: Scaffold(
                body: KadakSurface(
                  padding: EdgeInsets.all(16),
                  child: Text('Fast'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(FrozenOverlay), findsNothing);
      expect(find.byType(SnowfallEngine), findsNothing);
      expect(find.text('Fast'), findsOneWidget);
    });
  });

  group('CODEX QA v3.11.0 regressions', () {
    testWidgets('winter ON flip: build-phase notify exception nahi', (
      tester,
    ) async {
      Widget app(bool winter) => MaterialApp(
        theme: winter
            ? _winterTheme(WinterVariant.heavyFrost)
            : buildKadakTheme(
                const ThemeStudioConfig(),
                platformBrightness: Brightness.dark,
              ),
        home: Scaffold(
          body: ListView(
            children: [
              for (var i = 0; i < 12; i++)
                SnowCap(
                  enabled: winter,
                  seed: i,
                  child: KadakSurface(
                    frozenSeed: i,
                    padding: const EdgeInsets.all(16),
                    child: Text('App $i'),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: KadakBottomNav(
            currentIndex: 0,
            onSelect: (_) {},
            destinations: _destinations,
            onMenuToggle: () {},
          ),
        ),
      );
      await tester.pumpWidget(app(false));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpWidget(app(true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpWidget(app(false));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpWidget(app(true));
      await tester.pump(const Duration(milliseconds: 1500));
      expect(tester.takeException(), isNull);
    });

    testWidgets('card icicles liquid-glass Stack se clip nahi hoti', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _winterTheme(WinterVariant.heavyFrost),
          home: const Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: KadakSurface(
                  frozenSeed: 1,
                  padding: EdgeInsets.all(16),
                  child: Text('Card'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      final ctx = tester.element(find.byType(IcicleStrip));
      final stackClips = <Clip>[];
      ctx.visitAncestorElements((e) {
        if (e.widget is Stack) {
          stackClips.add((e.widget as Stack).clipBehavior);
        }
        return e.widget is! Scaffold;
      });
      expect(
        stackClips,
        everyElement(Clip.none),
        reason: 'icicle ke upar hardEdge Stack = kati icicles',
      );
      // Icicle card ke neeche tak jaati hai.
      expect(
        tester.getRect(find.byType(IcicleStrip)).bottom,
        greaterThan(tester.getRect(find.byType(KadakSurface)).bottom),
      );
    });

    test('character theme active ho toh winter layer band', () {
      const cfg = ThemeStudioConfig(
        premiumColorTheme: PremiumColorTheme.winterWonderland,
        characterTheme: CharacterThemeId.purpleGirl,
      );
      expect(isWinterConfig(cfg), isFalse);
      final tokens = buildKadakTheme(
        cfg,
        platformBrightness: Brightness.dark,
      ).extension<KadakDesignTokens>()!;
      expect(tokens.isWinter, isFalse);
      // Character band karte hi saved winter wapas.
      final back = cfg.copyWith(characterTheme: () => null);
      expect(isWinterConfig(back), isTrue);
    });

    test('snowfall speed seamless: integer cycles, gust wrap-safe', () {
      for (final v in WinterVariant.values) {
        for (final base in [7.0, 11.0, 17.0, 20.0]) {
          final cycles = winterSeamlessCycles(base, v.spec.snowfallSpeed);
          expect(cycles, greaterThan(0));
          // t=100 par position t=0 wali hi (integer chakkar).
          expect((100 * cycles / 100) % 1, 0);
        }
        final freq = winterSeamlessSwayFreq(0.45, v.spec.snowfallSpeed);
        expect((freq * 100) % 1, closeTo(0, 1e-9));
      }
      expect(winterGustAt(100), closeTo(winterGustAt(0), 1e-9));
      expect(winterGustAt(50), closeTo(winterGustAt(0), 1e-9));
    });

    testWidgets('FrozenOverlay mein Opacity saveLayer nahi', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _winterTheme(WinterVariant.snowstorm),
          home: const Scaffold(
            body: KadakSurface(
              frozenSeed: 3,
              padding: EdgeInsets.all(16),
              child: Text('Card'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(
        find.descendant(
          of: find.byType(FrozenOverlay),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });

    testWidgets('360px menu ke saath winter nav: tap + no overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final design in [
        NavDesign.frozenPill,
        NavDesign.iceRaised,
        NavDesign.softDock,
      ]) {
        var selected = -1;
        await tester.pumpWidget(
          MaterialApp(
            theme: _winterTheme(WinterVariant.snowstorm),
            home: Scaffold(
              body: const SizedBox.expand(),
              bottomNavigationBar: KadakBottomNav(
                currentIndex: 2,
                designOverride: design,
                onSelect: (i) => selected = i,
                destinations: _destinations,
                onMenuToggle: () {},
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull, reason: design.name);
        expect(find.text('Categories'), findsOneWidget, reason: design.name);
        expect(find.text('3'), findsOneWidget, reason: design.name);
        await tester.tap(find.byIcon(Icons.cleaning_services_outlined));
        await tester.pump(const Duration(milliseconds: 200));
        expect(selected, 3, reason: design.name);
        await tester.pump(const Duration(milliseconds: 900));
      }
    });

    test('nav chrome height design-aware (content padding mel)', () {
      final frozen = KadakNavMetrics.bottomNavChromeFor(
        360,
        design: NavDesign.frozenPill,
        showLabels: true,
      );
      expect(frozen.barHeight + frozen.topReserve, 83);
      final raised = KadakNavMetrics.bottomNavChromeFor(
        360,
        design: NavDesign.iceRaised,
        showLabels: true,
      );
      expect(raised.barHeight + raised.topReserve, 94);
      final plain = KadakNavMetrics.bottomNavChromeFor(
        430,
        design: NavDesign.liquidCapsule,
        showLabels: false,
      );
      expect(plain.barHeight + plain.topReserve, 72);
    });
  });
}
