// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/config/app_config.dart';
import 'package:kadakstore_oss/core/logic/catalog_logic.dart';
import 'package:kadakstore_oss/core/logic/nav_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';
import 'package:kadakstore_oss/core/widgets/kadak_drawer.dart';
import 'package:kadakstore_oss/features/about/credits_screens.dart';
import 'package:kadakstore_oss/features/discover/categories_screen.dart';
import 'package:kadakstore_oss/features/discover/discover_screen.dart';

StoreApp makeApp({
  String id = 'app1',
  String name = 'Alpha',
  String? packageName,
  String? latestVersion,
  String? license,
  String developerName = '',
  int apkSizeBytes = 0,
  bool isFeatured = false,
  bool isDevPick = false,
  String repoUrl = '',
  String? sourceType,
}) {
  return StoreApp(
    id: id,
    githubOwner: '',
    githubRepo: '',
    fullName: '',
    packageName: packageName,
    name: name,
    tagline: 'Tagline',
    description: 'Description',
    category: 'tools',
    developerName: developerName,
    developerUrl: '',
    repoUrl: repoUrl,
    latestVersion: latestVersion,
    apkSizeBytes: apkSizeBytes,
    license: license,
    isFeatured: isFeatured,
    isDevPick: isDevPick,
    sourceType: sourceType,
  );
}

Widget themed(
  Widget child, {
  ThemeStudioConfig config = const ThemeStudioConfig(),
}) {
  return ProviderScope(
    child: MaterialApp(
      theme: buildKadakTheme(config, platformBrightness: Brightness.dark),
      home: Scaffold(body: child),
    ),
  );
}

const fiveTabs = [
  // v3.21.0: Chat last mein, slide karke dikhta hai.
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
    badgeCount: 2,
  ),
  KadakNavDestination(
    icon: Icons.chat_bubble_outline_rounded,
    activeIcon: Icons.chat_bubble_rounded,
    label: 'Chat',
  ),
];

void main() {
  group('Nav mapping (purane 7 branch, naye 6 tab)', () {
    test('har branch sahi tab par highlight hota hai', () {
      expect(kadakNavTabForBranch(KadakBranches.apps), KadakNavTabs.apps);
      expect(
        kadakNavTabForBranch(KadakBranches.categories),
        KadakNavTabs.categories,
      );
      expect(kadakNavTabForBranch(KadakBranches.browser), KadakNavTabs.browser);
      expect(kadakNavTabForBranch(KadakBranches.cleaner), KadakNavTabs.cleaner);
      // Search/Downloads/Settings/Streak More (drawer) ke neeche hain.
      expect(kadakNavTabForBranch(KadakBranches.search), KadakNavTabs.more);
      expect(kadakNavTabForBranch(KadakBranches.downloads), KadakNavTabs.more);
      expect(kadakNavTabForBranch(KadakBranches.settings), KadakNavTabs.more);
      expect(kadakNavTabForBranch(KadakBranches.streak), KadakNavTabs.more);
    });

    test('tab se branch; More ka branch nahi (drawer khulta hai)', () {
      expect(kadakBranchForNavTab(KadakNavTabs.apps), KadakBranches.apps);
      expect(
        kadakBranchForNavTab(KadakNavTabs.categories),
        KadakBranches.categories,
      );
      expect(kadakBranchForNavTab(KadakNavTabs.browser), KadakBranches.browser);
      expect(kadakBranchForNavTab(KadakNavTabs.cleaner), KadakBranches.cleaner);
      expect(kadakBranchForNavTab(KadakNavTabs.more), isNull);
    });

    test(
      'startup migration: purani 0-6 wahi screen, 7 Categories, kharab safe',
      () {
        expect(kadakStartupRouteForIndex(0), '/discover');
        expect(kadakStartupRouteForIndex(1), '/search');
        expect(kadakStartupRouteForIndex(2), '/downloads');
        expect(kadakStartupRouteForIndex(3), '/settings');
        expect(kadakStartupRouteForIndex(4), '/cleaner');
        expect(kadakStartupRouteForIndex(5), '/streak');
        expect(kadakStartupRouteForIndex(6), '/browser');
        expect(kadakStartupRouteForIndex(7), '/categories');
        expect(kadakStartupRouteForIndex(99), '/discover');
        expect(kadakStartupRouteForIndex(-1), '/discover');
        expect(kadakStartupRouteForIndex(null), '/discover');
        // Saved JSON se bhi clamp sahi hai.
        final restored = ThemeStudioConfig.fromJson({'startupTabIndex': 7});
        expect(restored.startupTabIndex, 7);
        final kharab = ThemeStudioConfig.fromJson({'startupTabIndex': 42});
        expect(
          kadakStartupRouteForIndex(kharab.startupTabIndex),
          '/categories',
        );
      },
    );
  });

  group("Editor's Picks + headline asal data", () {
    test('latest post apps pehle, phir dev picks, phir featured', () {
      final latest = makeApp(id: 'latest');
      final dev = makeApp(id: 'dev', isDevPick: true);
      final featured = makeApp(id: 'feat', isFeatured: true);
      final feed = DiscoverFeed(spotlight: [latest, featured], devPicks: [dev]);
      final a = editorsPicks(feed, latestPostSlugs: ['latest']);
      expect(a.source, EditorsPicksSource.latestPost);
      expect(a.apps.map((e) => e.id), ['latest']);

      final b = editorsPicks(feed);
      expect(b.source, EditorsPicksSource.devPicks);

      final c = editorsPicks(DiscoverFeed(spotlight: [featured]));
      expect(c.source, EditorsPicksSource.featured);
    });

    test(
      'sirf starred fallback ko Editor Pick nahi bolte — section khaali',
      () {
        final starred = makeApp(id: 'star');
        final picks = editorsPicks(DiscoverFeed(spotlight: [starred]));
        expect(picks.source, EditorsPicksSource.none);
        expect(picks.apps, isEmpty);
      },
    );

    test('headline mein sirf asal ginti, khaali par koi number nahi', () {
      final full = homeHeadlines(
        totalApps: 354,
        newTodayCount: 3,
        updatesCount: 1,
      );
      expect(full.first, contains('354'));
      expect(full.join(' '), contains('Aaj 3 naye apps'));
      expect(full.join(' '), contains('1 app update'));

      final empty = homeHeadlines(
        totalApps: 0,
        newTodayCount: 0,
        updatesCount: 0,
      );
      expect(empty.any((h) => h.contains(RegExp(r'\d'))), isFalse);
    });
  });

  group('Bottom nav 8 design', () {
    for (final design in NavDesign.values) {
      testWidgets('${design.label}: 320dp par 6 tab slide, overflow nahi', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var selected = -1;
        await tester.pumpWidget(
          themed(
            const SizedBox.expand(),
            config: ThemeStudioConfig(navDesign: design),
          ),
        );
        // Bottom nav alag se pump karo taaki Scaffold bottom bar mile.
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: buildKadakTheme(
                ThemeStudioConfig(navDesign: design),
                platformBrightness: Brightness.dark,
              ),
              home: Scaffold(
                bottomNavigationBar: KadakBottomNav(
                  currentIndex: 0,
                  onSelect: (i) => selected = i,
                  destinations: fiveTabs,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull, reason: design.label);
        for (final label in KadakNavTabs.labels) {
          expect(
            find.bySemanticsLabel(label == 'More' ? 'More, 2 active' : label),
            findsOneWidget,
            reason: '$design $label',
          );
        }
        // More badge asal count dikhata hai.
        expect(find.text('2'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.more_horiz_rounded));
        expect(selected, KadakNavTabs.more);
        await tester.tap(find.bySemanticsLabel('Browser'));
        expect(selected, KadakNavTabs.browser);
      });
    }

    testWidgets('design badalte hi nav turant badalta hai', (tester) async {
      Widget app(NavDesign design) => ProviderScope(
        child: MaterialApp(
          theme: buildKadakTheme(
            ThemeStudioConfig(navDesign: design),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            bottomNavigationBar: KadakBottomNav(
              currentIndex: 2,
              onSelect: (_) {},
              destinations: fiveTabs,
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(NavDesign.gradientBold));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.bySemanticsLabel('Browser'), findsOneWidget);
      await tester.pumpWidget(app(NavDesign.tabIndicator));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.bySemanticsLabel('Browser'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Drawer', () {
    testWidgets('asal item hi hain, Security/Language/Pro nahi, founder tap', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      String? openedRoute;
      int? branch;
      await tester.pumpWidget(
        themed(
          KadakDrawer(
            currentBranch: KadakBranches.apps,
            activeDownloadCount: 3,
            onSelectBranch: (b) => branch = b,
            onOpenList: (_) {},
            onOpenRoute: (r) => openedRoute = r,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Rohit Saini'), findsWidgets);
      expect(find.text('Founder & Developer'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('All Apps'), findsOneWidget);
      expect(find.text('Downloads'), findsOneWidget);
      expect(find.text('Miku Browser'), findsOneWidget);
      expect(find.text('Phone Cleaner'), findsOneWidget);
      expect(find.text('Bookmarks'), findsOneWidget);
      expect(find.text('Security'), findsNothing);
      expect(find.text('Language'), findsNothing);
      expect(find.textContaining('Pro'), findsNothing);
      expect(find.textContaining('Premium'), findsNothing);
      // Downloads badge asal count.
      expect(find.text('3'), findsOneWidget);

      await tester.tap(find.text('Founder & Developer'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(openedRoute, '/credits');
      expect(branch, isNull);
    });
  });

  group('Home top + Categories smoke', () {
    testWidgets('320dp home top: logo, Hello, search, quick tile, overflow nahi',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(themed(const DiscoverScreen()));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Kadak Store'), findsOneWidget);
      expect(find.textContaining('Hello'), findsOneWidget);
      expect(find.textContaining('Search apps'), findsOneWidget);
      expect(find.text('All Apps'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Categories screen khaali catalog par bhi saaf render',
        (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(themed(const CategoriesScreen()));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Categories'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('Credits pages', () {
    testWidgets(
      'Credits & Developer: Rohit prominent, asal link, nakli version nahi',
      (tester) async {
        await tester.pumpWidget(themed(const CreditsDeveloperScreen()));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Rohit Saini'), findsWidgets);
        expect(find.text('Founder & Developer'), findsWidgets);
        expect(find.text('@techkadak'), findsOneWidget);
        await tester.drag(find.byType(ListView).first, const Offset(0, -900));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Made with ❤️ by Rohit Saini'), findsOneWidget);
        expect(find.textContaining('v1.0.0'), findsNothing);
        expect(AppConfig.youtubeUrl, 'https://www.youtube.com/@techkadak');
        expect(AppConfig.instagramUrl, 'https://www.instagram.com/techkadak');
        expect(AppConfig.telegramUrl, 'https://t.me/techkadak');
      },
    );

    testWidgets('App About & Credits: sirf confirm row banti hai', (
      tester,
    ) async {
      final full = makeApp(
        packageName: 'com.alpha',
        latestVersion: '2.1.0',
        license: 'GPL-3.0',
        developerName: 'Alpha Team',
        apkSizeBytes: 12 * 1024 * 1024,
        repoUrl: 'https://github.com/alpha/alpha',
        sourceType: 'github',
      );
      await tester.pumpWidget(themed(AppAboutCreditsScreen(app: full)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('com.alpha'), findsOneWidget);
      expect(find.text('v2.1.0'), findsOneWidget);
      expect(find.text('GPL-3.0'), findsWidgets);
      expect(find.text('Alpha Team'), findsWidgets);

      final sparse = makeApp(id: 'sparse', name: 'Sparse');
      await tester.pumpWidget(themed(AppAboutCreditsScreen(app: sparse)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Package'), findsNothing);
      expect(find.text('License'), findsNothing);
      expect(find.text('Version'), findsNothing);
      expect(find.textContaining('open source hai'), findsNothing);
    });
  });
}
