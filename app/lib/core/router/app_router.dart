import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/admin_console_screen.dart';
import '../../features/ai_assistant/providers/ai_assistant_provider.dart';
import '../../features/ai_assistant/screens/ai_assistant_hub_screen.dart';
import '../../features/ai_assistant/screens/ai_permissions_screen.dart';
import '../../features/ai_assistant/screens/ai_provider_manager_screen.dart';
import '../../features/ai_assistant/screens/ai_settings_screen.dart';
import '../../features/ai_assistant/screens/riddhi_voice_packs_screen.dart';
import '../../features/app_details/app_details_screen.dart';
import '../../features/auth/auth_screen.dart';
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
import '../../features/settings/settings_screen.dart';
import '../../features/splash_onboarding/splash_onboarding_screen.dart';
import '../../features/theme_studio/theme_studio_screen.dart';
import '../../features/updater/self_update_screen.dart';
import '../models/models.dart';
import '../providers/app_providers.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';
import '../widgets/expandable_dock_menu.dart';
import '../widgets/glass_surface.dart';
import '../widgets/kadak_bottom_nav.dart';
import '../widgets/orbital_bookmarks_sheet.dart';
import '../widgets/social_promo_popup.dart';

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
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => _MainNavigationShell(navigationShell: navigationShell),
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
              path: '/ai',
              builder: (_, _) => const AiAssistantHubScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/ai/providers',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const AiProviderManagerScreen()),
    ),
    GoRoute(
      path: '/ai/permissions',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const AiPermissionsScreen()),
    ),
    GoRoute(
      path: '/ai/settings',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const AiSettingsScreen()),
    ),
    GoRoute(
      path: '/ai/voice-packs',
      pageBuilder: (ctx, state) => _kadakPage(ctx, state, const RiddhiVoicePacksScreen()),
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
      if (ref.read(aiAssistantProvider).pendingRouteNavigation == '/ai') {
        ref.read(aiAssistantProvider.notifier).clearPendingRouteNavigation();
        widget.navigationShell.goBranch(5);
      }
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

  @override
  Widget build(BuildContext context) {
    ref.listen<SelfUpdateState>(selfUpdaterProvider, (prev, next) {
      _maybePrompt(next);
    });
    ref.listen<String?>(
      aiAssistantProvider.select((s) => s.pendingRouteNavigation),
      (prev, next) {
        if (next == '/ai' && mounted) {
          ref.read(aiAssistantProvider.notifier).clearPendingRouteNavigation();
          widget.navigationShell.goBranch(5);
        }
      },
    );

    final tasks = ref.watch(downloadManagerProvider);
    final prefs = ref.watch(settingsProvider);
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

    return KadakGradientScaffold(
      body: Stack(
        children: [
          Positioned.fill(child: widget.navigationShell),
          if (liveTask != null)
            Positioned(
              left: 18,
              right: 18,
              bottom: 92,
              child: SafeArea(
                top: false,
                child: KadakSurface(
                  borderRadius: 999,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  onTap: () => widget.navigationShell.goBranch(2),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          value: liveTask.status == DownloadStatus.verifying ? null : liveTask.progress,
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
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          final mgr = ref.read(downloadManagerProvider.notifier);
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
                  final saved = cat.allKnownApps.where((a) => cat.favoriteIds.contains(a.id)).toList();
                  showOrbitalBookmarkVaultSheet(context, saved, cat.allKnownApps);
                },
              ),
              ExpandableMenuAction(
                icon: Icons.casino_outlined,
                label: 'Surprise Me',
                onTap: () {
                  final pool = ref.read(catalogProvider).allKnownApps;
                  if (pool.isEmpty) return;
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
      ),
      bottomNavigationBar: KadakBottomNav(
        currentIndex: widget.navigationShell.currentIndex,
        enableHaptics: prefs.hapticFeedback,
        menuOpen: _menuOpen,
        onMenuToggle: () => setState(() => _menuOpen = !_menuOpen),
        onSelect: (index) {
          if (_menuOpen) setState(() => _menuOpen = false);
          widget.navigationShell.goBranch(
            index,
            initialLocation: index == widget.navigationShell.currentIndex,
          );
        },
        destinations: [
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
            icon: Icons.auto_awesome_outlined,
            activeIcon: Icons.auto_awesome_rounded,
            label: 'AI',
          ),
        ],
      ),
    );
  }
}

class _InAppUpdatePopupDialog extends ConsumerWidget {
  final SelfUpdateInfo info;
  const _InAppUpdatePopupDialog({required this.info});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(selfUpdaterProvider);
    final tokens = context.tokens;

    final notesLines = info.releaseNotes
        .split('\n')
        .map((l) => l.trim().replaceFirst(RegExp(r'^[-*•]\s*'), ''))
        .where((l) => l.isNotEmpty && !l.startsWith('#'))
        .take(6)
        .toList();

    return PopScope(
      canPop: !info.isMandatory && !state.downloading,
      child: AlertDialog(
        titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: (info.isMandatory ? tokens.danger : tokens.primary).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.system_update_rounded,
                color: info.isMandatory ? tokens.danger : tokens.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    info.isMandatory ? 'Critical Update Ready' : 'App Update Available',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'v${state.currentVersion} → v${info.latestVersion}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(color: tokens.primary),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Signed GitHub Release • ${formatBytes(info.apkSizeBytes)}${info.apkSha256 != null ? ' • SHA-256' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Text("What's New", style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              if (notesLines.isEmpty)
                const Text('New features, UI improvements, and bug fixes.')
              else
                ...notesLines.map(
                  (line) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.check_circle_rounded, size: 15, color: tokens.success),
                        const SizedBox(width: 6),
                        Expanded(child: Text(line, style: Theme.of(context).textTheme.bodySmall)),
                      ],
                    ),
                  ),
                ),
              if (state.downloading) ...[
                const SizedBox(height: 14),
                LinearProgressIndicator(value: state.downloadProgress),
                const SizedBox(height: 6),
                Text(
                  '${(state.downloadProgress * 100).toStringAsFixed(0)}% downloading & verifying checksum...',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
              if (state.error != null) ...[
                const SizedBox(height: 10),
                Text(
                  state.error!,
                  style: TextStyle(color: tokens.danger, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        actions: [
          if (!info.isMandatory && !state.downloading)
            TextButton(
              onPressed: () {
                ref.read(selfUpdaterProvider.notifier).dismissDialog();
                Navigator.pop(context);
              },
              child: const Text('Later'),
            ),
          if (!state.downloading)
            FilledButton.icon(
              onPressed: () {
                if (state.downloadedPath != null) {
                  ref.read(platformServiceProvider).installApk(state.downloadedPath!);
                } else {
                  ref.read(selfUpdaterProvider.notifier).downloadAndInstallGithubUpdate();
                }
              },
              icon: Icon(
                state.downloadedPath != null ? Icons.install_mobile_rounded : Icons.download_rounded,
                size: 18,
              ),
              label: Text(
                state.downloadedPath != null
                    ? 'Install Update'
                    : (state.error != null ? 'Retry Update' : 'Update Now'),
              ),
            ),
        ],
      ),
    );
  }
}
