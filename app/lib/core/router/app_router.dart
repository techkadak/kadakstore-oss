// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admin/admin_console_screen.dart';
import '../../features/app_details/app_details_screen.dart';
import '../../features/auth/auth_screen.dart';
import '../../features/discover/discover_screen.dart';
import '../../features/downloads/downloads_screen.dart';
import '../../features/search/search_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash_onboarding/splash_onboarding_screen.dart';
import '../../features/theme_studio/theme_studio_screen.dart';
import '../../features/updater/self_update_screen.dart';
import '../models/models.dart';
import '../providers/app_providers.dart';
import '../theme/kadak_theme.dart';
import '../widgets/glass_surface.dart';
import '../widgets/kadak_bottom_nav.dart';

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
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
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
      ],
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
  ],
);

class _MainNavigationShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  const _MainNavigationShell({required this.navigationShell});

  @override
  ConsumerState<_MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends ConsumerState<_MainNavigationShell> {
  String? _promptedTag;

  void _showUpdateDialog(SelfUpdateInfo info) {
    showDialog<void>(
      context: context,
      barrierDismissible: !info.isMandatory,
      builder: (ctx) => PopScope(
        canPop: !info.isMandatory,
        child: AlertDialog(
          title: Text(info.isMandatory
              ? 'Critical Update Required (v${info.latestVersion})'
              : 'Update Available (v${info.latestVersion})'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Signed GitHub Release • ${formatBytes(info.apkSizeBytes)}',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Text(
                  info.releaseNotes.isEmpty
                      ? 'New features, security verification improvements, and bug fixes.'
                      : info.releaseNotes,
                  maxLines: 8,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          actions: [
            if (!info.isMandatory)
              TextButton(
                onPressed: () {
                  ref.read(selfUpdaterProvider.notifier).dismissDialog();
                  Navigator.pop(ctx);
                },
                child: const Text('Later'),
              ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/self-update');
              },
              icon: const Icon(Icons.system_update_rounded, size: 18),
              label: const Text('Update Now'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SelfUpdateState>(selfUpdaterProvider, (prev, next) {
      if (next.hasGithubUpdate &&
          !next.dismissed &&
          next.availableUpdate != null &&
          _promptedTag != next.availableUpdate!.tagName) {
        _promptedTag = next.availableUpdate!.tagName;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showUpdateDialog(next.availableUpdate!);
        });
      }
    });

    final tasks = ref.watch(downloadManagerProvider);
    final prefs = ref.watch(settingsProvider);
    final activeCount = tasks
        .where((t) =>
            t.status == DownloadStatus.downloading ||
            t.status == DownloadStatus.queued ||
            t.status == DownloadStatus.verifying)
        .length;

    return KadakGradientScaffold(
      body: widget.navigationShell,
      bottomNavigationBar: KadakBottomNav(
        currentIndex: widget.navigationShell.currentIndex,
        enableHaptics: prefs.hapticFeedback,
        onSelect: (index) => widget.navigationShell.goBranch(
          index,
          initialLocation: index == widget.navigationShell.currentIndex,
        ),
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
        ],
      ),
    );
  }
}
