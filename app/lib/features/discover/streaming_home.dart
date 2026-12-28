import 'package:cached_network_image/cached_network_image.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/models/models.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/kadak_pull_refresh.dart';
import 'home_sections.dart';
import '../../core/logic/app_icon_logic.dart';

/// Streaming-style home experiences for the KadakPlay, KadakCinema and
/// KadakTV presets. Scaffold-less: the parent shell owns the nav
/// bar, this widget owns only the scrollable home body (with pull-to-
/// refresh). Every card, chip and button is wired to a real callback and
/// every label comes from real catalog data — no fake titles, views or
/// durations. Branding stays TECH KADAK throughout.
class StreamingHome extends StatefulWidget {
  final ThemePresetId preset;
  final DiscoverFeed feed;
  final List<StoreApp> allApps;
  final Set<String> favoriteIds;
  final Set<String> installedPackages;
  final void Function(StoreApp app) onAppTap;
  final void Function(StoreApp app) onFavoriteTap;
  final void Function(StoreApp app) onInstallTap;
  final VoidCallback onSearchTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onProfileTap;
  final void Function(AppCategory category) onCategoryTap;
  final Future<void> Function() onRefresh;

  const StreamingHome({
    super.key,
    required this.preset,
    required this.feed,
    required this.allApps,
    required this.favoriteIds,
    required this.installedPackages,
    required this.onAppTap,
    required this.onFavoriteTap,
    required this.onInstallTap,
    required this.onSearchTap,
    required this.onNotificationsTap,
    required this.onProfileTap,
    required this.onCategoryTap,
    required this.onRefresh,
  });

  @override
  State<StreamingHome> createState() => _StreamingHomeState();
}

class _StreamingHomeState extends State<StreamingHome> {
  String? _selectedCategorySlug;
  int _heroPage = 0;
  final PageController _heroController = PageController();

  @override
  void didUpdateWidget(StreamingHome oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preset != widget.preset) {
      _heroPage = 0;
      if (_heroController.hasClients) {
        _heroController.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _heroController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- data

  List<StoreApp> _dedupe(Iterable<StoreApp> apps) {
    final seen = <String>{};
    final out = <StoreApp>[];
    for (final app in apps) {
      final key = app.id.isNotEmpty ? app.id : app.fullName;
      if (key.isEmpty || seen.add(key)) out.add(app);
    }
    return out;
  }

  /// Every known app, feed sections first so curated order wins.
  List<StoreApp> get _pool => _dedupe([
    ...widget.feed.spotlight,
    ...widget.feed.trending,
    ...widget.feed.popular,
    ...widget.feed.dailyRadar,
    ...widget.feed.recentlyReleased,
    ...widget.feed.recentlyUpdated,
    ...widget.feed.hiddenGems,
    ...widget.feed.devPicks,
    ...widget.allApps,
  ]);

  List<StoreApp> get _trending {
    final base = _dedupe([...widget.feed.trending, ...widget.feed.popular]);
    if (base.isNotEmpty) return base;
    return [..._pool]..sort((a, b) => b.stars.compareTo(a.stars));
  }

  List<StoreApp> get _topPicks {
    final base = _dedupe([
      ...widget.feed.devPicks,
      ...widget.feed.hiddenGems,
      ...widget.feed.popular,
    ]);
    if (base.isNotEmpty) return base;
    return [..._pool]..sort((a, b) {
      final byRating = b.avgRating.compareTo(a.avgRating);
      return byRating != 0 ? byRating : b.stars.compareTo(a.stars);
    });
  }

  List<StoreApp> get _newReleases {
    final base = _dedupe([
      ...widget.feed.recentlyReleased,
      ...widget.feed.recentlyUpdated,
      ...widget.feed.dailyRadar,
    ]);
    if (base.isNotEmpty) return base;
    return [..._pool]..sort((a, b) {
      final ad = a.releaseDate ?? a.repoUpdatedAt;
      final bd = b.releaseDate ?? b.repoUpdatedAt;
      if (ad == null && bd == null) return 0;
      if (ad == null) return 1;
      if (bd == null) return -1;
      return bd.compareTo(ad);
    });
  }

  List<StoreApp> get _featured =>
      _dedupe([...widget.feed.spotlight, ..._trending]).take(3).toList();

  /// Installed first, then favorites — the honest "continue" shelf.
  List<StoreApp> get _continueApps {
    final mine = _pool.where((a) => _isInstalled(a) || _isFavorite(a)).toList();
    mine.sort((a, b) {
      final ai = _isInstalled(a) ? 0 : 1;
      final bi = _isInstalled(b) ? 0 : 1;
      return ai.compareTo(bi);
    });
    return mine;
  }

  bool _isFavorite(StoreApp app) => widget.favoriteIds.contains(app.id);

  bool _isInstalled(StoreApp app) =>
      app.packageName != null &&
      widget.installedPackages.contains(app.packageName);

  String _categoryName(String slug) {
    for (final cat in widget.feed.categories) {
      if (cat.slug == slug) return cat.name;
    }
    if (slug.isEmpty) return 'Apps';
    return slug
        .split(RegExp(r'[-_\s]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  String? _versionLabel(StoreApp app) {
    final raw = app.latestVersion ?? app.latestTag;
    if (raw == null || raw.trim().isEmpty) return null;
    final v = raw.trim();
    return (v.startsWith('v') || v.startsWith('V')) ? v : 'v$v';
  }

  /// Real metadata only: GitHub stars, category, version, APK size.
  String _metaLine(StoreApp app, {bool includeVersion = true}) {
    final parts = <String>[
      if (app.stars > 0) '★ ${formatCompactCount(app.stars)} stars',
      _categoryName(app.category),
      if (includeVersion && _versionLabel(app) != null) _versionLabel(app)!,
      if (app.apkSizeBytes > 0) formatBytes(app.apkSizeBytes),
    ];
    return parts.join('  •  ');
  }

  String _tagline(StoreApp app) {
    if (app.tagline.trim().isNotEmpty) return app.tagline.trim();
    if (app.description.trim().isNotEmpty) {
      return app.description.trim().split('\n').first.trim();
    }
    return '${_categoryName(app.category)} ka open-source app';
  }

  void _installOrOpen(StoreApp app) {
    if (_isInstalled(app)) {
      widget.onAppTap(app);
    } else {
      widget.onInstallTap(app);
    }
  }

  // -------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 600;
    final Widget body;
    if (_pool.isEmpty) {
      body = _emptyState(context);
    } else if (widget.preset == ThemePresetId.kadakCinema) {
      body = _cinemaHome(context, wide: wide);
    } else if (widget.preset == ThemePresetId.kadakTvPremium) {
      body = _tvHome(context, wide: wide);
    } else {
      // kadakVideo (and any future preset) gets the video-first feed.
      body = _videoHome(context, wide: wide);
    }
    return KadakPullRefresh(onRefresh: widget.onRefresh, child: body);
  }

  Widget _emptyState(BuildContext context) {
    final tokens = context.tokens;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 96, 32, 48),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: tokens.surfaceAlt,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.border),
                  ),
                  child: Icon(
                    Icons.play_circle_outline_rounded,
                    size: 42,
                    color: tokens.primary,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Abhi apps load nahi hue',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Catalog sync hote hi yahin trending open-source apps '
                  'dikhenge. Neeche kheench ke refresh karo, ya search '
                  'se khojo.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: () => widget.onRefresh(),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Refresh karo'),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.onSearchTap,
                      icon: const Icon(Icons.search_rounded, size: 18),
                      label: const Text('Apps khojo'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ------------------------------------------------------- shared pieces

  Widget _iconButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return IconButton(
      icon: Icon(icon, size: 24),
      color: color,
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _profileAvatar(BuildContext context, {double size = 32}) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: 'Profile',
      child: InkWell(
        onTap: widget.onProfileTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [tokens.primary, tokens.secondary],
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            'K',
            style: TextStyle(
              fontSize: size * 0.48,
              fontWeight: FontWeight.w900,
              color: tokens.bgTop,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context, {
    required String title,
    String? subtitle,
    required Color titleColor,
    required Color subtitleColor,
    EdgeInsets padding = const EdgeInsets.fromLTRB(18, 24, 18, 12),
    double titleSize = 19,
    FontWeight titleWeight = FontWeight.w800,
  }) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: titleSize,
              fontWeight: titleWeight,
              color: titleColor,
              letterSpacing: -0.2,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: TextStyle(fontSize: 13, color: subtitleColor),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================ VIDEO ====

  Widget _videoHome(BuildContext context, {required bool wide}) {
    final tokens = context.tokens;
    final slug = _selectedCategorySlug;
    final filtered = slug == null
        ? _pool
        : _pool.where((a) => a.category == slug).toList();
    final firstCount = wide ? 4 : 3;
    final firstGroup = filtered.take(firstCount).toList();
    final quickPicks = _dedupe([
      ...filtered.skip(firstCount),
      ..._trending,
    ]).take(10).toList();
    final restGroup = filtered.skip(firstCount).take(wide ? 18 : 14).toList();

    return ColoredBox(
      color: tokens.bgTop,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 36),
        children: [
          SafeArea(bottom: false, child: _videoTopBar(context)),
          _videoChips(context),
          if (filtered.isEmpty)
            _videoEmptyFilter(context)
          else ...[
            const SizedBox(height: 6),
            _videoGroup(context, firstGroup, wide: wide),
            if (quickPicks.isNotEmpty)
              _quickPicksRail(context, quickPicks, wide: wide),
            if (restGroup.isNotEmpty) ...[
              _sectionHeader(
                context,
                title: slug == null
                    ? 'Aur apps tumhare liye'
                    : '${_categoryName(slug)} ke aur apps',
                subtitle: 'Stars aur fresh releases ke hisaab se',
                titleColor: tokens.textPrimary,
                subtitleColor: tokens.textSecondary,
                padding: const EdgeInsets.fromLTRB(16, 26, 16, 12),
              ),
              _videoGroup(context, restGroup, wide: wide),
            ],
          ],
        ],
      ),
    );
  }

  Widget _videoTopBar(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 26,
            decoration: BoxDecoration(
              color: tokens.danger,
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'TECH KADAK',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
              color: tokens.textPrimary,
            ),
          ),
          const Spacer(),
          _iconButton(
            context,
            icon: Icons.cast_rounded,
            tooltip: 'Cast',
            color: tokens.textPrimary,
            onPressed: () => _showCastSheet(context),
          ),
          _iconButton(
            context,
            icon: Icons.search_rounded,
            tooltip: 'Search',
            color: tokens.textPrimary,
            onPressed: widget.onSearchTap,
          ),
          _iconButton(
            context,
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            color: tokens.textPrimary,
            onPressed: widget.onNotificationsTap,
          ),
          const SizedBox(width: 4),
          _profileAvatar(context),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  void _showCastSheet(BuildContext context) {
    final tokens = context.tokens;
    final mine = _continueApps;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.cast_rounded, color: tokens.primary),
                    const SizedBox(width: 10),
                    Text(
                      'Badi screen par dekho',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  mine.isEmpty
                      ? 'Pehle koi app install ya favorite karo — phir woh '
                            'yahin se seedha khulega.'
                      : 'Tumhare installed aur favorite apps — tap karke '
                            'seedha kholo.',
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: tokens.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                if (mine.isEmpty)
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      widget.onSearchTap();
                    },
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('Apps khojo'),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: mine.length > 6 ? 6 : mine.length,
                      itemBuilder: (_, index) {
                        final app = mine[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: AppIconAvatar(
                            imageUrl: app.iconUrl,
                            fallbackUrls: appIconFallbackUrls(app),
                            name: app.name,
                            size: 44,
                          ),
                          title: Text(
                            app.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            _isInstalled(app)
                                ? 'Installed • ${_categoryName(app.category)}'
                                : 'My List • ${_categoryName(app.category)}',
                            style: TextStyle(color: tokens.textSecondary),
                          ),
                          trailing: Icon(
                            Icons.play_arrow_rounded,
                            color: tokens.primary,
                          ),
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            widget.onAppTap(app);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _videoChips(BuildContext context) {
    final categories = widget.feed.categories;
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        children: [
          _filterChip(
            context,
            label: 'All',
            selected: _selectedCategorySlug == null,
            onTap: () => setState(() => _selectedCategorySlug = null),
          ),
          for (final cat in categories) ...[
            const SizedBox(width: 8),
            _filterChip(
              context,
              label: cat.name,
              selected: _selectedCategorySlug == cat.slug,
              onTap: () => setState(() {
                _selectedCategorySlug = _selectedCategorySlug == cat.slug
                    ? null
                    : cat.slug;
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _filterChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: tokens.motionDuration(160),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? tokens.textPrimary : tokens.surfaceAlt,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: selected ? tokens.textPrimary : tokens.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? tokens.bgTop : tokens.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _videoEmptyFilter(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 56, 32, 40),
      child: Column(
        children: [
          Icon(
            Icons.video_library_outlined,
            size: 46,
            color: tokens.textSecondary,
          ),
          const SizedBox(height: 14),
          Text(
            'Is category mein abhi apps nahi hain',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Doosri category chuno ya saare apps dekho.',
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens.textSecondary),
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => setState(() => _selectedCategorySlug = null),
            child: const Text('Saare apps dekho'),
          ),
        ],
      ),
    );
  }

  Widget _videoGroup(
    BuildContext context,
    List<StoreApp> apps, {
    required bool wide,
  }) {
    if (!wide) {
      return Column(
        children: [
          for (final app in apps) ...[
            _videoCard(context, app, rounded: false),
            const SizedBox(height: 22),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 980 ? 3 : 2;
        const spacing = 18.0;
        const sidePadding = 20.0;
        final cardWidth =
            (constraints.maxWidth - sidePadding * 2 - spacing * (columns - 1)) /
            columns;
        final cardHeight = cardWidth * 9 / 16 + 88;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: sidePadding),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 24,
            crossAxisSpacing: spacing,
            mainAxisExtent: cardHeight,
          ),
          itemCount: apps.length,
          itemBuilder: (_, index) =>
              _videoCard(context, apps[index], rounded: true),
        );
      },
    );
  }

  Widget _videoCard(
    BuildContext context,
    StoreApp app, {
    required bool rounded,
  }) {
    final tokens = context.tokens;
    final version = _versionLabel(app);
    final publisher = app.developerName.trim().isNotEmpty
        ? app.developerName
        : app.name;
    return Semantics(
      button: true,
      label: '${app.name}, ${_metaLine(app)}',
      child: InkWell(
        onTap: () => widget.onAppTap(app),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: _Artwork(app: app, radius: rounded ? 14 : 0),
                ),
                if (_isInstalled(app))
                  Positioned(
                    left: 10,
                    top: 10,
                    child: _overlayBadge(
                      icon: Icons.check_circle_rounded,
                      label: 'Installed',
                      background: tokens.success,
                    ),
                  ),
                if (version != null)
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: _overlayBadge(
                      label: version,
                      background: Colors.black.withValues(alpha: 0.78),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(rounded ? 2 : 14, 12, 4, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppIconAvatar(
                    imageUrl: app.developerAvatarUrl ?? app.iconUrl,
                    name: publisher,
                    size: 38,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tagline(app).isEmpty
                              ? app.name
                              : '${app.name} — ${_tagline(app)}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$publisher  •  ${_metaLine(app, includeVersion: false)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Aur options',
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: tokens.textSecondary,
                    ),
                    color: tokens.surface,
                    onSelected: (value) {
                      if (value == 'details') {
                        widget.onAppTap(app);
                      } else if (value == 'favorite') {
                        widget.onFavoriteTap(app);
                      } else if (value == 'install') {
                        _installOrOpen(app);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem<String>(
                        value: 'details',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.info_outline_rounded),
                          title: Text('Details dekho'),
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'favorite',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            _isFavorite(app)
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                          ),
                          title: Text(
                            _isFavorite(app)
                                ? 'My List se hatao'
                                : 'My List mein add karo',
                          ),
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'install',
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            _isInstalled(app)
                                ? Icons.open_in_new_rounded
                                : Icons.download_rounded,
                          ),
                          title: Text(
                            _isInstalled(app) ? 'App kholo' : 'Install karo',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickPicksRail(
    BuildContext context,
    List<StoreApp> apps, {
    required bool wide,
  }) {
    final tokens = context.tokens;
    final cardWidth = wide ? 172.0 : 134.0;
    final railHeight = cardWidth * 16 / 9;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: tokens.danger,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  size: 17,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 9),
              Text(
                'Quick Picks',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Chhote cards, bade apps',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: railHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: apps.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, index) {
              if (index == apps.length) {
                return _quickPickEndCard(context, cardWidth);
              }
              return _quickPickCard(context, apps[index], cardWidth);
            },
          ),
        ),
      ],
    );
  }

  Widget _quickPickCard(BuildContext context, StoreApp app, double width) {
    final tokens = context.tokens;
    return SizedBox(
      width: width,
      child: _PressScale(
        label: app.name,
        onTap: () => widget.onAppTap(app),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _Artwork(app: app, radius: 16),
            const DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(16)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xCC000000),
                  ],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: _FavoriteButton(
                isFavorite: _isFavorite(app),
                onTap: () => widget.onFavoriteTap(app),
              ),
            ),
            if (_isInstalled(app))
              Positioned(
                left: 8,
                top: 10,
                child: _overlayBadge(
                  icon: Icons.check_rounded,
                  label: 'Installed',
                  background: tokens.success,
                ),
              ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    app.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    app.stars > 0
                        ? '★ ${formatCompactCount(app.stars)}  •  ${_categoryName(app.category)}'
                        : _categoryName(app.category),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickPickEndCard(BuildContext context, double width) {
    final tokens = context.tokens;
    return SizedBox(
      width: width,
      child: _PressScale(
        label: 'Aur apps khojo',
        onTap: widget.onSearchTap,
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surfaceAlt,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.border),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.explore_rounded, size: 34, color: tokens.primary),
              const SizedBox(height: 12),
              Text(
                'Aur apps khojo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Poora catalog search karo',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: tokens.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================================================== CINEMA ====

  Widget _cinemaHome(BuildContext context, {required bool wide}) {
    final tokens = context.tokens;
    final hero = _featured.isNotEmpty ? _featured.first : _pool.first;
    final continueApps = _continueApps;
    return ColoredBox(
      // Cinematic pure-black canvas, gently tinted by the preset.
      color: Color.lerp(tokens.bgBottom, Colors.black, 0.72) ?? Colors.black,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          SafeArea(bottom: false, child: _cinemaTopBar(context)),
          _cinemaPills(context),
          _cinemaHero(context, hero, wide: wide),
          if (continueApps.isNotEmpty) ...[
            _sectionHeader(
              context,
              title: 'Continue Watching',
              subtitle: 'Tumhare installed aur My List wale apps',
              titleColor: Colors.white,
              subtitleColor: Colors.white54,
            ),
            _continueRail(context, continueApps, wide: wide, dark: true),
          ],
          _posterRail(
            context,
            title: 'Trending Now',
            subtitle: 'Aaj sabse zyada stars batorne wale',
            apps: _trending.take(12).toList(),
            wide: wide,
            dark: true,
            ranked: true,
          ),
          _posterRail(
            context,
            title: 'Top Picks For You',
            subtitle: 'Dev picks aur hidden gems, haath se chune hue',
            apps: _topPicks.take(12).toList(),
            wide: wide,
            dark: true,
          ),
          _posterRail(
            context,
            title: 'New Releases',
            subtitle: 'Taaza updates, seedha developers se',
            apps: _newReleases.take(12).toList(),
            wide: wide,
            dark: true,
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 34, 24, 0),
            child: Text(
              'TECH KADAK  •  Sab apps open-source',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
                color: Colors.white38,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cinemaTopBar(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 10, 4),
      child: Row(
        children: [
          Text(
            'TECH KADAK',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
              color: tokens.primary,
            ),
          ),
          const Spacer(),
          _iconButton(
            context,
            icon: Icons.search_rounded,
            tooltip: 'Search',
            color: Colors.white,
            onPressed: widget.onSearchTap,
          ),
          _iconButton(
            context,
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            color: Colors.white,
            onPressed: widget.onNotificationsTap,
          ),
          const SizedBox(width: 4),
          _profileAvatar(context),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _cinemaPills(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
        children: [
          _cinemaPill(context, label: 'Apps', onTap: widget.onSearchTap),
          for (final cat in widget.feed.categories) ...[
            const SizedBox(width: 9),
            _cinemaPill(
              context,
              label: cat.name,
              onTap: () => widget.onCategoryTap(cat),
            ),
          ],
        ],
      ),
    );
  }

  Widget _cinemaPill(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white30),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _cinemaHero(BuildContext context, StoreApp app, {required bool wide}) {
    final tokens = context.tokens;
    final installed = _isInstalled(app);
    final favorite = _isFavorite(app);
    return SizedBox(
      height: wide ? 500 : 545,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: '${app.name} details',
            child: GestureDetector(
              onTap: () => widget.onAppTap(app),
              child: _Artwork(app: app, radius: 0),
            ),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x66000000),
                    Colors.transparent,
                    Color(0x99000000),
                    Colors.black,
                  ],
                  stops: [0, 0.32, 0.72, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: wide ? 40 : 20,
            right: wide ? 40 : 20,
            bottom: 26,
            child: Column(
              crossAxisAlignment: wide
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.center,
              children: [
                IgnorePointer(
                  child: Column(
                    crossAxisAlignment: wide
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.center,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: wide
                            ? WrapAlignment.start
                            : WrapAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.danger,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: const Text(
                              'Aaj ka #1 Trending',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.4,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              _categoryName(app.category).toUpperCase(),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        app.name,
                        textAlign: wide ? TextAlign.start : TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: wide ? 54 : 42,
                          height: 1.04,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.8,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _metaLine(app),
                        textAlign: wide ? TextAlign.start : TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Text(
                          _tagline(app),
                          textAlign: wide ? TextAlign.start : TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14.5,
                            height: 1.45,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _installOrOpen(app),
                          icon: Icon(
                            installed
                                ? Icons.check_rounded
                                : Icons.play_arrow_rounded,
                            size: 24,
                          ),
                          label: Text(
                            installed ? 'Installed' : 'Install',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(7),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => widget.onFavoriteTap(app),
                          icon: Icon(
                            favorite ? Icons.check_rounded : Icons.add_rounded,
                            size: 24,
                          ),
                          label: const Text(
                            'My List',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.22,
                            ),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(7),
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
        ],
      ),
    );
  }

  // =============================================================== TV ====

  Widget _tvHome(BuildContext context, {required bool wide}) {
    final tokens = context.tokens;
    final side = wide ? 40.0 : 22.0;
    final featured = _featured;
    final continueApps = _continueApps;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: tokens.backgroundGradient),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 48),
        children: [
          SafeArea(bottom: false, child: _tvTopBar(context, side)),
          Padding(
            padding: EdgeInsets.fromLTRB(side, 26, side, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aaj kya install karein?',
                  style: TextStyle(
                    fontSize: wide ? 38 : 30,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Haath se chune hue open-source apps, bina shor ke.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          _tvHeroCarousel(context, featured, wide: wide, side: side),
          if (continueApps.isNotEmpty) ...[
            _sectionHeader(
              context,
              title: 'Continue Watching',
              subtitle: 'Installed aur Up Next wale apps',
              titleColor: tokens.textPrimary,
              subtitleColor: tokens.textSecondary,
              padding: EdgeInsets.fromLTRB(side, 40, side, 14),
              titleSize: 22,
              titleWeight: FontWeight.w700,
            ),
            _continueRail(
              context,
              continueApps,
              wide: wide,
              dark: false,
              sidePadding: side,
            ),
          ],
          _posterRail(
            context,
            title: 'Top Picks',
            subtitle: 'Is hafte ke sabse pasandeeda',
            apps: _topPicks.take(12).toList(),
            wide: wide,
            dark: false,
            sidePadding: side,
            spacious: true,
          ),
          if (widget.feed.categories.isNotEmpty) ...[
            _sectionHeader(
              context,
              title: 'Collections',
              subtitle: 'Category ke hisaab se ghumo',
              titleColor: tokens.textPrimary,
              subtitleColor: tokens.textSecondary,
              padding: EdgeInsets.fromLTRB(side, 40, side, 14),
              titleSize: 22,
              titleWeight: FontWeight.w700,
            ),
            _collectionsRail(context, wide: wide, side: side),
          ],
          _sectionHeader(
            context,
            title: 'New Releases',
            subtitle: 'Taaza versions, seedha developers se',
            titleColor: tokens.textPrimary,
            subtitleColor: tokens.textSecondary,
            padding: EdgeInsets.fromLTRB(side, 40, side, 14),
            titleSize: 22,
            titleWeight: FontWeight.w700,
          ),
          _tvNewReleaseList(context, side),
        ],
      ),
    );
  }

  Widget _tvTopBar(BuildContext context, double side) {
    final tokens = context.tokens;
    return Padding(
      padding: EdgeInsets.fromLTRB(side, 16, side, 0),
      child: Row(
        children: [
          Text(
            'TECH KADAK',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 3.2,
              color: tokens.textPrimary,
            ),
          ),
          const Spacer(),
          _tvCircleButton(
            context,
            icon: Icons.search_rounded,
            tooltip: 'Search',
            onPressed: widget.onSearchTap,
          ),
          const SizedBox(width: 10),
          _tvCircleButton(
            context,
            icon: Icons.notifications_none_rounded,
            tooltip: 'Notifications',
            onPressed: widget.onNotificationsTap,
          ),
          const SizedBox(width: 10),
          _profileAvatar(context, size: 40),
        ],
      ),
    );
  }

  Widget _tvCircleButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    final tokens = context.tokens;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: tokens.surfaceAlt.withValues(alpha: 0.85),
        shape: BoxShape.circle,
        border: Border.all(color: tokens.border),
      ),
      child: IconButton(
        icon: Icon(icon, size: 20),
        color: tokens.textPrimary,
        tooltip: tooltip,
        onPressed: onPressed,
        padding: EdgeInsets.zero,
      ),
    );
  }

  Widget _tvHeroCarousel(
    BuildContext context,
    List<StoreApp> featured, {
    required bool wide,
    required double side,
  }) {
    final tokens = context.tokens;
    if (featured.isEmpty) return const SizedBox.shrink();
    final page = _heroPage.clamp(0, featured.length - 1);
    return Column(
      children: [
        SizedBox(
          height: wide ? 500 : 448,
          child: PageView.builder(
            controller: _heroController,
            itemCount: featured.length,
            onPageChanged: (index) => setState(() => _heroPage = index),
            itemBuilder: (_, index) {
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: side),
                child: _tvHeroCard(context, featured[index], wide: wide),
              );
            },
          ),
        ),
        if (featured.length > 1) ...[
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < featured.length; i++) ...[
                if (i > 0) const SizedBox(width: 7),
                Semantics(
                  button: true,
                  label: 'Featured ${i + 1}: ${featured[i].name}',
                  child: InkWell(
                    onTap: () => _heroController.animateToPage(
                      i,
                      duration: tokens.motionDuration(320),
                      curve: Curves.easeOutCubic,
                    ),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: tokens.motionDuration(240),
                      curve: Curves.easeOut,
                      width: i == page ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == page
                            ? tokens.textPrimary
                            : tokens.textSecondary.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _tvHeroCard(BuildContext context, StoreApp app, {required bool wide}) {
    final installed = _isInstalled(app);
    final favorite = _isFavorite(app);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: '${app.name} details',
            child: GestureDetector(
              onTap: () => widget.onAppTap(app),
              child: _Artwork(app: app, radius: 28),
            ),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0x40000000),
                    Color(0xD9000000),
                  ],
                  stops: [0.3, 0.62, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: wide ? 36 : 24,
            right: wide ? 36 : 24,
            bottom: wide ? 34 : 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IgnorePointer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _categoryName(app.category).toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.4,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        app.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: wide ? 48 : 36,
                          height: 1.06,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 540),
                        child: Text(
                          _tagline(app),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _metaLine(app),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _installOrOpen(app),
                      icon: Icon(
                        installed
                            ? Icons.check_rounded
                            : Icons.play_arrow_rounded,
                        size: 22,
                      ),
                      label: Text(
                        installed ? 'Installed' : 'Install',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        minimumSize: const Size(148, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: () => widget.onFavoriteTap(app),
                      icon: Icon(
                        favorite ? Icons.check_rounded : Icons.add_rounded,
                        size: 21,
                      ),
                      label: Text(
                        favorite ? 'In Up Next' : 'Add to Up Next',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(0, 50),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _collectionsRail(
    BuildContext context, {
    required bool wide,
    required double side,
  }) {
    final tokens = context.tokens;
    final categories = widget.feed.categories;
    final cardWidth = wide ? 264.0 : 224.0;
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: side),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (_, index) {
          final cat = categories[index];
          final count = widget.allApps
              .where((a) => a.category == cat.slug)
              .length;
          final palette = _gradientPalette(tokens, index);
          return SizedBox(
            width: cardWidth,
            child: _PressScale(
              label: '${cat.name} collection',
              pressedScale: 0.98,
              onTap: () => widget.onCategoryTap(cat),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: palette,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      kadakCategoryIcon(cat.iconKey),
                      size: 28,
                      color: Colors.white,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cat.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          count == 1 ? '1 app' : '$count apps',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.white70,
                          ),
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
    );
  }

  Widget _tvNewReleaseList(BuildContext context, double side) {
    final tokens = context.tokens;
    final apps = _newReleases.take(5).toList();
    if (apps.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: Column(
        children: [
          for (final app in apps) ...[
            Container(
              decoration: BoxDecoration(
                color: tokens.surface.withValues(alpha: 0.88),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: tokens.border),
              ),
              child: InkWell(
                onTap: () => widget.onAppTap(app),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      AppIconAvatar(
                        imageUrl: app.iconUrl,
                        fallbackUrls: appIconFallbackUrls(app),
                        name: app.name,
                        size: 54,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _tagline(app),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _metaLine(app),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: () => _installOrOpen(app),
                        style: FilledButton.styleFrom(
                          backgroundColor: _isInstalled(app)
                              ? tokens.surfaceAlt
                              : tokens.textPrimary,
                          foregroundColor: _isInstalled(app)
                              ? tokens.textSecondary
                              : tokens.bgTop,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(
                          _isInstalled(app) ? 'Installed' : 'Install',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------- shared rails/cards

  Widget _continueRail(
    BuildContext context,
    List<StoreApp> apps, {
    required bool wide,
    required bool dark,
    double sidePadding = 18,
  }) {
    final tokens = context.tokens;
    final cardWidth = wide ? 320.0 : 256.0;
    final imageHeight = cardWidth * 9 / 16;
    return SizedBox(
      height: imageHeight + 58,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: sidePadding),
        itemCount: apps.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (_, index) {
          final app = apps[index];
          final installed = _isInstalled(app);
          return SizedBox(
            width: cardWidth,
            child: _PressScale(
              label: app.name,
              pressedScale: dark ? 0.96 : 0.98,
              onTap: () => widget.onAppTap(app),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      SizedBox(
                        height: imageHeight,
                        width: cardWidth,
                        child: _Artwork(app: app, radius: dark ? 9 : 18),
                      ),
                      Positioned(
                        left: 10,
                        top: 10,
                        child: _overlayBadge(
                          icon: installed
                              ? Icons.check_circle_rounded
                              : Icons.bookmark_rounded,
                          label: installed ? 'Installed' : 'My List',
                          background: installed
                              ? tokens.success
                              : Colors.black.withValues(alpha: 0.72),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.62),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: installed ? 'App kholo' : 'Install karo',
                            icon: Icon(
                              installed
                                  ? Icons.play_arrow_rounded
                                  : Icons.download_rounded,
                              size: 21,
                              color: Colors.white,
                            ),
                            onPressed: () => _installOrOpen(app),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: dark ? Colors.white : tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              installed
                                  ? 'Installed  •  ${_metaLine(app)}'
                                  : 'My List  •  ${_metaLine(app)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: dark
                                    ? Colors.white54
                                    : tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _FavoriteButton(
                        isFavorite: _isFavorite(app),
                        onTap: () => widget.onFavoriteTap(app),
                        plain: true,
                        plainColor: dark
                            ? Colors.white70
                            : tokens.textSecondary,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _posterRail(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<StoreApp> apps,
    required bool wide,
    required bool dark,
    double sidePadding = 18,
    bool ranked = false,
    bool spacious = false,
  }) {
    if (apps.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final posterWidth = spacious
        ? (wide ? 184.0 : 152.0)
        : (wide ? 152.0 : 120.0);
    final posterHeight = posterWidth * 3 / 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          context,
          title: title,
          subtitle: subtitle,
          titleColor: dark ? Colors.white : tokens.textPrimary,
          subtitleColor: dark ? Colors.white54 : tokens.textSecondary,
          padding: EdgeInsets.fromLTRB(
            sidePadding,
            spacious ? 40 : 28,
            sidePadding,
            spacious ? 14 : 12,
          ),
          titleSize: spacious ? 22 : 19,
          titleWeight: spacious ? FontWeight.w700 : FontWeight.w800,
        ),
        SizedBox(
          height: posterHeight + 62,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: sidePadding),
            itemCount: apps.length,
            separatorBuilder: (_, _) => SizedBox(width: spacious ? 16 : 11),
            itemBuilder: (_, index) {
              final app = apps[index];
              final poster = _posterCard(
                context,
                app,
                width: posterWidth,
                dark: dark,
                radius: spacious ? 16 : 9,
                pressedScale: spacious ? 0.98 : 0.95,
              );
              if (!ranked) return poster;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SizedBox(
                    width: wide ? 52 : 42,
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 58),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            fontSize: wide ? 96 : 78,
                            height: 0.9,
                            fontWeight: FontWeight.w900,
                            foreground: Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 2.2
                              ..color = Colors.white38,
                          ),
                        ),
                      ),
                    ),
                  ),
                  poster,
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _posterCard(
    BuildContext context,
    StoreApp app, {
    required double width,
    required bool dark,
    required double radius,
    required double pressedScale,
  }) {
    final tokens = context.tokens;
    return SizedBox(
      width: width,
      child: _PressScale(
        label: app.name,
        pressedScale: pressedScale,
        onTap: () => widget.onAppTap(app),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 2 / 3,
                  child: _Artwork(app: app, radius: radius),
                ),
                Positioned(
                  top: 5,
                  right: 5,
                  child: _FavoriteButton(
                    isFavorite: _isFavorite(app),
                    onTap: () => widget.onFavoriteTap(app),
                  ),
                ),
                if (_isInstalled(app))
                  Positioned(
                    left: 7,
                    bottom: 7,
                    child: _overlayBadge(
                      icon: Icons.check_rounded,
                      label: 'Installed',
                      background: tokens.success,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              app.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: dark ? Colors.white : tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              app.stars > 0
                  ? '★ ${formatCompactCount(app.stars)}  •  ${_categoryName(app.category)}'
                  : _categoryName(app.category),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: dark ? Colors.white54 : tokens.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _overlayBadge({
    IconData? icon,
    required String label,
    required Color background,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Deterministic two-stop gradient from the theme tokens, varied per app
/// or per index so fallback artwork never looks flat or identical.
List<Color> _gradientPalette(KadakDesignTokens tokens, int seed) {
  final pairs = <List<Color>>[
    [tokens.primary, tokens.secondary],
    [tokens.secondary, tokens.accent],
    [tokens.accent, tokens.primary],
    [tokens.primary, tokens.accent],
  ];
  final pair = pairs[seed.abs() % pairs.length];
  return [
    Color.lerp(pair[0], Colors.black, 0.28) ?? pair[0],
    Color.lerp(pair[1], Colors.black, 0.58) ?? pair[1],
  ];
}

/// App artwork: first screenshot, else the app icon over a themed
/// gradient, else a gradient + letter fallback. Decodes near display
/// size via memCacheWidth; no per-card blur anywhere.
class _Artwork extends StatelessWidget {
  final StoreApp app;
  final double radius;

  const _Artwork({required this.app, required this.radius});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final screenshot = app.screenshots.firstWhere(
      (s) => s.trim().isNotEmpty,
      orElse: () => '',
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 360.0;
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final cacheWidth = (width * dpr).round().clamp(96, 1200);
          if (screenshot.isNotEmpty) {
            return CachedNetworkImage(
              imageUrl: screenshot,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              memCacheWidth: cacheWidth,
              placeholder: (_, _) => _fallback(context, tokens, width),
              errorWidget: (_, _, _) => _fallback(context, tokens, width),
              fadeInDuration: const Duration(milliseconds: 220),
              fadeOutDuration: const Duration(milliseconds: 80),
            );
          }
          return _fallback(context, tokens, width);
        },
      ),
    );
  }

  Widget _fallback(
    BuildContext context,
    KadakDesignTokens tokens,
    double width,
  ) {
    final seed = (app.id.isNotEmpty ? app.id : app.name).hashCode;
    final letter = app.name.trim().isNotEmpty
        ? app.name.trim()[0].toUpperCase()
        : 'K';
    final hasIcon = app.iconUrl != null && app.iconUrl!.isNotEmpty;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _gradientPalette(tokens, seed),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -width * 0.04,
            bottom: -width * 0.16,
            child: IgnorePointer(
              child: Text(
                letter,
                style: TextStyle(
                  fontSize: width * 0.72,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
            ),
          ),
          Center(
            child: hasIcon
                ? AppIconAvatar(
                    imageUrl: app.iconUrl,
                    fallbackUrls: appIconFallbackUrls(app),
                    name: app.name,
                    size: (width * 0.4).clamp(44.0, 132.0),
                  )
                : Icon(
                    Icons.apps_rounded,
                    size: (width * 0.3).clamp(36.0, 96.0),
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Tap target with a restrained press-scale animation (poster rails).
class _PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final String label;
  final double pressedScale;

  const _PressScale({
    required this.child,
    required this.onTap,
    required this.label,
    this.pressedScale = 0.96,
  });

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTap: widget.onTap,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: AnimatedScale(
          scale: _pressed ? widget.pressedScale : 1,
          duration: tokens.motionDuration(140),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Heart toggle used on posters/quick picks (overlay) and continue
/// cards (plain). Always wired to the real favorite callback.
class _FavoriteButton extends StatelessWidget {
  final bool isFavorite;
  final VoidCallback onTap;
  final bool plain;
  final Color? plainColor;

  const _FavoriteButton({
    required this.isFavorite,
    required this.onTap,
    this.plain = false,
    this.plainColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final icon = Icon(
      isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: plain ? 22 : 19,
      color: isFavorite
          ? tokens.danger
          : (plain ? (plainColor ?? tokens.textSecondary) : Colors.white),
    );
    if (plain) {
      return IconButton(
        tooltip: isFavorite ? 'My List se hatao' : 'My List mein add karo',
        icon: icon,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
      );
    }
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: isFavorite ? 'My List se hatao' : 'My List mein add karo',
        icon: icon,
        onPressed: onTap,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
