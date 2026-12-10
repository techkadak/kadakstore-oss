// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_shimmer.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final PageController _spotlightCtrl = PageController(viewportFraction: 0.88);
  double _pageOffset = 0;
  int _selectedFeedTab = 0;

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
  void initState() {
    super.initState();
    _spotlightCtrl.addListener(() {
      setState(() => _pageOffset = _spotlightCtrl.page ?? 0);
    });
  }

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

  IconData _categoryIcon(String key) {
    switch (key) {
      case 'build_circle':
        return Icons.build_circle_outlined;
      case 'bolt':
        return Icons.bolt_rounded;
      case 'auto_awesome':
        return Icons.auto_awesome_rounded;
      case 'palette':
        return Icons.palette_outlined;
      case 'school':
        return Icons.school_outlined;
      case 'shield':
        return Icons.shield_outlined;
      case 'photo_camera':
        return Icons.photo_camera_outlined;
      case 'music_note':
        return Icons.music_note_rounded;
      default:
        return Icons.widgets_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final auth = ref.watch(authProvider);
    final prefs = ref.watch(settingsProvider);
    final updater = ref.watch(selfUpdaterProvider);
    final tokens = context.tokens;
    final feed = catalog.feed;

    final activeList = _appsForTab(feed);

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => ref.read(catalogProvider.notifier).refreshFeed(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            // Parallax Collapsing Header
            SliverAppBar(
              floating: true,
              snap: true,
              expandedHeight: 124,
              backgroundColor: Colors.transparent,
              flexibleSpace: FlexibleSpaceBar(
                background: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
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
                                Text(
                                  'KadakStore OSS',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: catalog.refreshing ? tokens.warning : tokens.success,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Source: ${catalog.dataSource.toUpperCase()}',
                                      style: Theme.of(context).textTheme.labelSmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Theme Studio',
                            onPressed: () => context.push('/theme-studio'),
                            icon: Icon(Icons.palette_outlined, color: tokens.primary),
                          ),
                          GestureDetector(
                            onTap: () => context.push('/auth'),
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: tokens.primary.withValues(alpha: 0.2),
                              backgroundImage: auth.user?.avatarUrl != null
                                  ? NetworkImage(auth.user!.avatarUrl!)
                                  : null,
                              child: auth.user?.avatarUrl == null
                                  ? Icon(
                                      auth.isSignedIn ? Icons.person : Icons.person_outline,
                                      size: 20,
                                      color: tokens.primary,
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      KadakSurface(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        borderRadius: 999,
                        onTap: () => context.go('/search'),
                        child: Row(
                          children: [
                            Icon(Icons.search_rounded, size: 19, color: tokens.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Search open-source Android apps, repos, licenses...',
                                style: Theme.of(context).textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Icon(Icons.mic_none_rounded, size: 19, color: tokens.textSecondary),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Update Available Banner if a new GitHub Release of KadakStore OSS exists
            if (updater.hasGithubUpdate && !updater.dismissed)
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
                                'KadakStore v${updater.availableUpdate!.latestVersion} available',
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

            if (catalog.appsWithUpdates.isNotEmpty)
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
                                '${catalog.appsWithUpdates.length} Installed App Update(s) Ready',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                catalog.appsWithUpdates.map((a) => '${a.name} v${a.latestVersion}').take(3).join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () => context.go('/downloads'),
                          child: const Text('Update'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (catalog.error != null)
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
                        Expanded(child: Text(catalog.error!, style: Theme.of(context).textTheme.bodySmall)),
                        TextButton(
                          onPressed: () => ref.read(catalogProvider.notifier).refreshFeed(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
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
                                  tokens.spotlightStyle == SpotlightMotionStyle.cinema3d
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
                          if (catalog.refreshing)
                            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          else
                            GestureDetector(
                              onTap: () {
                                final styles = SpotlightMotionStyle.values;
                                final next = styles[(prefs.theme.spotlightStyle.index + 1) % styles.length];
                                ref.read(settingsProvider.notifier).updateTheme(
                                      prefs.theme.copyWith(spotlightStyle: next),
                                    );
                              },
                              child: Icon(Icons.view_carousel_rounded, size: 20, color: tokens.primary),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (catalog.loading && feed.spotlight.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: KadakShimmerBox(width: double.infinity, height: 168),
                      )
                    else if (feed.spotlight.isNotEmpty)
                      SizedBox(
                        height: 192,
                        child: PageView.builder(
                          controller: _spotlightCtrl,
                          itemCount: feed.spotlight.length,
                          itemBuilder: (context, index) {
                            final app = feed.spotlight[index];
                            final rawDelta = index - _pageOffset;
                            final delta = rawDelta.abs().clamp(0.0, 1.0);
                            final motionScale = tokens.animationIntensity.scale == 0 ? 0.0 : 1.0;

                            Matrix4 transform = Matrix4.identity();
                            if (motionScale > 0) {
                              if (tokens.spotlightStyle == SpotlightMotionStyle.cinema3d) {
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

                            final indexStr = (index + 1).toString().padLeft(2, '0');
                            return Transform(
                              alignment: Alignment.center,
                              transform: transform,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 12, bottom: 6),
                                child: KadakSurface(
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
                                                heroTag: 'spotlight-${app.id}',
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

            // Categories Horizontal Rail
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 10),
                    child: Text(
                      'Categories',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: feed.categories.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final cat = feed.categories[index];
                        return ActionChip(
                          avatar: Icon(_categoryIcon(cat.iconKey), size: 17, color: tokens.primary),
                          label: Text(cat.name),
                          onPressed: () => context.go('/search?category=${cat.slug}'),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Feed Selector Tabs (Daily Radar, Trending, Recently Released, etc.)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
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
            ),

            // App Cards List with Staggered Entrance
            if (catalog.loading && activeList.isEmpty)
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
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                sliver: SliverList.separated(
                  itemCount: activeList.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final app = activeList[index];
                    final installed = app.packageName != null ? catalog.installedPackages[app.packageName!] : null;
                    final hasUpdate = installed != null &&
                        app.latestVersion != null &&
                        compareSemVer(app.latestVersion!, installed.versionName) > 0;
                    return TweenAnimationBuilder<double>(
                      key: ValueKey('$_selectedFeedTab-${app.id}'),
                      tween: Tween(begin: 0, end: 1),
                      duration: tokens.motionDuration(260 + (index.clamp(0, 6) * 40)),
                      curve: Curves.easeOutCubic,
                      builder: (_, value, child) => Opacity(
                        opacity: tokens.animationIntensity.scale == 0 ? 1 : value,
                        child: Transform.translate(
                          offset: Offset(0, tokens.animationIntensity.scale == 0 ? 0 : (1 - value) * 14),
                          child: child,
                        ),
                      ),
                      child: AppCard(
                        app: app,
                        isFavorite: catalog.favoriteIds.contains(app.id),
                        isInstalled: installed != null,
                        hasUpdate: hasUpdate,
                        enableHaptics: prefs.hapticFeedback,
                        onFavoriteTap: () => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                        onTap: () => context.push('/app/${app.id}', extra: app),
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
}
