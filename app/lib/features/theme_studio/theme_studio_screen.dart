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

class ThemeStudioScreen extends ConsumerWidget {
  const ThemeStudioScreen({super.key});

  static const _swatches = <int>[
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
                      color: current == argb ? context.tokens.primary : Colors.grey.withValues(alpha: 0.4),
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
    final config = ref.watch(settingsProvider).theme;
    final tokens = context.tokens;

    return KadakGradientScaffold(
      appBar: AppBar(
        title: const Text('Theme Studio'),
        actions: [
          IconButton(
            tooltip: 'Shuffle Random Theme (C12)',
            onPressed: () {
              final p = ThemePresetId.values[math.Random().nextInt(ThemePresetId.values.length)];
              final pal = paletteForPreset(p, targetBrightness: Theme.of(context).brightness);
              _apply(
                ref,
                config.copyWith(
                  preset: p,
                  themeMode: pal.defaultBrightness == Brightness.light ? ThemeModeChoice.light : ThemeModeChoice.dark,
                  cardAppearance: pal.suggestedCard,
                  navBarStyle: pal.suggestedNav,
                  fontFamily: pal.suggestedFont,
                  customPrimaryArgb: () => null,
                  customSecondaryArgb: () => null,
                  customBackgroundArgb: () => null,
                  customAccentArgb: () => null,
                ),
              );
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
          Text('Live Preview', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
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
                      Text('OpenPulse FOSS', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      Text(
                        '${config.preset.label} • ${config.cardAppearance.label}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: tokens.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Install APK',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: tokens.primary.computeLuminance() > 0.5 ? Colors.black : Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text('SHA-256 Verified', style: TextStyle(fontSize: 11, color: tokens.success)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text('Brightness Mode', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          SegmentedButton<ThemeModeChoice>(
            segments: ThemeModeChoice.values
                .map((m) => ButtonSegment(value: m, label: Text(m.label)))
                .toList(),
            selected: {config.themeMode},
            onSelectionChanged: (set) => _apply(ref, config.copyWith(themeMode: set.first)),
          ),

          const SizedBox(height: 20),
          Text('20 Signature Themes', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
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
                onTap: () => _apply(
                  ref,
                  config.copyWith(
                    preset: preset,
                    themeMode: p.defaultBrightness == Brightness.light ? ThemeModeChoice.light : ThemeModeChoice.dark,
                    cardAppearance: p.suggestedCard,
                    navBarStyle: p.suggestedNav,
                    fontFamily: p.suggestedFont,
                    customPrimaryArgb: () => null,
                    customSecondaryArgb: () => null,
                    customBackgroundArgb: () => null,
                    customAccentArgb: () => null,
                  ),
                ),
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
                        if (selected) Icon(Icons.check_circle_rounded, size: 18, color: tokens.primary),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          preset.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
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
          Text('Custom Colors', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Primary Color'),
                  trailing: _Dot(tokens.primary, size: 24),
                  onTap: () => _pickColor(context, 'Primary Color', config.customPrimaryArgb, (c) {
                    _apply(ref, config.copyWith(customPrimaryArgb: () => c));
                  }),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Secondary Color'),
                  trailing: _Dot(tokens.secondary, size: 24),
                  onTap: () => _pickColor(context, 'Secondary Color', config.customSecondaryArgb, (c) {
                    _apply(ref, config.copyWith(customSecondaryArgb: () => c));
                  }),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Accent Color'),
                  trailing: _Dot(tokens.accent, size: 24),
                  onTap: () => _pickColor(context, 'Accent Color', config.customAccentArgb, (c) {
                    _apply(ref, config.copyWith(customAccentArgb: () => c));
                  }),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Background Color'),
                  trailing: _Dot(tokens.bgTop, size: 24),
                  onTap: () => _pickColor(context, 'Background Color', config.customBackgroundArgb, (c) {
                    _apply(ref, config.copyWith(customBackgroundArgb: () => c));
                  }),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          Text('Card Appearance', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: CardAppearance.values
                .map((c) => ChoiceChip(
                      label: Text(c.label),
                      selected: config.cardAppearance == c,
                      onSelected: (_) => _apply(ref, config.copyWith(cardAppearance: c)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Navigation Bar Appearance', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: NavBarStyle.values
                .map((n) => ChoiceChip(
                      label: Text(n.label),
                      selected: config.navBarStyle == n,
                      onSelected: (_) => _apply(ref, config.copyWith(navBarStyle: n)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('App Icon Style', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: AppIconShape.values
                .map((s) => ChoiceChip(
                      label: Text(s.label),
                      selected: config.iconShape == s,
                      onSelected: (_) => _apply(ref, config.copyWith(iconShape: s)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Typography', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: FontFamilyChoice.values
                .map((f) => ChoiceChip(
                      label: Text(f.label),
                      selected: config.fontFamily == f,
                      onSelected: (_) => _apply(ref, config.copyWith(fontFamily: f)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Home Layout (C1)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: HomeLayoutStyle.values
                .map((h) => ChoiceChip(
                      label: Text(h.label),
                      selected: config.homeLayout == h,
                      onSelected: (_) => _apply(ref, config.copyWith(homeLayout: h)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Background Canvas Effect (C2)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: CanvasEffectStyle.values
                .map((ce) => ChoiceChip(
                      label: Text(ce.label),
                      selected: config.canvasEffect == ce,
                      onSelected: (_) => _apply(ref, config.copyWith(canvasEffect: ce)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Page Transition Style (C4)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: PageTransitionStyle.values
                .map((pt) => ChoiceChip(
                      label: Text(pt.label),
                      selected: config.pageTransition == pt,
                      onSelected: (_) => _apply(ref, config.copyWith(pageTransition: pt)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Button & Chip Shape (C8)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: ButtonChipShape.values
                .map((bs) => ChoiceChip(
                      label: Text(bs.label),
                      selected: config.buttonChipShape == bs,
                      onSelected: (_) => _apply(ref, config.copyWith(buttonChipShape: bs)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Card, Dock & Personalization (C3, C5, C7)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Quick Install Button on Cards'),
                  value: config.showQuickInstallOnCard,
                  onChanged: (v) => _apply(ref, config.copyWith(showQuickInstallOnCard: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Stars, License & Version Pills'),
                  value: config.showCardMetaPills,
                  onChanged: (v) => _apply(ref, config.copyWith(showCardMetaPills: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Show Nav Bar Labels (Off = Icons Only)'),
                  value: config.showNavLabels,
                  onChanged: (v) => _apply(ref, config.copyWith(showNavLabels: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Compact Home Header'),
                  value: config.compactHeader,
                  onChanged: (v) => _apply(ref, config.copyWith(compactHeader: v)),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Startup Tab'),
                  trailing: DropdownButton<int>(
                    value: config.startupTabIndex,
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Discover')),
                      DropdownMenuItem(value: 1, child: Text('Search')),
                      DropdownMenuItem(value: 2, child: Text('Downloads')),
                      DropdownMenuItem(value: 3, child: Text('Hub')),
                      DropdownMenuItem(value: 4, child: Text('Cleaner')),
                      DropdownMenuItem(value: 5, child: Text('Streak & Learn')),
                    ],
                    onChanged: (v) {
                      if (v != null) _apply(ref, config.copyWith(startupTabIndex: v));
                    },
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Custom Greeting Name'),
                  subtitle: Text(config.customGreetingName.isEmpty ? 'Default (e.g. Hey Rohit)' : config.customGreetingName),
                  trailing: const Icon(Icons.edit_outlined, size: 18),
                  onTap: () async {
                    final ctrl = TextEditingController(text: config.customGreetingName);
                    await showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Store Greeting Name'),
                        content: TextField(
                          controller: ctrl,
                          decoration: const InputDecoration(hintText: 'Rohit'),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                          FilledButton(
                            onPressed: () {
                              _apply(ref, config.copyWith(customGreetingName: ctrl.text.trim()));
                              Navigator.pop(ctx);
                            },
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('Share & Import Theme Code (C6)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: config.toShareCode()));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Theme Code copied to clipboard!')),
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
                    await showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Import Theme Code'),
                        content: TextField(
                          controller: ctrl,
                          maxLines: 3,
                          decoration: const InputDecoration(hintText: 'Paste KADAKTHEME:...'),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                          FilledButton(
                            onPressed: () {
                              final parsed = ThemeStudioConfig.tryParseShareCode(ctrl.text);
                              if (parsed != null) {
                                _apply(ref, parsed);
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Custom theme imported!')),
                                );
                              } else {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  const SnackBar(content: Text('Invalid theme code.')),
                                );
                              }
                            },
                            child: const Text('Apply'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.paste_rounded, size: 18),
                  label: const Text('Import Code'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          Text('12 Downloading Animations', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live Visualizer: ${config.downloadAnimStyle.label}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: tokens.primary),
                ),
                const SizedBox(height: 8),
                KadakDownloadVisualizer(progress: 0.68, style: config.downloadAnimStyle),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: DownloadAnimStyle.values
                .map((d) => ChoiceChip(
                      label: Text(d.label),
                      selected: config.downloadAnimStyle == d,
                      onSelected: (_) => _apply(ref, config.copyWith(downloadAnimStyle: d)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Nav Badge Style (C16)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: NavBadgeStyle.values
                .map((b) => ChoiceChip(
                      label: Text(b.label),
                      selected: config.navBadgeStyle == b,
                      onSelected: (_) => _apply(ref, config.copyWith(navBadgeStyle: b)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Advanced Studio Toggles (C11–C15)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('UI Sound Effects on Taps (C11)'),
                  value: config.enableSoundFx,
                  onChanged: (v) => _apply(ref, config.copyWith(enableSoundFx: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Adaptive Card Border Tint (C13)'),
                  value: config.adaptiveCardTint,
                  onChanged: (v) => _apply(ref, config.copyWith(adaptiveCardTint: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Card Swipe Gestures (Download / Bookmark) (C14)'),
                  value: config.enableCardSwipes,
                  onChanged: (v) => _apply(ref, config.copyWith(enableCardSwipes: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Zen Minimal Details View (C15)'),
                  value: config.zenMinimalDetails,
                  onChanged: (v) => _apply(ref, config.copyWith(zenMinimalDetails: v)),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),
          Text('Blur, Border, Shadow & Font Scale (C9–C10)', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          Slider(
            min: 0,
            max: 28,
            divisions: 14,
            label: 'Glass Blur: ${config.glassBlurSigma.round()}',
            value: config.glassBlurSigma,
            onChanged: (v) => _apply(ref, config.copyWith(glassBlurSigma: v)),
          ),
          Slider(
            min: 0.5,
            max: 3.5,
            divisions: 6,
            label: 'Border: ${config.borderThickness.toStringAsFixed(1)}px',
            value: config.borderThickness,
            onChanged: (v) => _apply(ref, config.copyWith(borderThickness: v)),
          ),
          Slider(
            min: 0.0,
            max: 2.0,
            divisions: 8,
            label: 'Shadow: ${config.shadowDepth.toStringAsFixed(2)}x',
            value: config.shadowDepth,
            onChanged: (v) => _apply(ref, config.copyWith(shadowDepth: v)),
          ),
          Slider(
            min: 0.85,
            max: 1.20,
            divisions: 7,
            label: 'UI Text Scale: ${(config.uiFontScale * 100).round()}%',
            value: config.uiFontScale,
            onChanged: (v) => _apply(ref, config.copyWith(uiFontScale: v)),
          ),

          const SizedBox(height: 18),
          Text('Spotlight Motion Style', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: SpotlightMotionStyle.values
                .map((m) => ChoiceChip(
                      label: Text(m.label),
                      selected: config.spotlightStyle == m,
                      onSelected: (_) => _apply(ref, config.copyWith(spotlightStyle: m)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Text('Animation Intensity', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: AnimationIntensity.values
                .map((a) => ChoiceChip(
                      label: Text(a.label),
                      selected: config.animationIntensity == a,
                      onSelected: (_) => _apply(ref, config.copyWith(animationIntensity: a)),
                    ))
                .toList(),
          ),

          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Corner Radius', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              Text('${config.cornerRadius.round()} px'),
            ],
          ),
          Slider(
            min: 4,
            max: 28,
            divisions: 12,
            value: config.cornerRadius,
            onChanged: (v) => _apply(ref, config.copyWith(cornerRadius: v)),
          ),
        ],
      ),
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
