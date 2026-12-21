// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/logic/catalog_logic.dart';
import '../../core/logic/nav_logic.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/widgets/kadak_empty_state.dart';

/// Ek asal section ki poori list — Editor's Picks, Trending, Today's
/// Pick, New Releases, All Apps, Bookmarks (saved apps). Drawer aur
/// home quick tiles yahin khulte hain. Data hamesha catalog se; khaali
/// section par sach wala empty state, nakli listing kabhi nahi.
class AppListScreen extends ConsumerWidget {
  final String kind;

  const AppListScreen({super.key, required this.kind});

  ({String title, String subtitle, List<StoreApp> apps}) _resolve(
    CatalogState catalog,
  ) {
    final feed = catalog.feed;
    switch (kind) {
      case KadakAppListKind.editorsPicks:
        final picks = editorsPicks(
          feed,
          latestPostSlugs: catalog.latestPostSlugs,
        );
        return (
          title: "Editor's Picks",
          subtitle: switch (picks.source) {
            EditorsPicksSource.latestPost =>
              'Tech Kadak ke latest post wale apps',
            EditorsPicksSource.devPicks => 'Dev picks — asal catalog se',
            EditorsPicksSource.featured => 'Featured apps — asal catalog se',
            EditorsPicksSource.none => 'Abhi koi pick nahi hai',
          },
          apps: picks.apps,
        );
      case KadakAppListKind.trending:
        return (
          title: 'Trending Apps',
          subtitle: 'Trending flag aur asal GitHub stars se',
          apps: feed.trending,
        );
      case KadakAppListKind.todaysPick:
        return (
          title: "Today's Pick",
          subtitle: 'Aaj add hue apps',
          apps: todaysNewApps(catalog.allKnownApps),
        );
      case KadakAppListKind.newReleases:
        return (
          title: 'New Releases',
          subtitle: 'Sabse nayi asal release date pehle',
          apps: feed.recentlyReleased,
        );
      case KadakAppListKind.bookmarks:
        final saved =
            catalog.allKnownApps
                .where((a) => catalog.favoriteIds.contains(a.id))
                .toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              );
        return (
          title: 'Bookmarks',
          subtitle: 'Tumhare save kiye hue apps',
          apps: saved,
        );
      case KadakAppListKind.allApps:
      default:
        return (
          title: 'All Apps',
          subtitle: 'Poori library, A–Z',
          apps: sortCatalogApps(catalog.allKnownApps, CatalogSort.nameAZ),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final catalog = ref.watch(catalogProvider);
    final hapticFeedback = ref.watch(
      settingsProvider.select((p) => p.hapticFeedback),
    );
    final resolved = _resolve(catalog);
    final apps = resolved.apps;

    return KadakGradientScaffold(
      appBar: AppBar(title: Text(resolved.title)),
      body: apps.isEmpty
          ? KadakEmptyState(
              kind: kind == KadakAppListKind.bookmarks
                  ? KadakEmptyKind.emptyBookmarks
                  : KadakEmptyKind.emptySection,
              onAction: () => context.go('/search'),
              actionLabelOverride: 'Apps Khojo',
            )
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            resolved.subtitle,
                            style: TextStyle(color: tokens.textSecondary),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.primary.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: tokens.primary.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            '${apps.length} apps',
                            style: TextStyle(
                              color: tokens.primary,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                  sliver: SliverGrid.builder(
                    gridDelegate: kadakResponsiveGridDelegate(
                      maxCrossAxisExtent: 210,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.92,
                      textScale: MediaQuery.textScalerOf(context).scale(1),
                    ),
                    itemCount: apps.length,
                    itemBuilder: (context, index) {
                      final app = apps[index];
                      final installed = app.packageName != null
                          ? catalog.installedPackages[app.packageName!]
                          : null;
                      final hasUpdate =
                          installed != null &&
                          app.latestVersion != null &&
                          compareSemVer(
                                app.latestVersion!,
                                installed.versionName,
                              ) >
                              0;
                      return AppCard(
                        key: ValueKey('$kind-${app.id}'),
                        app: app,
                        gridTile: true,
                        enableHero: false,
                        isFavorite: catalog.favoriteIds.contains(app.id),
                        isInstalled: installed != null,
                        hasUpdate: hasUpdate,
                        enableHaptics: hapticFeedback,
                        onFavoriteTap: () => ref
                            .read(catalogProvider.notifier)
                            .toggleFavorite(app.id),
                        onTap: () => context.push('/app/${app.id}', extra: app),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
