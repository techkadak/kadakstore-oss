// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/effects/kadak_loader.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/logic/catalog_logic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import '../../core/ui_themes/theme_components.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_motion.dart';
import '../../core/widgets/kadak_pull_refresh.dart';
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
                    UiThemePageHeader(
                      title: 'Categories',
                      subtitle: allApps.isEmpty
                          ? 'Catalog load ho raha hai…'
                          : '${allApps.length} apps, ${categories.length} categories mein',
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
                                size: 19,
                                color: tokens.textSecondary,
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
                  child: Center(child: KadakLoader(size: 36)),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
                sliver: SliverGrid.builder(
                  // v3.15.0 uniform grid: home Categories jaisa hi
                  // fixed 2-column, har card same size (preview).
                  gridDelegate: kadakCategoriesGridDelegate(
                    width: MediaQuery.sizeOf(context).width - 32,
                    textScale: textScaler.scale(1),
                  ),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final cat = categories[index];
                    return KadakCategoryCard(
                      category: cat,
                      count: counts[cat.slug] ?? 0,
                      onTap: () => context.go('/search?category=${cat.slug}'),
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
