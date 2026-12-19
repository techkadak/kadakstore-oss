// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/character/character_models.dart';
import '../../core/models/models.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/anime_character_hero.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/crown_badge.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_responsive_grid.dart';

/// v2.6 Phase B home building blocks (reference: TECH KADAK App Store —
/// black + neon lime, Daily New Apps hero, horizontal app rails,
/// categories grid). All content is real catalog data passed in by the
/// Discover screen; empty lists hide their section entirely.

/// Category icon by catalog iconKey (shared by rail/grid/filter UI).
IconData kadakCategoryIcon(String key) {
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

/// Anime character slot for the hero: Phase A's [AnimeCharacterHero]
/// showing today's weekday variant (deterministic daily pick). The
/// widget itself falls back to a code-drawn avatar if its asset fails.
class HeroCharacterSlot extends StatelessWidget {
  final double size;

  const HeroCharacterSlot({super.key, this.size = 150});

  @override
  Widget build(BuildContext context) {
    final weekday = DateTime.now().weekday;
    final variant = CharacterVariantId.values.firstWhere(
      (v) => v.weekday == weekday,
      orElse: () => CharacterVariantId.monNeon,
    );
    return AnimeCharacterHero(variant: variant, size: size);
  }
}

/// "Daily New Apps" hero card: Today's Pick label, animated crown, the
/// real count of apps added today, Explore button and character slot.
class DailyNewAppsHero extends StatelessWidget {
  final int newTodayCount;
  final VoidCallback onExplore;

  const DailyNewAppsHero({
    super.key,
    required this.newTodayCount,
    required this.onExplore,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textScaler = MediaQuery.textScalerOf(context);
    return KadakSurface(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
      borderColor: tokens.primary.withValues(alpha: 0.55),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primary,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        "TODAY'S PICK",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                          color: tokens.bgTop,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const AnimatedCrown(size: 22),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Daily New Apps',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  newTodayCount > 0
                      ? '$newTodayCount new app${newTodayCount == 1 ? '' : 's'} added today — crown wale fresh drops, sab open-source.'
                      : 'Aaj ke fresh drops abhi sync ho rahe hain — crown wale apps yahin dikhenge.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: onExplore,
                  icon: const Icon(Icons.explore_rounded, size: 18),
                  label: const Text('Explore'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          HeroCharacterSlot(size: kadakScaledRailHeight(150, textScaler)),
        ],
      ),
    );
  }
}

/// One horizontal home rail ("Today's Apps", "Trending", ...).
/// Renders nothing when [apps] is empty — no fake listings, ever.
class HomeAppRail extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<StoreApp> apps;
  final Set<String> favoriteIds;
  final Map<String, InstalledPackageInfo> installedPackages;
  final bool enableHaptics;
  final void Function(StoreApp app) onAppTap;
  final void Function(StoreApp app)? onFavoriteTap;
  final VoidCallback? onSeeAll;

  const HomeAppRail({
    super.key,
    required this.title,
    this.subtitle,
    required this.apps,
    required this.favoriteIds,
    required this.installedPackages,
    required this.enableHaptics,
    required this.onAppTap,
    this.onFavoriteTap,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final textScaler = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (onSeeAll != null)
                TextButton(onPressed: onSeeAll, child: const Text('See All')),
            ],
          ),
        ),
        SizedBox(
          height: kadakScaledRailHeight(186, textScaler),
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: apps.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final app = apps[index];
              final installed = app.packageName != null
                  ? installedPackages[app.packageName!]
                  : null;
              final hasUpdate =
                  installed != null &&
                  app.latestVersion != null &&
                  compareSemVer(app.latestVersion!, installed.versionName) > 0;
              return SizedBox(
                width: 172,
                child: AppCard(
                  app: app,
                  gridTile: true,
                  // Same app appears in several rails: hero tags would collide.
                  enableHero: false,
                  isFavorite: favoriteIds.contains(app.id),
                  isInstalled: installed != null,
                  hasUpdate: hasUpdate,
                  enableHaptics: enableHaptics,
                  onFavoriteTap: onFavoriteTap == null
                      ? null
                      : () => onFavoriteTap!(app),
                  onTap: () => onAppTap(app),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Categories grid with real catalog counts (reference layout).
/// Categories with zero known apps still show (count 0) so the grid
/// matches the catalog taxonomy; tapping opens Search filtered.
class CategoriesGrid extends StatelessWidget {
  final List<AppCategory> categories;
  final Map<String, int> counts;
  final void Function(AppCategory category) onCategoryTap;

  const CategoriesGrid({
    super.key,
    required this.categories,
    required this.counts,
    required this.onCategoryTap,
  });

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final textScaler = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 10),
          child: Text(
            'Categories',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: kadakResponsiveGridDelegate(
              maxCrossAxisExtent: 190,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              textScale: textScaler.scale(1),
            ),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              final count = counts[cat.slug] ?? 0;
              return KadakSurface(
                padding: const EdgeInsets.all(12),
                onTap: () => onCategoryTap(cat),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      kadakCategoryIcon(cat.iconKey),
                      size: 24,
                      color: tokens.primary,
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cat.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          count == 1 ? '1 app' : '$count apps',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
