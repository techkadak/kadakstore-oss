import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/animations/kadak_animations.dart';
import '../../core/config/app_config.dart';
import '../../core/logic/catalog_logic.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/kadak_power_features.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/orbital_bookmarks_sheet.dart';
import '../../core/widgets/stacked_deck_cards.dart';
import '../member_card/dp_provider.dart';
import '../pulse/pulse_feed_screen.dart';
import 'home_sections.dart';
import 'streaming_home.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../../core/widgets/kadak_motion.dart';
import '../../core/widgets/kadak_pull_refresh.dart';
import '../../core/widgets/kadak_shimmer.dart';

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
    final allKnownApps = ref.watch(catalogProvider.select((c) => c.allKnownApps));
    final appsWithUpdates = ref.watch(catalogProvider.select((c) => c.appsWithUpdates));
    final favoriteIds = ref.watch(catalogProvider.select((c) => c.favoriteIds));
    final installedPackages = ref.watch(catalogProvider.select((c) => c.installedPackages));
    final authUser = ref.watch(authProvider.select((a) => a.user));
    final hapticFeedback = ref.watch(settingsProvider.select((p) => p.hapticFeedback));
    final spotlightStyle = ref.watch(settingsProvider.select((p) => p.theme.spotlightStyle));
    final activePreset = ref.watch(settingsProvider.select((p) => p.theme.preset));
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

    final activeList = _appsForTab(feed);
    // Phase B home derivations — real catalog data only.
    final todaysApps = todaysNewApps(allKnownApps);
    // Deck always shows when catalog has apps: today's crown apps first,
    // else trending, else popular — heading below stays honest about it.
    final deckIsToday = todaysApps.isNotEmpty;
    final deckFromTrending = !deckIsToday && feed.trending.isNotEmpty;
    final deckApps = deckIsToday
        ? todaysApps
        : deckFromTrending
            ? feed.trending
            : feed.popular;
    final recommended = recommendedApps(feed);
    final ossCollection = openSourceCollection(allKnownApps);
    final libraryRail = permanentLibraryRail(allKnownApps);
    final catCounts = categoryCounts(allKnownApps);

    // v2.7 streaming experiences: three distinct full-home layouts driven
    // by the same real catalog data. Every other preset keeps the classic
    // KadakStore home below, untouched.
    if (activePreset == ThemePresetId.kadakVideo ||
        activePreset == ThemePresetId.kadakCinema ||
        activePreset == ThemePresetId.kadakTvPremium) {
      return SafeArea(
        bottom: false,
        child: StreamingHome(
          preset: activePreset,
          feed: feed,
          allApps: allKnownApps,
          favoriteIds: favoriteIds,
          installedPackages: installedPackages.keys.toSet(),
          onAppTap: (app) => context.push('/app/${app.id}', extra: app),
          onFavoriteTap: (app) =>
              ref.read(catalogProvider.notifier).toggleFavorite(app.id),
          onInstallTap: (app) =>
              ref.read(downloadManagerProvider.notifier).enqueueAppDownload(app),
          onSearchTap: () => context.go('/search'),
          onNotificationsTap: () => context.go('/downloads'),
          onProfileTap: () => context.go('/settings'),
          onCategoryTap: (cat) => context.go('/search?category=${cat.slug}'),
          onRefresh: () => ref.read(catalogProvider.notifier).refreshFeed(),
        ),
      );
    }

    return SafeArea(
      bottom: false,
      child: KadakPullRefresh(
        onRefresh: () => ref.read(catalogProvider.notifier).refreshFeed(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            // Parallax Collapsing Header + C7 Personalized Greeting
            SliverAppBar(
              floating: true,
              snap: true,
              expandedHeight: MediaQuery.sizeOf(context).height < 500 ? 156 : (tokens.compactHeader ? 96 : 160),
              backgroundColor: Colors.transparent,
              flexibleSpace: FlexibleSpaceBar(
                background: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: tokens.neoBrutalist ? tokens.border : tokens.primary.withValues(alpha: 0.45),
                                width: tokens.neoBrutalist ? 2 : 1.2,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Image.asset(
                              'assets/images/kadakstore_logo.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(Icons.bolt_rounded, color: tokens.primary, size: 22),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                KineticText(
                                  'TECH KADAK',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
                                        color: tokens.primary,
                                      ),
                                ),
                                Text(
                                  tokens.customGreetingName.trim().isNotEmpty
                                      ? 'Hey ${tokens.customGreetingName.trim()} 👋'
                                      : (authUser?.displayName != null
                                          ? 'Hey ${authUser!.displayName} 👋'
                                          : 'KadakStore OSS — open-source app store'),
                                  maxLines: 2,
                                  softWrap: true,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: tokens.textSecondary,
                                      ),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: refreshing ? tokens.warning : tokens.success,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: TypewriterTagline(
                                        lines: [
                                          '${todaysApps.length} fresh drops today • ${dataSource.toUpperCase()}',
                                          'SHA-256 verified APKs • Zero ads',
                                          'Pull down for live GitHub Radar sync',
                                        ],
                                        style: Theme.of(context).textTheme.labelSmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Orbital Vault',
                            onPressed: () {
                              final saved = allKnownApps.where((a) => favoriteIds.contains(a.id)).toList();
                              showOrbitalBookmarkVaultSheet(context, saved, allKnownApps);
                            },
                            icon: Icon(Icons.bookmarks_outlined, color: tokens.secondary),
                          ),
                          IconButton(
                            tooltip: 'Explorer Badges',
                            onPressed: () => showExplorerBadgesSheet(context, ref),
                            icon: Icon(Icons.military_tech_outlined, color: tokens.accent),
                          ),
                          IconButton(
                            tooltip: 'Trending Leaderboard',
                            onPressed: () => _showLeaderboardSheet(context, allKnownApps),
                            icon: Icon(Icons.emoji_events_outlined, color: tokens.warning),
                          ),
                          // Notifications = installed-app updates waiting.
                          // (Theme Studio stays reachable from Hub/Settings.)
                          IconButton(
                            tooltip: 'Notifications',
                            onPressed: () => context.go('/downloads'),
                            icon: Badge(
                              isLabelVisible: appsWithUpdates.isNotEmpty,
                              label: Text('${appsWithUpdates.length}'),
                              child: Icon(Icons.notifications_outlined, color: tokens.primary),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.push('/settings'),
                            onLongPress: () => showDpPicker(context, ref),
                            child: KadakAvatar(
                              radius: 19,
                              avatarUrl: authUser?.avatarUrl,
                              backgroundColor: tokens.primary.withValues(alpha: 0.2),
                              iconColor: tokens.primary,
                            ),
                          ),
                        ],
                      ),
                      if (!tokens.compactHeader) ...[
                        const SizedBox(height: 12),
                        SpringPress(
                          onTap: () => context.go('/search'),
                          child: IgnorePointer(
                            child: KadakSurface(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          borderRadius: 999,
                          onTap: () => context.go('/search'),
                          child: Row(
                            children: [
                              Icon(Icons.search_rounded, size: 19, color: tokens.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Search "no login notes" or GitHub apps...',
                                  style: Theme.of(context).textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Icon(Icons.mic_none_rounded, size: 19, color: tokens.textSecondary),
                            ],
                          ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Video 2: Playful Elastic Pull-to-Refresh Header Banner
            SliverToBoxAdapter(
              child: KadakAnimatedRefreshBanner(
                refreshing: refreshing,
                subtitle: 'Syncing 15 fresh GitHub OSS drops...',
              ),
            ),

            // Update Available Banner if a new GitHub Release of KadakStore OSS exists
            if (updater.hasUpdate && !updater.dismissed)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: KadakSurface(
                    padding: const EdgeInsets.all(14),
                    borderColor: tokens.primary,
                    onTap: () => context.push('/self-update'),
                    child: Row(
                      children: [
                        Icon(Icons.system_update_rounded, color: tokens.primary, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KadakStore v${updater.version} available',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                'Tap to inspect changelog & install signed GitHub release.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios_rounded, size: 16, color: tokens.primary),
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
                    borderColor: tokens.accent,
                    onTap: () => context.go('/downloads'),
                    child: Row(
                      children: [
                        Icon(Icons.new_releases_rounded, color: tokens.accent, size: 26),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${appsWithUpdates.length} Installed App Update(s) Ready',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                appsWithUpdates.map((a) => '${a.name} v${a.latestVersion}').take(3).join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () {
                            ref.read(downloadManagerProvider.notifier).enqueueManyApps(appsWithUpdates);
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
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: KadakSurface(
                    padding: const EdgeInsets.all(12),
                    borderColor: tokens.warning,
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: tokens.warning, size: 20),
                        const SizedBox(width: 10),
                        Expanded(child: Text(catalogError, style: Theme.of(context).textTheme.bodySmall)),
                        TextButton(
                          onPressed: () => ref.read(catalogProvider.notifier).refreshFeed(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Phase B: Daily New Apps hero (Today's Pick + crown + count)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: DailyNewAppsHero(
                  newTodayCount: todaysApps.length,
                  onExplore: () => context.go('/search'),
                ),
              ),
            ),

            // Today's Apps as auto-swiping card deck; falls back to
            // trending/popular (honest heading, no crown) so it always shows.
            if (deckApps.isNotEmpty)
              SliverToBoxAdapter(
                child: TodaysAppsDeck(
                  title: deckIsToday
                      ? "Today's Apps"
                      : deckFromTrending
                          ? 'Trending Apps'
                          : 'Popular Apps',
                  subtitle: deckIsToday
                      ? 'Aaj add hue — crown wale fresh drops, swipe karo'
                      : 'Aaj ke naye apps abhi sync ho rahe hain — tab tak ye kadak picks',
                  apps: deckApps,
                  showCrown: deckIsToday,
                  favoriteIds: favoriteIds,
                  installedPackages: installedPackages,
                  onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                  onInstallTap: (app) =>
                      ref.read(downloadManagerProvider.notifier).enqueueAppDownload(app),
                  onFavoriteTap: (app) => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                  onSeeAll: () => context.go('/search'),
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
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Row(
                            children: [
                              ActionChip(
                                avatar: Icon(Icons.bolt_rounded, size: 14, color: tokens.accent),
                                label: const Text('Pulse'),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => context.push('/pulse'),
                              ),
                              const SizedBox(width: 6),
                              ActionChip(
                                avatar: Icon(Icons.casino_outlined, size: 14, color: tokens.secondary),
                                label: const Text('Surprise'),
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  final pool = allKnownApps;
                                  if (pool.isEmpty) return;
                                  final pick = pool[math.Random().nextInt(pool.length)];
                                  context.push('/app/${pick.id}', extra: pick);
                                },
                              ),
                              const SizedBox(width: 6),
                              ActionChip(
                                avatar: Icon(Icons.track_changes_rounded, size: 14, color: tokens.primary),
                                label: const Text('Track'),
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _showTrackRepoDialog(context),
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
                            onTap: () => context.push('/app/${app.id}', extra: app),
                            child: SizedBox(
                              width: 66,
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(2.5),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [tokens.primary, tokens.accent],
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
                                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600),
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
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: tokens.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  tokens.spotlightStyle == SpotlightMotionStyle.cube3d
                                      ? 'CUBE'
                                      : tokens.spotlightStyle == SpotlightMotionStyle.cinema3d
                                          ? '3D'
                                          : tokens.spotlightStyle == SpotlightMotionStyle.editorialDeck
                                              ? 'DECK'
                                              : 'FLOW',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: tokens.neoBrutalist ? tokens.textPrimary : tokens.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (refreshing)
                            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          else
                            GestureDetector(
                              onTap: () {
                                final styles = SpotlightMotionStyle.values;
                                final next = styles[(spotlightStyle.index + 1) % styles.length];
                                final currentTheme = ref.read(settingsProvider).theme;
                                ref.read(settingsProvider.notifier).updateTheme(
                                      currentTheme.copyWith(spotlightStyle: next),
                                    );
                              },
                              child: Icon(Icons.view_carousel_rounded, size: 20, color: tokens.primary),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (loading && feed.spotlight.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: KadakShimmerBox(width: double.infinity, height: 168),
                      )
                    else if (feed.spotlight.isNotEmpty)
                      SizedBox(
                        // Landscape: cap spotlight so it cannot eat half
                        // the short viewport; portrait keeps 192.
                        height: math.min(
                          192.0,
                          math.max(148.0, MediaQuery.sizeOf(context).height * 0.42),
                        ),
                        child: PageView.builder(
                          controller: _spotlightCtrl,
                          itemCount: feed.spotlight.length,
                          itemBuilder: (context, index) {
                            final app = feed.spotlight[index];
                            final indexStr = (index + 1).toString().padLeft(2, '0');
                            final spotlightBody = KadakSurface(
                              padding: const EdgeInsets.all(16),
                              onTap: () => context.push('/app/${app.id}', extra: app),
                              child: Stack(
                                    children: [
                                      if (tokens.spotlightStyle == SpotlightMotionStyle.editorialDeck)
                                        Positioned(
                                          right: 2,
                                          bottom: 18,
                                          child: Text(
                                            indexStr,
                                            style: TextStyle(
                                              fontSize: 52,
                                              height: 0.9,
                                              fontWeight: FontWeight.w900,
                                              color: tokens.primary.withValues(alpha: 0.14),
                                            ),
                                          ),
                                        ),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              AppIconAvatar(
                                                imageUrl: app.iconUrl,
                                                name: app.name,
                                                size: 56,
                                                heroTag: feed.spotlight.take(index).any((a) => a.id == app.id) ? null : 'spotlight-${app.id}',
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      app.name,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                                            fontWeight: FontWeight.w800,
                                                          ),
                                                    ),
                                                    Text(
                                                      'by ${app.developerName}',
                                                      style: Theme.of(context).textTheme.bodySmall,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Chip(
                                                label: Text(app.category.toUpperCase()),
                                                visualDensity: VisualDensity.compact,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Expanded(
                                            child: Text(
                                              app.tagline,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context).textTheme.bodyMedium,
                                            ),
                                          ),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                '★ ${formatCompactCount(app.stars)}  •  ${app.license ?? 'OSS'}',
                                                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                                      color: tokens.neoBrutalist ? tokens.textPrimary : tokens.primary,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                              ),
                                              Text(
                                                app.latestVersion != null ? 'v${app.latestVersion}' : 'GitHub',
                                                style: Theme.of(context).textTheme.labelMedium,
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
                              final page = _spotlightCtrl.hasClients &&
                                          _spotlightCtrl.position.haveDimensions
                                      ? (_spotlightCtrl.page ?? index.toDouble())
                                      : index.toDouble();
                                  final rawDelta = index - page;
                              final delta = rawDelta.abs().clamp(0.0, 1.0);
                              final motionScale = tokens.animationIntensity.scale == 0 ? 0.0 : 1.0;

                              Matrix4 transform = Matrix4.identity();
                              if (motionScale > 0) {
                                if (tokens.spotlightStyle == SpotlightMotionStyle.cube3d) {
                                  final angleY = (rawDelta.clamp(-1.0, 1.0)) * (math.pi * 0.42);
                                  transform = Matrix4.identity()
                                    ..setEntry(3, 2, 0.0018)
                                    ..rotateY(angleY)
                                    ..scaleByDouble(1.0 - (delta * 0.06), 1.0 - (delta * 0.06), 1.0, 1.0);
                                } else if (tokens.spotlightStyle == SpotlightMotionStyle.cinema3d) {
                                  final scale = 1.0 - (delta * 0.08);
                                  final tiltY = (rawDelta.clamp(-1.0, 1.0)) * 0.24;
                                  transform = Matrix4.identity()
                                    ..setEntry(3, 2, 0.0014)
                                    ..rotateY(tiltY)
                                    ..scaleByDouble(scale, scale, 1.0, 1.0);
                                } else if (tokens.spotlightStyle == SpotlightMotionStyle.editorialDeck) {
                                  final scale = 1.0 - (delta * 0.07);
                                  final tiltZ = (rawDelta.clamp(-1.0, 1.0)) * 0.055;
                                  transform = Matrix4.identity()
                                    ..translateByDouble(0.0, delta * 10.0, 0.0, 1.0)
                                    ..rotateZ(tiltZ)
                                    ..scaleByDouble(scale, scale, 1.0, 1.0);
                                } else {
                                  final scale = 1.0 - (delta * 0.06);
                                  transform = Matrix4.identity()..scaleByDouble(scale, scale, 1.0, 1.0);
                                }
                              }
                                final isFocused = delta < 0.35;
                                return Transform(
                                  alignment: Alignment.center,
                                  transform: transform,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 12, bottom: 6),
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
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.play_circle_fill_rounded, size: 15, color: Color(0xFFFF0000)),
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
                    onSelectPack: (pack) => _showStarterPackSheet(context, pack, allKnownApps),
                  ),
                ],
              ),
            ),

            // Phase B home rails — real catalog sections, empty ones hide.
            SliverToBoxAdapter(
              child: HomeAppRail(
                title: 'Trending',
                apps: feed.trending,
                favoriteIds: favoriteIds,
                installedPackages: installedPackages,
                enableHaptics: hapticFeedback,
                onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                onFavoriteTap: (app) => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                onSeeAll: () => context.go('/search'),
              ),
            ),
            SliverToBoxAdapter(
              child: HomeAppRail(
                title: 'Popular',
                apps: feed.popular,
                favoriteIds: favoriteIds,
                installedPackages: installedPackages,
                enableHaptics: hapticFeedback,
                onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                onFavoriteTap: (app) => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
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
                onFavoriteTap: (app) => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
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
                onFavoriteTap: (app) => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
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
                onFavoriteTap: (app) => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                onSeeAll: () => context.go('/search'),
              ),
            ),
            SliverToBoxAdapter(
              child: HomeAppRail(
                title: 'Permanent Library',
                subtitle: '${allKnownApps.length} apps hamesha ke liye — kabhi gayab nahi',
                apps: libraryRail,
                favoriteIds: favoriteIds,
                installedPackages: installedPackages,
                enableHaptics: hapticFeedback,
                onAppTap: (app) => context.push('/app/${app.id}', extra: app),
                onFavoriteTap: (app) => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                onSeeAll: () => context.go('/search'),
              ),
            ),
            // Phase B: Categories grid with real counts
            SliverToBoxAdapter(
              child: CategoriesGrid(
                categories: feed.categories,
                counts: catCounts,
                onCategoryTap: (cat) => context.go('/search?category=${cat.slug}'),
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
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, idx) {
                            final selected = idx == _selectedFeedTab;
                            return ChoiceChip(
                              selected: selected,
                              label: Text(_feedTabs[idx]),
                              onSelected: (_) => setState(() => _selectedFeedTab = idx),
                            );
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: KadakSmartGridToggle(
                        isGrid: _feedGridOverride ?? (tokens.homeLayout == HomeLayoutStyle.bentoGrid),
                        onChanged: (v) => setState(() => _feedGridOverride = v),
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
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: KadakSurface(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.radar_rounded, size: 42, color: tokens.primary),
                        const SizedBox(height: 12),
                        const Text('No repositories matched this feed yet.'),
                        const SizedBox(height: 10),
                        FilledButton.tonal(
                          onPressed: () => ref.read(catalogProvider.notifier).refreshFeed(),
                          child: const Text('Sync GitHub Radar'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_feedGridOverride ?? (tokens.homeLayout == HomeLayoutStyle.bentoGrid))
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
                    final installed = app.packageName != null ? installedPackages[app.packageName!] : null;
                    final hasUpdate = installed != null &&
                        app.latestVersion != null &&
                        compareSemVer(app.latestVersion!, installed.versionName) > 0;
                    return KadakScrollReveal(
                      key: ValueKey('grid-$_selectedFeedTab-${app.id}'),
                      index: index,
                      child: AppCard(
                        app: app,
                        gridTile: true,
                        enableHero: !activeList.take(index).any((a) => a.id == app.id),
                        isFavorite: favoriteIds.contains(app.id),
                        isInstalled: installed != null,
                        hasUpdate: hasUpdate,
                        enableHaptics: hapticFeedback,
                        onFavoriteTap: () => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                        onTap: () => context.push('/app/${app.id}', extra: app),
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
                    final installed = app.packageName != null ? installedPackages[app.packageName!] : null;
                    final hasUpdate = installed != null &&
                        app.latestVersion != null &&
                        compareSemVer(app.latestVersion!, installed.versionName) > 0;
                    return KadakPerspectiveRollItem(
                      key: ValueKey('$_selectedFeedTab-${app.id}'),
                      child: KadakScrollReveal(
                        index: index,
                        child: AppCard(
                          app: app,
                          compact: tokens.homeLayout == HomeLayoutStyle.compactList,
                          enableHero: !activeList.take(index).any((a) => a.id == app.id),
                          isFavorite: favoriteIds.contains(app.id),
                          isInstalled: installed != null,
                          hasUpdate: hasUpdate,
                          enableHaptics: hapticFeedback,
                          onFavoriteTap: () => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                          onQuickInstallTap: () {
                            ref.read(downloadManagerProvider.notifier).enqueueAppDownload(app);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Queued ${app.name} APK download.')),
                            );
                          },
                          onTap: () => context.push('/app/${app.id}', extra: app),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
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
            const Text('Enter any open-source GitHub repo (e.g. ImranR98/Obtainium) to track releases.'),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(hintText: 'owner/repo or https://github.com/...'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final app = await ref.read(catalogProvider.notifier).trackGithubRepo(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(app != null ? 'Added ${app.name} to Watchlist!' : 'Repo not found.')),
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

  Future<void> _showStarterPackSheet(BuildContext context, StarterPack pack, List<StoreApp> knownApps) async {
    final matched = knownApps
        .where((a) => pack.repoFullNames.any((r) => r.toLowerCase() == a.fullName.toLowerCase()))
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pack.title, style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(pack.subtitle, style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: 12),
            ...matched.map((a) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: AppIconAvatar(imageUrl: a.iconUrl, name: a.name, size: 36),
                  title: Text(a.name),
                  subtitle: Text(a.latestVersion != null ? 'v${a.latestVersion}' : a.fullName),
                )),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: matched.isEmpty
                    ? null
                    : () async {
                        final count = await ref.read(downloadManagerProvider.notifier).enqueueManyApps(matched);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Queued $count bundle app(s) for download!')),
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

  Future<void> _showLeaderboardSheet(BuildContext context, List<StoreApp> apps) async {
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
                    Text('Trending Leaderboard', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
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
                child: Text('#$rank', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              ),
              title: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${app.category.toUpperCase()} • ★ ${formatCompactCount(app.stars)}'),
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
