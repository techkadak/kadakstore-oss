// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/character/character_engine.dart';
import '../../core/models/models.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/anime_character_hero.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/crown_badge.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_card_fx.dart';
import '../../core/widgets/kadak_motion.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../../core/widgets/kadak_animation_styles.dart';
import '../../core/winter/winter_snow.dart';
import '../../core/logic/app_icon_logic.dart';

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
    case 'play_circle':
      return Icons.play_circle_outline_rounded;
    case 'forum':
      return Icons.forum_outlined;
    case 'language':
      return Icons.language_rounded;
    case 'sports_esports':
      return Icons.sports_esports_outlined;
    default:
      return Icons.widgets_outlined;
  }
}

/// Anime character slot for the hero. Phase 4: Character Center mein
/// pin kiya character hi yahan dikhta hai (auto-rotate ON ho toh aaj
/// ka daily variant) — pehle pin ka home hero par koi asar nahi hota
/// tha. Widget asset fail par code-drawn avatar par girta hai.
class HeroCharacterSlot extends ConsumerWidget {
  final double size;

  const HeroCharacterSlot({super.key, this.size = 150});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final art = tokens.characterArtAsset;
    if (art != null) {
      return Container(
        width: size * 0.72,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: tokens.glowColor, width: 1.6),
          boxShadow: [
            BoxShadow(
              color: tokens.glowColor.withValues(alpha: 0.45),
              blurRadius: 24,
            ),
          ],
          image: DecorationImage(
            image: ResizeImage(AssetImage(art), width: 360),
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
      );
    }
    final variant = ref.watch(characterProvider).currentVariant();
    return AnimeCharacterHero(variant: variant, size: size);
  }
}

/// "Daily New Apps" hero card: Today's Pick label, animated crown, the
/// real count of apps added today, Explore button and character slot.
class DailyNewAppsHero extends StatelessWidget {
  final int newTodayCount;
  final VoidCallback onExplore;
  final bool showCharacter;

  const DailyNewAppsHero({
    super.key,
    required this.newTodayCount,
    required this.onExplore,
    this.showCharacter = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textScaler = MediaQuery.textScalerOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.94, end: 1.0),
      duration: const Duration(milliseconds: 720),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      // Phase 7 Parallax Depth + Shimmer Sweep Today's Pick par.
      child: ParallaxDepth(
        factor: 0.07,
        maxOffset: 16,
        child: ShimmerSweep(
          borderRadius: 20,
          child: KadakSurface(
            padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
            borderColor: tokens.primary.withValues(alpha: 0.35),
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
                      KineticText(
                        'Daily New Apps',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        newTodayCount > 0
                            ? '$newTodayCount new app${newTodayCount == 1 ? '' : 's'} added today — crown wale fresh drops, sab open-source.'
                            : 'Aaj ke fresh drops abhi sync ho rahe hain — crown wale apps yahin dikhenge.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElasticBouncePress(
                        onTap: onExplore,
                        child: IgnorePointer(
                          child: FilledButton.icon(
                            onPressed: onExplore,
                            icon: const Icon(Icons.explore_rounded, size: 18),
                            label: const Text('Explore'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (showCharacter) ...[
                  const SizedBox(width: 8),
                  HeroCharacterSlot(
                    size: kadakScaledRailHeight(150, textScaler),
                  ),
                ],
              ],
            ),
          ),
        ),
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
                child: SpringPress(
                  onTap: () => onAppTap(app),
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
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Categories grid delegate (v3.15.0 uniform fix): phone par
/// hamesha 2 column, badi screen par 3/4 — par har card bilkul
/// same width/height, equal spacing. Pehle max-extent delegate
/// tha: screen width badalte hi column count/card size badal
/// jaata tha, cards chote-bade dikhte the (Rohit screenshot).
/// Rohit ke select kiye preview jaisa: uniform 2-column frozen
/// grid, icon upar, naam/count neeche aligned, snow sirf top edge.
SliverGridDelegate kadakCategoriesGridDelegate({
  required double width,
  double textScale = 1,
}) {
  final columns = width >= 900 ? 4 : (width >= 600 ? 3 : 2);
  final scale = textScale.clamp(1.0, 1.3);
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: 14,
    crossAxisSpacing: 14,
    // Preview card lagbhag square hai; bade text par thoda uncha
    // taaki naam/count clip na ho — par sab cards ek jitne.
    childAspectRatio: 1.06 / scale,
  );
}

/// Ek category card — home grid aur Categories tab dono yahi
/// use karte hain, taaki size/icon/alignment har jagah ek jaisa.
/// Icon container aur icon size fixed, naam 1 line, count uske
/// neeche — lamba naam (Customization) bhi card nahi badalta.
class KadakCategoryCard extends StatelessWidget {
  final AppCategory category;
  final int count;
  final VoidCallback onTap;

  const KadakCategoryCard({
    super.key,
    required this.category,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return SpringPress(
      onTap: onTap,
      child: IgnorePointer(
        child: SnowCap(
          // Snow sirf top edge par (preview jaisa) — icicles
          // card ke andar latak kar naam/icon nahi dhakti.
          enabled: tokens.isWinter,
          seed: category.slug.hashCode,
          height: tokens.winterVariant.spec.snowCapHeight * 0.85,
          icicles: false,
          child: KadakCardFx(
            seed: category.slug.hashCode,
            child: KadakSurface(
              key: Key('category-card-${category.slug}'),
              frozenSeed: category.slug.hashCode,
              padding: const EdgeInsets.all(14),
              onTap: onTap,
              child: SizedBox.expand(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: tokens.surfaceAlt,
                        border: Border.all(color: tokens.border),
                      ),
                      child: Icon(
                        kadakCategoryIcon(category.iconKey),
                        color: tokens.secondary,
                        size: 28,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      category.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      count == 1 ? '1 app' : '$count apps',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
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
          child: LayoutBuilder(
            builder: (context, constraints) => GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: kadakCategoriesGridDelegate(
                width: constraints.maxWidth,
                textScale: textScaler.scale(1),
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final cat = categories[index];
                return KadakCategoryCard(
                  category: cat,
                  count: counts[cat.slug] ?? 0,
                  onTap: () => onCategoryTap(cat),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// "Today's Apps" as an auto-swiping card deck (KadakCardDeck: cards
/// behind scale up, auto-advance pauses on touch). When no apps were
/// added today the caller passes trending/popular apps with an honest
/// heading and [showCrown] false — crown means "new today", never fake.
class TodaysAppsDeck extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<StoreApp> apps;
  final bool showCrown;
  final Set<String> favoriteIds;
  final Map<String, InstalledPackageInfo> installedPackages;
  final void Function(StoreApp app) onAppTap;
  final void Function(StoreApp app) onInstallTap;
  final void Function(StoreApp app)? onFavoriteTap;
  final VoidCallback? onSeeAll;

  const TodaysAppsDeck({
    super.key,
    required this.title,
    required this.subtitle,
    required this.apps,
    required this.showCrown,
    required this.favoriteIds,
    required this.installedPackages,
    required this.onAppTap,
    required this.onInstallTap,
    this.onFavoriteTap,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    if (apps.isEmpty) return const SizedBox.shrink();
    final tokens = context.tokens;
    final textScaler = MediaQuery.textScalerOf(context);
    final deckApps = apps.take(8).toList();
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
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (showCrown) ...[
                          const SizedBox(width: 8),
                          const AnimatedCrown(size: 20),
                        ],
                      ],
                    ),
                    Text(
                      subtitle,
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
        Padding(
          // Room for the behind-cards peek below the deck.
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: KadakCardDeck(
            itemCount: deckApps.length,
            height: kadakScaledRailHeight(196, textScaler),
            onTapIndex: (i) => onAppTap(deckApps[i]),
            itemBuilder: (context, index) =>
                _deckCard(context, deckApps[index]),
          ),
        ),
      ],
    );
  }

  Widget _deckCard(BuildContext context, StoreApp app) {
    final tokens = context.tokens;
    final installed = app.packageName != null
        ? installedPackages[app.packageName!]
        : null;
    final isFavorite = favoriteIds.contains(app.id);
    return KadakSurface(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconAvatar(
                imageUrl: app.iconUrl,
                fallbackUrls: appIconFallbackUrls(app),
                name: app.name,
                size: 60,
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
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Chip(
                          label: Text(app.category.toUpperCase()),
                          visualDensity: VisualDensity.compact,
                        ),
                        if (showCrown) const NewTodayBadge(compact: true),
                      ],
                    ),
                  ],
                ),
              ),
              if (onFavoriteTap != null)
                IconButton(
                  tooltip: isFavorite ? 'Remove favourite' : 'Add favourite',
                  onPressed: () => onFavoriteTap!(app),
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFavorite ? tokens.primary : tokens.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Text(
              app.tagline,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '★ ${formatCompactCount(app.stars)}  •  ${app.license ?? 'OSS'}'
                '${app.latestVersion != null ? '  •  v${app.latestVersion}' : ''}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: tokens.warning,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SpringPress(
                onTap: () => installed != null || !app.downloadAvailable
                    ? onAppTap(app)
                    : onInstallTap(app),
                child: IgnorePointer(
                  child: FilledButton.icon(
                    onPressed: () => installed != null || !app.downloadAvailable
                        ? onAppTap(app)
                        : onInstallTap(app),
                    icon: Icon(
                      installed != null
                          ? Icons.check_rounded
                          : Icons.download_rounded,
                      size: 17,
                    ),
                    label: Text(
                      installed != null
                          ? 'Installed'
                          : app.downloadAvailable
                          ? 'Install'
                          : 'Details',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
