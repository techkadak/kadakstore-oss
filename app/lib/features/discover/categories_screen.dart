// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/logic/catalog_logic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_motion.dart';
import '../../core/widgets/kadak_pull_refresh.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import 'home_sections.dart';

/// Categories tab (Phase 4): asal catalog categories asal app count
/// ke saath. Category tap karne par Search usi category se filter
/// hokar khulta hai. Count 0 wali category bhi dikhti hai taaki
/// taxonomy saaf rahe, par number hamesha asal hota hai.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final feed = ref.watch(catalogProvider.select((c) => c.feed));
    final allApps = ref.watch(catalogProvider.select((c) => c.allKnownApps));
    final counts = categoryCounts(allApps);
    final categories = feed.categories;
    final textScaler = MediaQuery.textScalerOf(context);

    return SafeArea(
      bottom: false,
      child: KadakPullRefresh(
        onRefresh: () => ref.read(catalogProvider.notifier).refreshFeed(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Categories',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      allApps.isEmpty
                          ? 'Catalog load ho raha hai…'
                          : '${allApps.length} apps, ${categories.length} categories mein',
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    SpringPress(
                      onTap: () => context.go('/search'),
                      child: IgnorePointer(
                        child: KadakSurface(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          borderRadius: 999,
                          onTap: () => context.go('/search'),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 19,
                                color: tokens.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Search apps, tools, ya repositories…',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (categories.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                sliver: SliverGrid.builder(
                  gridDelegate: kadakResponsiveGridDelegate(
                    maxCrossAxisExtent: 200,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.35,
                    textScale: textScaler.scale(1),
                  ),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    final count = counts[cat.slug] ?? 0;
                    return SpringPress(
                      onTap: () => context.go('/search?category=${cat.slug}'),
                      child: IgnorePointer(
                        child: KadakSurface(
                          padding: const EdgeInsets.all(14),
                          borderColor: tokens.primary.withValues(alpha: 0.35),
                          onTap: () =>
                              context.go('/search?category=${cat.slug}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  gradient: LinearGradient(
                                    colors: [
                                      tokens.primary.withValues(alpha: 0.28),
                                      tokens.secondary.withValues(alpha: 0.22),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: tokens.primary.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                ),
                                child: Icon(
                                  kadakCategoryIcon(cat.iconKey),
                                  color: tokens.primary,
                                  size: 24,
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    cat.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w900),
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
}
