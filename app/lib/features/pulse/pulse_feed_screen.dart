import 'package:cached_network_image/cached_network_image.dart';
import '../../core/effects/kadak_loader.dart';
import '../../core/widgets/kadak_image_cache.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/animations/kadak_animations.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/kadak_power_features.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/stacked_deck_cards.dart';
import '../../core/logic/app_icon_logic.dart';

// #25: Live "Release Notes Pulse" Feed
class PulseFeedScreen extends ConsumerStatefulWidget {
  const PulseFeedScreen({super.key});

  @override
  ConsumerState<PulseFeedScreen> createState() => _PulseFeedScreenState();
}

class _PulseFeedScreenState extends ConsumerState<PulseFeedScreen> {
  bool _watchedOnly = false;

  @override
  Widget build(BuildContext context) {
    final allKnownApps = ref.watch(
      catalogProvider.select((c) => c.allKnownApps),
    );
    final watchedRepos = ref.watch(
      catalogProvider.select((c) => c.watchedRepos),
    );
    final tokens = context.tokens;

    var items = [...allKnownApps]
      ..sort(
        (a, b) => (b.releaseDate ?? b.repoUpdatedAt ?? DateTime(2000))
            .compareTo(a.releaseDate ?? a.repoUpdatedAt ?? DateTime(2000)),
      );
    if (_watchedOnly) {
      final watchedLower = watchedRepos.map((e) => e.toLowerCase()).toSet();
      items = items
          .where((a) => watchedLower.contains(a.fullName.toLowerCase()))
          .toList();
    }

    return KadakGradientScaffold(
      appBar: AppBar(
        title: const Text('Release Notes Pulse'),
        actions: [
          FilterChip(
            label: Text(_watchedOnly ? 'Watched' : 'All Drops'),
            selected: _watchedOnly,
            onSelected: (v) => setState(() => _watchedOnly = v),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _watchedOnly
                      ? 'No tracked repos yet. Add any GitHub repo from Discover or Settings.'
                      : 'Sync GitHub Radar to see live release updates.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(
                (MediaQuery.sizeOf(context).width - 760).clamp(
                      32.0,
                      double.infinity,
                    ) /
                    2,
                10,
                (MediaQuery.sizeOf(context).width - 760).clamp(
                      32.0,
                      double.infinity,
                    ) /
                    2,
                40,
              ),
              itemCount: items.take(35).length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, idx) {
                final app = items[idx];
                final health = evaluateRepoHealth(app);
                final summary = summarizeChangelog(app.changelog);
                return KadakDeckOverlapItem(
                  key: ValueKey('pulse-${app.id}'),
                  index: idx,
                  child: KadakScrollReveal(
                    index: idx,
                    child: KadakSurface(
                      padding: const EdgeInsets.all(14),
                      onTap: () => context.push('/app/${app.id}', extra: app),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AppIconAvatar(
                                imageUrl: app.iconUrl,
                                fallbackUrls: appIconFallbackUrls(app),
                                name: app.name,
                                size: 46,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      app.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      '${app.latestVersion != null ? 'v${app.latestVersion}' : 'Source'} • ${health.detail}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.secondary.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  health.label,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.secondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (app.screenshots.isNotEmpty) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: CachedNetworkImage(
                                cacheManager: KadakImageCacheManager.instance,
                                imageUrl: app.screenshots.first,
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                memCacheWidth:
                                    (MediaQuery.sizeOf(context).width *
                                            MediaQuery.devicePixelRatioOf(
                                              context,
                                            ))
                                        .round()
                                        .clamp(200, 1200),
                                placeholder: (_, _) => const SizedBox(
                                  height: 150,
                                  child: Center(child: KadakLoader(size: 36)),
                                ),
                                errorWidget: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          Text(
                            summary.features.isNotEmpty
                                ? '✨ ${summary.features.first}'
                                : (app.tagline.isNotEmpty
                                      ? app.tagline
                                      : app.fullName),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '★ ${formatCompactCount(app.stars)} • ${app.license ?? 'OSS'}',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              if (app.downloadAvailable)
                                FilledButton.tonalIcon(
                                  onPressed: () {
                                    ref
                                        .read(downloadManagerProvider.notifier)
                                        .enqueueAppDownload(app);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Queued ${app.name} APK!',
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.download_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Install'),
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
}

// #26: Explorer Profile, Streaks & Achievement Badges
Future<void> showExplorerBadgesSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final catalog = ref.read(catalogProvider);
  final downloads = ref.read(downloadManagerProvider);
  final prefs = ref.read(settingsProvider);
  final completedCount = downloads
      .where((d) => d.status == DownloadStatus.completed)
      .length;
  final verifiedCount = downloads
      .where((d) => d.checksumStatus == 'verified')
      .length;

  final badges = [
    (
      title: 'Early Adopter',
      desc: 'Exploring open-source Android apps on KadakStore OSS',
      unlocked: true,
      icon: Icons.rocket_launch_rounded,
    ),
    (
      title: 'Security Auditor',
      desc: 'Verify at least 1 APK SHA-256 checksum',
      unlocked: verifiedCount >= 1,
      icon: Icons.verified_user_rounded,
    ),
    (
      title: 'Theme Architect',
      desc: 'Customize Theme Studio (16 Colour Themes + Anime Background)',
      unlocked:
          (prefs.theme.preset != ThemePresetId.liquidGlass &&
              prefs.theme.preset != ThemePresetId.techKadak) ||
          prefs.theme.customPrimaryArgb != null,
      icon: Icons.palette_rounded,
    ),
    (
      title: 'OSS Collector',
      desc: 'Bookmark 3+ favorite open-source apps',
      unlocked: catalog.favoriteIds.length >= 3,
      icon: Icons.bookmarks_rounded,
    ),
    (
      title: 'Repo Tracker',
      desc: 'Track at least 1 custom GitHub repository',
      unlocked: catalog.watchedRepos.isNotEmpty,
      icon: Icons.track_changes_rounded,
    ),
  ];

  final xp =
      120 +
      (catalog.favoriteIds.length * 25) +
      (completedCount * 40) +
      (catalog.watchedRepos.length * 50);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      final tokens = context.tokens;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: tokens.secondary.withValues(alpha: 0.18),
                  child: Icon(
                    Icons.military_tech_rounded,
                    color: tokens.secondary,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OSS Explorer Profile',
                        style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '$xp XP • ${catalog.favoriteIds.length} Bookmarks • $completedCount Downloads',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            VoltLimeAnalyticsCard(
              totalApps: catalog.allKnownApps.length,
              freshDaily: catalog.feed.dailyRadar.take(15).length,
              downloads: completedCount,
              favorites: catalog.favoriteIds.length,
            ),
            const SizedBox(height: 16),
            ...badges.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: KadakSurface(
                  padding: const EdgeInsets.all(12),
                  borderColor: b.unlocked
                      ? tokens.success.withValues(alpha: 0.5)
                      : null,
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor:
                            (b.unlocked ? tokens.success : tokens.textSecondary)
                                .withValues(alpha: 0.16),
                        child: Icon(
                          b.icon,
                          color: b.unlocked
                              ? tokens.success
                              : tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              b.desc,
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        b.unlocked
                            ? Icons.check_circle_rounded
                            : Icons.lock_outline_rounded,
                        color: b.unlocked
                            ? tokens.success
                            : tokens.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
