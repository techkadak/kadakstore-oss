// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/config/app_config.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/app_card.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';
import 'package:kadakstore_oss/core/widgets/social_promo_popup.dart';
import 'package:kadakstore_oss/features/auth/auth_screen.dart';
import 'package:kadakstore_oss/features/theme_studio/theme_studio_screen.dart';

void main() {
  testWidgets('ThemeStudioScreen sirf 16 colour + anime background dikhata hai', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final cfg = ref
                .watch(settingsProvider)
                .theme
                .copyWith(fontFamily: FontFamilyChoice.system);
            return MaterialApp(
              theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
              home: const ThemeStudioScreen(),
            );
          },
        ),
      ),
    );

    expect(find.text('Theme Studio'), findsOneWidget);
    expect(find.text('Colour Themes (16)'), findsOneWidget);
    // Purane preset naam kahin nahi dikhne chahiye.
    expect(find.text('iOS-Inspired Glass'), findsNothing);
    expect(find.text('Cyberpunk'), findsNothing);
    expect(find.text('Neo-Brutalist Lime'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Cyber Purple'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Cyber Purple'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Cyber Purple'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      container.read(settingsProvider).theme.premiumColorTheme,
      PremiumColorTheme.cyberPurple,
    );

    await tester.scrollUntilVisible(
      find.text('Anime Themes — Background (9)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Anime Themes — Background (9)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Red Library'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Red Library'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Red Library'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      container.read(settingsProvider).theme.animeTheme,
      AnimeTheme.redLibrary,
    );
    expect(
      container.read(settingsProvider).theme.premiumColorTheme,
      PremiumColorTheme.crimsonRed,
    );
  });

  testWidgets('AppCard displays metadata and fires tap/favorite callbacks', (
    tester,
  ) async {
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

  testWidgets('KadakBottomNav expanding pill shows only active label', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKadakTheme(
          const ThemeStudioConfig(
            fontFamily: FontFamilyChoice.system,
            navBarStyle: NavBarStyle.neonRail,
          ),
          platformBrightness: Brightness.dark,
        ),
        home: Scaffold(
          bottomNavigationBar: KadakBottomNav(
            currentIndex: 0,
            designOverride: NavDesign.expandingPill,
            onSelect: (i) => selected = i,
            destinations: const [
              KadakNavDestination(
                icon: Icons.explore_outlined,
                activeIcon: Icons.explore,
                label: 'Discover',
              ),
              KadakNavDestination(
                icon: Icons.search,
                activeIcon: Icons.search,
                label: 'Search',
              ),
              KadakNavDestination(
                icon: Icons.download,
                activeIcon: Icons.download_done,
                label: 'Downloads',
                badgeCount: 3,
              ),
              KadakNavDestination(
                icon: Icons.tune,
                activeIcon: Icons.tune,
                label: 'Hub',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Discover'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.download));
    expect(selected, 2);

    // Also verify 5-tab bar with Cleaner + Expandable + trigger fits without overflow
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKadakTheme(
          const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
          platformBrightness: Brightness.dark,
        ),
        home: MediaQuery(
          data: const MediaQueryData(size: Size(360, 800)),
          child: Scaffold(
            bottomNavigationBar: KadakBottomNav(
              currentIndex: 4,
              onSelect: (i) => selected = i,
              menuOpen: false,
              onMenuToggle: () {},
              destinations: const [
                KadakNavDestination(
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore,
                  label: 'Discover',
                ),
                KadakNavDestination(
                  icon: Icons.search,
                  activeIcon: Icons.search,
                  label: 'Search',
                ),
                KadakNavDestination(
                  icon: Icons.download,
                  activeIcon: Icons.download_done,
                  label: 'Downloads',
                  badgeCount: 3,
                ),
                KadakNavDestination(
                  icon: Icons.tune,
                  activeIcon: Icons.tune,
                  label: 'Hub',
                ),
                KadakNavDestination(
                  icon: Icons.cleaning_services_outlined,
                  activeIcon: Icons.cleaning_services_rounded,
                  label: 'Cleaner',
                ),
                KadakNavDestination(
                  icon: Icons.auto_awesome_outlined,
                  activeIcon: Icons.auto_awesome_rounded,
                  label: 'AI',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byIcon(Icons.cleaning_services_rounded));
    expect(selected, 4);
    await tester.tap(find.byIcon(Icons.auto_awesome_outlined));
    expect(selected, 5);
  });

  testWidgets('KadakBottomNav hold-drag selects tab on release', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKadakTheme(
          const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
          platformBrightness: Brightness.dark,
        ),
        home: Scaffold(
          bottomNavigationBar: KadakBottomNav(
            currentIndex: 0,
            designOverride: NavDesign.expandingPill,
            onSelect: (i) => selected = i,
            destinations: const [
              KadakNavDestination(
                icon: Icons.explore_outlined,
                activeIcon: Icons.explore,
                label: 'Discover',
              ),
              KadakNavDestination(
                icon: Icons.search,
                activeIcon: Icons.search,
                label: 'Search',
              ),
              KadakNavDestination(
                icon: Icons.download,
                activeIcon: Icons.download_done,
                label: 'Downloads',
              ),
              KadakNavDestination(
                icon: Icons.tune,
                activeIcon: Icons.tune,
                label: 'Hub',
              ),
            ],
          ),
        ),
      ),
    );
    final start = tester.getCenter(find.byIcon(Icons.explore));
    final gesture = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.moveBy(const Offset(220, 0));
    await tester.pump(const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pump();
    expect(selected, greaterThan(0));
  });

  testWidgets('KadakBottomNav menu button drawer callback deta hai', (
    tester,
  ) async {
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
              KadakNavDestination(
                icon: Icons.explore_outlined,
                activeIcon: Icons.explore,
                label: 'Discover',
              ),
              KadakNavDestination(
                icon: Icons.search,
                activeIcon: Icons.search,
                label: 'Search',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.menu_rounded));
    expect(toggled, isTrue);
  });

  testWidgets(
    'AuthScreen Login V7 flips smoothly between Sign In and Create Account',
    (tester) async {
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
    },
  );

  testWidgets(
    'SocialPromoPopupDialog flips 3D from Instagram to YouTube and opens exact links',
    (tester) async {
      final launchedUris = <Uri>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
            platformBrightness: Brightness.dark,
          ),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showSocialPromoSequence(
                    ctx,
                    enableHaptics: false,
                    onOpenUrl: (uri) async {
                      launchedUris.add(uri);
                      return true;
                    },
                  ),
                  child: const Text('Open Promo'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Promo'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 700));

      // Step 1: Instagram card appears first
      expect(
        find.byKey(const Key('social_promo_card_instagram')),
        findsOneWidget,
      );
      expect(find.textContaining('INSTAGRAM'), findsOneWidget);

      // Cancel / Close on Instagram flips in 3D to YouTube card
      await tester.tap(find.byKey(const Key('social_promo_close_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.byKey(const Key('social_promo_card_youtube')),
        findsOneWidget,
      );
      expect(find.textContaining('YOUTUBE'), findsOneWidget);

      // Tapping YouTube card opens YouTube URL and dismisses dialog cleanly
      await tester.tap(find.byKey(const Key('social_promo_card_youtube')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        launchedUris.map((u) => u.toString()),
        contains(AppConfig.youtubeUrl),
      );
      expect(find.byKey(const Key('social_promo_card_youtube')), findsNothing);

      // Also test tapping Instagram card directly opens Instagram URL and flips to YouTube
      await tester.tap(find.text('Open Promo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      await tester.tap(find.byKey(const Key('social_promo_card_instagram')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 800));

      expect(
        launchedUris.map((u) => u.toString()),
        contains(AppConfig.instagramUrl),
      );
      expect(
        find.byKey(const Key('social_promo_card_youtube')),
        findsOneWidget,
      );
    },
  );
}
