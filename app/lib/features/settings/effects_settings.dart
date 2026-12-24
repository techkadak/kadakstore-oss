// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/animations/kadak_animation_catalog.dart';
import '../../core/effects/fx_widgets.dart';
import '../../core/i18n/kadak_language.dart';
import '../../core/effects/jelly_controls.dart';
import '../../core/effects/kadak_loader.dart';
import '../../core/effects/liquid_glass.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/glass_surface.dart';

/// MeeTube effects settings (2026-12-22): liquid glass, nav lens,
/// jelly controls, particles, sheet style, bounce scroll, search
/// glow, accent palette, loader, card FX, launch FX.
/// Sab turant laagu, pasand save hoti hai.
class EffectsSettingsSection extends ConsumerWidget {
  const EffectsSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(settingsProvider);
    final theme = prefs.theme;
    final fx = theme.effects;
    final tokens = context.tokens;

    // Latest config par transform: fx bhi latest se banta hai, taaki
    // beech mein hua dusra change clobber na ho.
    void apply(KadakEffectsConfig Function(KadakEffectsConfig fx) fn) => ref
        .read(settingsProvider.notifier)
        .updateThemeTransform((c) => c.copyWith(effects: fn(c.effects)));

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
    );

    Widget switchRow(
      String title,
      String subtitle,
      bool value,
      ValueChanged<bool> onChanged,
    ) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            JellySwitch(value: value, onChanged: onChanged),
          ],
        ),
      );
    }

    return KadakSurface(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label('Live Preview — dabaa ke dekho'),
            LiquidGlass(
              borderRadius: 26,
              blurSigma: 8,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const KadakLoader(size: 36),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Liquid Glass • ${fx.accentPalette.label} • '
                      '${fx.loaderStyle.label}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  PopBurst(
                    burstColor: fx.accentPalette.start,
                    onTap: () {},
                    child: Icon(
                      Icons.favorite_rounded,
                      color: fx.accentPalette.start,
                      size: 30,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: cardFxDecoration(context),
              child: Text(
                'Card FX — ${fx.cardFxStyle.label}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            label('Effects on/off'),
            switchRow(
              'Liquid Glass',
              'Blur + saturation + kinare par lens chamak',
              fx.liquidGlass,
              (v) => apply((fx) => fx.copyWith(liquidGlass: v)),
            ),
            switchRow(
              'Nav Lens',
              'Tab badalne par pill lens ban kar glide kare',
              fx.navLens,
              (v) => apply((fx) => fx.copyWith(navLens: v)),
            ),
            switchRow(
              'Jelly Controls',
              'Switch/slider/chip spring par jelly jaise',
              fx.jellyControls,
              (v) => apply((fx) => fx.copyWith(jellyControls: v)),
            ),
            switchRow(
              'Bounce Scroll',
              'List kinare par kheenchne se bounce kare',
              fx.bounceScroll,
              (v) => apply((fx) => fx.copyWith(bounceScroll: v)),
            ),
            switchRow(
              'Search Glow',
              'Search khulte hi kinare rangon mein chamkein',
              fx.searchGlow,
              (v) => apply((fx) => fx.copyWith(searchGlow: v)),
            ),
            label('Background particles'),
            JellyChipTrack(
              labels: ParticleEffect.values.map((e) => e.label).toList(),
              selectedIndex: fx.particleEffect.index,
              onSelected: (i) => apply(
                (fx) => fx.copyWith(particleEffect: ParticleEffect.values[i]),
              ),
            ),
            label('Sheet style'),
            JellyChipTrack(
              labels: GlassSheetStyle.values.map((e) => e.label).toList(),
              selectedIndex: fx.sheetStyle.index,
              onSelected: (i) => apply(
                (fx) => fx.copyWith(sheetStyle: GlassSheetStyle.values[i]),
              ),
            ),
            label('Accent palette'),
            JellyChipTrack(
              labels: AccentPalette.values.map((e) => e.label).toList(),
              selectedIndex: fx.accentPalette.index,
              onSelected: (i) => apply(
                (fx) => fx.copyWith(accentPalette: AccentPalette.values[i]),
              ),
            ),
            label('Loader style'),
            JellyChipTrack(
              labels: LoaderStyle.values.map((e) => e.label).toList(),
              selectedIndex: fx.loaderStyle.index,
              onSelected: (i) => apply(
                (fx) => fx.copyWith(loaderStyle: LoaderStyle.values[i]),
              ),
            ),
            label('Card FX style'),
            JellyChipTrack(
              labels: CardFxStyle.values.map((e) => e.label).toList(),
              selectedIndex: fx.cardFxStyle.index,
              onSelected: (i) => apply(
                (fx) => fx.copyWith(cardFxStyle: CardFxStyle.values[i]),
              ),
            ),
            label('Launch animation'),
            JellyChipTrack(
              labels: LaunchFxStyle.values.map((e) => e.label).toList(),
              selectedIndex: fx.launchFxStyle.index,
              onSelected: (i) => apply(
                (fx) => fx.copyWith(launchFxStyle: LaunchFxStyle.values[i]),
              ),
            ),
            label(KadakStrings(theme.language).languageLabel),
            JellyChipTrack(
              labels: KadakLanguage.values.map((e) => e.label).toList(),
              selectedIndex: theme.language.index,
              onSelected: (i) => ref
                  .read(settingsProvider.notifier)
                  .updateThemeTransform(
                    (c) => c.copyWith(language: KadakLanguage.values[i]),
                  ),
            ),
            label(KadakStrings(theme.language).animationsLabel),
            for (final category in KadakAnimCategory.values) ...[
              label(category.label),
              Row(
                children: [
                  KadakCategoryAnimation(
                    category: category,
                    index: kadakAnimIndex(theme.animationSelections, category),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          colors: [
                            fx.accentPalette.start,
                            fx.accentPalette.end,
                          ],
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      kadakAnimationCatalog[category]![kadakAnimIndex(
                        theme.animationSelections,
                        category,
                      )],
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              JellyChipTrack(
                labels: kadakAnimationCatalog[category]!,
                selectedIndex: kadakAnimIndex(
                  theme.animationSelections,
                  category,
                ),
                onSelected: (i) => ref
                    .read(settingsProvider.notifier)
                    .updateThemeTransform(
                      (c) => c.copyWith(
                        animationSelections: {
                          ...c.animationSelections,
                          category.name: i,
                        },
                      ),
                    ),
              ),
            ],
            label('Jelly slider try karo'),
            _JellySliderPreview(onChanged: (_) {}),
          ],
        ),
      ),
    );
  }
}

class _JellySliderPreview extends StatefulWidget {
  final ValueChanged<double> onChanged;

  const _JellySliderPreview({required this.onChanged});

  @override
  State<_JellySliderPreview> createState() => _JellySliderPreviewState();
}

class _JellySliderPreviewState extends State<_JellySliderPreview> {
  double _value = 0.6;

  @override
  Widget build(BuildContext context) {
    return JellySlider(
      value: _value,
      onChanged: (v) {
        setState(() => _value = v);
        widget.onChanged(v);
      },
    );
  }
}
