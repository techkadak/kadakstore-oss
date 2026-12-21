import 'dart:async';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/theme/theme_presets.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/download_animations.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_motion.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../streak/services/streak_sound_manager.dart';

class ThemeStudioScreen extends ConsumerWidget {
  const ThemeStudioScreen({super.key});

  static const _swatches = <int>[
    0xFFA8FF00, // Tech Kadak brand lime
    0xFF38BDF8,
    0xFF0A84FF,
    0xFF6366F1,
    0xFFA78BFA,
    0xFFEC4899,
    0xFFD71921,
    0xFFF59E0B,
    0xFFFCEE0A,
    0xFF00FFA3,
    0xFF10B981,
    0xFF2DD4BF,
    0xFFFFFFFF,
    0xFF000000,
    0xFF090D1A,
  ];

  void _apply(WidgetRef ref, ThemeStudioConfig next) {
    ref.read(settingsProvider.notifier).updateTheme(next);
    ref.read(authProvider.notifier).syncThemeToCloud(next);
  }

  /// Applies a slider transform against the *latest* config, so a
  /// debounced slider write cannot clobber other theme changes made
  /// while the slider was being dragged.
  void _applyLatest(
    WidgetRef ref,
    ThemeStudioConfig Function(ThemeStudioConfig current) transform,
  ) {
    _apply(ref, transform(ref.read(settingsProvider).theme));
  }

  Future<void> _pickColor(
    BuildContext context,
    String title,
    int? current,
    ValueChanged<int?> onPick,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final argb in _swatches)
              GestureDetector(
                onTap: () {
                  onPick(argb);
                  Navigator.pop(ctx);
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Color(argb),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: current == argb
                          ? context.tokens.primary
                          : Colors.grey.withValues(alpha: 0.4),
                      width: current == argb ? 3 : 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              onPick(null);
              Navigator.pop(ctx);
            },
            child: const Text('Reset Preset Default'),
          ),
        ],
      ),
    );
  }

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
              final p = ThemePresetId
                  .values[math.Random().nextInt(ThemePresetId.values.length)];
              final pal = paletteForPreset(
                p,
                targetBrightness: Theme.of(context).brightness,
              );
              _apply(ref, pal.applyTo(config, p));
            },
            icon: const Icon(Icons.shuffle_rounded),
          ),
          TextButton(
            onPressed: () => _apply(ref, const ThemeStudioConfig()),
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
                        '${config.preset.label} • ${config.cardAppearance.label}',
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
            'Theme Preview Deck',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Swipe karo ya auto-swipe dekho — card tap karte hi theme apply ho jayega.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          KadakCardDeck(
            itemCount: ThemePresetId.values.length,
            height: 172,
            autoAdvance: const Duration(seconds: 4),
            onTapIndex: (idx) {
              final preset = ThemePresetId.values[idx];
              final pal = paletteForPreset(
                preset,
                targetBrightness: Theme.of(context).brightness,
              );
              _apply(ref, pal.applyTo(config, preset));
            },
            itemBuilder: (context, idx) {
              final preset = ThemePresetId.values[idx];
              final pal = paletteForPreset(
                preset,
                targetBrightness: Theme.of(context).brightness,
              );
              final selected = config.preset == preset;
              final onBg = pal.bgTop.computeLuminance() > 0.5
                  ? Colors.black
                  : Colors.white;
              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [pal.bgTop, pal.bgBottom],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: selected
                        ? pal.primary
                        : pal.primary.withValues(alpha: 0.35),
                    width: selected ? 2.5 : 1,
                  ),
                ),
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _Dot(pal.primary, size: 18),
                        const SizedBox(width: 6),
                        _Dot(pal.secondary, size: 18),
                        const SizedBox(width: 6),
                        _Dot(pal.accent, size: 18),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pal.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            selected ? 'ACTIVE' : 'TAP TO APPLY',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                              color: pal.primary.computeLuminance() > 0.5
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    KineticText(
                      preset.label,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: onBg,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      preset.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: onBg.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [pal.primary, pal.secondary, pal.accent],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 20),
          Text(
            'Brightness Mode',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SegmentedButton<ThemeModeChoice>(
            segments: ThemeModeChoice.values
                .map((m) => ButtonSegment(value: m, label: Text(m.label)))
                .toList(),
            selected: {config.themeMode},
            onSelectionChanged: (set) =>
                _apply(ref, config.copyWith(themeMode: set.first)),
          ),

          const SizedBox(height: 20),
          Text(
            '${ThemePresetId.values.length} Signature Themes',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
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
            itemCount: ThemePresetId.values.length,
            itemBuilder: (context, idx) {
              final preset = ThemePresetId.values[idx];
              final selected = config.preset == preset;
              final p = paletteForPreset(
                preset,
                targetBrightness: Theme.of(context).brightness,
              );
              return KadakSurface(
                padding: const EdgeInsets.all(12),
                borderColor: selected ? tokens.primary : null,
                onTap: () => _apply(ref, p.applyTo(config, preset)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            _Dot(p.bgTop),
                            const SizedBox(width: 4),
                            _Dot(p.primary),
                            const SizedBox(width: 4),
                            _Dot(p.secondary),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (preset == ThemePresetId.techKadak)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFA8FF00),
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
                                color: tokens.primary,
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
                          preset.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          preset.description,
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
            'Custom Colors',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Primary Color'),
                  trailing: _Dot(tokens.primary, size: 24),
                  onTap: () => _pickColor(
                    context,
                    'Primary Color',
                    config.customPrimaryArgb,
                    (c) {
                      _apply(ref, config.copyWith(customPrimaryArgb: () => c));
                    },
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Secondary Color'),
                  trailing: _Dot(tokens.secondary, size: 24),
                  onTap: () => _pickColor(
                    context,
                    'Secondary Color',
                    config.customSecondaryArgb,
                    (c) {
                      _apply(
                        ref,
                        config.copyWith(customSecondaryArgb: () => c),
                      );
                    },
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Accent Color'),
                  trailing: _Dot(tokens.accent, size: 24),
                  onTap: () => _pickColor(
                    context,
                    'Accent Color',
                    config.customAccentArgb,
                    (c) {
                      _apply(ref, config.copyWith(customAccentArgb: () => c));
                    },
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Background Color'),
                  trailing: _Dot(tokens.bgTop, size: 24),
                  onTap: () => _pickColor(
                    context,
                    'Background Color',
                    config.customBackgroundArgb,
                    (c) {
                      _apply(
                        ref,
                        config.copyWith(customBackgroundArgb: () => c),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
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
                        _apply(ref, config.copyWith(cardAppearance: c)),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 18),
          Text(
            'Navigation Bar Appearance',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: NavBarStyle.values
                .map(
                  (n) => ChoiceChip(
                    label: Text(n.label),
                    selected: config.navBarStyle == n,
                    onSelected: (_) =>
                        _apply(ref, config.copyWith(navBarStyle: n)),
                  ),
                )
                .toList(),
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
                        _apply(ref, config.copyWith(iconShape: s)),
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
                        _apply(ref, config.copyWith(fontFamily: f)),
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
                        _apply(ref, config.copyWith(homeLayout: h)),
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
                        _apply(ref, config.copyWith(canvasEffect: ce)),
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
                        _apply(ref, config.copyWith(pageTransition: pt)),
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
                        _apply(ref, config.copyWith(buttonChipShape: bs)),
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
                      _apply(ref, config.copyWith(showQuickInstallOnCard: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Stars, License & Version Pills'),
                  value: config.showCardMetaPills,
                  onChanged: (v) =>
                      _apply(ref, config.copyWith(showCardMetaPills: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Nav Bar Labels (Off = Icons Only)'),
                  value: config.showNavLabels,
                  onChanged: (v) =>
                      _apply(ref, config.copyWith(showNavLabels: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Compact Home Header'),
                  value: config.compactHeader,
                  onChanged: (v) =>
                      _apply(ref, config.copyWith(compactHeader: v)),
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
                        _apply(ref, config.copyWith(startupTabIndex: v));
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
                                  config.copyWith(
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
                                  _apply(ref, parsed);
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
                    color: tokens.primary,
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
                        _apply(ref, config.copyWith(downloadAnimStyle: d)),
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
                        _apply(ref, config.copyWith(navBadgeStyle: b)),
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
                    _apply(ref, config.copyWith(enableSoundFx: v));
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
                      _apply(ref, config.copyWith(adaptiveCardTint: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Card Swipe Gestures (Download / Bookmark) (C14)',
                  ),
                  value: config.enableCardSwipes,
                  onChanged: (v) =>
                      _apply(ref, config.copyWith(enableCardSwipes: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Zen Minimal Details View (C15)'),
                  value: config.zenMinimalDetails,
                  onChanged: (v) =>
                      _apply(ref, config.copyWith(zenMinimalDetails: v)),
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
                        _apply(ref, config.copyWith(spotlightStyle: m)),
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
                        _apply(ref, config.copyWith(animationIntensity: a)),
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

class _Dot extends StatelessWidget {
  final Color color;
  final double size;
  const _Dot(this.color, {this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24),
      ),
    );
  }
}
