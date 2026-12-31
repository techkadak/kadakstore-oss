// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/app_providers.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';
import '../theme/theme_models.dart';
import '../widgets/kadak_bottom_nav.dart';
import 'theme_components.dart';

/// Settings > Appearance (v3.17.0 multi-theme prompt):
/// 6 bade live preview theme card, mode System/Light/Dark/AMOLED,
/// accent (theme default + 8), navigation (theme default ya 11
/// styles), motion Full/Reduced, glass quality High/Medium/Off.
/// Har badlaav turant laagu, restart ke baad bhi wahi.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  static const _accents = <Color>[
    Color(0xFF6C3BFF),
    Color(0xFF0A84FF),
    Color(0xFF01875F),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF06B6D4),
    Color(0xFFA8FF00),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(settingsProvider);
    final cfg = prefs.theme;
    final tokens = context.tokens;
    void update(ThemeStudioConfig Function(ThemeStudioConfig) fn) =>
        ref.read(settingsProvider.notifier).updateThemeTransform(fn);

    return Scaffold(
      // Anime theme mein video peeche dikhe, isliye transparent.
      backgroundColor:
          tokens.premiumColorTheme.isAnime ? Colors.transparent : tokens.bgTop,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Appearance',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          const UiSectionHeader(
            title: 'UI Theme (8)',
            subtitle: 'Chunte hi poora layout badal jayega',
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.70,
            ),
            itemCount: PremiumColorTheme.values
                .where((t) => !t.isAnime)
                .length,
            itemBuilder: (context, i) {
              final theme = PremiumColorTheme.values
                  .where((t) => !t.isAnime)
                  .elementAt(i);
              return ThemePreviewCard(
                theme: theme,
                selected: cfg.premiumColorTheme == theme,
                // Poora look badlo: natural mode + theme nav +
                // masking saaf (v3.18.0 bug fix).
                onTap: () => update((c) => c.applyUiTheme(theme)),
              );
            },
          ),
          const SizedBox(height: 24),
          const UiSectionHeader(
            title: 'Anime Themes (12) 🎬',
            subtitle:
                'Background mein poori video chalegi, cards transparent ambient honge',
          ),
          const SizedBox(height: 10),
          // Theme sound on/off — pasand yaad rehti hai.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: tokens.surface.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                Icon(
                  cfg.animeThemeSound
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  color: tokens.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Theme Sound',
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        cfg.animeThemeSound
                            ? 'Video ki awaaz ON hai'
                            : 'Video ki awaaz OFF hai',
                        style: TextStyle(
                          color: tokens.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: cfg.animeThemeSound,
                  onChanged: (v) =>
                      update((c) => c.copyWith(animeThemeSound: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.70,
            ),
            itemCount:
                PremiumColorTheme.values.where((t) => t.isAnime).length,
            itemBuilder: (context, i) {
              final theme = PremiumColorTheme.values
                  .where((t) => t.isAnime)
                  .elementAt(i);
              return ThemePreviewCard(
                theme: theme,
                selected: cfg.premiumColorTheme == theme,
                onTap: () => update((c) => c.applyUiTheme(theme)),
              );
            },
          ),
          const SizedBox(height: 24),
          const UiSectionHeader(title: 'Mode'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppearanceMode.values.map((mode) {
              return ChoiceChip(
                label: Text(mode.label),
                selected: cfg.appearanceMode == mode,
                onSelected: (_) =>
                    update((c) => c.copyWith(appearanceMode: mode)),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
          const UiSectionHeader(
            title: 'Accent Colour',
            subtitle: 'Theme default ya apna rang',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ChoiceChip(
                label: const Text('Theme default'),
                selected: cfg.customPrimaryArgb == null,
                onSelected: (_) =>
                    update((c) => c.copyWith(customPrimaryArgb: () => null)),
              ),
              for (final color in _accents)
                Semantics(
                  button: true,
                  label: 'Accent colour',
                  child: GestureDetector(
                    onTap: () => update(
                      (c) =>
                          c.copyWith(customPrimaryArgb: () => color.toARGB32()),
                    ),
                    child: Container(
                      width: 44,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: cfg.customPrimaryArgb == color.toARGB32()
                              ? tokens.textPrimary
                              : tokens.border,
                          width: cfg.customPrimaryArgb == color.toARGB32()
                              ? 3
                              : 1,
                        ),
                      ),
                      child: cfg.customPrimaryArgb == color.toARGB32()
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 20,
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const UiSectionHeader(
            title: 'Navigation Bar (11 styles)',
            subtitle: 'Theme default ya apna style',
          ),
          const SizedBox(height: 8),
          IgnorePointer(
            child: KadakBottomNav(
              currentIndex: 0,
              onSelect: (_) {},
              destinations: const [
                KadakNavDestination(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: 'Apps',
                ),
                KadakNavDestination(
                  icon: Icons.grid_view_outlined,
                  activeIcon: Icons.grid_view_rounded,
                  label: 'Categories',
                ),
                KadakNavDestination(
                  icon: Icons.language_outlined,
                  activeIcon: Icons.language_rounded,
                  label: 'Browser',
                ),
                KadakNavDestination(
                  icon: Icons.cleaning_services_outlined,
                  activeIcon: Icons.cleaning_services_rounded,
                  label: 'Cleaner',
                ),
                KadakNavDestination(
                  icon: Icons.more_horiz_rounded,
                  activeIcon: Icons.more_horiz_rounded,
                  label: 'More',
                ),
                KadakNavDestination(
                  icon: Icons.chat_bubble_outline_rounded,
                  activeIcon: Icons.chat_bubble_rounded,
                  label: 'Chat',
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(
                  'Theme default (${cfg.premiumColorTheme.defaultNavDesign.label})',
                ),
                selected: cfg.navUseThemeDefault,
                onSelected: (_) =>
                    update((c) => c.copyWith(navUseThemeDefault: true)),
              ),
              for (final design in NavDesign.values)
                ChoiceChip(
                  label: Text(design.label),
                  selected: !cfg.navUseThemeDefault && cfg.navDesign == design,
                  onSelected: (_) => update(
                    (c) => c.copyWith(
                      navDesign: design,
                      navDesignChosen: true,
                      navUseThemeDefault: false,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const UiSectionHeader(title: 'Motion'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Full'),
                selected: cfg.animationIntensity != AnimationIntensity.reduced,
                onSelected: (_) => update(
                  (c) => c.copyWith(
                    animationIntensity: AnimationIntensity.expressive,
                  ),
                ),
              ),
              ChoiceChip(
                label: const Text('Reduced'),
                selected: cfg.animationIntensity == AnimationIntensity.reduced,
                onSelected: (_) => update(
                  (c) => c.copyWith(
                    animationIntensity: AnimationIntensity.reduced,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const UiSectionHeader(
            title: 'Glass Quality',
            subtitle: 'Kamzor phone par Medium/Off tez chalega',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: GlassQuality.values.map((q) {
              return ChoiceChip(
                label: Text(q.label),
                selected: cfg.glassQuality == q,
                onSelected: (_) => update((c) => c.copyWith(glassQuality: q)),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Ek theme ka bada live preview card — asal palette se bana chhota
/// phone mockup (header, banner, app rows, nav pill).
class ThemePreviewCard extends StatelessWidget {
  final PremiumColorTheme theme;
  final bool selected;
  final VoidCallback onTap;
  const ThemePreviewCard({
    super.key,
    required this.theme,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Preview theme ke natural mode mein — Cupertino safed,
    // Paper cream, Clay pastel dikhe, chahe abhi Dark chal raha ho.
    final pal = paletteForPremiumTheme(
      theme,
      theme.isLight ? Brightness.light : Brightness.dark,
    );
    return Semantics(
      button: true,
      selected: selected,
      label: '${theme.label} theme',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(theme.cardRadius),
            border: Border.all(
              color: selected ? pal.primary : pal.border,
              width: selected ? 3 : 1,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [pal.bgTop, pal.bgBottom],
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      theme.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: pal.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(
                      Icons.check_circle_rounded,
                      color: pal.primary,
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(theme.cardRadius * 0.7),
                  gradient: LinearGradient(colors: theme.gradientColors),
                ),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: pal.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'GET',
                    style: TextStyle(
                      color: pal.onAccent,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (var i = 0; i < 2; i++) ...[
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: pal.surface,
                    borderRadius: BorderRadius.circular(theme.cardRadius * 0.6),
                    border: Border.all(color: pal.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: pal.primary.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.apps_rounded,
                          size: 15,
                          color: pal.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 7,
                              width: 64,
                              decoration: BoxDecoration(
                                color: pal.textPrimary.withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 6,
                              width: 44,
                              decoration: BoxDecoration(
                                color: pal.textSecondary.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: pal.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Install',
                          style: TextStyle(
                            color: pal.onAccent,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],
              const Spacer(),
              Container(
                height: 24,
                decoration: BoxDecoration(
                  color: pal.surfaceAlt,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Icon(Icons.home_rounded, size: 15, color: pal.primary),
                    Icon(
                      Icons.grid_view_outlined,
                      size: 15,
                      color: pal.textSecondary,
                    ),
                    Icon(
                      Icons.language_outlined,
                      size: 15,
                      color: pal.textSecondary,
                    ),
                    Icon(
                      Icons.cleaning_services_outlined,
                      size: 15,
                      color: pal.textSecondary,
                    ),
                    Icon(
                      Icons.more_horiz_rounded,
                      size: 15,
                      color: pal.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                theme.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: pal.textSecondary, fontSize: 10.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
