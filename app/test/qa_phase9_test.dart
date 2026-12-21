// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kadakstore_oss/core/logic/download_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/storage/settings_controller.dart';
import 'package:kadakstore_oss/core/theme/kadak_fonts.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/app_card.dart';
import 'package:kadakstore_oss/core/widgets/app_poster_sheet.dart';
import 'package:kadakstore_oss/core/widgets/headline_ticker.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';
import 'package:kadakstore_oss/core/widgets/kadak_drawer.dart';
import 'package:kadakstore_oss/core/widgets/orbital_bookmarks_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:kadakstore_oss/features/discover/discover_screen.dart';
import 'package:kadakstore_oss/features/splash_onboarding/onboarding_screen.dart';
import 'package:kadakstore_oss/features/splash_onboarding/permission_setup_screen.dart';
import 'package:kadakstore_oss/features/updater/update_popup.dart';
import 'package:shared_preferences/shared_preferences.dart';

StoreApp makeApp({
  String name = 'Alpha',
  int stars = 0,
  bool isFeatured = false,
  String? license,
}) {
  return StoreApp(
    id: 'alpha',
    githubOwner: '',
    githubRepo: '',
    fullName: '',
    name: name,
    tagline: 'Tagline',
    description: 'Description',
    category: 'tools',
    developerName: 'Dev',
    developerUrl: '',
    repoUrl: 'https://github.com/example/alpha',
    stars: stars,
    isFeatured: isFeatured,
    license: license,
  );
}

Widget themed(
  Widget child, {
  ThemeStudioConfig config = const ThemeStudioConfig(),
  double textScale = 1,
}) {
  return ProviderScope(
    child: MaterialApp(
      theme: buildKadakTheme(config, platformBrightness: Brightness.dark),
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: child,
        ),
      ),
    ),
  );
}

const fiveTabs = [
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
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Phase 9 QA — theme/font/animation matrix', () {
    test('9 colour x (9 anime + koi nahi) sab theme bante hain', () {
      for (final color in PremiumColorTheme.values) {
        for (final anime in <AnimeTheme?>[null, ...AnimeTheme.values]) {
          final config = ThemeStudioConfig(
            premiumColorTheme: color,
            animeTheme: anime,
          );
          final theme = buildKadakTheme(
            config,
            platformBrightness: Brightness.dark,
          );
          final tokens = theme.extension<KadakDesignTokens>();
          expect(tokens, isNotNull, reason: '${color.label}/$anime');
          expect(
            theme.brightness,
            color.isLight ? Brightness.light : Brightness.dark,
            reason: color.label,
          );
          // Text background par padhne layak rahe har combo mein.
          final diff =
              (tokens!.bgTop.computeLuminance() -
                      tokens.textPrimary.computeLuminance())
                  .abs();
          expect(diff, greaterThan(0.3), reason: '${color.label}/$anime');
        }
      }
    });

    test('bundled+system font theme banta hai, baaki label sach hai', () {
      // Non-bundled font asal app mein google_fonts se pehli baar
      // download hota hai (test mein runtime fetching band hai, isliye
      // yahan sirf bundled/system theme build + sach wala label).
      for (final font in FontFamilyChoice.values) {
        final label = kadakFontAvailabilityLabel(font);
        if (font == FontFamilyChoice.system) {
          expect(label, 'Phone ka font');
        } else if (kadakFontIsBundled(font)) {
          expect(label, 'Offline ready', reason: font.label);
        } else {
          expect(label, 'Pehli baar internet chahiye', reason: font.label);
          continue;
        }
        final theme = buildKadakTheme(
          ThemeStudioConfig(fontFamily: font, headingFont: font),
          platformBrightness: Brightness.dark,
        );
        expect(theme.textTheme.bodyMedium, isNotNull, reason: font.label);
        expect(theme.textTheme.headlineMedium, isNotNull, reason: font.label);
      }
    });

    test('har animation style band/chalu config round-trip', () {
      for (final style in PremiumAnimationStyle.values) {
        final config = ThemeStudioConfig(disabledAnimationStyles: {style});
        final decoded = ThemeStudioConfig.fromJson(config.toJson());
        expect(decoded.disabledAnimationStyles, contains(style));
      }
      for (final area in AnimationEffectArea.values) {
        final decoded = ThemeStudioConfig.fromJson(
          ThemeStudioConfig(animationArea: area).toJson(),
        );
        expect(decoded.animationArea, area);
      }
    });
  });

  group('Phase 9 QA — purani/kharab pasand migration', () {
    test('kharab JSON values par crash nahi, safe fallback', () {
      final config = ThemeStudioConfig.fromJson({
        'preset': 'gaya-hua-preset',
        'premiumColorTheme': 'neon-gaya',
        'animeTheme': 'gaya',
        'navDesign': 42,
        'headlineDesign': null,
        'fontFamily': 'Comic Sans',
        'headingFont': '',
        'startupTabIndex': 99,
        'cornerRadius': 9999,
        'uiFontScale': 5,
        'disabledAnimationStyles': ['gaya', 'neonPulse', 7],
      });
      expect(config.startupTabIndex, 7);
      expect(config.cornerRadius, lessThanOrEqualTo(28));
      expect(config.uiFontScale, lessThanOrEqualTo(1.2));
      expect(config.disabledAnimationStyles, {PremiumAnimationStyle.neonPulse});
      // Theme phir bhi banta hai.
      expect(
        buildKadakTheme(config, platformBrightness: Brightness.dark),
        isNotNull,
      );
    });

    test('kharab prefs: concurrent clamp, mirror direct fallback', () async {
      SharedPreferences.setMockInitialValues({
        'kadak_app_prefs_v1': jsonEncode({
          'maxConcurrentDownloads': 0,
          'downloadMirror': 'ajnabee-mirror',
        }),
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async => null,
          );
      final controller = SettingsController();
      await controller.init();
      expect(controller.state.maxConcurrentDownloads, 1);
      expect(controller.state.downloadMirror, 'direct');
    });
  });

  group('Phase 9 QA — update/version logic', () {
    test('compareSemVer kinare', () {
      expect(compareSemVer('2.9.0', '2.8.0'), greaterThan(0));
      expect(compareSemVer('v2.9.0', '2.8.9'), greaterThan(0));
      expect(compareSemVer('2.8.0', '2.8.0'), 0);
      expect(compareSemVer('2.8.0', '2.9.0'), lessThan(0));
      expect(compareSemVer('3.0', '2.9.9'), greaterThan(0));
    });

    test('Baad Mein: mandatory kabhi nahi chhupta, naya tag dikhta hai', () {
      final now = DateTime(2026, 12, 22, 12);
      final dismissedAt = now
          .subtract(const Duration(hours: 1))
          .millisecondsSinceEpoch;
      expect(
        isDismissedUpdateStillHidden(
          dismissedTag: 'v2.9.0',
          dismissedAtMs: dismissedAt,
          candidateTag: 'v2.9.0',
          isMandatory: true,
          now: now,
        ),
        isFalse,
      );
      expect(
        isDismissedUpdateStillHidden(
          dismissedTag: 'v2.9.0',
          dismissedAtMs: dismissedAt,
          candidateTag: 'v2.9.1',
          isMandatory: false,
          now: now,
        ),
        isFalse,
      );
      expect(
        isDismissedUpdateStillHidden(
          dismissedTag: 'v2.9.0',
          dismissedAtMs: now
              .subtract(const Duration(hours: 25))
              .millisecondsSinceEpoch,
          candidateTag: 'v2.9.0',
          isMandatory: false,
          now: now,
        ),
        isFalse,
      );
    });
  });

  group('Phase 9 QA — nakli daave hate', () {
    testWidgets('app card par stars/featured se verified tick nahi', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          Column(
            children: [
              AppCard(
                app: makeApp(stars: 50000, isFeatured: true),
                onTap: () {},
                gridTile: true,
              ),
              AppCard(
                app: makeApp(stars: 50000, isFeatured: true),
                onTap: () {},
              ),
            ],
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.verified_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('poster: VERIFIED nahi, ★0 nahi, license bina daava nahi', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) => FilledButton(
              onPressed: () => showSharePosterSheet(context, makeApp()),
              child: const Text('Poster kholo'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Poster kholo'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('VERIFIED'), findsNothing);
      expect(find.textContaining('★'), findsNothing);
      expect(find.textContaining('OSS'), findsWidgets); // KADAKSTORE OSS naam
      expect(find.text('by Dev'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('poster: asal stars dikhte hain', (tester) async {
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) => FilledButton(
              onPressed: () => showSharePosterSheet(
                context,
                makeApp(stars: 1234, license: 'MIT'),
              ),
              child: const Text('Poster kholo'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Poster kholo'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('★'), findsOneWidget);
      expect(find.textContaining('MIT'), findsOneWidget);
    });

    testWidgets('orbital sheet par cloud-sync daava nahi', (tester) async {
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) => FilledButton(
              onPressed: () =>
                  showOrbitalBookmarkVaultSheet(context, [makeApp()], []),
              child: const Text('Orbital kholo'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Orbital kholo'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('Cloud-synced'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('Phase 9 QA — chhoti screen overflow (320dp, bada text)', () {
    for (final design in NavDesign.values) {
      testWidgets('nav ${design.label} 320dp textScale 1.3', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          themed(
            Align(
              alignment: Alignment.bottomCenter,
              child: KadakBottomNav(
                currentIndex: 0,
                onSelect: (_) {},
                destinations: fiveTabs,
                designOverride: design,
              ),
            ),
            textScale: 1.3,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: design.label);
      });
    }

    for (final design in HeadlineDesign.values) {
      testWidgets('headline ${design.label} 320dp', (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          themed(
            HeadlineTicker(
              headlines: const [
                '278 apps library mein hain',
                'Aaj ke naye apps aa gaye',
              ],
              design: design,
            ),
            textScale: 1.3,
          ),
        );
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull, reason: design.label);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }

    testWidgets('drawer 320x568 textScale 1.3 scroll overflow nahi', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        themed(
          KadakDrawer(
            currentBranch: 0,
            activeDownloadCount: 0,
            onSelectBranch: (_) {},
            onOpenRoute: (_) {},
            onOpenList: (_) {},
          ),
          textScale: 1.3,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, -800),
        warnIfMissed: false,
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });

    testWidgets('home compact header 320dp overflow nahi, subtitle gaya', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        themed(
          const DiscoverScreen(),
          config: const ThemeStudioConfig(compactHeader: true),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Kadak Store'), findsOneWidget);
      expect(find.text('Discover the best Open Source Apps'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('home normal header par subtitle hai (compact se alag)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(themed(const DiscoverScreen()));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Discover the best Open Source Apps'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('onboarding 320x568 har slide overflow nahi', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final router = GoRouter(
        initialLocation: '/start',
        routes: [
          GoRoute(path: '/start', builder: (_, _) => const OnboardingScreen()),
          GoRoute(
            path: '/permission-setup',
            builder: (_, _) => const Scaffold(body: Text('SETUP')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: buildKadakTheme(
              const ThemeStudioConfig(),
              platformBrightness: Brightness.dark,
            ),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Next'));
        for (var f = 0; f < 12; f++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull, reason: 'slide ${i + 2}');
      }
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('permission setup 320x568 overflow nahi', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      const channel = MethodChannel('com.techkadak.kadakstore/platform');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'permissionSetupStatus') {
          return {
            'sdkInt': 34,
            'installUnknownApps': {'granted': false, 'applicable': true},
            'notifications': {
              'granted': false,
              'applicable': true,
              'shouldShowRationale': true,
            },
            'mediaLibrary': {
              'granted': false,
              'partial': true,
              'applicable': true,
              'shouldShowRationale': false,
            },
          };
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      await tester.pumpWidget(themed(const PermissionSetupScreen()));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Install Unknown Apps'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('update pop-up 320x568 overflow nahi', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      const info = SelfUpdateInfo(
        latestVersion: '2.9.0',
        tagName: 'v2.9.0',
        releaseNotes:
            '- **Naya Theme** — 9 colour theme\n'
            '- Download background mein chalega\n'
            '- Crash fix theek hua',
        apkDownloadUrl: 'https://example.invalid/app.apk',
        apkSizeBytes: 0,
      );
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const KadakUpdatePopupDialog(info: info),
                ),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.textContaining('App Update'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
