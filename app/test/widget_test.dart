// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/app_card.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';
import 'package:kadakstore_oss/features/auth/auth_screen.dart';
import 'package:kadakstore_oss/features/theme_studio/theme_studio_screen.dart';

void main() {
  testWidgets('ThemeStudioScreen displays all 12 presets and switches live', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final cfg = ref.watch(settingsProvider).theme.copyWith(fontFamily: FontFamilyChoice.system);
            return MaterialApp(
              theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
              home: const ThemeStudioScreen(),
            );
          },
        ),
      ),
    );

    expect(find.text('Theme Studio'), findsOneWidget);
    expect(find.text('Liquid Glass'), findsWidgets);
    expect(find.text('Cyberpunk'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Nothing OS Inspired'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Nothing OS Inspired'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nothing OS Inspired'));
    await tester.pumpAndSettle();

    expect(container.read(settingsProvider).theme.preset, ThemePresetId.nothingOs);
  });

  testWidgets('AppCard displays metadata and fires tap/favorite callbacks', (tester) async {
    var tapped = false;
    var favorited = false;
    const sample = StoreApp(
      id: 'imranr98-obtainium',
      githubOwner: 'ImranR98',
      githubRepo: 'Obtainium',
      fullName: 'ImranR98/Obtainium',
      name: 'Obtainium',
      tagline: 'Get Android app updates directly from source',
      description: 'Updater',
      category: 'tools',
      developerName: 'ImranR98',
      developerUrl: 'https://github.com/ImranR98',
      license: 'GPL-3.0',
      stars: 9500,
      repoUrl: 'https://github.com/ImranR98/Obtainium',
      latestVersion: '1.1.40',
      apkSizeBytes: 15 * 1024 * 1024,
      downloadAvailable: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildKadakTheme(
          const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
          platformBrightness: Brightness.dark,
        ),
        home: Scaffold(
          body: AppCard(
            app: sample,
            isFavorite: false,
            onTap: () => tapped = true,
            onFavoriteTap: () => favorited = true,
          ),
        ),
      ),
    );

    expect(find.text('Obtainium'), findsOneWidget);
    expect(find.text('GPL-3.0'), findsOneWidget);
    expect(find.text('APK'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bookmark_border_rounded));
    expect(favorited, isTrue);

    await tester.tap(find.text('Obtainium'));
    expect(tapped, isTrue);
  });

  testWidgets('KadakBottomNav renders all 4 tabs and active download badge', (tester) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKadakTheme(
          const ThemeStudioConfig(fontFamily: FontFamilyChoice.system, navBarStyle: NavBarStyle.neonRail),
          platformBrightness: Brightness.dark,
        ),
        home: Scaffold(
          bottomNavigationBar: KadakBottomNav(
            currentIndex: 0,
            onSelect: (i) => selected = i,
            destinations: const [
              KadakNavDestination(icon: Icons.explore_outlined, activeIcon: Icons.explore, label: 'Discover'),
              KadakNavDestination(icon: Icons.search, activeIcon: Icons.search, label: 'Search'),
              KadakNavDestination(icon: Icons.download, activeIcon: Icons.download_done, label: 'Downloads', badgeCount: 3),
              KadakNavDestination(icon: Icons.tune, activeIcon: Icons.tune, label: 'Hub'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.text('Downloads'));
    expect(selected, 2);
  });

  testWidgets('KadakBottomNav triggers expandable + menu toggle callback', (tester) async {
    var toggled = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKadakTheme(
          const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
          platformBrightness: Brightness.dark,
        ),
        home: Scaffold(
          bottomNavigationBar: KadakBottomNav(
            currentIndex: 0,
            onSelect: (_) {},
            menuOpen: false,
            onMenuToggle: () => toggled = true,
            destinations: const [
              KadakNavDestination(icon: Icons.explore_outlined, activeIcon: Icons.explore, label: 'Discover'),
              KadakNavDestination(icon: Icons.search, activeIcon: Icons.search, label: 'Search'),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(toggled, isTrue);
  });

  testWidgets('AuthScreen Login V7 flips smoothly between Sign In and Create Account', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
            platformBrightness: Brightness.dark,
          ),
          home: const AuthScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);

    await tester.ensureVisible(find.text('Sign up'));
    await tester.tap(find.text('Sign up'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('Create Account'), findsWidgets);

    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
