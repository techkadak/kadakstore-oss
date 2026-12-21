// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/logic/catalog_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/app_card.dart';
import 'package:kadakstore_oss/core/widgets/crown_badge.dart';
import 'package:kadakstore_oss/features/discover/home_sections.dart';

StoreApp makeApp({
  String id = 'owner-app',
  String fullName = 'Owner/App',
  String name = 'App',
  String category = 'utilities',
  int stars = 0,
  double avgRating = 0,
  int reviewCount = 0,
  String? license,
  DateTime? releaseDate,
  DateTime? repoUpdatedAt,
  List<AppRelease> releases = const [],
  bool isDevPick = false,
  bool isHiddenGem = false,
}) => StoreApp(
  id: id,
  githubOwner: 'Owner',
  githubRepo: 'App',
  fullName: fullName,
  name: name,
  tagline: 'tagline',
  description: 'desc',
  category: category,
  developerName: 'Owner',
  developerUrl: '',
  repoUrl: 'https://github.com/$fullName',
  stars: stars,
  avgRating: avgRating,
  reviewCount: reviewCount,
  license: license,
  releaseDate: releaseDate,
  repoUpdatedAt: repoUpdatedAt,
  releases: releases,
  isDevPick: isDevPick,
  isHiddenGem: isHiddenGem,
);

Widget themed(Widget child) => MaterialApp(
  theme: buildKadakTheme(
    const ThemeStudioConfig(),
    platformBrightness: Brightness.dark,
  ),
  home: Scaffold(body: child),
);

void main() {
  final now = DateTime(2026, 12, 19, 10, 30);

  group('crown logic (isNewToday)', () {
    test('releaseDate today is crowned, yesterday/tomorrow/null are not', () {
      expect(
        isNewToday(
          makeApp(releaseDate: DateTime(2026, 12, 19, 0, 1)),
          now: now,
        ),
        isTrue,
      );
      expect(
        isNewToday(
          makeApp(releaseDate: DateTime(2026, 12, 19, 23, 59)),
          now: now,
        ),
        isTrue,
      );
      expect(
        isNewToday(
          makeApp(releaseDate: DateTime(2026, 12, 18, 23, 59)),
          now: now,
        ),
        isFalse,
      );
      expect(
        isNewToday(
          makeApp(releaseDate: DateTime(2026, 12, 20, 0, 1)),
          now: now,
        ),
        isFalse,
      );
      expect(isNewToday(makeApp(), now: now), isFalse);
    });

    test(
      'newest release publishedAt today crowns even if releaseDate is old',
      () {
        final app = makeApp(
          releaseDate: DateTime(2026, 11, 1),
          releases: [
            AppRelease(
              tagName: 'v2',
              versionName: '2.0',
              releaseNotes: '',
              publishedAt: DateTime(2026, 12, 19, 8),
            ),
          ],
        );
        expect(isNewToday(app, now: now), isTrue);
      },
    );

    test('repoUpdatedAt today alone does NOT crown an old app', () {
      final app = makeApp(
        releaseDate: DateTime(2026, 10, 1),
        repoUpdatedAt: DateTime(2026, 12, 19, 9),
      );
      expect(isNewToday(app, now: now), isFalse);
    });

    test('todaysNewApps filters and sorts freshest first', () {
      final apps = [
        makeApp(
          id: 'a',
          fullName: 'O/A',
          name: 'A',
          releaseDate: DateTime(2026, 12, 19, 6),
        ),
        makeApp(
          id: 'b',
          fullName: 'O/B',
          name: 'B',
          releaseDate: DateTime(2026, 12, 18),
        ),
        makeApp(
          id: 'c',
          fullName: 'O/C',
          name: 'C',
          releaseDate: DateTime(2026, 12, 19, 9),
        ),
      ];
      expect(todaysNewApps(apps, now: now).map((a) => a.name), ['C', 'A']);
    });
  });

  group('duplicate prevention', () {
    test('same repo under different ids/casing collapses, later wins', () {
      final seed = makeApp(id: 'owner-app', fullName: 'Owner/App', stars: 10);
      final fresh = makeApp(
        id: 'backend-123',
        fullName: 'owner/app',
        stars: 99,
      );
      final other = makeApp(id: 'x-y', fullName: 'X/Y', name: 'Y');
      final merged = dedupeCatalogApps([
        [seed, other],
        [fresh],
      ]);
      expect(merged.length, 2);
      expect(
        merged.firstWhere((a) => a.fullName.toLowerCase() == 'owner/app').stars,
        99,
      );
    });

    test('empty fullName falls back to id identity', () {
      final a = makeApp(id: 'same', fullName: '');
      final b = makeApp(id: 'SAME', fullName: '');
      expect(
        dedupeCatalogApps([
          [a],
          [b],
        ]).length,
        1,
      );
    });
  });

  group('library sorting + counts + sections', () {
    final apps = [
      makeApp(
        id: 'b',
        fullName: 'O/B',
        name: 'beta',
        stars: 50,
        avgRating: 4.5,
        reviewCount: 2,
        releaseDate: DateTime(2026, 12, 10),
        category: 'media',
        license: 'MIT',
      ),
      makeApp(
        id: 'a',
        fullName: 'O/A',
        name: 'Alpha',
        stars: 500,
        avgRating: 4.5,
        reviewCount: 9,
        releaseDate: DateTime(2026, 12, 1),
        category: 'media',
      ),
      makeApp(
        id: 'c',
        fullName: 'O/C',
        name: 'Gamma',
        stars: 5,
        avgRating: 5,
        releaseDate: DateTime(2026, 12, 18),
        category: 'tools',
        license: 'GPL-3.0',
      ),
    ];

    test('A-Z, popularity, newest and rating orders', () {
      expect(sortCatalogApps(apps, CatalogSort.nameAZ).map((a) => a.name), [
        'Alpha',
        'beta',
        'Gamma',
      ]);
      expect(sortCatalogApps(apps, CatalogSort.popularity).first.name, 'Alpha');
      expect(sortCatalogApps(apps, CatalogSort.newest).first.name, 'Gamma');
      // Rating: 5.0 first; 4.5 tie broken by review count.
      expect(sortCatalogApps(apps, CatalogSort.rating).map((a) => a.name), [
        'Gamma',
        'Alpha',
        'beta',
      ]);
    });

    test('category counts are real tallies', () {
      expect(categoryCounts(apps), {'media': 2, 'tools': 1});
    });

    test('open source collection only includes licensed apps, by stars', () {
      expect(openSourceCollection(apps).map((a) => a.name), ['beta', 'Gamma']);
      expect(openSourceCollection([makeApp()]), isEmpty);
    });

    test('recommended merges dev picks + hidden gems without duplicates', () {
      final pick = makeApp(
        id: 'p',
        fullName: 'O/P',
        name: 'Pick',
        isDevPick: true,
      );
      final gem = makeApp(
        id: 'g',
        fullName: 'O/G',
        name: 'Gem',
        isHiddenGem: true,
      );
      final feed = DiscoverFeed(devPicks: [pick], hiddenGems: [gem, pick]);
      expect(recommendedApps(feed).map((a) => a.name), ['Pick', 'Gem']);
      expect(recommendedApps(const DiscoverFeed()), isEmpty);
    });
  });

  group('crown UI', () {
    testWidgets('AppCard shows crown badge only for apps added today', (
      tester,
    ) async {
      final today = DateTime.now();
      await tester.pumpWidget(
        themed(
          Column(
            children: [
              AppCard(
                app: makeApp(
                  id: 'new',
                  fullName: 'O/New',
                  name: 'FreshApp',
                  releaseDate: today,
                ),
                onTap: () {},
              ),
              AppCard(
                app: makeApp(
                  id: 'old',
                  fullName: 'O/Old',
                  name: 'OldApp',
                  releaseDate: today.subtract(const Duration(days: 30)),
                ),
                onTap: () {},
              ),
            ],
          ),
        ),
      );
      expect(find.text('NEW TODAY'), findsOneWidget);
      expect(find.byType(NewTodayBadge), findsOneWidget);
      expect(find.byType(CrownIcon), findsOneWidget);
    });

    testWidgets('DailyNewAppsHero shows pick label, real count and Explore', (
      tester,
    ) async {
      var explored = false;
      await tester.pumpWidget(
        ProviderScope(
          child: themed(
            DailyNewAppsHero(
              newTodayCount: 7,
              onExplore: () => explored = true,
            ),
          ),
        ),
      );
      expect(find.text("TODAY'S PICK"), findsOneWidget);
      expect(find.bySemanticsLabel('Daily New Apps'), findsOneWidget);
      expect(find.textContaining('7 new apps added today'), findsOneWidget);
      expect(find.byType(AnimatedCrown), findsOneWidget);
      await tester.tap(find.text('Explore'));
      expect(explored, isTrue);
      // AnimatedCrown repeats forever; dispose tree to end the test cleanly.
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('HomeAppRail hides when empty, CategoriesGrid shows counts', (
      tester,
    ) async {
      await tester.pumpWidget(
        themed(
          HomeAppRail(
            title: 'Trending',
            apps: const [],
            favoriteIds: const {},
            installedPackages: const {},
            enableHaptics: false,
            onAppTap: (_) {},
          ),
        ),
      );
      expect(find.text('Trending'), findsNothing);

      await tester.pumpWidget(
        themed(
          CategoriesGrid(
            categories: const [
              AppCategory(slug: 'media', name: 'Media', iconKey: 'music_note'),
              AppCategory(
                slug: 'tools',
                name: 'Tools',
                iconKey: 'build_circle',
              ),
            ],
            counts: const {'media': 12},
            onCategoryTap: (_) {},
          ),
        ),
      );
      expect(find.text('Media'), findsOneWidget);
      expect(find.text('12 apps'), findsOneWidget);
      expect(find.text('0 apps'), findsOneWidget);
    });
  });
}
