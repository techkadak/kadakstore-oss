import 'dart:async';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/theme/premium_design.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/download_animations.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_bottom_nav.dart';
import '../../core/widgets/kadak_card_fx.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../streak/services/streak_sound_manager.dart';

class ThemeStudioScreen extends ConsumerWidget {
  const ThemeStudioScreen({super.key});

  /// Har change latest config par transform hota hai (stale build-time
  /// copy dusri pasand clobber nahi karti) aur cloud sync
  /// SettingsController ke central hook se khud hota hai.
  void _apply(
    WidgetRef ref,
    ThemeStudioConfig Function(ThemeStudioConfig current) transform,
  ) {
    ref.read(settingsProvider.notifier).updateThemeTransform(transform);
  }

  void _applyLatest(
    WidgetRef ref,
    ThemeStudioConfig Function(ThemeStudioConfig current) transform,
  ) => _apply(ref, transform);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(settingsProvider.select((p) => p.theme));
    final tokens = context.tokens;

    return KadakGradientScaffold(
      appBar: AppBar(
        title: const Text('Theme Studio'),
        actions: [
          IconButton(
            tooltip: 'Shuffle Random Theme (C12)',
            onPressed: () {
              final t =
                  PremiumColorTheme.values[math.Random().nextInt(
                    PremiumColorTheme.values.length,
                  )];
              _apply(ref, (c) => c.copyWith(premiumColorTheme: t));
            },
            icon: const Icon(Icons.shuffle_rounded),
          ),
          TextButton(
            onPressed: () => _apply(ref, (c) => c.resetPreservingUserChoices()),
            child: const Text('Reset All'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Live Preview Card
          Text(
            'Live Preview',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          KadakSurface(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const AppIconAvatar(imageUrl: null, name: 'Kadak', size: 54),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'OpenPulse FOSS',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${config.premiumColorTheme.label} • ${config.appearanceMode.label}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Install APK',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: tokens.primary.computeLuminance() > 0.5
                                    ? Colors.black
                                    : Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'SHA-256 Verified',
                            style: TextStyle(
                              fontSize: 11,
                              color: tokens.success,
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

          const SizedBox(height: 20),
          Text(
            'UI Themes (${PremiumColorTheme.values.length})',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Ek theme chuno — poora app usi rang mein badal jayega.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (config.characterTheme != null) ...[
            const SizedBox(height: 8),
            _CharacterMaskNote(
              onTurnOff: () =>
                  _apply(ref, (c) => c.copyWith(characterTheme: () => null)),
            ),
          ],
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: kadakResponsiveGridDelegate(
              maxCrossAxisExtent: 230,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              textScale: MediaQuery.textScalerOf(context).scale(1),
            ),
            itemCount: PremiumColorTheme.values.length,
            itemBuilder: (context, idx) {
              final theme = PremiumColorTheme.values[idx];
              final selected = config.premiumColorTheme == theme;
              final pal = paletteForPremiumTheme(
                theme,
                theme.isLight ? Brightness.light : Brightness.dark,
              );
              return KadakSurface(
                padding: const EdgeInsets.all(12),
                borderColor: selected ? pal.primary : null,
                onTap: () => _apply(ref, (c) => c.applyUiTheme(theme)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            _Dot(pal.bgTop),
                            const SizedBox(width: 4),
                            _Dot(pal.primary),
                            const SizedBox(width: 4),
                            _Dot(pal.secondary),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (theme == PremiumColorTheme.neonArena)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFB6FF00),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'DEFAULT',
                                  style: TextStyle(
                                    color: Color(0xFF000000),
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            if (selected) ...[
                              const SizedBox(width: 4),
                              Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: pal.primary,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          theme.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          theme.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 22),
          Text(
            'Card Animation ✨ (${CardAnimationStyle.values.length} style)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'App cards par chalne wala effect chuno — preview mein '
            'live dikh raha hai, chunte hi saare cards par laagu, '
            'restart ke baad bhi wahi rahega.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: kadakResponsiveGridDelegate(
              maxCrossAxisExtent: 190,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.35,
              textScale: MediaQuery.textScalerOf(context).scale(1),
            ),
            itemCount: CardAnimationStyle.values.length,
            itemBuilder: (context, idx) {
              final style = CardAnimationStyle.values[idx];
              final selected = config.cardAnimationStyle == style;
              return GestureDetector(
                onTap: () =>
                    _apply(ref, (c) => c.copyWith(cardAnimationStyle: style)),
                child: KadakCardFx(
                  seed: idx * 17 + 3,
                  styleOverride: style,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [tokens.surfaceAlt, tokens.surface],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? tokens.primary.withValues(alpha: 0.85)
                            : tokens.border,
                        width: selected ? 2.2 : 1.1,
                      ),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                style.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (selected)
                              Icon(
                                Icons.check_circle_rounded,
                                color: tokens.primary,
                                size: 19,
                              ),
                          ],
                        ),
                        Text(
                          style.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 22),
          Text(
            'Card Appearance',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: CardAppearance.values
                .map(
                  (c) => ChoiceChip(
                    label: Text(c.label),
                    selected: config.cardAppearance == c,
                    onSelected: (_) =>
                        _apply(ref, (cfg) => cfg.copyWith(cardAppearance: c)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Navigation Design (${NavDesign.values.length})',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            '${config.effectiveNavDesign.label} — ${config.effectiveNavDesign.description}. '
            'Chunte hi asal bottom nav badal jayega.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          // Live preview: asal bottom nav hi hai (Settings wala hi),
          // isliye preview aur asal nav kabhi alag nahi dikhte.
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
                label: const Text('Theme default'),
                selected: config.navUseThemeDefault,
                onSelected: (_) =>
                    _apply(ref, (c) => c.copyWith(navUseThemeDefault: true)),
              ),
              ...NavDesign.values.map(
                (n) => ChoiceChip(
                  label: Text(n.label),
                  selected: !config.navUseThemeDefault && config.navDesign == n,
                  onSelected: (_) => _apply(
                    ref,
                    (c) => c.copyWith(
                      navDesign: n,
                      navDesignChosen: true,
                      navUseThemeDefault: false,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          Text(
            'App Icon Style',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: AppIconShape.values
                .map(
                  (s) => ChoiceChip(
                    label: Text(s.label),
                    selected: config.iconShape == s,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(iconShape: s)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Typography',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: FontFamilyChoice.values
                .map(
                  (f) => ChoiceChip(
                    label: Text(f.label),
                    selected: config.fontFamily == f,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(fontFamily: f)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Home Layout (C1)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: HomeLayoutStyle.values
                .map(
                  (h) => ChoiceChip(
                    label: Text(h.label),
                    selected: config.homeLayout == h,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(homeLayout: h)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Background Canvas Effect (C2)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: CanvasEffectStyle.values
                .map(
                  (ce) => ChoiceChip(
                    label: Text(ce.label),
                    selected: config.canvasEffect == ce,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(canvasEffect: ce)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Page Transition Style (C4)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: PageTransitionStyle.values
                .map(
                  (pt) => ChoiceChip(
                    label: Text(pt.label),
                    selected: config.pageTransition == pt,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(pageTransition: pt)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Button & Chip Shape (C8)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ButtonChipShape.values
                .map(
                  (bs) => ChoiceChip(
                    label: Text(bs.label),
                    selected: config.buttonChipShape == bs,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(buttonChipShape: bs)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Card, Dock & Personalization (C3, C5, C7)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Quick Install Button on Cards'),
                  value: config.showQuickInstallOnCard,
                  onChanged: (v) =>
                      _apply(ref, (c) => c.copyWith(showQuickInstallOnCard: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Stars, License & Version Pills'),
                  value: config.showCardMetaPills,
                  onChanged: (v) =>
                      _apply(ref, (c) => c.copyWith(showCardMetaPills: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Nav Bar Labels (Off = Icons Only)'),
                  value: config.showNavLabels,
                  onChanged: (v) =>
                      _apply(ref, (c) => c.copyWith(showNavLabels: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Compact Home Header'),
                  value: config.compactHeader,
                  onChanged: (v) =>
                      _apply(ref, (c) => c.copyWith(compactHeader: v)),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Startup Tab'),
                  trailing: DropdownButton<int>(
                    value: config.startupTabIndex.clamp(0, 7),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Apps')),
                      DropdownMenuItem(value: 1, child: Text('Search')),
                      DropdownMenuItem(value: 2, child: Text('Downloads')),
                      DropdownMenuItem(value: 3, child: Text('Settings')),
                      DropdownMenuItem(value: 4, child: Text('Cleaner')),
                      DropdownMenuItem(value: 5, child: Text('Streak & Learn')),
                      DropdownMenuItem(value: 6, child: Text('Miku Browser')),
                      DropdownMenuItem(value: 7, child: Text('Categories')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        _apply(ref, (c) => c.copyWith(startupTabIndex: v));
                      }
                    },
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Custom Greeting Name'),
                  subtitle: Text(
                    config.customGreetingName.isEmpty
                        ? 'Default (e.g. Hey Rohit)'
                        : config.customGreetingName,
                  ),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () async {
                    final ctrl = TextEditingController(
                      text: config.customGreetingName,
                    );
                    try {
                      await showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Store Greeting Name'),
                          content: TextField(
                            controller: ctrl,
                            decoration: const InputDecoration(
                              hintText: 'Rohit',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () {
                                _apply(
                                  ref,
                                  (cfg) => cfg.copyWith(
                                    customGreetingName: ctrl.text.trim(),
                                  ),
                                );
                                Navigator.pop(ctx);
                              },
                              child: const Text('Save'),
                            ),
                          ],
                        ),
                      );
                    } finally {
                      ctrl.dispose();
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text(
            'Share & Import Theme Code (C6)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: config.toShareCode()),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Theme Code copied to clipboard!'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copy Theme Code'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final ctrl = TextEditingController();
                    try {
                      await showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Import Theme Code'),
                          content: TextField(
                            controller: ctrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              hintText: 'Paste KADAKTHEME:...',
                            ),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () {
                                final parsed =
                                    ThemeStudioConfig.tryParseShareCode(
                                      ctrl.text,
                                    );
                                if (parsed != null) {
                                  _apply(ref, (_) => parsed);
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Custom theme imported!'),
                                    ),
                                  );
                                } else {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    const SnackBar(
                                      content: Text('Invalid theme code.'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Apply'),
                            ),
                          ],
                        ),
                      );
                    } finally {
                      ctrl.dispose();
                    }
                  },
                  icon: const Icon(Icons.paste_rounded, size: 18),
                  label: const Text('Import Code'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          Text(
            '12 Downloading Animations',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live Visualizer: ${config.downloadAnimStyle.label}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                KadakDownloadVisualizer(
                  progress: 0.68,
                  style: config.downloadAnimStyle,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: DownloadAnimStyle.values
                .map(
                  (d) => ChoiceChip(
                    label: Text(d.label),
                    selected: config.downloadAnimStyle == d,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(downloadAnimStyle: d)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Nav Badge Style (C16)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: NavBadgeStyle.values
                .map(
                  (b) => ChoiceChip(
                    label: Text(b.label),
                    selected: config.navBadgeStyle == b,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(navBadgeStyle: b)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Advanced Studio Toggles (C11–C15)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sound Effects (master)'),
                  subtitle: const Text(
                    'Settings > Sound Settings wala hi master hai — '
                    'default band rehta hai',
                  ),
                  value: ref.watch(
                    streakSoundProvider.select((s) => s.masterEnabled),
                  ),
                  onChanged: (v) {
                    _apply(ref, (c) => c.copyWith(enableSoundFx: v));
                    final sound = ref.read(streakSoundProvider);
                    ref
                        .read(streakSoundProvider.notifier)
                        .updateSettings(sound.copyWith(masterEnabled: v));
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Adaptive Card Border Tint (C13)'),
                  value: config.adaptiveCardTint,
                  onChanged: (v) =>
                      _apply(ref, (c) => c.copyWith(adaptiveCardTint: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Card Swipe Gestures (Download / Bookmark) (C14)',
                  ),
                  value: config.enableCardSwipes,
                  onChanged: (v) =>
                      _apply(ref, (c) => c.copyWith(enableCardSwipes: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Zen Minimal Details View (C15)'),
                  value: config.zenMinimalDetails,
                  onChanged: (v) =>
                      _apply(ref, (c) => c.copyWith(zenMinimalDetails: v)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text(
            'Blur, Border, Shadow & Font Scale (C9–C10)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          _DebouncedThemeSlider(
            min: 0,
            max: 28,
            divisions: 14,
            value: config.glassBlurSigma,
            labelBuilder: (v) => 'Glass Blur: ${v.round()}',
            onApply: (v) =>
                _applyLatest(ref, (c) => c.copyWith(glassBlurSigma: v)),
          ),
          _DebouncedThemeSlider(
            min: 0.5,
            max: 3.5,
            divisions: 6,
            value: config.borderThickness,
            labelBuilder: (v) => 'Border: ${v.toStringAsFixed(1)}px',
            onApply: (v) =>
                _applyLatest(ref, (c) => c.copyWith(borderThickness: v)),
          ),
          _DebouncedThemeSlider(
            min: 0.0,
            max: 2.0,
            divisions: 8,
            value: config.shadowDepth,
            labelBuilder: (v) => 'Shadow: ${v.toStringAsFixed(2)}x',
            onApply: (v) =>
                _applyLatest(ref, (c) => c.copyWith(shadowDepth: v)),
          ),
          _DebouncedThemeSlider(
            min: 0.85,
            max: 1.20,
            divisions: 7,
            value: config.uiFontScale,
            labelBuilder: (v) => 'UI Text Scale: ${(v * 100).round()}%',
            onApply: (v) =>
                _applyLatest(ref, (c) => c.copyWith(uiFontScale: v)),
          ),

          const SizedBox(height: 18),
          Text(
            'Spotlight Motion Style',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: SpotlightMotionStyle.values
                .map(
                  (m) => ChoiceChip(
                    label: Text(m.label),
                    selected: config.spotlightStyle == m,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(spotlightStyle: m)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Animation Intensity',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: AnimationIntensity.values
                .map(
                  (a) => ChoiceChip(
                    label: Text(a.label),
                    selected: config.animationIntensity == a,
                    onSelected: (_) =>
                        _apply(ref, (c) => c.copyWith(animationIntensity: a)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Corner Radius',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text('${config.cornerRadius.round()} px'),
            ],
          ),
          _DebouncedThemeSlider(
            min: 4,
            max: 28,
            divisions: 12,
            value: config.cornerRadius,
            labelBuilder: (v) => '${v.round()} px',
            onApply: (v) =>
                _applyLatest(ref, (c) => c.copyWith(cornerRadius: v)),
          ),
        ],
      ),
    );
  }
}

/// Theme slider with local preview state.
///
/// Dragging updates only this widget (thumb + label preview); the theme
/// is persisted and cloud-synced once, debounced 700ms after the last
/// change or immediately on drag end — never on every tick.
class _DebouncedThemeSlider extends StatefulWidget {
  final double min;
  final double max;
  final int? divisions;
  final double value;
  final String Function(double value) labelBuilder;
  final ValueChanged<double> onApply;

  const _DebouncedThemeSlider({
    required this.min,
    required this.max,
    this.divisions,
    required this.value,
    required this.labelBuilder,
    required this.onApply,
  });

  @override
  State<_DebouncedThemeSlider> createState() => _DebouncedThemeSliderState();
}

class _DebouncedThemeSliderState extends State<_DebouncedThemeSlider> {
  late double _preview;
  Timer? _debounce;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _preview = widget.value;
  }

  @override
  void didUpdateWidget(covariant _DebouncedThemeSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    // External change (preset apply, reset) wins when not mid-drag.
    if (!_dragging && widget.value != oldWidget.value) {
      _preview = widget.value;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _scheduleApply() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), () {
      if (mounted) widget.onApply(_preview);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Slider(
      min: widget.min,
      max: widget.max,
      divisions: widget.divisions,
      label: widget.labelBuilder(_preview),
      value: _preview.clamp(widget.min, widget.max),
      onChangeStart: (_) => _dragging = true,
      onChanged: (v) {
        setState(() => _preview = v);
        _scheduleApply();
      },
      onChangeEnd: (v) {
        _dragging = false;
        _debounce?.cancel();
        widget.onApply(v);
      },
    );
  }
}

/// Character theme on ho toh colour/anime pasand save hoti hai lekin
/// rang character se aata hai — ye note wahi saaf batata hai, aur
/// ek tap mein character band karke saved pasand turant dikha deta hai.
class _CharacterMaskNote extends StatelessWidget {
  final VoidCallback onTurnOff;
  const _CharacterMaskNote({required this.onTurnOff});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: tokens.primary),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Character theme on hai — colour/anime pasand save ho '
              'jayegi, lekin rang tab laagu honge jab character theme '
              'band karoge.',
              style: TextStyle(fontSize: 12.5),
            ),
          ),
          TextButton(onPressed: onTurnOff, child: const Text('Band Karo')),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  const _Dot(this.color);
  static const double size = 14;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: context.tokens.border),
      ),
    );
  }
}
