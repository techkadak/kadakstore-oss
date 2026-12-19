import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/admin_console_screen.dart';
import '../../features/app_details/app_details_screen.dart';
import '../../features/settings/settings_screen.dart';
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
import '../../features/auth/auth_screen.dart';
import '../../features/browser/miku_browser_screen.dart';
import '../../features/cleaner/models/cleaner_models.dart';
import '../../features/cleaner/screens/cleaner_action_screens.dart';
import '../../features/cleaner/screens/cleaner_dashboard_screen.dart';
import '../../features/cleaner/screens/cleaner_duplicates_screens.dart';
import '../../features/cleaner/screens/cleaner_junk_apk_screens.dart';
import '../../features/cleaner/screens/cleaner_large_analyzer_screens.dart';
import '../../features/cleaner/screens/cleaner_scan_screen.dart';
import '../../features/compare/compare_apps_screen.dart';
import '../../features/discover/discover_screen.dart';
import '../../features/downloads/downloads_screen.dart';
import '../../features/pulse/pulse_feed_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/updater/self_update_screen.dart';
import '../models/models.dart';
import '../providers/app_providers.dart';
import '../responsive/kadak_breakpoints.dart';
import '../responsive/kadak_responsive_tokens.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';
import '../widgets/expandable_dock_menu.dart';
import '../widgets/glass_surface.dart';
import '../widgets/kadak_bottom_nav.dart';
import '../widgets/orbital_bookmarks_sheet.dart';
import '../widgets/social_promo_popup.dart';
import '../character/character_engine.dart';
import '../animations/kadak_motion_tokens.dart';

CustomTransitionPage<T> _kadakPage<T>(
  BuildContext context,
  GoRouterState state,
  Widget child,
) {
  final tokens = context.tokens;
  final duration = tokens.motionDuration(280);
  return CustomTransitionPage<T>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    child: child,
    transitionsBuilder: (context, animation, secondary, child) {
      if (duration.inMilliseconds == 0) return child;
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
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
        case PageTransitionStyle.crispFade:
          return FadeTransition(opacity: curved, child: child);
        case PageTransitionStyle.slideMotion:
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
              child: child,
            ),
          );
      }
    },
  );
}

final appRouter = GoRouter(
  initialLocation: '/splash',
  routes: [
    GoRoute(
      path: '/splash',
      builder: (_, _) => const SplashScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const OnboardingScreen()),
    ),
    StatefulShellRoute(
      builder: (context, state, navigationShell) => _MainNavigationShell(navigationShell: navigationShell),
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
      ],
    ),
    GoRoute(
      path: '/streak/learn',
      pageBuilder: (ctx, state) => _kadakPage(
        ctx,
        state,
        StreakDailyLearnScreen(
          initialLesson: state.extra is DailyLesson ? state.extra as DailyLesson : null,
        ),
      ),
    ),
    GoRoute(
      path: '/streak/quiz',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakDailyQuizScreen()),
    ),
    GoRoute(
      path: '/streak/calendar',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakCalendarScreen()),
    ),
    GoRoute(
      path: '/streak/achievements',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakAchievementsScreen()),
    ),
    GoRoute(
      path: '/streak/badges',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakBadgesScreen()),
    ),
    GoRoute(
      path: '/streak/titles',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakTitlesScreen()),
    ),
    GoRoute(
      path: '/streak/chests',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakChestsScreen()),
    ),
    GoRoute(
      path: '/streak/freeze',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakFreezeScreen()),
    ),
    GoRoute(
      path: '/streak/history',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakLearningHistoryScreen()),
    ),
    GoRoute(
      path: '/streak/xp',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakXpLevelScreen()),
    ),
    GoRoute(
      path: '/streak/profile',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakProfileScreen()),
    ),
    GoRoute(
      path: '/streak/settings',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakSettingsScreen()),
    ),
    GoRoute(
      path: '/streak/notifications',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakNotificationSettingsScreen()),
    ),
    GoRoute(
      path: '/streak/sound',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const StreakSoundSettingsScreen()),
    ),
    GoRoute(
      path: '/cleaner/scan',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerScanScreen()),
    ),
    GoRoute(
      path: '/cleaner/results',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerResultsScreen()),
    ),
    GoRoute(
      path: '/cleaner/junk',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerJunkScreen()),
    ),
    GoRoute(
      path: '/cleaner/duplicate-photos',
      pageBuilder: (ctx, state) => _kadakPage(
        ctx,
        state,
        CleanerDuplicatePhotosScreen(initialTab: state.uri.queryParameters['tab']),
      ),
    ),
    GoRoute(
      path: '/cleaner/duplicate-files',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerDuplicateFilesScreen()),
    ),
    GoRoute(
      path: '/cleaner/large-files',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerLargeFilesScreen()),
    ),
    GoRoute(
      path: '/cleaner/analyzer',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerAnalyzerScreen()),
    ),
    GoRoute(
      path: '/cleaner/cleaning',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerProgressScreen()),
    ),
    GoRoute(
      path: '/cleaner/complete',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerCompleteScreen()),
    ),
    GoRoute(
      path: '/cleaner/permissions',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerPermissionsScreen()),
    ),
    GoRoute(
      path: '/cleaner/history',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CleanerHistoryScreen()),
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
      path: '/theme-studio',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const ThemeStudioScreen()),
    ),
    GoRoute(
      path: '/character-center',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const CharacterCenterScreen()),
    ),
    GoRoute(
      path: '/auth',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const AuthScreen()),
    ),
    GoRoute(
      path: '/self-update',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const SelfUpdateScreen()),
    ),
    GoRoute(
      path: '/admin',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const AdminConsoleScreen()),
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
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const PulseFeedScreen()),
    ),
  ],
);

class _MainNavigationShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  const _MainNavigationShell({required this.navigationShell});

  @override
  ConsumerState<_MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends ConsumerState<_MainNavigationShell> {
  static bool _promoShownThisLaunch = false;

  String? _promptedTag;
  bool _menuOpen = false;
  bool _showingUpdateDialog = false;
  bool _showingPromoDialog = false;
  SelfUpdateInfo? _deferredUpdateInfo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      precacheImage(const AssetImage('assets/images/banner_instagram.png'), context);
      precacheImage(const AssetImage('assets/images/banner_youtube.png'), context);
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
      builder: (_) => _InAppUpdatePopupDialog(info: info),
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

  /// Branch index of the Miku Browser tab.
  static const int _browserBranchIndex = 6;

  void _toggleMenu() {
    final nextOpen = !_menuOpen;
    ref.read(streakSoundProvider.notifier).play(
          nextOpen ? StreakSoundId.uiPopupOpen : StreakSoundId.uiPopupClose,
        );
    setState(() => _menuOpen = nextOpen);
  }

  void _selectBranch(int index) {
    if (_menuOpen) {
      setState(() => _menuOpen = false);
    }
    if (index != widget.navigationShell.currentIndex) {
      ref.read(streakSoundProvider.notifier).play(StreakSoundId.uiTabSwitch);
    } else {
      ref.read(streakSoundProvider.notifier).play(StreakSoundId.uiTap);
    }
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  List<KadakNavDestination> _destinations(int activeCount) {
    return [
      const KadakNavDestination(
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: 'Discover',
      ),
      const KadakNavDestination(
        icon: Icons.search_rounded,
        activeIcon: Icons.manage_search_rounded,
        label: 'Search',
      ),
      KadakNavDestination(
        icon: Icons.download_outlined,
        activeIcon: Icons.download_done_rounded,
        label: 'Downloads',
        badgeCount: activeCount,
      ),
      const KadakNavDestination(
        icon: Icons.tune_outlined,
        activeIcon: Icons.tune_rounded,
        label: 'Hub',
      ),
      const KadakNavDestination(
        icon: Icons.cleaning_services_outlined,
        activeIcon: Icons.cleaning_services_rounded,
        label: 'Cleaner',
      ),
      const KadakNavDestination(
        icon: Icons.local_fire_department_outlined,
        activeIcon: Icons.local_fire_department_rounded,
        label: 'Streak',
      ),
      const KadakNavDestination(
        icon: Icons.language_outlined,
        activeIcon: Icons.language_rounded,
        label: 'Browser',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SelfUpdateState>(selfUpdaterProvider, (prev, next) {
      _maybePrompt(next);
    });

    final tasks = ref.watch(downloadManagerProvider);
    // Only rebuild the shell when haptics preference changes, not on
    // every settings/theme update.
    final hapticFeedback =
        ref.watch(settingsProvider.select((p) => p.hapticFeedback));
    final activeCount = tasks
        .where((t) =>
            t.status == DownloadStatus.downloading ||
            t.status == DownloadStatus.queued ||
            t.status == DownloadStatus.verifying)
        .length;
    final liveTask = tasks
        .where((t) =>
            t.status == DownloadStatus.downloading ||
            t.status == DownloadStatus.verifying ||
            t.status == DownloadStatus.paused)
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
        if (liveTask != null && currentIndex != _browserBranchIndex)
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  onTap: () => widget.navigationShell.goBranch(2),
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
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final mgr =
                              ref.read(downloadManagerProvider.notifier);
                          if (liveTask.status == DownloadStatus.downloading) {
                            mgr.pauseDownload(liveTask.id);
                          } else if (liveTask.status ==
                              DownloadStatus.paused) {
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
        ExpandableDockMenuOverlay(
          visible: _menuOpen,
          onDismiss: () => setState(() => _menuOpen = false),
          actions: [
            ExpandableMenuAction(
              icon: Icons.bolt_rounded,
              label: 'Pulse Feed',
              onTap: () => context.push('/pulse'),
            ),
            ExpandableMenuAction(
              icon: Icons.compare_arrows_rounded,
              label: 'Compare',
              onTap: () => context.push('/compare'),
            ),
            ExpandableMenuAction(
              icon: Icons.track_changes_rounded,
              label: 'Orbital Vault',
              onTap: () {
                final cat = ref.read(catalogProvider);
                final saved = cat.allKnownApps
                    .where((a) => cat.favoriteIds.contains(a.id))
                    .toList();
                showOrbitalBookmarkVaultSheet(
                    context, saved, cat.allKnownApps);
              },
            ),
            ExpandableMenuAction(
              icon: Icons.casino_outlined,
              label: 'Surprise Me',
              onTap: () {
                final pool = ref.read(catalogProvider).allKnownApps;
                if (pool.isEmpty) {
                  return;
                }
                final pick = pool[math.Random().nextInt(pool.length)];
                context.push('/app/${pick.id}', extra: pick);
              },
            ),
            ExpandableMenuAction(
              icon: Icons.bar_chart_rounded,
              label: 'Stats & XP',
              onTap: () => showExplorerBadgesSheet(context, ref),
            ),
            ExpandableMenuAction(
              icon: Icons.palette_outlined,
              label: 'Themes',
              onTap: () => context.push('/theme-studio'),
            ),
            ExpandableMenuAction(
              icon: Icons.auto_awesome_rounded,
              label: 'App Tour',
              onTap: () => context.go('/onboarding'),
            ),
            ExpandableMenuAction(
              icon: Icons.system_update_rounded,
              label: 'App Update',
              onTap: () => context.push('/self-update'),
            ),
            ExpandableMenuAction(
              icon: Icons.person_outline_rounded,
              label: 'Account',
              onTap: () => context.push('/auth'),
            ),
          ],
        ),
      ],
    );

    return KadakGradientScaffold(
      body: useRail
          ? Row(
              children: [
                KadakNavigationRail(
                  currentIndex: currentIndex,
                  enableHaptics: hapticFeedback,
                  menuOpen: _menuOpen,
                  onMenuToggle: _toggleMenu,
                  onSelect: _selectBranch,
                  destinations: destinations,
                ),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar: useRail
          ? null
          : KadakBottomNav(
              currentIndex: currentIndex,
              enableHaptics: hapticFeedback,
              menuOpen: _menuOpen,
              onMenuToggle: _toggleMenu,
              onSelect: _selectBranch,
              destinations: destinations,
            ),
    );
  }
}

class _InAppUpdatePopupDialog extends ConsumerWidget {
  final SelfUpdateInfo info;
  const _InAppUpdatePopupDialog({required this.info});

  /// Strips lightweight Markdown markers so release notes read cleanly as
  /// plain text in the pop-up (old notes may contain **bold** / `code`).
  static String _clean(String line) {
    return line
        .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\([^)]*\)'),
          (m) => m.group(1) ?? '',
        )
        .replaceAll('**', '')
        .replaceAll('__', '')
        .replaceAll('`', '')
        .trim();
  }

  /// Parses release notes into ordered sections. Markdown headings
  /// (### Added / ### Kya Naya Hai ...) become section titles instead of
  /// being dropped; bullets before any heading land in a default section.
  static Map<String, List<String>> _parseSections(String notes) {
    final sections = <String, List<String>>{};
    var current = 'Kya Naya Hai ✨';
    for (final raw in notes.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#')) {
        final heading = _clean(line.replaceFirst(RegExp(r'^#+\s*'), ''));
        if (heading.isNotEmpty) current = heading;
        continue;
      }
      final item = _clean(line.replaceFirst(RegExp(r'^[-*•]\s*'), ''));
      if (item.isEmpty) continue;
      sections.putIfAbsent(current, () => []).add(item);
    }
    return sections;
  }

  static IconData _iconFor(String line) {
    final l = line.toLowerCase();
    if (l.contains('theme') || l.contains('palette') || l.contains('colour') || l.contains('color')) {
      return Icons.palette_rounded;
    }
    if (l.contains('sign') || l.contains('sha') || l.contains('security') || l.contains('safe') || l.contains('key')) {
      return Icons.shield_rounded;
    }
    if (l.contains('fix') || l.contains('bug')) return Icons.bug_report_rounded;
    if (l.contains('speed') || l.contains('performance') || l.contains('fast')) {
      return Icons.bolt_rounded;
    }
    if (l.contains('download')) return Icons.download_rounded;
    if (l.contains('ui') || l.contains('design') || l.contains('layout') || l.contains('pop-up') || l.contains('popup')) {
      return Icons.auto_awesome_rounded;
    }
    if (l.contains('new') || l.contains('naya') || l.contains('add') || l.contains('feature')) {
      return Icons.auto_awesome_rounded;
    }
    if (l.contains('update')) return Icons.system_update_rounded;
    return Icons.check_circle_rounded;
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }

  Widget _featureRow(BuildContext context, String line) {
    final tokens = context.tokens;
    // Split "LEAD: rest" / "LEAD — rest" so the lead reads as a mini-title.
    String? lead;
    var rest = line;
    for (final sep in const [' — ', ': ']) {
      final at = line.indexOf(sep);
      if (at > 0 && at <= 48) {
        lead = line.substring(0, at).trim();
        rest = line.substring(at + sep.length).trim();
        break;
      }
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [tokens.primary, tokens.secondary]),
              borderRadius: BorderRadius.circular(11),
              boxShadow: tokens.useGlow
                  ? [
                      BoxShadow(
                        color: tokens.primary.withValues(alpha: 0.45),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Icon(_iconFor(line), size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (lead != null)
                  Text(
                    lead,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                  ),
                Text(
                  rest,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        height: 1.35,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(selfUpdaterProvider);
    final tokens = context.tokens;
    final sections = _parseSections(info.releaseNotes);
    final accent = info.isMandatory ? tokens.danger : tokens.primary;
    final radius = tokens.cardRadius + 8;

    return PopScope(
      canPop: !info.isMandatory && !state.downloading,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tokens.bgTop, tokens.bgBottom],
                ),
                border: Border.all(color: tokens.border),
                borderRadius: BorderRadius.circular(radius),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Gradient header — follows the user's selected theme.
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: 0.92),
                          tokens.secondary.withValues(alpha: 0.92),
                          tokens.accent.withValues(alpha: 0.85),
                        ],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _UpdateCharacterPointer(),
                            const SizedBox(width: 4),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                info.isMandatory
                                    ? 'Zaroori Update Aa Gaya! 🚨'
                                    : 'Naya Update Aa Gaya! 🔥',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      height: 1.15,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Ye update hai is patch mein 👇 neeche dekho kya-kya naya aaya!',
                            style: TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _chip(
                              Icons.swap_horiz_rounded,
                              'v${state.currentVersion} → v${info.latestVersion}',
                              Colors.white,
                            ),
                            _chip(
                              Icons.inventory_2_rounded,
                              formatBytes(info.apkSizeBytes),
                              Colors.white,
                            ),
                            _chip(
                              Icons.verified_rounded,
                              info.apkSha256 != null
                                  ? 'SHA-256 Verified'
                                  : 'Signed APK',
                              Colors.white,
                            ),
                            if (info.isMandatory)
                              _chip(
                                Icons.priority_high_rounded,
                                'Mandatory',
                                Colors.white,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (sections.isEmpty)
                            _featureRow(
                              context,
                              'Naye features, UI improvements aur bug fixes ke saath fresh update ready hai.',
                            )
                          else
                            for (final entry in sections.entries) ...[
                              Text(
                                entry.key,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: tokens.textPrimary,
                                    ),
                              ),
                              const SizedBox(height: 9),
                              ...entry.value
                                  .take(8)
                                  .map((line) => _featureRow(context, line)),
                              const SizedBox(height: 8),
                            ],
                          if (state.downloading) ...[
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: state.downloadProgress,
                                minHeight: 10,
                                backgroundColor:
                                    tokens.surfaceAlt.withValues(alpha: 0.7),
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(accent),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(state.downloadProgress * 100).toStringAsFixed(0)}% download ho raha hai… checksum verify karke install hoga 🚀',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: tokens.textSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          if (state.error != null) ...[
                            Container(
                              padding: const EdgeInsets.all(11),
                              decoration: BoxDecoration(
                                color: tokens.danger.withValues(alpha: 0.12),
                                borderRadius:
                                    BorderRadius.circular(tokens.cardRadius),
                                border: Border.all(
                                  color: tokens.danger.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(Icons.error_rounded,
                                      size: 17, color: tokens.danger),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      state.error!,
                                      style: TextStyle(
                                        color: tokens.danger,
                                        fontSize: 12.5,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (!state.downloading)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                      child: Row(
                        children: [
                          if (!info.isMandatory) ...[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  ref
                                      .read(selfUpdaterProvider.notifier)
                                      .dismissDialog();
                                  Navigator.pop(context);
                                },
                                style: OutlinedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                child: const Text('Baad Mein'),
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            flex: 2,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [accent, tokens.secondary],
                                ),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: tokens.useGlow
                                    ? [
                                        BoxShadow(
                                          color:
                                              accent.withValues(alpha: 0.45),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: () {
                                    if (state.downloadedPath != null) {
                                      ref
                                          .read(platformServiceProvider)
                                          .installApk(state.downloadedPath!);
                                    } else {
                                      ref
                                          .read(selfUpdaterProvider.notifier)
                                          .downloadAndInstallGithubUpdate();
                                    }
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                      horizontal: 12,
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          state.downloadedPath != null
                                              ? Icons.install_mobile_rounded
                                              : Icons.download_rounded,
                                          size: 19,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            state.downloadedPath != null
                                                ? 'Abhi Install Karo'
                                                : (state.error != null
                                                    ? 'Phir Try Karo'
                                                    : 'Abhi Update Karo'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 15,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cute 3D-style anime character for the update pop-up: today's character
/// bobbing gently with a bouncing hand pointing down at the feature list.
/// Uses the existing 7 character assets; reduced-motion keeps it static.
class _UpdateCharacterPointer extends ConsumerStatefulWidget {
  const _UpdateCharacterPointer();
  @override
  ConsumerState<_UpdateCharacterPointer> createState() =>
      _UpdateCharacterPointerState();
}

class _UpdateCharacterPointerState extends ConsumerState<_UpdateCharacterPointer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (KadakMotion.isReducedMotion(context)) {
      _c.stop();
      _c.value = 0.25;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final variant = ref.watch(characterProvider).currentVariant();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value);
        return SizedBox(
          width: 92,
          height: 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: -6 - t * 5,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateY((t - 0.5) * 0.35)
                    ..rotateZ((t - 0.5) * 0.05),
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.75), width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: variant.primary.withValues(alpha: 0.55),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      variant.assetPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: Colors.white24,
                        child: Icon(variant.icon, color: Colors.white, size: 34),
                      ),
                    ),
                  ),
                ),
              ),
              // Bouncing pointing hand toward the feature list below.
              Positioned(
                right: 0,
                bottom: 2 + t * 10,
                child: Transform.rotate(
                  angle: 0.5 + (t - 0.5) * 0.25,
                  child: const Text('👇', style: TextStyle(fontSize: 30)),
                ),
              ),
              Positioned(
                left: 2,
                bottom: 16 + t * 6,
                child: const Text('✨', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        );
      },
    );
  }
}
