// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/kadak_responsive_grid.dart';
import 'package:kadakstore_oss/core/widgets/kadak_shimmer.dart';
import 'package:kadakstore_oss/core/widgets/orbital_bookmarks_sheet.dart';

Widget _themed(Widget child, {bool disableAnimations = false, double textScale = 1}) {
  const cfg = ThemeStudioConfig();
  return MaterialApp(
    theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
    home: MediaQuery(
      data: MediaQueryData(
        disableAnimations: disableAnimations,
        textScaler: TextScaler.linear(textScale),
      ),
      child: Scaffold(body: child),
    ),
  );
}

StoreApp _app(String id, {String? packageName, String? latestVersion}) {
  return StoreApp(
    id: id,
    githubOwner: 'owner',
    githubRepo: id,
    fullName: 'owner/$id',
    packageName: packageName,
    name: id,
    tagline: 'tagline',
    description: 'desc',
    category: 'tools',
    developerName: 'owner',
    developerUrl: 'https://github.com/owner',
    repoUrl: 'https://github.com/owner/$id',
    latestVersion: latestVersion,
    downloadAvailable: true,
  );
}

void main() {
  group('kadakGridColumns breakpoint logic', () {
    test('phone portrait gets 2 discover columns, landscape/tablet more', () {
      // Discover grid: maxCrossAxisExtent 210, spacing 10, 16dp padding.
      expect(kadakGridColumns(360 - 32, maxCrossAxisExtent: 210, crossAxisSpacing: 10), 2);
      expect(kadakGridColumns(320 - 32, maxCrossAxisExtent: 210, crossAxisSpacing: 10), 2);
      expect(kadakGridColumns(800 - 32, maxCrossAxisExtent: 210, crossAxisSpacing: 10), 4);
      expect(kadakGridColumns(1024 - 32, maxCrossAxisExtent: 210, crossAxisSpacing: 10), 5);
    });

    test('never below 1 column, degenerate widths are safe', () {
      expect(kadakGridColumns(100, maxCrossAxisExtent: 210), 1);
      expect(kadakGridColumns(0, maxCrossAxisExtent: 210), 1);
      expect(kadakGridColumns(double.infinity, maxCrossAxisExtent: 210), 1);
    });

    test('wide layout breakpoint for two-pane details', () {
      expect(kadakIsWideLayout(412), isFalse);
      expect(kadakIsWideLayout(759), isFalse);
      expect(kadakIsWideLayout(760), isTrue);
      expect(kadakIsWideLayout(1024), isTrue);
    });
  });

  group('text scaling helpers', () {
    test('grid tiles get taller as text grows, capped at 1.6x', () {
      final normal = kadakResponsiveGridDelegate(
        maxCrossAxisExtent: 210,
        childAspectRatio: 0.92,
      );
      final large = kadakResponsiveGridDelegate(
        maxCrossAxisExtent: 210,
        childAspectRatio: 0.92,
        textScale: 1.4,
      );
      final huge = kadakResponsiveGridDelegate(
        maxCrossAxisExtent: 210,
        childAspectRatio: 0.92,
        textScale: 3,
      );
      expect(normal.childAspectRatio, 0.92);
      expect(large.childAspectRatio, closeTo(0.92 / 1.4, 0.001));
      expect(huge.childAspectRatio, closeTo(0.92 / 1.6, 0.001));
    });

    test('chip rail height grows with text scale, capped', () {
      expect(kadakScaledRailHeight(40, const TextScaler.linear(1)), 40);
      expect(kadakScaledRailHeight(40, const TextScaler.linear(1.5)), 60);
      expect(kadakScaledRailHeight(40, const TextScaler.linear(3)), 72);
      // Shrinking text never shrinks the rail below its base height.
      expect(kadakScaledRailHeight(40, const TextScaler.linear(0.8)), 40);
    });
  });

  testWidgets('responsive grid reflows columns with available width', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<int> firstRowCount(double width) async {
      await tester.pumpWidget(
        _themed(
          Center(
            child: SizedBox(
              width: width,
              height: 600,
              child: GridView.builder(
                gridDelegate: kadakResponsiveGridDelegate(
                  maxCrossAxisExtent: 210,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.92,
                ),
                itemCount: 12,
                itemBuilder: (_, i) => Container(
                  key: ValueKey('tile-$i'),
                  color: Colors.blue,
                  child: Text('Tile $i'),
                ),
              ),
            ),
          ),
        ),
      );
      final firstY = tester.getTopLeft(find.byKey(const ValueKey('tile-0'))).dy;
      var count = 0;
      for (var i = 0; i < 12; i++) {
        final finder = find.byKey(ValueKey('tile-$i'));
        if (finder.evaluate().isEmpty) break;
        if ((tester.getTopLeft(finder).dy - firstY).abs() < 1) count++;
      }
      return count;
    }

    expect(await firstRowCount(328), 2); // 360dp phone minus padding
    expect(await firstRowCount(768), 4); // landscape phone
    expect(await firstRowCount(992), 5); // tablet
  });

  testWidgets('scaled chip rail does not clip at large text scale', (tester) async {
    await tester.pumpWidget(
      _themed(
        Builder(
          builder: (context) => SizedBox(
            height: kadakScaledRailHeight(40, MediaQuery.textScalerOf(context)),
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: const [
                ChoiceChip(label: Text('Recently Updated'), selected: true),
                ChoiceChip(label: Text('Hidden Gems'), selected: false),
              ],
            ),
          ),
        ),
        textScale: 2,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Recently Updated'), findsOneWidget);
  });

  group('CatalogState derived caches', () {
    test('allKnownApps is identity-stable across unrelated copyWith', () {
      final state = CatalogState(
        feed: DiscoverFeed(
          spotlight: [_app('a')],
          trending: [_app('a'), _app('b')],
        ),
      );
      final first = state.allKnownApps;
      expect(first.map((a) => a.id), ['a', 'b']); // deduped
      expect(identical(state.allKnownApps, first), isTrue);
      // Favorite/loading ticks keep the same cached list, so
      // .select((c) => c.allKnownApps) does not rebuild watchers.
      final ticked = state.copyWith(loading: false, favoriteIds: {'a'});
      expect(identical(ticked.allKnownApps, first), isTrue);
    });

    test('cache invalidates when feed or installed packages change', () {
      final state = CatalogState(
        feed: DiscoverFeed(
          spotlight: [_app('a', packageName: 'com.a', latestVersion: '2.0.0')],
        ),
        installedPackages: const {
          'com.a': InstalledPackageInfo(
            packageName: 'com.a',
            versionName: '1.0.0',
            versionCode: 1,
          ),
        },
      );
      expect(state.appsWithUpdates.map((a) => a.id), ['a']);
      final updates = state.appsWithUpdates;
      expect(identical(state.copyWith(refreshing: true).appsWithUpdates, updates), isTrue);

      final upgraded = state.copyWith(
        installedPackages: const {
          'com.a': InstalledPackageInfo(
            packageName: 'com.a',
            versionName: '2.0.0',
            versionCode: 2,
          ),
        },
      );
      expect(upgraded.appsWithUpdates, isEmpty);

      final newFeed = state.copyWith(feed: DiscoverFeed(spotlight: [_app('c')]));
      expect(newFeed.allKnownApps.map((a) => a.id), ['c']);
    });
  });

  testWidgets('shimmer is static under reduced motion', (tester) async {
    await tester.pumpWidget(
      _themed(
        const KadakShimmerBox(width: 120, height: 40),
        disableAnimations: true,
      ),
    );
    // No AnimatedBuilder driving a repeat() sweep.
    expect(
      find.descendant(
        of: find.byType(KadakShimmerBox),
        matching: find.byType(AnimatedBuilder),
      ),
      findsNothing,
    );
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('typewriter shows full line statically under reduced motion', (tester) async {
    await tester.pumpWidget(
      _themed(
        const TypewriterTagline(lines: ['Fresh drops today']),
        disableAnimations: true,
      ),
    );
    expect(find.text('Fresh drops today'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Fresh drops today'), findsOneWidget);
  });
}
