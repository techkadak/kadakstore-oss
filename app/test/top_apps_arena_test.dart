// v3.10.0 Award Arena: automatic ranking (real signals + date-seed
// rotation), fake counts kabhi nahi, 360px par overflow nahi.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kadakstore_oss/core/logic/top_apps_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/discover/top_apps_arena.dart';

StoreApp makeApp(
  String id, {
  int stars = 0,
  bool featured = false,
  DateTime? dateAdded,
  String category = 'Tools',
}) {
  return StoreApp(
    id: id,
    githubOwner: 'owner',
    githubRepo: id,
    fullName: 'owner/$id',
    name: 'App $id',
    tagline: '',
    description: '',
    category: category,
    developerName: 'Dev',
    developerUrl: '',
    repoUrl: 'https://github.com/owner/$id',
    stars: stars,
    isFeatured: featured,
    dateAdded: dateAdded,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Automatic ranking', () {
    test('asal signals jeette hain: stars + featured + trending', () {
      final apps = [
        makeApp('small', stars: 10),
        makeApp('big', stars: 50000),
        makeApp('feat', stars: 100, featured: true),
      ];
      final ranked = rankTopApps(
        apps: apps,
        window: TopAppsWindow.allTime,
        now: DateTime(2026, 12, 26),
        trendingIds: ['feat'],
      );
      expect(ranked.first.app.id, 'big');
      expect(ranked.map((r) => r.rank), [1, 2, 3]);
      expect(ranked.first.metricLabel, contains('GitHub stars'));
      expect(ranked.first.metricLabel, isNot(contains('download')));
    });

    test('same date = same ranking (deterministic snapshot)', () {
      final apps = [for (var i = 0; i < 12; i++) makeApp('a$i', stars: 100)];
      List<String> ids(DateTime d) => rankTopApps(
        apps: apps,
        window: TopAppsWindow.today,
        now: d,
      ).map((r) => r.app.id).toList();
      expect(ids(DateTime(2026, 12, 26, 9)), ids(DateTime(2026, 12, 26, 23)));
    });

    test('date badli toh ranking khud rotate hoti hai', () {
      // Barabar signals wale contenders: date-seed jitter hi order
      // tay karta hai, isliye alag din alag top aana chahiye.
      final apps = [for (var i = 0; i < 12; i++) makeApp('a$i', stars: 100)];
      final orders = <String>{};
      for (var day = 1; day <= 14; day++) {
        final ranked = rankTopApps(
          apps: apps,
          window: TopAppsWindow.today,
          now: DateTime(2026, 12, day),
        );
        orders.add(ranked.take(3).map((r) => r.app.id).join(','));
      }
      expect(
        orders.length,
        greaterThan(3),
        reason: '14 din mein top-3 rotate hona chahiye: $orders',
      );
    });

    test('week/month seed window ke andar stable, bahar badalta hai', () {
      expect(
        topAppsSeedFor(TopAppsWindow.week, DateTime(2026, 12, 21)), // Mon
        topAppsSeedFor(TopAppsWindow.week, DateTime(2026, 12, 27)), // Sun
      );
      expect(
        topAppsSeedFor(TopAppsWindow.week, DateTime(2026, 12, 27)),
        isNot(topAppsSeedFor(TopAppsWindow.week, DateTime(2026, 12, 28))),
      );
      expect(
        topAppsSeedFor(TopAppsWindow.month, DateTime(2026, 12, 1)),
        topAppsSeedFor(TopAppsWindow.month, DateTime(2026, 12, 31)),
      );
      expect(
        topAppsSeedFor(TopAppsWindow.allTime, DateTime(2026, 1, 1)),
        topAppsSeedFor(TopAppsWindow.allTime, DateTime(2027, 6, 1)),
      );
    });

    test('aaj add hua app Today mein upar, label sach', () {
      final now = DateTime(2026, 12, 26, 12);
      final apps = [
        makeApp('old', stars: 500),
        makeApp('fresh', stars: 0, dateAdded: DateTime(2026, 12, 26, 8)),
      ];
      final ranked = rankTopApps(
        apps: apps,
        window: TopAppsWindow.today,
        now: now,
      );
      final fresh = ranked.firstWhere((r) => r.app.id == 'fresh');
      expect(fresh.metricLabel, 'Aaj add hua');
      expect(todaysWinnerRank('fresh', apps: apps, now: now), isNotNull);
      expect(todaysWinnerRank('missing', apps: apps, now: now), isNull);
    });

    // CODEX QA v3.10.0 regression: badge ranking arena ke saare
    // signals (installed +6 samet) par honi chahiye, warna podium
    // aur details badge alag rank dikhate.
    test('winner badge rank arena rank se hamesha match karta hai', () {
      final apps = [
        makeApp('a', stars: 100000),
        makeApp('b', stars: 90000),
        makeApp('c', stars: 1000),
        makeApp('mine', stars: 800),
        makeApp('d', stars: 700),
      ];
      var flipSeen = false;
      for (var day = 1; day <= 60; day++) {
        final now = DateTime(2026, 1, day);
        final arena = rankTopApps(
          apps: apps,
          window: TopAppsWindow.today,
          now: now,
          installedIds: {'mine'},
        );
        final arenaRank = arena
            .where((r) => r.app.id == 'mine')
            .map((r) => r.rank)
            .firstOrNull;
        final badge = todaysWinnerRank(
          'mine',
          apps: apps,
          now: now,
          installedIds: {'mine'},
        );
        expect(
          badge,
          arenaRank != null && arenaRank <= 3 ? arenaRank : null,
          reason: 'day=$day arena=$arenaRank badge=$badge',
        );
        // Bina installed signal ke kabhi na kabhi rank badalna
        // chahiye — warna test kuch saabit hi nahi karta.
        if (todaysWinnerRank('mine', apps: apps, now: now) != badge) {
          flipSeen = true;
        }
      }
      expect(flipSeen, isTrue, reason: 'installed signal kabhi flip nahi hua');
    });
  });

  group('Arena widget', () {
    testWidgets('360px par podium + list bina overflow, tap kaam karta hai', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final apps = [
        for (var i = 0; i < 10; i++) makeApp('app$i', stars: 10000 - i * 900),
      ];
      StoreApp? tapped;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(
              premiumColorTheme: PremiumColorTheme.winterWonderland,
            ),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: TopAppsArena(
                apps: apps,
                trendingIds: const [],
                dailyRadarIds: const [],
                favoriteIds: const {},
                installedIds: const {},
                onAppTap: (a) => tapped = a,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text("Today's Top Apps"), findsOneWidget);
      expect(find.text('#1'), findsOneWidget);
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('#3'), findsOneWidget);
      expect(find.text('Top Apps of the Week'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Award animation khatm hone do, phir #1 par tap.
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('#1'));
      expect(tapped, isNotNull);
      expect(tester.takeException(), isNull);
    });

    // CODEX QA: 430px + lambe naam + 1.3 text scale bhi saaf.
    testWidgets('430px lambe naam + bada text overflow nahi', (tester) async {
      tester.view.physicalSize = const Size(430, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final apps = [
        for (var i = 0; i < 10; i++)
          StoreApp(
            id: 'app$i',
            githubOwner: 'owner',
            githubRepo: 'app$i',
            fullName: 'owner/app$i',
            name: 'Bahut Lamba App Naam Number $i Extra Long',
            tagline: '',
            description: '',
            category: 'Very Long Category Name Here',
            developerName: 'Dev',
            developerUrl: '',
            repoUrl: 'https://github.com/owner/app$i',
            stars: 100000 - i * 9000,
          ),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(
              premiumColorTheme: PremiumColorTheme.winterWonderland,
            ),
            platformBrightness: Brightness.dark,
          ),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: TopAppsArena(
                  apps: apps,
                  trendingIds: const [],
                  dailyRadarIds: const [],
                  favoriteIds: const {},
                  installedIds: const {},
                  onAppTap: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });
  });
}
