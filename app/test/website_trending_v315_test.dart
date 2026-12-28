// v3.15.0 — website connect + daily trending crown + icon
// fallback chain + uniform categories + opening sequence.
//
// Website catalog.json (techkadak.co.in) pehle, phir repo CDN/raw;
// trendingTop3 aaj ka ho toh Today podium wahi, warna purani
// ranking; icon chain mein letter aakhri; categories har card
// same size; opening mein icon reveal ke baad hold, gayab nahi.
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kadakstore_oss/core/config/app_config.dart';
import 'package:kadakstore_oss/core/logic/app_catalog_logic.dart';
import 'package:kadakstore_oss/core/logic/app_icon_logic.dart';
import 'package:kadakstore_oss/core/logic/download_resolve_logic.dart';
import 'package:kadakstore_oss/core/logic/featured_logic.dart';
import 'package:kadakstore_oss/core/network/catalog_download_resolver.dart';
import 'package:kadakstore_oss/core/network/github_api_service.dart';
import 'package:kadakstore_oss/core/widgets/featured_app_card.dart';
import 'package:kadakstore_oss/core/widgets/kadak_card_fx.dart';
import 'package:kadakstore_oss/core/logic/top_apps_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/network/app_catalog_service.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/app_icon_avatar.dart';
import 'package:kadakstore_oss/features/discover/home_sections.dart';
import 'package:kadakstore_oss/features/discover/top_apps_arena.dart';
import 'package:kadakstore_oss/features/splash_onboarding/splash_onboarding_screen.dart';
import 'package:kadakstore_oss/features/splash_onboarding/winter_opening.dart';

StoreApp makeApp(
  String id, {
  int stars = 0,
  String? iconUrl,
  String? packageName,
  String fullName = '',
  String? developerAvatarUrl,
}) {
  return StoreApp(
    id: id,
    githubOwner: fullName.contains('/') ? fullName.split('/').first : '',
    githubRepo: fullName.contains('/') ? fullName.split('/').last : '',
    fullName: fullName,
    packageName: packageName,
    name: 'App $id',
    tagline: '',
    description: '',
    category: 'tools',
    categoryLabel: 'Tools',
    developerName: 'Dev',
    developerUrl: '',
    developerAvatarUrl: developerAvatarUrl,
    iconUrl: iconUrl,
    repoUrl: fullName.isEmpty ? '' : 'https://github.com/$fullName',
    stars: stars,
  );
}

String catalogJson({
  required List<Map<String, dynamic>> apps,
  Object? trendingTop3,
  String? trendingDate,
  String generatedAt = '2026-12-28T04:25:32.000Z',
}) => jsonEncode({
  'generatedAt': generatedAt,
  'totalApps': apps.length,
  'latestPost': {'apps': <String>[]},
  'trendingTop3': ?trendingTop3,
  'trendingDate': ?trendingDate,
  'apps': apps,
});

Map<String, dynamic> entry(
  String slug, {
  String link = '',
  String? source,
  String? apkUrl,
}) => {
  'slug': slug,
  'name': 'App $slug',
  'category': 'Tools',
  'tag': 'tag $slug',
  'description': 'desc $slug',
  'link': link,
  'iconUrl': 'https://example.com/$slug.png',
  'limit': 'limit',
  'emoji': '🧰',
  'dateAdded': '2026-12-28',
  'trending': false,
  'guide': ['guide'],
  'source': ?source,
  if (apkUrl != null) ...{
    'apkUrl': apkUrl,
    'apkFileName': '$slug.apk',
    'apkSizeBytes': 1234,
    'latestVersion': '1.0.0',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('website connect (fetch order)', () {
    test('website catalog URL pehle, phir CDN, phir raw', () {
      expect(AppConfig.appCatalogUrls, [
        'https://techkadak.co.in/catalog.json',
        AppConfig.appCatalogCdnUrl,
        AppConfig.appCatalogRawUrl,
      ]);
    });

    test('website format parse: trendingTop3 rank order + date', () {
      final data = parseAppCatalog(
        catalogJson(
          apps: [entry('a'), entry('b'), entry('c'), entry('d')],
          trendingTop3: [
            {'rank': 2, 'slug': 'b', 'name': 'App b'},
            {'rank': 1, 'slug': 'a', 'name': 'App a'},
            {'rank': 3, 'slug': 'c', 'name': 'App c'},
          ],
          trendingDate: '2026-12-28',
        ),
      );
      expect(data.trendingTop3Slugs, ['a', 'b', 'c']);
      expect(data.trendingDate, '2026-12-28');
      expect(data.apps.length, 4);
    });

    test('trendingTop3 galat shape: crash nahi, khaali/dedupe', () {
      expect(parseTrendingTop3Slugs(null), isEmpty);
      expect(parseTrendingTop3Slugs('nope'), isEmpty);
      expect(
        parseTrendingTop3Slugs([
          42,
          {'name': 'x'},
        ]),
        isEmpty,
      );
      expect(parseTrendingTop3Slugs(['a', 'a', 'b', 'c', 'd']), [
        'a',
        'b',
        'c',
      ]);
      final noField = parseAppCatalog(catalogJson(apps: [entry('a')]));
      expect(noField.trendingTop3Slugs, isEmpty);
      expect(noField.trendingDate, isNull);
    });

    test('website entry bina repo/package: link se asal pehchan', () {
      final data = parseAppCatalog(
        catalogJson(
          apps: [
            entry(
              'gh',
              link: 'https://github.com/owner/repo/releases',
              source: 'github',
            ),
            entry(
              'fd',
              link: 'https://f-droid.org/packages/com.example.fd/',
              source: 'fdroid',
            ),
            entry(
              'pl',
              link:
                  'https://play.google.com/store/apps/details?id=com.example.pl',
              source: 'play',
            ),
          ],
        ),
      );
      final gh = data.apps.firstWhere((a) => a.id == 'gh');
      expect(gh.fullName, 'owner/repo');
      expect(gh.downloadAvailable, isFalse); // apkUrl nahi = nakli nahi
      expect(
        data.apps.firstWhere((a) => a.id == 'fd').packageName,
        'com.example.fd',
      );
      expect(
        data.apps.firstWhere((a) => a.id == 'pl').packageName,
        'com.example.pl',
      );
    });

    test('merge: website list/crown jeete, APK bundled se bhare', () {
      final website = parseAppCatalog(
        catalogJson(
          apps: [entry('a'), entry('b')],
          trendingTop3: [
            {'rank': 1, 'slug': 'a', 'name': 'App a'},
          ],
          trendingDate: '2026-12-28',
        ),
      );
      final bundled = parseAppCatalog(
        catalogJson(
          apps: [
            entry('a', apkUrl: 'https://example.com/a.apk'),
            entry('gone', apkUrl: 'https://example.com/gone.apk'),
          ],
          generatedAt: '2026-12-25T00:00:00.000Z',
        ),
      );
      final merged = AppCatalogService.mergeCatalogData(website, bundled);
      expect(merged.apps.map((a) => a.id), ['a', 'b']); // gone wapas nahi
      final a = merged.apps.firstWhere((x) => x.id == 'a');
      expect(a.downloadAvailable, isTrue);
      expect(a.apkDownloadUrl, 'https://example.com/a.apk');
      expect(merged.trendingTop3Slugs, ['a']);
      expect(merged.trendingDate, '2026-12-28');
    });
  });

  group('daily trending crown (podium)', () {
    final apps = [
      makeApp('big', stars: 90000),
      makeApp('mid', stars: 5000),
      makeApp('small', stars: 10),
      makeApp('tiny', stars: 1),
      makeApp('zero'),
    ];
    final now = DateTime(2026, 12, 28, 10);

    test('aaj ka trendingTop3 hi podium, usi order mein, sach label', () {
      final ranked = rankTopApps(
        apps: apps,
        window: TopAppsWindow.today,
        now: now,
        trendingTop3Slugs: ['small', 'zero', 'mid'],
        trendingDate: '2026-12-28',
      );
      expect(ranked.take(3).map((r) => r.app.id), ['small', 'zero', 'mid']);
      expect(ranked.take(3).map((r) => r.rank), [1, 2, 3]);
      expect(ranked[0].metricLabel, 'Aaj ka trending #1');
      expect(ranked[1].metricLabel, 'Aaj ka trending #2');
      expect(ranked[2].metricLabel, 'Aaj ka trending #3');
      // Baaki ranks purani ranking se, podium wale dobara nahi.
      expect(ranked.skip(3).map((r) => r.rank), [4, 5]);
      expect(ranked.skip(3).map((r) => r.app.id).toSet(), {'big', 'tiny'});
      // Details badge bhi wahi rank jo podium par hai.
      expect(
        todaysWinnerRank(
          'zero',
          apps: apps,
          now: now,
          trendingTop3Slugs: ['small', 'zero', 'mid'],
          trendingDate: '2026-12-28',
        ),
        2,
      );
    });

    test('date badli toh naya top3; purana top3 aaj ka nahi banta', () {
      List<String> podium(DateTime day, List<String> top3, String date) =>
          rankTopApps(
            apps: apps,
            window: TopAppsWindow.today,
            now: day,
            trendingTop3Slugs: top3,
            trendingDate: date,
          ).take(3).map((r) => r.app.id).toList();

      final day1 = podium(DateTime(2026, 12, 28), [
        'small',
        'zero',
        'mid',
      ], '2026-12-28');
      final day2 = podium(DateTime(2026, 12, 29), [
        'tiny',
        'big',
        'zero',
      ], '2026-12-29');
      expect(day1, ['small', 'zero', 'mid']);
      expect(day2, ['tiny', 'big', 'zero']);
      expect(day1, isNot(day2));

      // Kal ka top3 aaj stale hai: "Aaj ka trending" jhooth nahi,
      // purani asal-signal ranking chalegi.
      final stale = rankTopApps(
        apps: apps,
        window: TopAppsWindow.today,
        now: DateTime(2026, 12, 29),
        trendingTop3Slugs: ['small', 'zero', 'mid'],
        trendingDate: '2026-12-28',
      );
      expect(
        stale.map((r) => r.metricLabel),
        isNot(contains('Aaj ka trending #1')),
      );
    });

    test('trendingTop3 na ho / slug missing / week window: purana', () {
      final plain = rankTopApps(
        apps: apps,
        window: TopAppsWindow.today,
        now: now,
      );
      final missing = rankTopApps(
        apps: apps,
        window: TopAppsWindow.today,
        now: now,
        trendingTop3Slugs: ['small', 'nahi-hai', 'mid'],
        trendingDate: '2026-12-28',
      );
      expect(
        missing.map((r) => r.app.id),
        plain.map((r) => r.app.id),
        reason: 'aadha podium nahi, poori purani ranking',
      );
      final week = rankTopApps(
        apps: apps,
        window: TopAppsWindow.week,
        now: now,
        trendingTop3Slugs: ['small', 'zero', 'mid'],
        trendingDate: '2026-12-28',
      );
      expect(
        week.map((r) => r.metricLabel),
        isNot(contains('Aaj ka trending #1')),
      );
      expect(isTrendingDateToday('2026-12-28', now), isTrue);
      expect(isTrendingDateToday('2026-12-28T09:00:00', now), isTrue);
      expect(isTrendingDateToday('kal', now), isFalse);
      expect(isTrendingDateToday(null, now), isFalse);
    });
  });

  group('icon fallback chain', () {
    test('snapshot app (iconUrl null): F-Droid + repo icon chain', () {
      final app = makeApp(
        'snap',
        packageName: 'com.example.snap',
        fullName: 'owner/snap',
      );
      final chain = appIconChain(app);
      expect(
        chain.first,
        'https://f-droid.org/repo/com.example.snap/en-US/icon.png',
      );
      expect(
        chain,
        contains(
          'https://raw.githubusercontent.com/owner/snap/HEAD/fastlane/metadata/android/en-US/images/icon.png',
        ),
      );
      expect(appIconFallbackUrls(app), chain);
    });

    test('catalog icon pehle, CDN mirror dusra, avatar kabhi nahi', () {
      final app = makeApp(
        'cat',
        iconUrl: 'https://raw.githubusercontent.com/owner/cat/main/icon.png',
        fullName: 'owner/cat',
      );
      final chain = appIconChain(app);
      expect(chain[0], contains('raw.githubusercontent.com'));
      expect(chain[1], 'https://cdn.jsdelivr.net/gh/owner/cat@main/icon.png');
      expect(appIconFallbackUrls(app), chain.sublist(1));

      final avatarOnly = makeApp(
        'av',
        iconUrl: 'https://avatars.githubusercontent.com/u/1',
        developerAvatarUrl: 'https://avatars.githubusercontent.com/u/1',
        fullName: 'owner/av',
      );
      expect(
        appIconChain(avatarOnly),
        isNot(contains('https://avatars.githubusercontent.com/u/1')),
      );
      expect(appIconChain(makeApp('none')), isEmpty);
    });

    Widget harness(Widget child) => MaterialApp(
      theme: buildKadakTheme(
        const ThemeStudioConfig(
          premiumColorTheme: PremiumColorTheme.winterWonderland,
        ),
        platformBrightness: Brightness.dark,
      ),
      home: Scaffold(body: Center(child: child)),
    );

    testWidgets('icon load ho toh letter placeholder nahi dikhta', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(
          AppIconAvatar(
            imageUrl: 'https://example.com/icon.png',
            fallbackUrls: const ['https://example.com/fallback.png'],
            name: 'BraveApp',
            imageBuilder: (url, onError) =>
                const Icon(Icons.apps, key: Key('real-icon')),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('real-icon')), findsOneWidget);
      expect(find.text('B'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SVG icon URL: SvgPicture path, fail par crash nahi', (
      tester,
    ) async {
      // VoiceBell/RimBoard jaise SVG icon (website par host hue):
      // chain .svg ko SvgPicture.network se kholti hai; test mein
      // network nahi hai toh error par agla source/letter, crash
      // bilkul nahi.
      await tester.pumpWidget(
        harness(
          const AppIconAvatar(
            imageUrl: 'https://techkadak.co.in/icons/voicebell.svg',
            fallbackUrls: ['https://example.com/fallback.png'],
            name: 'VoiceBell',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'pehla source fail toh dusra; sab fail toh letter, crash nahi',
      (tester) async {
        final tried = <String>[];
        await tester.pumpWidget(
          harness(
            AppIconAvatar(
              imageUrl: 'https://example.com/bad.png',
              fallbackUrls: const ['https://example.com/good.png'],
              name: 'BraveApp',
              imageBuilder: (url, onError) {
                tried.add(url);
                if (url.contains('bad')) {
                  // Asal CachedNetworkImage error ki tarah async fail.
                  Future.microtask(onError);
                  return const SizedBox.shrink();
                }
                return const Icon(Icons.apps, key: Key('real-icon'));
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(tried, [
          'https://example.com/bad.png',
          'https://example.com/good.png',
        ]);
        expect(find.byKey(const Key('real-icon')), findsOneWidget);
        expect(find.text('B'), findsNothing);

        // Sab fail: letter aakhri option, exception koi nahi.
        await tester.pumpWidget(
          harness(
            AppIconAvatar(
              imageUrl: 'https://example.com/bad.png',
              name: 'BraveApp',
              imageBuilder: (url, onError) {
                Future.microtask(onError);
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('B'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('uniform categories grid', () {
    final categories = [
      for (final (slug, name, icon) in [
        ('tools', 'Tools', 'build_circle'),
        ('productivity', 'Productivity', 'bolt'),
        ('ai', 'AI', 'auto_awesome'),
        ('customization', 'Customization', 'palette'),
        ('education', 'Education', 'school'),
        ('security', 'Security', 'shield'),
        ('photography', 'Photography', 'photo_camera'),
        ('music', 'Music', 'music_note'),
      ])
        AppCategory(slug: slug, name: name, iconKey: icon, description: ''),
    ];
    final counts = {for (final c in categories) c.slug: 42};

    for (final width in [360.0, 430.0]) {
      testWidgets('${width.toInt()}px: har card same size, overflow nahi', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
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
                child: CategoriesGrid(
                  categories: categories,
                  counts: counts,
                  onCategoryTap: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);

        final sizes = [
          for (final c in categories)
            tester.getSize(find.byKey(Key('category-card-${c.slug}'))),
        ];
        for (final size in sizes) {
          expect(size.width, closeTo(sizes.first.width, 0.5));
          expect(size.height, closeTo(sizes.first.height, 0.5));
        }
        // 2 column: pehle do card ek hi row (same top), teesra neeche.
        final tops = [
          for (final c in categories)
            tester.getTopLeft(find.byKey(Key('category-card-${c.slug}'))),
        ];
        expect(tops[0].dy, closeTo(tops[1].dy, 0.5));
        expect(tops[2].dy, greaterThan(tops[0].dy));
        expect(tops[0].dx, closeTo(tops[2].dx, 0.5));
        expect(find.text('Customization'), findsOneWidget);
        expect(find.text('42 apps'), findsWidgets);
      });
    }

    testWidgets('430px + 1.3 text scale: overflow nahi, size uniform', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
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
                child: CategoriesGrid(
                  categories: categories,
                  counts: counts,
                  onCategoryTap: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      final sizes = [
        for (final c in categories)
          tester.getSize(find.byKey(Key('category-card-${c.slug}'))),
      ];
      for (final size in sizes) {
        expect(size, sizes.first);
      }
    });
  });

  group('arena crown widget + opening sequence', () {
    testWidgets('360px arena: aaj ka trending podium label ke saath', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final today = DateTime.now();
      final date =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      final apps = [
        makeApp('big', stars: 90000),
        makeApp('small', stars: 10),
        makeApp('zero'),
        makeApp('mid', stars: 5000),
        makeApp('tiny', stars: 1),
      ];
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
                trendingTop3Slugs: const ['small', 'zero', 'mid'],
                trendingDate: date,
                favoriteIds: const {},
                installedIds: const {},
                onAppTap: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Aaj ka trending #1'), findsOneWidget);
      expect(find.text('Aaj ka trending #2'), findsOneWidget);
      expect(find.text('Aaj ka trending #3'), findsOneWidget);
      expect(find.text('App small'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('opening timing constants: 3.6s kul, hard cap 4s', () {
      expect(SplashScreen.winterIntroDuration.inMilliseconds, 3600);
      expect(SplashScreen.winterHardCap.inMilliseconds, 4000);
      expect(winterLogoRevealEndMs, lessThan(winterOpeningDurationMs));
      // Icon reveal ke baad kam se kam 1s hold milna chahiye.
      expect(
        winterOpeningDurationMs - winterLogoRevealEndMs,
        greaterThanOrEqualTo(1000),
      );
    });

    testWidgets('opening: barf pehle, icon reveal, phir hold (gayab nahi)', (
      tester,
    ) async {
      Future<double> logoOpacityAt(double tMs) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: WinterOpeningView(
                tMs: tMs,
                variant: WinterVariant.heavyFrost,
                balanced: false,
                staticFrame: false,
                tagline: 'tagline',
                waiting: false,
              ),
            ),
          ),
        );
        await tester.pump();
        final opacity = tester.widget<Opacity>(
          find
              .ancestor(
                of: find.byKey(const Key('winter-opening-logo')),
                matching: find.byType(Opacity),
              )
              .first,
        );
        return opacity.opacity;
      }

      // Barf wala hissa: icon abhi nahi aaya.
      expect(await logoOpacityAt(800), 0);
      // Reveal pura: icon poora visible.
      expect(await logoOpacityAt(winterLogoRevealEndMs), 1);
      // Hold ke aakhir tak icon waisa hi dikhta hai, gayab nahi.
      expect(await logoOpacityAt(3400), 1);
      expect(find.text('KADAK STORE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('card animation styles (7 selectable)', () {
    test('7 style, Hinglish naam, default Card Snow, persist roundtrip', () {
      expect(CardAnimationStyle.values.length, 7);
      expect(CardAnimationStyle.values.map((e) => e.label), [
        'Rainbow Border',
        'Card Snow',
        'Light Sweep',
        'Neon Glow',
        'Sparkle',
        'Gradient Wave',
        'Rainbow Snake',
      ]);
      const config = ThemeStudioConfig();
      expect(config.cardAnimationStyle, CardAnimationStyle.cardSnow);
      final chosen = config.copyWith(
        cardAnimationStyle: CardAnimationStyle.rainbowBorder,
      );
      final restored = ThemeStudioConfig.fromJson(chosen.toJson());
      expect(restored.cardAnimationStyle, CardAnimationStyle.rainbowBorder);
      final oldJson = config.toJson()..remove('cardAnimationStyle');
      expect(
        ThemeStudioConfig.fromJson(oldJson).cardAnimationStyle,
        CardAnimationStyle.cardSnow,
      );
    });

    Widget fxHarness(CardAnimationStyle style) => MaterialApp(
      theme: buildKadakTheme(
        ThemeStudioConfig(
          premiumColorTheme: PremiumColorTheme.winterWonderland,
          cardAnimationStyle: style,
        ),
        platformBrightness: Brightness.dark,
      ),
      home: const Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            height: 120,
            child: KadakCardFx(seed: 7, child: Card(child: Text('Card'))),
          ),
        ),
      ),
    );

    testWidgets('option badalne par card par effect badalta hai', (
      tester,
    ) async {
      for (final style in CardAnimationStyle.values) {
        await tester.pumpWidget(fxHarness(style));
        await tester.pump(const Duration(milliseconds: 120));
        expect(
          find.byKey(Key('card-fx-${style.name}')),
          findsOneWidget,
          reason: style.label,
        );
        expect(tester.takeException(), isNull, reason: style.label);
      }
    });

    testWidgets('reduced-motion: static frame, crash nahi', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpWidget(fxHarness(CardAnimationStyle.cardSnow));
      await tester.pump();
      expect(find.byKey(const Key('card-fx-cardSnow')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('featured + headline (catalog promo)', () {
    test('featured parse + untilDate expiry', () {
      final data = parseAppCatalog(
        jsonEncode({
          'generatedAt': '2026-12-28T00:00:00.000Z',
          'apps': [entry('a')],
          'featured': {
            'slug': 'a',
            'name': 'Sponsored App',
            'iconUrl': 'https://example.com/i.png',
            'link': 'https://play.google.com/store/apps/details?id=com.x',
            'tagline': 'Dhamaka app',
            'untilDate': '2027-01-04',
          },
          'headline': {
            'text': '🔥 Dhamaka headline',
            'untilDate': '2026-12-30',
          },
        }),
      );
      expect(data.featured?.name, 'Sponsored App');
      expect(data.headline?.text, contains('Dhamaka'));
      expect(isFeaturedActive(data.featured, DateTime(2027, 1, 4, 23)), isTrue);
      expect(isFeaturedActive(data.featured, DateTime(2027, 1, 5)), isFalse);
      expect(isHeadlineActive(data.headline, DateTime(2026, 12, 30)), isTrue);
      expect(isHeadlineActive(data.headline, DateTime(2026, 12, 31)), isFalse);
      final plain = parseAppCatalog(catalogJson(apps: [entry('a')]));
      expect(plain.featured, isNull);
      expect(plain.headline, isNull);
      expect(parseFeatured({'name': 'x'}), isNull);
      expect(parseFeatured('nope'), isNull);
    });

    test('headline string format + bina expiry + galat date', () {
      expect(parseHeadline('Seedhi headline')?.text, 'Seedhi headline');
      expect(isHeadlineActive(parseHeadline('x'), DateTime(2030)), isTrue);
      expect(
        isHeadlineActive(
          const CatalogHeadline(text: 'x', untilDate: 'kal'),
          DateTime(2026, 12, 28),
        ),
        isFalse,
      );
      expect(untilDateForDays(DateTime(2026, 12, 28), 7), '2027-01-03');
      expect(untilDateForDays(DateTime(2026, 12, 28), 1), '2026-12-28');
    });

    test('admin link parse: github / play / web', () {
      final gh = parseAdminLink('https://github.com/owner/cool-app/releases');
      expect(gh.kind, 'github');
      expect(gh.repo, 'owner/cool-app');
      expect(gh.nameGuess, 'Cool App');
      final play = parseAdminLink(
        'https://play.google.com/store/apps/details?id=com.example.coolapp',
      );
      expect(play.kind, 'play');
      expect(play.packageName, 'com.example.coolapp');
      final web = parseAdminLink('https://www.example.com/app');
      expect(web.kind, 'web');
    });

    test('og scrape parse: title/image/description + relative icon', () {
      const html =
          '<html><head>'
          '<meta property="og:title" content="Cool App - Apps on Google Play">'
          '<meta property="og:image" content="/icon.png">'
          '<meta property="og:description" content="Dhamaka &amp; free app">'
          '</head></html>';
      final og = parseOpenGraph(html, baseUrl: 'https://example.com/app');
      expect(og.title, contains('Cool App'));
      expect(og.imageUrl, 'https://example.com/icon.png');
      expect(og.description, 'Dhamaka & free app');
      expect(parseOpenGraph('<html></html>').title, isNull);
    });

    test('export format catalog jaisa hi (roundtrip)', () {
      const featured = FeaturedApp(
        slug: 'cool',
        name: 'Cool App',
        link: 'https://example.com',
        untilDate: '2027-01-03',
      );
      const headline = CatalogHeadline(
        text: 'Headline',
        untilDate: '2026-12-30',
      );
      final decoded =
          jsonDecode(
                promoCatalogExportJson(featured: featured, headline: headline),
              )
              as Map<String, dynamic>;
      expect(parseFeatured(decoded['featured'])?.name, 'Cool App');
      expect(parseHeadline(decoded['headline'])?.text, 'Headline');
    });

    testWidgets('featured card: crown label + naam/tagline, 360px saaf', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(
              premiumColorTheme: PremiumColorTheme.winterWonderland,
            ),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: FeaturedAppCard(
                featured: const FeaturedApp(
                  name: 'Sponsored App',
                  link: 'https://example.com',
                  tagline: 'Dhamaka tagline yahan',
                  untilDate: '2027-01-03',
                ),
                onTap: () => tapped = true,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Featured'), findsOneWidget);
      expect(find.text('Sponsored App'), findsOneWidget);
      expect(find.text('Dhamaka tagline yahan'), findsOneWidget);
      await tester.tap(find.text('Sponsored App'), warnIfMissed: false);
      await tester.pump();
      expect(tapped, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('in-app download resolve (catalog)', () {
    StoreApp catalogApp({
      String source = 'github',
      String fullName = 'owner/repo',
      String? packageName,
      bool download = false,
    }) => StoreApp(
      id: 'cat-1',
      githubOwner: fullName.isEmpty ? '' : fullName.split('/').first,
      githubRepo: fullName.contains('/') ? fullName.split('/')[1] : '',
      fullName: fullName,
      packageName: packageName,
      name: 'Catalog App',
      tagline: 'Tagline',
      description: 'Desc',
      developerUrl: '',
      repoUrl: fullName.isEmpty ? '' : 'https://github.com/$fullName',
      category: 'Tools',
      developerName: 'Dev',
      sourceType: source,
      officialUrl: 'https://example.com/app',
      apkDownloadUrl: download ? 'https://example.com/app.apk' : null,
      downloadAvailable: download,
    );

    test('classify: github/fdroid resolvable, play/web official only', () {
      expect(
        classifyCatalogDownload(catalogApp(download: true)),
        CatalogDownloadKind.inApp,
      );
      expect(
        classifyCatalogDownload(catalogApp()),
        CatalogDownloadKind.resolvableGithub,
      );
      expect(
        classifyCatalogDownload(
          catalogApp(
            source: 'fdroid',
            fullName: '',
            packageName: 'org.example.app',
          ),
        ),
        CatalogDownloadKind.resolvableFdroid,
      );
      expect(
        classifyCatalogDownload(catalogApp(source: 'play', fullName: '')),
        CatalogDownloadKind.officialLinkOnly,
      );
      expect(
        classifyCatalogDownload(catalogApp(source: 'web', fullName: '')),
        CatalogDownloadKind.officialLinkOnly,
      );
    });

    test('button label sach wala: resolving/download/official', () {
      expect(catalogDownloadButtonLabel(catalogApp()), 'Download APK');
      expect(
        catalogDownloadButtonLabel(catalogApp(), resolving: true),
        'APK Dhoondh Rahe Hain…',
      );
      expect(
        catalogDownloadButtonLabel(catalogApp(), resolveFailed: true),
        'GitHub Releases se Download',
      );
      expect(
        catalogDownloadButtonLabel(catalogApp(source: 'web', fullName: '')),
        'Official Page se Download',
      );
      expect(
        catalogDownloadButtonLabel(catalogApp(source: 'play', fullName: '')),
        'Get on Play Store',
      );
    });

    test('fdroid package parse: suggested version ka APK', () {
      final info = parseFdroidPackage({
        'suggestedVersionCode': 20,
        'packages': [
          {
            'versionName': '1.0',
            'versionCode': 10,
            'apkName': 'org.example.app_10.apk',
            'size': 100,
            'hash': 'a' * 64,
          },
          {
            'versionName': '2.0',
            'versionCode': 20,
            'apkName': 'org.example.app_20.apk',
            'size': 200,
            'hash': 'b' * 64,
          },
        ],
      });
      expect(info, isNotNull);
      expect(info!.apkUrl, 'https://f-droid.org/repo/org.example.app_20.apk');
      expect(info.versionName, '2.0');
      expect(info.sizeBytes, 200);
      expect(parseFdroidPackage({'packages': []}), isNull);
      expect(parseFdroidPackage(null), isNull);
    });

    test('github catalog app resolve hokar downloadAvailable banta hai',
        () async {
      final resolver = CatalogDownloadResolver(_FakeGithubResolve());
      final resolved = await resolver.resolve(catalogApp());
      expect(resolved, isNotNull);
      expect(resolved!.downloadAvailable, isTrue);
      expect(
        resolved.apkDownloadUrl,
        'https://github.com/owner/repo/releases/download/v2.0.0/app.apk',
      );
      expect(resolved.name, 'Catalog App');
      expect(resolved.sourceType, 'github');
    });

    test('play/web app resolve nahi hota, null (official link raasta)',
        () async {
      final resolver = CatalogDownloadResolver(_FakeGithubResolve());
      expect(
        await resolver.resolve(catalogApp(source: 'play', fullName: '')),
        isNull,
      );
      expect(
        await resolver.resolve(catalogApp(source: 'web', fullName: '')),
        isNull,
      );
    });

    test('download state logic: progress sahi rakhta hai', () {
      final task = DownloadTaskItem(
        id: 't1',
        appId: 'cat-1',
        appName: 'Catalog App',
        version: '2.0.0',
        downloadUrl: 'https://example.com/app.apk',
        fileName: 'app.apk',
        localPath: '/tmp/app.apk',
        totalBytes: 1000,
        downloadedBytes: 250,
        status: DownloadStatus.downloading,
        updatedAt: DateTime(2026, 12, 28),
      );
      expect(task.progress, closeTo(0.25, 0.001));
      final done = task.copyWith(
        downloadedBytes: 1000,
        status: DownloadStatus.completed,
      );
      expect(done.progress, 1.0);
      expect(done.status, DownloadStatus.completed);
    });
  });
}

// v3.15.0 in-app download resolve (Rohit clarification)
class _FakeGithubResolve extends GitHubApiService {
  _FakeGithubResolve() : super(readPat: () async => null);

  @override
  Future<StoreApp?> refreshAppLatestRelease(StoreApp app) async {
    return app.copyWith(
      latestVersion: '2.0.0',
      apkDownloadUrl:
          'https://github.com/${app.fullName}/releases/download/v2.0.0/app.apk',
      apkFileName: 'app.apk',
      apkSizeBytes: 1234567,
      downloadAvailable: true,
    );
  }
}
