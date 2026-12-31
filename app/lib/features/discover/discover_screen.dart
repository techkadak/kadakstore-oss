import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/animations/kadak_animations.dart';
import '../../core/config/app_config.dart';
import '../../core/logic/catalog_logic.dart';
import '../../core/logic/featured_logic.dart';
import '../../core/widgets/featured_app_card.dart';
import '../../core/logic/nav_logic.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/kadak_power_features.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/stacked_deck_cards.dart';
import '../member_card/dp_provider.dart';
import '../kadak2027/kadak2027_screen.dart';
import 'home_sections.dart';
import 'reel_section.dart';
import 'top_apps_arena.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../../core/widgets/kadak_motion.dart';
import '../../core/widgets/kadak_pull_refresh.dart';
import '../../core/widgets/headline_ticker.dart';
import '../../core/widgets/kadak_shimmer.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/widgets/kadak_empty_state.dart';
import '../../core/widgets/kadak_animation_styles.dart';
import '../../core/winter/winter_snow.dart';
import '../../core/widgets/new_year_banner_carousel.dart';
import '../../core/widgets/new_year_countdown.dart';
import '../../core/logic/app_icon_logic.dart';
import '../../core/theme/premium_design.dart';
import '../../core/ui_themes/theme_components.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final PageController _spotlightCtrl = PageController(viewportFraction: 0.88);
  int _selectedFeedTab = 0;
  bool? _feedGridOverride;

  static const _feedTabs = [
    'Daily Radar',
    'Trending',
    'Recently Released',
    'Recently Updated',
    'Popular',
    'Hidden Gems',
    'Dev Picks',
  ];

  @override
  void dispose() {
    _spotlightCtrl.dispose();
    super.dispose();
  }

  List<StoreApp> _appsForTab(DiscoverFeed feed) {
    switch (_selectedFeedTab) {
      case 0:
        return feed.dailyRadar;
      case 1:
        return feed.trending;
      case 2:
        return feed.recentlyReleased;
      case 3:
        return feed.recentlyUpdated;
      case 4:
        return feed.popular;
      case 5:
        return feed.hiddenGems;
      case 6:
        return feed.devPicks;
      default:
        return feed.dailyRadar;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Granular watches: a favorite toggle, download tick or unrelated
    // settings change must not rebuild the whole Discover screen.
    final feed = ref.watch(catalogProvider.select((c) => c.feed));
    final refreshing = ref.watch(catalogProvider.select((c) => c.refreshing));
    final loading = ref.watch(catalogProvider.select((c) => c.loading));
    final catalogError = ref.watch(catalogProvider.select((c) => c.error));
    final dataSource = ref.watch(catalogProvider.select((c) => c.dataSource));
    final allKnownApps = ref.watch(
      catalogProvider.select((c) => c.allKnownApps),
    );
    final appsWithUpdates = ref.watch(
      catalogProvider.select((c) => c.appsWithUpdates),
    );
    final favoriteIds = ref.watch(catalogProvider.select((c) => c.favoriteIds));
    final installedPackages = ref.watch(
      catalogProvider.select((c) => c.installedPackages),
    );
    final authUser = ref.watch(authProvider.select((a) => a.user));
    final hapticFeedback = ref.watch(
      settingsProvider.select((p) => p.hapticFeedback),
    );
    final spotlightStyle = ref.watch(
      settingsProvider.select((p) => p.theme.spotlightStyle),
    );
    final latestPostSlugs = ref.watch(
      catalogProvider.select((c) => c.latestPostSlugs),
    );
    final reels = ref.watch(catalogProvider.select((c) => c.reels));
    final trendingTop3Slugs = ref.watch(
      catalogProvider.select((c) => c.trendingTop3Slugs),
    );
    final trendingDate = ref.watch(
      catalogProvider.select((c) => c.trendingDate),
    );
    // v3.15.0 featured/headline: catalog wala jeete, warna owner
    // ka local save (sirf is phone par). Expiry build par check —
    // untilDate guzra toh home bilkul pehle jaisa.
    final catalogFeatured = ref.watch(
      catalogProvider.select((c) => c.featured),
    );
    final catalogHeadline = ref.watch(
      catalogProvider.select((c) => c.headline),
    );
    final ownerPromo = ref.watch(ownerPromoProvider);
    final promoNow = DateTime.now();
    final activeFeatured = isFeaturedActive(catalogFeatured, promoNow)
        ? catalogFeatured
        : (isFeaturedActive(ownerPromo.featured, promoNow)
              ? ownerPromo.featured
              : null);
    final activeHeadline = isHeadlineActive(catalogHeadline, promoNow)
        ? catalogHeadline
        : (isHeadlineActive(ownerPromo.headline, promoNow)
              ? ownerPromo.headline
              : null);
    final featuredCatalogApp = activeFeatured?.slug == null
        ? null
        : allKnownApps.where((a) => a.id == activeFeatured!.slug).firstOrNull;
    final headlineDesign = ref.watch(
      settingsProvider.select((p) => p.theme.headlineDesign),
    );
    final updater = ref.watch(
      selfUpdaterProvider.select(
        (u) => (
          hasUpdate: u.hasGithubUpdate,
          dismissed: u.dismissed,
          version: u.availableUpdate?.latestVersion,
        ),
      ),
    );
    final tokens = context.tokens;
    final textScaler = MediaQuery.textScalerOf(context);
    // Phase 9 QA: Compact Home Header switch pehle dead tha (koi
    // consumer nahi) — ab asal mein header chhota karta hai.
    final compactHeader = tokens.compactHeader;

    final activeList = _appsForTab(feed);
    final heroIndexes = firstOccurrenceIndexes(activeList);
    final spotlightHeroIndexes = firstOccurrenceIndexes(feed.spotlight);
    // Phase B home derivations — real catalog data only.
    final todaysApps = todaysNewApps(allKnownApps);
    // Today's Pick sirf asal aaj-add hue apps par dikhta hai; khaali
    // ho toh section hi nahi (trending ko Today's Pick nahi bolenge).
    final picks = editorsPicks(feed, latestPostSlugs: latestPostSlugs);
    final recommended = recommendedApps(feed);
    final ossCollection = openSourceCollection(allKnownApps);
    final libraryRail = permanentLibraryRail(allKnownApps);
    final catCounts = categoryCounts(allKnownApps);

    final winter = tokens.isWinter;
    return SafeArea(
      bottom: false,
      child: NotificationListener<ScrollNotification>(
        // Winter scroll wind: tez scroll = tez hawa, flakes behte hain.
        onNotification: (n) {
          if (winter && n.depth == 0) {
            if (n is ScrollUpdateNotification) {
              winterScrollWind.value = ((n.scrollDelta ?? 0) / 36).clamp(
                -1.0,
                1.0,
              );
            } else if (n is ScrollEndNotification) {
              winterScrollWind.value = 0;
            }
          }
          return false;
        },
        child: KadakPullRefresh(
          onRefresh: () => ref.read(catalogProvider.notifier).refreshFeed(),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // Phase 4 premium home top (ui-ref-11): menu, logo,
              // bell (dot sirf asal update par), avatar, Hello poora
              // naam, search, headline ticker, quick tiles, hero
              // character (pin wala hi dikhta hai).
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    compactHeader ? 6 : 14,
                    16,
                    4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _HomeIconButton(
                            icon: Icons.menu_rounded,
                            tooltip: 'Menu',
                            onTap: () {
                              final scaffold = Scaffold.maybeOf(context);
                              if (scaffold != null && scaffold.hasDrawer) {
                                scaffold.openDrawer();
                              }
                            },
                          ),
                          const SizedBox(width: 10),
                          // Phase 7 Neon Pulse logo par.
                          NeonPulse(
                            borderRadius: 13,
                            isHomeSurface: true,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: tokens.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset(
                                'assets/images/kadakstore_logo.webp',
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.bolt_rounded,
                                  color: tokens.primary,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kadak Store',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                                Text(
                                  'by Tech Kadak',
                                  style: TextStyle(
                                    color: tokens.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _HomeIconButton(
                            icon: Icons.notifications_outlined,
                            tooltip: 'Notifications',
                            badgeCount:
                                appsWithUpdates.length +
                                ((updater.hasUpdate && !updater.dismissed)
                                    ? 1
                                    : 0),
                            onTap: () => appsWithUpdates.isNotEmpty
                                ? context.go('/downloads')
                                : (updater.hasUpdate && !updater.dismissed)
                                ? context.push('/self-update')
                                : context.go('/downloads'),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => context.go('/settings'),
                            onLongPress: () => showDpPicker(context, ref),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: tokens.border,
                                  width: 1.5,
                                ),
                              ),
                              child: KadakAvatar(
                                radius: 21,
                                avatarUrl: authUser?.avatarUrl,
                                backgroundColor: tokens.secondary.withValues(
                                  alpha: 0.18,
                                ),
                                iconColor: tokens.secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: compactHeader ? 6 : 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Naam poora dikhega — kata/truncate kabhi nahi.
                                Text(
                                  tokens.customGreetingName.trim().isNotEmpty
                                      ? 'Hello, ${tokens.customGreetingName.trim()} 👋'
                                      : (authUser?.displayName != null &&
                                                authUser!.displayName.isNotEmpty
                                            ? 'Hello, ${authUser.displayName} 👋'
                                            : 'Hello 👋'),
                                  softWrap: true,
                                  style:
                                      (compactHeader
                                              ? Theme.of(
                                                  context,
                                                ).textTheme.headlineSmall
                                              : Theme.of(
                                                  context,
                                                ).textTheme.headlineMedium)
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                          ),
                                ),
                                if (!compactHeader) const SizedBox(height: 4),
                                if (!compactHeader)
                                  Text(
                                    'Discover the best Open Source Apps',
                                    style: TextStyle(
                                      color: tokens.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                SizedBox(height: compactHeader ? 4 : 8),
                                Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: refreshing
                                            ? tokens.warning
                                            : tokens.success,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        refreshing
                                            ? 'Catalog sync ho raha hai…'
                                            : '${allKnownApps.length} apps • ${dataSource.toUpperCase()}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.labelSmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          HeroCharacterSlot(
                            size: kadakScaledRailHeight(
                              compactHeader ? 64 : 104,
                              textScaler,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SpringPress(
                        onTap: () => context.go('/search'),
                        child: SnowCap(
                          enabled: winter,
                          seed: 1,
                          height: tokens.winterVariant.spec.snowCapHeight,
                          child: IgnorePointer(
                            child: KadakSurface(
                              frozenSeed: 1,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 13,
                              ),
                              borderRadius: switch (tokens.premiumColorTheme) {
                                PremiumColorTheme.cupertinoStore => 14,
                                PremiumColorTheme.playMaterial => 28,
                                PremiumColorTheme.neonArena => 16,
                                PremiumColorTheme.softCloud => 22,
                                PremiumColorTheme.paperCraft => 10,
                                PremiumColorTheme.claymorphism => 999,
                                _ => tokens.premiumColorTheme.searchRadius,
                              },
                              onTap: () => context.go('/search'),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.search_rounded,
                                    size: 21,
                                    color: tokens.textSecondary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Search apps, tools, ya repositories…',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      UiThemeHomeStrip(
                        totalApps: allKnownApps.length,
                        updatesCount: appsWithUpdates.length,
                        categoriesCount: catCounts.length,
                        onCategories: () => context.go('/categories'),
                        onTrending: () => context.push(
                          KadakAppListKind.route(KadakAppListKind.trending),
                        ),
                        onDownloads: () => context.go('/downloads'),
                      ),
                      const SizedBox(height: 12),
                      HeadlineTicker(
                        design: headlineDesign,
                        headlines: [
                          if (activeHeadline != null) activeHeadline.text,
                          if (winter) winterAnnouncement,
                          ...homeHeadlines(
                            totalApps: allKnownApps.length,
                            newTodayCount: todaysApps.length,
                            updatesCount: appsWithUpdates.length,
                          ),
                        ],
                      ),
                      if (activeFeatured != null) ...[
                        const SizedBox(height: 12),
                        FeaturedAppCard(
                          featured: activeFeatured,
                          catalogApp: featuredCatalogApp,
                          onTap: () {
                            final app = featuredCatalogApp;
                            if (app != null) {
                              context.push('/app/${app.id}', extra: app);
                            } else {
                              final uri = Uri.tryParse(activeFeatured.link);
                              if (uri != null) {
                                launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            }
                          },
                        ),
                      ],
                      // New Year 2027 countdown (2026-12-28, Rohit):
                      // 1 Jan 2027 tak live tick, phir celebration,
                      // phir khud hide — auto-expire, koi setting nahi.
                      if (newYearPhaseFor(newYearNow()) !=
                          NewYearPhase.hidden) ...[
                        const SizedBox(height: 12),
                        // Upar banner carousel (pages swap, live
                        // countdown page), neeche countdown card.
                        // Sirf 1 Jan 2027 tak; 2 Jan se sab hide.
                        NewYearBannerCarousel(
                          onExplore: () => context.push(
                            KadakAppListKind.route(KadakAppListKind.allApps),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const NewYearCountdownCard(),
                      ],
                      const SizedBox(height: 14),
                      SizedBox(
                        height: kadakScaledRailHeight(84, textScaler),
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _QuickTile(
                              icon: Icons.grid_view_rounded,
                              label: 'All Apps',
                              onTap: () => context.push(
                                KadakAppListKind.route(
                                  KadakAppListKind.allApps,
                                ),
                              ),
                            ),
                            _QuickTile(
                              icon: Icons.star_rounded,
                              label: "Editor's Picks",
                              onTap: () => context.push(
                                KadakAppListKind.route(
                                  KadakAppListKind.editorsPicks,
                                ),
                              ),
                            ),
                            _QuickTile(
                              icon: Icons.local_fire_department_rounded,
                              label: 'Trending',
                              onTap: () => context.push(
                                KadakAppListKind.route(
                                  KadakAppListKind.trending,
                                ),
                              ),
                            ),
                            _QuickTile(
                              icon: Icons.emoji_events_outlined,
                              label: "Today's Pick",
                              onTap: () => context.push(
                                KadakAppListKind.route(
                                  KadakAppListKind.todaysPick,
                                ),
                              ),
                            ),
                            _QuickTile(
                              icon: Icons.layers_outlined,
                              label: 'Categories',
                              onTap: () => context.go('/categories'),
                            ),
                            _QuickTile(
                              icon: Icons.emoji_events_outlined,
                              label: 'Leaderboard',
                              onTap: () =>
                                  _showLeaderboardSheet(context, allKnownApps),
                            ),
                            _QuickTile(
                              icon: Icons.build_circle_outlined,
                              label: 'Tools',
                              onTap: () => context.go('/search?category=tools'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Video 2: Playful Elastic Pull-to-Refresh Header Banner
              SliverToBoxAdapter(
                child: KadakAnimatedRefreshBanner(
                  refreshing: refreshing,
                  subtitle:
                      'Catalog sync ho raha hai…', // Phase 9 QA: nakli ginti hati
                ),
              ),

              // Update Available Banner if a new GitHub Release of KadakStore OSS exists
              if (updater.hasUpdate && !updater.dismissed)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: KadakSurface(
                      padding: const EdgeInsets.all(14),
                      borderColor: tokens.primary.withValues(alpha: 0.5),
                      onTap: () => context.push('/self-update'),
                      child: Row(
                        children: [
                          Icon(
                            Icons.system_update_rounded,
                            color: tokens.primary,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'KadakStore v${updater.version} available',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  'Tap to inspect changelog & install signed GitHub release.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 16,
                            color: tokens.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              if (appsWithUpdates.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                    child: KadakSurface(
                      padding: const EdgeInsets.all(14),
                      borderColor: tokens.secondary.withValues(alpha: 0.5),
                      onTap: () => context.go('/downloads'),
                      child: Row(
                        children: [
                          Icon(
                            Icons.new_releases_rounded,
                            color: tokens.secondary,
                            size: 26,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${appsWithUpdates.length} Installed App Update(s) Ready',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  appsWithUpdates
                                      .map(
                                        (a) => '${a.name} v${a.latestVersion}',
                                      )
                                      .take(3)
                                      .join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            onPressed: () {
                              ref
                                  .read(downloadManagerProvider.notifier)
                                  .enqueueManyApps(appsWithUpdates);
                              context.go('/downloads');
                            },
                            child: const Text('Update All'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              if (catalogError != null)
                SliverToBoxAdapter(
                  child: KadakEmptyState(
                    kind: KadakEmptyKind.offline,
                    detail: catalogError,
                    compact: true,
                    onAction: () =>
                        ref.read(catalogProvider.notifier).refreshFeed(),
                  ),
                ),

              // Aaj ki Reel (v3.19.0): ek side 9:16 reel, doosri
              // side us reel ke apps, wahi se download. Data
              // website catalog se, roz bina app update ke badle.
              if (reels.isNotEmpty)
                SliverToBoxAdapter(
                  child: ReelSection(
                    reels: reels,
                    allApps: allKnownApps,
                    installedIds: {
                      for (final a in allKnownApps)
                        if (a.packageName != null &&
                            installedPackages.containsKey(a.packageName))
                          a.id,
                    },
                    onAppTap: (app) =>
                        context.push('/app/${app.id}', extra: app),
                    onDownloadTap: (app) async {
                      final started = await ref
                          .read(downloadManagerProvider.notifier)
                          .enqueueAppDownload(app);
                      if (started && context.mounted) {
                        context.go('/downloads');
                      }
                    },
                  ),
                ),

              // 2027 top-5 (v3.23.0): App of the Day + Roz ke 5,
              // tap par poori 2027 screen (Hinglish search,
              // collections/share card, wishlist/updates).
              const SliverToBoxAdapter(child: Kadak2027HomeSection()),

              // Today's Top Apps Award Arena (v3.10.0): asal signals +
              // date-seed rotation, roz khud update. Tap = App Details.
              SliverToBoxAdapter(
                child: TopAppsArena(
                  apps: allKnownApps,
                  trendingIds: feed.trending.map((a) => a.id).toList(),
                  dailyRadarIds: feed.dailyRadar.map((a) => a.id).toList(),
                  trendingTop3Slugs: trendingTop3Slugs,
                  trendingDate: trendingDate,
                  favoriteIds: favoriteIds,
                  installedIds: {
                    for (final a in allKnownApps)
                      if (a.packageName != null &&
                          installedPackages.containsKey(a.packageName))
                        a.id,
                  },
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                ),
              ),

              // Editor's Picks (asal source par hi; khaali ho toh chhupa)
              if (picks.apps.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: GlassReveal(
                      borderRadius: 24,
                      child: ParallaxDepth(
                        factor: 0.05,
                        maxOffset: 12,
                        child: ShimmerSweep(
                          borderRadius: 24,
                          child: _EditorsPicksBanner(
                            subtitle: switch (picks.source) {
                              EditorsPicksSource.latestPost =>
                                'Tech Kadak ke latest post wale apps',
                              EditorsPicksSource.devPicks =>
                                'Dev picks — asal catalog se',
                              EditorsPicksSource.featured =>
                                'Featured apps — asal catalog se',
                              EditorsPicksSource.none => '',
                            },
                            onTap: () => context.push(
                              KadakAppListKind.route(
                                KadakAppListKind.editorsPicks,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: HomeAppRail(
                    title: "Editor's Picks",
                    apps: picks.apps,
                    favoriteIds: favoriteIds,
                    installedPackages: installedPackages,
                    enableHaptics: hapticFeedback,
                    onAppTap: (app) =>
                        context.push('/app/${app.id}', extra: app),
                    onFavoriteTap: (app) => ref
                        .read(catalogProvider.notifier)
                        .toggleFavorite(app.id),
                    onSeeAll: () => context.push(
                      KadakAppListKind.route(KadakAppListKind.editorsPicks),
                    ),
                  ),
                ),
              ],

              // Trending (trending flag + asal stars)
              SliverToBoxAdapter(
                child: HomeAppRail(
                  title: 'Trending',
                  subtitle: 'Trending flag aur asal GitHub stars se',
                  apps: feed.trending,
                  favoriteIds: favoriteIds,
                  installedPackages: installedPackages,
                  enableHaptics: hapticFeedback,
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                  onFavoriteTap: (app) =>
                      ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                  onSeeAll: () => context.push(
                    KadakAppListKind.route(KadakAppListKind.trending),
                  ),
                ),
              ),

              // Today's Pick hero (asal aaj-add count) + crown deck
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                  child: DailyNewAppsHero(
                    showCharacter: false,
                    newTodayCount: todaysApps.length,
                    onExplore: () => context.push(
                      KadakAppListKind.route(KadakAppListKind.todaysPick),
                    ),
                  ),
                ),
              ),
              if (todaysApps.isNotEmpty)
                SliverToBoxAdapter(
                  child: TodaysAppsDeck(
                    title: "Today's Pick",
                    subtitle:
                        'Aaj add hue — crown wale fresh drops, swipe karo',
                    apps: todaysApps,
                    showCrown: true,
                    favoriteIds: favoriteIds,
                    installedPackages: installedPackages,
                    onAppTap: (app) =>
                        context.push('/app/${app.id}', extra: app),
                    onInstallTap: (app) => ref
                        .read(downloadManagerProvider.notifier)
                        .enqueueAppDownload(app),
                    onFavoriteTap: (app) => ref
                        .read(catalogProvider.notifier)
                        .toggleFavorite(app.id),
                    onSeeAll: () => context.push(
                      KadakAppListKind.route(KadakAppListKind.todaysPick),
                    ),
                  ),
                ),

              // New Releases (asal release date se)
              SliverToBoxAdapter(
                child: HomeAppRail(
                  title: 'New Releases',
                  subtitle: 'Sabse nayi asal release date pehle',
                  apps: feed.recentlyReleased,
                  favoriteIds: favoriteIds,
                  installedPackages: installedPackages,
                  enableHaptics: hapticFeedback,
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                  onFavoriteTap: (app) =>
                      ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                  onSeeAll: () => context.push(
                    KadakAppListKind.route(KadakAppListKind.newReleases),
                  ),
                ),
              ),

              // #4: Story-Style "Today's 15 Fresh Drops" Strip
              if (feed.dailyRadar.isNotEmpty)
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Today's 15 Fresh Drops",
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Row(
                              children: [
                                ActionChip(
                                  avatar: Icon(
                                    Icons.bolt_rounded,
                                    size: 14,
                                    color: tokens.secondary,
                                  ),
                                  label: const Text('Pulse'),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () => context.push('/pulse'),
                                ),
                                const SizedBox(width: 6),
                                ActionChip(
                                  avatar: Icon(
                                    Icons.casino_outlined,
                                    size: 14,
                                    color: tokens.textSecondary,
                                  ),
                                  label: const Text('Surprise'),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    final pool = allKnownApps;
                                    if (pool.isEmpty) return;
                                    final pick =
                                        pool[math.Random().nextInt(
                                          pool.length,
                                        )];
                                    context.push(
                                      '/app/${pick.id}',
                                      extra: pick,
                                    );
                                  },
                                ),
                                const SizedBox(width: 6),
                                ActionChip(
                                  avatar: Icon(
                                    Icons.track_changes_rounded,
                                    size: 14,
                                    color: tokens.textSecondary,
                                  ),
                                  label: const Text('Track'),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () =>
                                      _showTrackRepoDialog(context),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: kadakScaledRailHeight(92, textScaler),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemCount: feed.dailyRadar.take(15).length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, idx) {
                            final app = feed.dailyRadar[idx];
                            return SpringPress(
                              onTap: () =>
                                  context.push('/app/${app.id}', extra: app),
                              child: SizedBox(
                                width: 66,
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(2.5),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          colors: [
                                            tokens.secondary,
                                            tokens.primary,
                                          ],
                                        ),
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          color: tokens.bgTop,
                                          shape: BoxShape.circle,
                                        ),
                                        child: AppIconAvatar(
                                          imageUrl: app.iconUrl,
                                          fallbackUrls: appIconFallbackUrls(
                                            app,
                                          ),
                                          name: app.name,
                                          size: 50,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      app.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),

              // Spotlight Carousel with Parallax Depth
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Featured Spotlight',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.surfaceAlt,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    tokens.spotlightStyle ==
                                            SpotlightMotionStyle.cube3d
                                        ? 'CUBE'
                                        : tokens.spotlightStyle ==
                                              SpotlightMotionStyle.cinema3d
                                        ? '3D'
                                        : tokens.spotlightStyle ==
                                              SpotlightMotionStyle.editorialDeck
                                        ? 'DECK'
                                        : 'FLOW',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (refreshing)
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              GestureDetector(
                                onTap: () {
                                  final styles = SpotlightMotionStyle.values;
                                  final next =
                                      styles[(spotlightStyle.index + 1) %
                                          styles.length];
                                  ref
                                      .read(settingsProvider.notifier)
                                      .updateThemeTransform(
                                        (c) => c.copyWith(spotlightStyle: next),
                                      );
                                },
                                child: Icon(
                                  Icons.view_carousel_rounded,
                                  size: 20,
                                  color: tokens.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (loading && feed.spotlight.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: KadakShimmerBox(
                            width: double.infinity,
                            height: 168,
                          ),
                        )
                      else if (feed.spotlight.isNotEmpty)
                        SizedBox(
                          // Landscape: cap spotlight so it cannot eat half
                          // the short viewport; portrait keeps 192.
                          height: math.min(
                            192.0,
                            math.max(
                              148.0,
                              MediaQuery.sizeOf(context).height * 0.42,
                            ),
                          ),
                          child: PageView.builder(
                            controller: _spotlightCtrl,
                            itemCount: feed.spotlight.length,
                            itemBuilder: (context, index) {
                              final app = feed.spotlight[index];
                              final indexStr = (index + 1).toString().padLeft(
                                2,
                                '0',
                              );
                              final spotlightBody = KadakSurface(
                                padding: const EdgeInsets.all(16),
                                onTap: () =>
                                    context.push('/app/${app.id}', extra: app),
                                child: Stack(
                                  children: [
                                    if (tokens.spotlightStyle ==
                                        SpotlightMotionStyle.editorialDeck)
                                      Positioned(
                                        right: 2,
                                        bottom: 18,
                                        child: Text(
                                          indexStr,
                                          style: TextStyle(
                                            fontSize: 52,
                                            height: 0.9,
                                            fontWeight: FontWeight.w900,
                                            color: tokens.textSecondary
                                                .withValues(alpha: 0.16),
                                          ),
                                        ),
                                      ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            AppIconAvatar(
                                              imageUrl: app.iconUrl,
                                              fallbackUrls: appIconFallbackUrls(
                                                app,
                                              ),
                                              name: app.name,
                                              size: 56,
                                              heroTag:
                                                  spotlightHeroIndexes.contains(
                                                    index,
                                                  )
                                                  ? 'spotlight-${app.id}'
                                                  : null,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    app.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                  ),
                                                  Text(
                                                    'by ${app.developerName}',
                                                    style: Theme.of(
                                                      context,
                                                    ).textTheme.bodySmall,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Chip(
                                              label: Text(
                                                app.category.toUpperCase(),
                                              ),
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Expanded(
                                          child: Text(
                                            app.tagline,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
                                          ),
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '★ ${formatCompactCount(app.stars)}  •  ${app.license ?? 'OSS'}',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .labelMedium
                                                  ?.copyWith(
                                                    color: tokens.warning,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                            Text(
                                              app.latestVersion != null
                                                  ? 'v${app.latestVersion}'
                                                  : 'GitHub',
                                              style: Theme.of(
                                                context,
                                              ).textTheme.labelMedium,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                              // Page ticks rebuild only this transform +
                              // neon frame; the card body is the cached
                              // AnimatedBuilder child, and the rest of the
                              // Discover screen never rebuilds on swipe.
                              return AnimatedBuilder(
                                animation: _spotlightCtrl,
                                builder: (context, child) {
                                  final page =
                                      _spotlightCtrl.hasClients &&
                                          _spotlightCtrl.position.haveDimensions
                                      ? (_spotlightCtrl.page ??
                                            index.toDouble())
                                      : index.toDouble();
                                  final rawDelta = index - page;
                                  final delta = rawDelta.abs().clamp(0.0, 1.0);
                                  final motionScale =
                                      tokens.animationIntensity.scale == 0
                                      ? 0.0
                                      : 1.0;

                                  Matrix4 transform = Matrix4.identity();
                                  if (motionScale > 0) {
                                    if (tokens.spotlightStyle ==
                                        SpotlightMotionStyle.cube3d) {
                                      final angleY =
                                          (rawDelta.clamp(-1.0, 1.0)) *
                                          (math.pi * 0.42);
                                      transform = Matrix4.identity()
                                        ..setEntry(3, 2, 0.0018)
                                        ..rotateY(angleY)
                                        ..scaleByDouble(
                                          1.0 - (delta * 0.06),
                                          1.0 - (delta * 0.06),
                                          1.0,
                                          1.0,
                                        );
                                    } else if (tokens.spotlightStyle ==
                                        SpotlightMotionStyle.cinema3d) {
                                      final scale = 1.0 - (delta * 0.08);
                                      final tiltY =
                                          (rawDelta.clamp(-1.0, 1.0)) * 0.24;
                                      transform = Matrix4.identity()
                                        ..setEntry(3, 2, 0.0014)
                                        ..rotateY(tiltY)
                                        ..scaleByDouble(scale, scale, 1.0, 1.0);
                                    } else if (tokens.spotlightStyle ==
                                        SpotlightMotionStyle.editorialDeck) {
                                      final scale = 1.0 - (delta * 0.07);
                                      final tiltZ =
                                          (rawDelta.clamp(-1.0, 1.0)) * 0.055;
                                      transform = Matrix4.identity()
                                        ..translateByDouble(
                                          0.0,
                                          delta * 10.0,
                                          0.0,
                                          1.0,
                                        )
                                        ..rotateZ(tiltZ)
                                        ..scaleByDouble(scale, scale, 1.0, 1.0);
                                    } else {
                                      final scale = 1.0 - (delta * 0.06);
                                      transform = Matrix4.identity()
                                        ..scaleByDouble(scale, scale, 1.0, 1.0);
                                    }
                                  }
                                  final isFocused = delta < 0.35;
                                  return Transform(
                                    alignment: Alignment.center,
                                    transform: transform,
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        right: 12,
                                        bottom: 6,
                                      ),
                                      child: (!tokens.neoBrutalist && isFocused)
                                          ? KadakNeonBorderCard(
                                              borderRadius: tokens.cardRadius,
                                              borderWidth: 1.8,
                                              child: child!,
                                            )
                                          : child,
                                    ),
                                  );
                                },
                                child: spotlightBody,
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // #7: Essential Starter Packs + #12 TechKadak Picks Bar
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Starter Packs (1-Tap Bundles)',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          ActionChip(
                            avatar: const Icon(
                              Icons.play_circle_fill_rounded,
                              size: 15,
                              color: Color(0xFFFF0000),
                            ),
                            label: const Text('TechKadak YT'),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => launchUrl(
                              Uri.parse(AppConfig.youtubeUrl),
                              mode: LaunchMode.externalApplication,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Video 4: Stacked Layered Color Deck for Starter Packs
                    StackedColorDeck(
                      packs: StarterPack.defaults,
                      onSelectPack: (pack) =>
                          _showStarterPackSheet(context, pack, allKnownApps),
                    ),
                  ],
                ),
              ),

              // Phase B home rails — real catalog sections, empty ones hide.
              SliverToBoxAdapter(
                child: HomeAppRail(
                  title: 'Popular',
                  apps: feed.popular,
                  favoriteIds: favoriteIds,
                  installedPackages: installedPackages,
                  enableHaptics: hapticFeedback,
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                  onFavoriteTap: (app) =>
                      ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                  onSeeAll: () => context.go('/search'),
                ),
              ),
              SliverToBoxAdapter(
                child: HomeAppRail(
                  title: 'Recently Updated',
                  apps: feed.recentlyUpdated,
                  favoriteIds: favoriteIds,
                  installedPackages: installedPackages,
                  enableHaptics: hapticFeedback,
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                  onFavoriteTap: (app) =>
                      ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                  onSeeAll: () => context.go('/search'),
                ),
              ),
              SliverToBoxAdapter(
                child: HomeAppRail(
                  title: 'Recommended',
                  subtitle: 'Dev picks + hidden gems',
                  apps: recommended,
                  favoriteIds: favoriteIds,
                  installedPackages: installedPackages,
                  enableHaptics: hapticFeedback,
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                  onFavoriteTap: (app) =>
                      ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                ),
              ),
              SliverToBoxAdapter(
                child: HomeAppRail(
                  title: 'Open Source Collection',
                  subtitle: 'Licensed FOSS, sabse zyada starred pehle',
                  apps: ossCollection,
                  favoriteIds: favoriteIds,
                  installedPackages: installedPackages,
                  enableHaptics: hapticFeedback,
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                  onFavoriteTap: (app) =>
                      ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                  onSeeAll: () => context.go('/search'),
                ),
              ),
              SliverToBoxAdapter(
                child: HomeAppRail(
                  title: 'Permanent Library',
                  subtitle:
                      '${allKnownApps.length} apps hamesha ke liye — kabhi gayab nahi',
                  apps: libraryRail,
                  favoriteIds: favoriteIds,
                  installedPackages: installedPackages,
                  enableHaptics: hapticFeedback,
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                  onFavoriteTap: (app) =>
                      ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                  onSeeAll: () => context.go('/search'),
                ),
              ),
              // Phase B: Categories grid with real counts
              SliverToBoxAdapter(
                child: CategoriesGrid(
                  categories: feed.categories,
                  counts: catCounts,
                  onCategoryTap: (cat) =>
                      context.go('/search?category=${cat.slug}'),
                ),
              ),

              // Feed Selector Tabs + Video 2 Smart Grid Toggle
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: kadakScaledRailHeight(40, textScaler),
                          child: ListView.separated(
                            padding: const EdgeInsets.only(left: 16, right: 8),
                            scrollDirection: Axis.horizontal,
                            itemCount: _feedTabs.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, idx) {
                              final selected = idx == _selectedFeedTab;
                              return ChoiceChip(
                                selected: selected,
                                label: Text(_feedTabs[idx]),
                                onSelected: (_) =>
                                    setState(() => _selectedFeedTab = idx),
                              );
                            },
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: KadakSmartGridToggle(
                          isGrid:
                              _feedGridOverride ??
                              (tokens.homeLayout == HomeLayoutStyle.bentoGrid),
                          onChanged: (v) =>
                              setState(() => _feedGridOverride = v),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // App Cards List with Staggered Entrance
              if (loading && activeList.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: KadakSkeletonList(count: 6),
                  ),
                )
              else if (activeList.isEmpty)
                SliverToBoxAdapter(
                  child: KadakEmptyState(
                    kind: KadakEmptyKind.emptySection,
                    titleOverride: 'Is feed mein abhi koi app nahi hai',
                    reasonOverride:
                        'Catalog sync hote hi apps yahan dikhenge. '
                        'Internet check karke phir sync karo.',
                    actionLabelOverride: 'Catalog Sync Karo',
                    onAction: () =>
                        ref.read(catalogProvider.notifier).refreshFeed(),
                  ),
                )
              else if (_feedGridOverride ??
                  (tokens.homeLayout == HomeLayoutStyle.bentoGrid))
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  sliver: SliverGrid.builder(
                    gridDelegate: kadakResponsiveGridDelegate(
                      maxCrossAxisExtent: 210,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.92,
                      textScale: textScaler.scale(1),
                    ),
                    itemCount: activeList.length,
                    itemBuilder: (context, index) {
                      final app = activeList[index];
                      final installed = app.packageName != null
                          ? installedPackages[app.packageName!]
                          : null;
                      final hasUpdate =
                          installed != null &&
                          app.latestVersion != null &&
                          compareSemVer(
                                app.latestVersion!,
                                installed.versionName,
                              ) >
                              0;
                      return KadakScrollReveal(
                        key: ValueKey('grid-$_selectedFeedTab-${app.id}'),
                        index: index,
                        child: AppCard(
                          app: app,
                          gridTile: true,
                          enableHero: heroIndexes.contains(index),
                          isFavorite: favoriteIds.contains(app.id),
                          isInstalled: installed != null,
                          hasUpdate: hasUpdate,
                          enableHaptics: hapticFeedback,
                          onFavoriteTap: () => ref
                              .read(catalogProvider.notifier)
                              .toggleFavorite(app.id),
                          onTap: () =>
                              context.push('/app/${app.id}', extra: app),
                        ),
                      );
                    },
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  sliver: SliverList.separated(
                    itemCount: activeList.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final app = activeList[index];
                      final installed = app.packageName != null
                          ? installedPackages[app.packageName!]
                          : null;
                      final hasUpdate =
                          installed != null &&
                          app.latestVersion != null &&
                          compareSemVer(
                                app.latestVersion!,
                                installed.versionName,
                              ) >
                              0;
                      return KadakPerspectiveRollItem(
                        key: ValueKey('$_selectedFeedTab-${app.id}'),
                        child: KadakScrollReveal(
                          index: index,
                          child: AppCard(
                            app: app,
                            compact:
                                tokens.homeLayout ==
                                HomeLayoutStyle.compactList,
                            enableHero: heroIndexes.contains(index),
                            isFavorite: favoriteIds.contains(app.id),
                            isInstalled: installed != null,
                            hasUpdate: hasUpdate,
                            enableHaptics: hapticFeedback,
                            onFavoriteTap: () => ref
                                .read(catalogProvider.notifier)
                                .toggleFavorite(app.id),
                            onQuickInstallTap: () {
                              ref
                                  .read(downloadManagerProvider.notifier)
                                  .enqueueAppDownload(app);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Queued ${app.name} APK download.',
                                  ),
                                ),
                              );
                            },
                            onTap: () =>
                                context.push('/app/${app.id}', extra: app),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showTrackRepoDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Track GitHub Repo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter any open-source GitHub repo (e.g. ImranR98/Obtainium) to track releases.',
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  hintText: 'owner/repo or https://github.com/...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final app = await ref
                    .read(catalogProvider.notifier)
                    .trackGithubRepo(ctrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        app != null
                            ? 'Added ${app.name} to Watchlist!'
                            : 'Repo not found.',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Track'),
            ),
          ],
        ),
      );
    } finally {
      ctrl.dispose();
    }
  }

  Future<void> _showStarterPackSheet(
    BuildContext context,
    StarterPack pack,
    List<StoreApp> knownApps,
  ) async {
    final matched = knownApps
        .where(
          (a) => pack.repoFullNames.any(
            (r) => r.toLowerCase() == a.fullName.toLowerCase(),
          ),
        )
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pack.title,
              style: Theme.of(
                ctx,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(pack.subtitle, style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: 12),
            ...matched.map(
              (a) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: AppIconAvatar(
                  imageUrl: a.iconUrl,
                  fallbackUrls: appIconFallbackUrls(a),
                  name: a.name,
                  size: 36,
                ),
                title: Text(a.name),
                subtitle: Text(
                  a.latestVersion != null ? 'v${a.latestVersion}' : a.fullName,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: matched.isEmpty
                    ? null
                    : () async {
                        final count = await ref
                            .read(downloadManagerProvider.notifier)
                            .enqueueManyApps(matched);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Queued $count bundle app(s) for download!',
                              ),
                            ),
                          );
                        }
                      },
                icon: const Icon(Icons.download_for_offline_rounded),
                label: Text('Install Bundle (${matched.length} Apps)'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showLeaderboardSheet(
    BuildContext context,
    List<StoreApp> apps,
  ) async {
    final sorted = [...apps]..sort((a, b) => b.stars.compareTo(a.stars));
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        builder: (_, ctrl) => ListView.builder(
          controller: ctrl,
          padding: const EdgeInsets.all(16),
          itemCount: sorted.take(20).length + 1,
          itemBuilder: (_, idx) {
            if (idx == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Trending Leaderboard',
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.push('/compare');
                      },
                      icon: const Icon(Icons.compare_arrows_rounded, size: 16),
                      label: const Text('Compare'),
                    ),
                  ],
                ),
              );
            }
            final rank = idx;
            final app = sorted[idx - 1];
            return ListTile(
              leading: CircleAvatar(
                radius: 15,
                child: Text(
                  '#$rank',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              title: Text(
                app.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${app.category.toUpperCase()} • ★ ${formatCompactCount(app.stars)}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/app/${app.id}', extra: app);
              },
            );
          },
        ),
      ),
    );
  }
}

/// Home top ka gol icon button; badge sirf asal count par.
class _HomeIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final int badgeCount;
  final VoidCallback onTap;

  const _HomeIconButton({
    required this.icon,
    required this.tooltip,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: badgeCount > 0 ? '$tooltip, $badgeCount' : tooltip,
      child: SpringPress(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            color: tokens.surface.withValues(alpha: 0.85),
            border: Border.all(color: tokens.border),
          ),
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Icon(icon, color: tokens.textPrimary, size: 23),
              if (badgeCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: tokens.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.surface, width: 1.4),
                    ),
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: tokens.primary.computeLuminance() > 0.55
                            ? Colors.black
                            : Colors.white,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Home quick tile — har tile asal section kholta hai.
class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      // Phase 7 Magnetic Hover ubhaar + Elastic Bounce tap.
      child: MagneticHover(
        child: ElasticBouncePress(
          onTap: onTap,
          child: SnowCap(
            enabled: tokens.isWinter,
            seed: label.hashCode,
            height: tokens.winterVariant.spec.snowCapHeight * 0.85,
            child: Container(
              width: 82,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    tokens.surfaceAlt.withValues(alpha: 0.95),
                    tokens.surface.withValues(alpha: 0.9),
                  ],
                ),
                border: Border.all(color: tokens.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: tokens.textPrimary, size: 27),
                  const SizedBox(height: 7),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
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

/// Editor's Picks banner (ui-ref-11 andaaz, theme tokens se).
class _EditorsPicksBanner extends StatelessWidget {
  final String subtitle;
  final VoidCallback onTap;

  const _EditorsPicksBanner({required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final anime = tokens.animeTheme;
    return ElasticBouncePress(
      onTap: onTap,
      child: SnowCap(
        enabled: tokens.isWinter,
        seed: 5,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            image: anime?.heroDecorationImage,
            gradient:
                anime?.sceneGradient ??
                LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    tokens.secondary.withValues(alpha: 0.26),
                    tokens.surface,
                  ],
                ),
            border: Border.all(color: tokens.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(Icons.star_rounded, color: tokens.warning, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Editor's Picks",
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: tokens.primary.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: Icon(Icons.arrow_forward_rounded, color: tokens.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
