import 'dart:ui';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/admin_console_screen.dart';
import '../../features/admin/owner_admin_screen.dart';
import '../../features/admin/owner_promo_screen.dart';
import '../../features/app_details/app_details_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash_onboarding/onboarding_screen.dart';
import '../../features/splash_onboarding/permission_setup_screen.dart';
import '../../features/splash_onboarding/splash_onboarding_screen.dart';
import '../../features/streak/models/streak_models.dart';
import '../../features/streak/models/streak_sound_models.dart';
import '../../features/streak/screens/streak_calendar_xp_screens.dart';
import '../../features/streak/screens/streak_collection_screens.dart';
import '../../features/streak/screens/streak_dashboard_screen.dart';
import '../../features/streak/screens/streak_learn_quiz_screens.dart';
import '../../features/streak/screens/streak_profile_settings_screens.dart';
import '../../features/streak/screens/streak_sound_settings_screen.dart';
import '../../features/streak/services/streak_sound_manager.dart';
import '../../features/character_center/character_center_screen.dart';
import '../../features/theme_studio/theme_studio_screen.dart';
import '../ui_themes/appearance_screen.dart';
import '../../features/auth/auth_screen.dart';
import '../../features/browser/miku_browser_screen.dart';
import '../../features/cleaner/models/cleaner_models.dart';
import '../../features/cleaner/screens/cleaner_action_screens.dart';
import '../../features/cleaner/screens/cleaner_dashboard_screen.dart';
import '../../features/cleaner/screens/cleaner_duplicates_screens.dart';
import '../../features/cleaner/screens/cleaner_junk_apk_screens.dart';
import '../../features/cleaner/screens/cleaner_large_analyzer_screens.dart';
import '../../features/cleaner/screens/cleaner_scan_screen.dart';
import '../../features/about/credits_screens.dart';
import '../../features/compare/compare_apps_screen.dart';
import '../../features/assistant/chat_screen.dart';
import '../../features/kadak2027/kadak2027_screen.dart';
import '../../features/discover/app_list_screen.dart';
import '../../features/discover/categories_screen.dart';
import '../../features/discover/discover_screen.dart';
import '../../features/downloads/downloads_screen.dart';
import '../../features/pulse/pulse_feed_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/updater/self_update_screen.dart';
import '../../features/updater/update_popup.dart';
import '../models/models.dart';
import '../providers/app_providers.dart';
import '../responsive/kadak_breakpoints.dart';
import '../responsive/kadak_responsive_tokens.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';
import '../logic/nav_logic.dart';
import '../theme/premium_design.dart';
import '../widgets/kadak_animation_styles.dart';
import '../widgets/kadak_drawer.dart';
import '../widgets/glass_surface.dart';
import '../widgets/kadak_bottom_nav.dart';
import '../widgets/orbital_bookmarks_sheet.dart';
import '../widgets/social_promo_popup.dart';
import '../effects/kadak_motion_fx.dart';
import '../winter/winter_snow.dart';

CustomTransitionPage<T> _kadakPage<T>(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  final tokens = context.tokens;
  final duration = tokens.pageTransition == PageTransitionStyle.frostGlass
      ? tokens.motionDuration(320)
      : tokens.motionDuration(280);
  return CustomTransitionPage<T>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    child: child,
    transitionsBuilder: (context, animation, secondary, child) {
      if (duration.inMilliseconds == 0) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      switch (tokens.pageTransition) {
        case PageTransitionStyle.cinemaZoom:
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          );
        case PageTransitionStyle.flip3d:
          return AnimatedBuilder(
            animation: curved,
            builder: (_, _) {
              final tilt = (1 - curved.value) * (math.pi * 0.25);
              return FadeTransition(
                opacity: curved,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateY(tilt),
                  child: child,
                ),
              );
            },
          );
        case PageTransitionStyle.frostGlass:
          // Frost: blur 14 -> 0, 320ms, emphasized-decelerate.
          return AnimatedBuilder(
            animation: animation,
            builder: (_, _) {
              final t = KadakMotionFx.emphasizedDecelerate.transform(
                animation.value.clamp(0.0, 1.0),
              );
              final sigma = KadakMotionFx.frostBlur * (1 - t);
              Widget result = Opacity(opacity: t.clamp(0.0, 1.0), child: child);
              if (sigma > 0.5) {
                result = ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                  child: result,
                );
              }
              return result;
            },
          );
        case PageTransitionStyle.crispFade:
          return FadeTransition(opacity: curved, child: child);
        case PageTransitionStyle.slideMotion:
          // Phase 7 Smooth Slide: style band ho toh seedha fade
          // (nakli deri nahi), chalu ho toh global style ke andaaz
          // wala slide+scale.
          if (!tokens.styleEnabled(PremiumAnimationStyle.smoothSlide)) {
            return FadeTransition(opacity: curved, child: child);
          }
          return kadakSmoothSlideTransition(
            animation,
            child,
            globalStyle: tokens.globalAnimationStyle,
          );
      }
    },
  );
}

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
    GoRoute(
      path: '/onboarding',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const OnboardingScreen()),
    ),
    GoRoute(
      path: '/permission-setup',
      pageBuilder: (ctx, state) => _kadakPage(
        ctx,
        state,
        PermissionSetupScreen(
          fromSettings: state.uri.queryParameters['from'] == 'settings',
        ),
      ),
    ),
    StatefulShellRoute(
      builder: (context, state, navigationShell) =>
          _MainNavigationShell(navigationShell: navigationShell),
      // IndexedStack keeps every branch alive (state preserved), but
      // TickerMode mutes tickers in inactive branches so their
      // animations/ambient effects stop burning frames off-screen.
      navigatorContainerBuilder: (context, navigationShell, children) {
        return IndexedStack(
          index: navigationShell.currentIndex,
          children: [
            for (var i = 0; i < children.length; i++)
              TickerMode(
                enabled: i == navigationShell.currentIndex,
                child: children[i],
              ),
          ],
        );
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/discover',
              builder: (_, _) => const DiscoverScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/search',
              builder: (_, state) => SearchScreen(
                initialCategory: state.uri.queryParameters['category'],
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/downloads',
              builder: (_, _) => const DownloadsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (_, _) => const SettingsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/cleaner',
              builder: (_, _) => const CleanerDashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/streak',
              builder: (_, _) => const StreakDashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/browser',
              builder: (_, _) => const MikuBrowserScreen(),
            ),
          ],
        ),
        // Phase 4: Categories aathvaan branch hai. Purane 7 branch ki
        // order nahi badli, isliye saved startupTabIndex (0-6) bilkul
        // wahi screen kholta hai jo pehle kholta tha.
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/categories',
              builder: (_, _) => const CategoriesScreen(),
            ),
          ],
        ),
        // v3.21.0: MEEKU Chat nauvaan branch, bottom nav ke last
        // mein (slide karke dikhta hai). Purani order nahi badli.
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/chat', builder: (_, _) => const MeekuChatScreen()),
          ],
        ),
      ],
    ),
    // Purana /assistant link ab Chat par khulta hai (voice wala
    // Assistant v3.21.0 mein hata diya gaya).
    GoRoute(path: '/assistant', redirect: (_, _) => '/chat'),
    // v3.23.0: 2027 top-5 features (Hinglish search, App of the
    // Day, collections/share card, safety/phone-fit, wishlist/
    // update manager). Bottom nav waisa hi hai.
    GoRoute(
      path: '/kadak2027',
      builder: (_, _) => const Kadak2027Screen(),
    ),
    GoRoute(
      path: '/streak/learn',
      pageBuilder: (ctx, state) => _kadakPage(
        ctx,
        state,
        StreakDailyLearnScreen(
          initialLesson: state.extra is DailyLesson
              ? state.extra as DailyLesson
              : null,
        ),
      ),
    ),
    GoRoute(
      path: '/streak/quiz',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakDailyQuizScreen()),
    ),
    GoRoute(
      path: '/streak/calendar',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakCalendarScreen()),
    ),
    GoRoute(
      path: '/streak/achievements',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakAchievementsScreen()),
    ),
    GoRoute(
      path: '/streak/badges',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakBadgesScreen()),
    ),
    GoRoute(
      path: '/streak/titles',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakTitlesScreen()),
    ),
    GoRoute(
      path: '/streak/chests',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakChestsScreen()),
    ),
    GoRoute(
      path: '/streak/freeze',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakFreezeScreen()),
    ),
    GoRoute(
      path: '/streak/history',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakLearningHistoryScreen()),
    ),
    GoRoute(
      path: '/streak/xp',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakXpLevelScreen()),
    ),
    GoRoute(
      path: '/streak/profile',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakProfileScreen()),
    ),
    GoRoute(
      path: '/streak/settings',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakSettingsScreen()),
    ),
    GoRoute(
      path: '/streak/notifications',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakNotificationSettingsScreen()),
    ),
    GoRoute(
      path: '/streak/sound',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const StreakSoundSettingsScreen()),
    ),
    GoRoute(
      path: '/cleaner/scan',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerScanScreen()),
    ),
    GoRoute(
      path: '/cleaner/results',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerResultsScreen()),
    ),
    GoRoute(
      path: '/cleaner/junk',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerJunkScreen()),
    ),
    GoRoute(
      path: '/cleaner/duplicate-photos',
      pageBuilder: (ctx, state) => _kadakPage(
        ctx,
        state,
        CleanerDuplicatePhotosScreen(
          initialTab: state.uri.queryParameters['tab'],
        ),
      ),
    ),
    GoRoute(
      path: '/cleaner/duplicate-files',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerDuplicateFilesScreen()),
    ),
    GoRoute(
      path: '/cleaner/large-files',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerLargeFilesScreen()),
    ),
    GoRoute(
      path: '/cleaner/analyzer',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerAnalyzerScreen()),
    ),
    GoRoute(
      path: '/cleaner/cleaning',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerProgressScreen()),
    ),
    GoRoute(
      path: '/cleaner/complete',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerCompleteScreen()),
    ),
    GoRoute(
      path: '/cleaner/permissions',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerPermissionsScreen()),
    ),
    GoRoute(
      path: '/cleaner/history',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CleanerHistoryScreen()),
    ),
    GoRoute(
      path: '/cleaner/tool/:tool',
      pageBuilder: (ctx, state) {
        final raw = state.pathParameters['tool'] ?? 'apkFinder';
        final toolType = CleanerToolkitType.values.firstWhere(
          (t) => t.name == raw,
          orElse: () => CleanerToolkitType.apkFinder,
        );
        return _kadakPage(ctx, state, CleanerToolkitScreen(toolType: toolType));
      },
    ),
    GoRoute(
      path: '/app/:id',
      pageBuilder: (ctx, state) => _kadakPage(
        ctx,
        state,
        AppDetailsScreen(
          appId: state.pathParameters['id']!,
          initialApp: state.extra is StoreApp ? state.extra as StoreApp : null,
        ),
      ),
    ),
    GoRoute(
      path: '/appearance',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const AppearanceScreen()),
    ),
    GoRoute(
      path: '/theme-studio',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const ThemeStudioScreen()),
    ),
    GoRoute(path: '/character-themes', redirect: (_, _) => '/appearance'),
    GoRoute(
      path: '/character-center',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CharacterCenterScreen()),
    ),
    GoRoute(
      path: '/auth',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const AuthScreen()),
    ),
    GoRoute(
      path: '/self-update',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const SelfUpdateScreen()),
    ),
    // Owner Admin Panel — route guard screen ke andar hai: verified owner
    // Gmail match na ho toh data query hi nahi chalti, locked screen dikhti hai.
    GoRoute(
      path: '/owner-admin',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const OwnerAdminScreen()),
    ),
    // Featured + Headline admin — gate screen ke andar, Owner
    // Panel jaisa hi (verified owner Gmail, warna locked).
    GoRoute(
      path: '/owner-admin/promo',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const OwnerPromoScreen()),
    ),
    GoRoute(
      path: '/admin',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const AdminConsoleScreen()),
    ),
    GoRoute(
      path: '/compare',
      pageBuilder: (ctx, state) => _kadakPage(
        ctx,
        state,
        CompareAppsScreen(initialLeftId: state.uri.queryParameters['left']),
      ),
    ),
    GoRoute(
      path: '/pulse',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const PulseFeedScreen()),
    ),
    GoRoute(
      path: '/credits',
      pageBuilder: (ctx, state) =>
          _kadakPage(ctx, state, const CreditsDeveloperScreen()),
    ),
    GoRoute(
      path: '/apps-list/:kind',
      pageBuilder: (ctx, state) => _kadakPage(
        ctx,
        state,
        AppListScreen(kind: state.pathParameters['kind'] ?? 'all-apps'),
      ),
    ),
  ],
);

class _MainNavigationShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  const _MainNavigationShell({required this.navigationShell});

  @override
  ConsumerState<_MainNavigationShell> createState() =>
      _MainNavigationShellState();
}

class _MainNavigationShellState extends ConsumerState<_MainNavigationShell> {
  static bool _promoShownThisLaunch = false;

  String? _promptedTag;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _showingUpdateDialog = false;
  bool _showingPromoDialog = false;

  SelfUpdateInfo? _deferredUpdateInfo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      precacheImage(
        const AssetImage('assets/images/banner_instagram.webp'),
        context,
      );
      precacheImage(
        const AssetImage('assets/images/banner_youtube.webp'),
        context,
      );
      final curr = ref.read(selfUpdaterProvider);
      _maybePrompt(curr);
    });
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _maybeTriggerStartupPromo();
    });
  }

  void _maybePrompt(SelfUpdateState next) {
    if (next.hasGithubUpdate &&
        !next.dismissed &&
        next.availableUpdate != null &&
        _promptedTag != next.availableUpdate!.tagName) {
      _promptedTag = next.availableUpdate!.tagName;
      // Phase 7: update asal mein aaya tabhi sound (toggle gate
      // manager ke andar hai, default OFF par chup).
      ref
          .read(streakSoundProvider.notifier)
          .playEvent(KadakSoundEvent.updateAvailable);
      if (_showingPromoDialog) {
        _deferredUpdateInfo = next.availableUpdate;
        return;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showUpdateDialog(next.availableUpdate!);
      });
    }
  }

  void _showUpdateDialog(SelfUpdateInfo info) {
    if (_showingUpdateDialog) return;
    _showingUpdateDialog = true;
    showDialog<void>(
      context: context,
      barrierDismissible: !info.isMandatory,
      builder: (_) => KadakUpdatePopupDialog(info: info),
    ).whenComplete(() {
      _showingUpdateDialog = false;
      if (mounted) _maybeTriggerStartupPromo();
    });
  }

  Future<void> _maybeTriggerStartupPromo() async {
    if (!mounted ||
        _promoShownThisLaunch ||
        _showingUpdateDialog ||
        _showingPromoDialog) {
      return;
    }
    final prefs = ref.read(settingsProvider);
    if (!prefs.showStartupBanners) return;

    _promoShownThisLaunch = true;
    _showingPromoDialog = true;
    try {
      await showSocialPromoSequence(
        context,
        enableHaptics: prefs.hapticFeedback,
      );
    } finally {
      _showingPromoDialog = false;
      final pending = _deferredUpdateInfo;
      _deferredUpdateInfo = null;
      if (pending != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showUpdateDialog(pending);
        });
      }
    }
  }

  void _openDrawer() {
    ref.read(streakSoundProvider.notifier).playEvent(KadakSoundEvent.popupOpen);
    _scaffoldKey.currentState?.openDrawer();
  }

  void _selectBranch(int index) {
    if (index != widget.navigationShell.currentIndex) {
      ref
          .read(streakSoundProvider.notifier)
          .playEvent(KadakSoundEvent.tabSwitch);
    } else {
      ref.read(streakSoundProvider.notifier).playEvent(KadakSoundEvent.button);
    }
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  /// Bottom-nav 6 tab: Apps, Categories, Browser (beech ubhra),
  /// Cleaner, More, Chat (last, slide karke dikhta hai). More
  /// drawer kholta hai — Search/Downloads/Settings/Streak wahin
  /// milte hain, isliye active download ka badge More par dikhta hai.
  void _selectNavTab(int tab) {
    final branch = kadakBranchForNavTab(tab);
    if (branch == null) {
      _openDrawer();
      return;
    }
    _selectBranch(branch);
  }

  List<KadakNavDestination> _destinations(int activeCount) {
    return [
      const KadakNavDestination(
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        label: 'Apps',
      ),
      const KadakNavDestination(
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
        label: 'Categories',
      ),
      const KadakNavDestination(
        icon: Icons.language_outlined,
        activeIcon: Icons.language_rounded,
        label: 'Browser',
      ),
      const KadakNavDestination(
        icon: Icons.cleaning_services_outlined,
        activeIcon: Icons.cleaning_services_rounded,
        label: 'Cleaner',
      ),
      KadakNavDestination(
        icon: Icons.more_horiz_rounded,
        activeIcon: Icons.more_horiz_rounded,
        label: 'More',
        badgeCount: activeCount,
      ),
      const KadakNavDestination(
        icon: Icons.chat_bubble_outline_rounded,
        activeIcon: Icons.chat_bubble_rounded,
        label: 'Chat',
      ),
    ];
  }

  /// Purane expandable dock ke saare action, ab drawer ke
  /// "Aur Features" mein — kuch khoya nahi.
  List<KadakDrawerAction> _drawerExtraActions(BuildContext context) {
    return [
      KadakDrawerAction(
        icon: Icons.chat_bubble_rounded,
        label: 'MEEKU Chat',
        onTap: () => context.go('/chat'),
      ),
      KadakDrawerAction(
        icon: Icons.bolt_rounded,
        label: 'Pulse Feed',
        onTap: () => context.push('/pulse'),
      ),
      KadakDrawerAction(
        icon: Icons.compare_arrows_rounded,
        label: 'Compare',
        onTap: () => context.push('/compare'),
      ),
      KadakDrawerAction(
        icon: Icons.track_changes_rounded,
        label: 'Orbital Vault',
        onTap: () {
          final cat = ref.read(catalogProvider);
          final saved = cat.allKnownApps
              .where((a) => cat.favoriteIds.contains(a.id))
              .toList();
          showOrbitalBookmarkVaultSheet(context, saved, cat.allKnownApps);
        },
      ),
      KadakDrawerAction(
        icon: Icons.casino_outlined,
        label: 'Surprise Me',
        onTap: () {
          final pool = ref.read(catalogProvider).allKnownApps;
          if (pool.isEmpty) {
            // Phase 9 QA: khaali catalog par chup-chaap dead tap
            // ki jagah sach batao.
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(
                content: Text(
                  'Catalog abhi load nahi hua — thodi der mein try karo',
                ),
              ),
            );
            return;
          }
          final pick = pool[math.Random().nextInt(pool.length)];
          context.push('/app/${pick.id}', extra: pick);
        },
      ),
      KadakDrawerAction(
        icon: Icons.bar_chart_rounded,
        label: 'Stats & XP',
        onTap: () => showExplorerBadgesSheet(context, ref),
      ),
      KadakDrawerAction(
        icon: Icons.palette_outlined,
        label: 'Appearance',
        onTap: () => context.push('/appearance'),
      ),
      KadakDrawerAction(
        icon: Icons.face_retouching_natural_outlined,
        label: 'Character Center',
        onTap: () => context.push('/character-center'),
      ),
      KadakDrawerAction(
        icon: Icons.auto_awesome_rounded,
        label: 'App Tour',
        onTap: () => context.go('/onboarding'),
      ),
      KadakDrawerAction(
        icon: Icons.system_update_rounded,
        label: 'App Update',
        onTap: () => context.push('/self-update'),
      ),
      KadakDrawerAction(
        icon: Icons.person_outline_rounded,
        label: 'Account',
        onTap: () => context.push('/auth'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SelfUpdateState>(selfUpdaterProvider, (prev, next) {
      _maybePrompt(next);
    });
    // Phase 7 download/install complete sound: asal status badlaav
    // par hi. Download poora (downloading/verifying/queued/paused
    // -> completed) aur install poora (installing -> completed,
    // jo asal install event par hota hai) alag toggle se bajeinge.
    ref.listen<List<DownloadTaskItem>>(downloadManagerProvider, (prev, next) {
      if (prev == null) return;
      final prevStatus = {for (final t in prev) t.id: t.status};
      for (final task in next) {
        final before = prevStatus[task.id];
        if (before == null || before == task.status) continue;
        if (task.status != DownloadStatus.completed) continue;
        if (before == DownloadStatus.installing) {
          ref
              .read(streakSoundProvider.notifier)
              .playEvent(KadakSoundEvent.installComplete);
        } else if (before == DownloadStatus.downloading ||
            before == DownloadStatus.verifying ||
            before == DownloadStatus.queued ||
            before == DownloadStatus.paused) {
          ref
              .read(streakSoundProvider.notifier)
              .playEvent(KadakSoundEvent.downloadComplete);
        }
      }
    });

    final tasks = ref.watch(downloadManagerProvider);
    // Only rebuild the shell when haptics preference changes, not on
    // every settings/theme update.
    final hapticFeedback = ref.watch(
      settingsProvider.select((p) => p.hapticFeedback),
    );
    final activeCount = tasks
        .where(
          (t) =>
              t.status == DownloadStatus.downloading ||
              t.status == DownloadStatus.queued ||
              t.status == DownloadStatus.verifying,
        )
        .length;
    final liveTask = tasks
        .where(
          (t) =>
              t.status == DownloadStatus.downloading ||
              t.status == DownloadStatus.verifying ||
              t.status == DownloadStatus.paused,
        )
        .firstOrNull;
    final tokens = context.tokens;
    final currentIndex = widget.navigationShell.currentIndex;
    final destinations = _destinations(activeCount);

    // Navigation chrome policy: side rail in landscape / expanded /
    // large windows, floating pill in portrait phones. This is also the
    // Browser branch policy — landscape gets the rail so web content
    // keeps its height next to the browser toolbar, portrait keeps the
    // pill. Never both.
    final size = MediaQuery.sizeOf(context);
    final useRail =
        KadakBreakpoints.navTypeForSize(size.width, size.height) ==
        KadakNavType.navigationRail;

    final content = Stack(
      children: [
        Positioned.fill(child: widget.navigationShell),
        // Floating download pill. Hidden on the Browser branch so it
        // never overlaps the browser toolbar/bottom bar (the Downloads
        // tab badge still shows progress there).
        if (liveTask != null && currentIndex != KadakBranches.browser)
          Positioned(
            left: 18,
            right: 18,
            bottom: KadakInsets.floatingBottomOffset(context),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: KadakSurface(
                  blur: true,
                  borderRadius: 999,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  onTap: () =>
                      widget.navigationShell.goBranch(KadakBranches.downloads),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          value: liveTask.status == DownloadStatus.verifying
                              ? null
                              : liveTask.progress,
                          strokeWidth: 2.6,
                          color: tokens.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          liveTask.status == DownloadStatus.verifying
                              ? 'Verifying ${liveTask.appName}...'
                              : liveTask.status == DownloadStatus.paused
                              ? 'Paused: ${liveTask.appName} (${(liveTask.progress * 100).toStringAsFixed(0)}%)'
                              : 'Downloading ${liveTask.appName} • ${(liveTask.progress * 100).toStringAsFixed(0)}%',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final mgr = ref.read(
                            downloadManagerProvider.notifier,
                          );
                          if (liveTask.status == DownloadStatus.downloading) {
                            mgr.pauseDownload(liveTask.id);
                          } else if (liveTask.status == DownloadStatus.paused) {
                            mgr.resumeDownload(liveTask.id);
                          }
                        },
                        icon: Icon(
                          liveTask.status == DownloadStatus.downloading
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                          color: tokens.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    final navTab = kadakNavTabForBranch(currentIndex);
    return KadakGradientScaffold(
      scaffoldKey: _scaffoldKey,
      auroraHomeSurface: currentIndex == KadakBranches.apps,
      drawer: KadakDrawer(
        currentBranch: currentIndex,
        activeDownloadCount: activeCount,
        onSelectBranch: _selectBranch,
        onOpenList: (kind) => context.push(KadakAppListKind.route(kind)),
        onOpenRoute: (route) => context.push(route),
        extraActions: _drawerExtraActions(context),
      ),
      body: useRail
          ? Row(
              children: [
                KadakNavigationRail(
                  currentIndex: navTab,
                  enableHaptics: hapticFeedback,
                  onMenuToggle: _openDrawer,
                  onSelect: _selectNavTab,
                  destinations: destinations,
                ),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar: useRail
          ? null
          : SnowCap(
              // Winter nav design ki apni snow-cap hai — double nahi.
              enabled: tokens.isWinter && !tokens.navDesign.isWinter,
              seed: 7,
              height: 13,
              child: KadakBottomNav(
                currentIndex: navTab,
                enableHaptics: hapticFeedback,
                onSelect: _selectNavTab,
                destinations: destinations,
              ),
            ),
    );
  }
}
