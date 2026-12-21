// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_animation_styles.dart';
import '../streak/models/streak_sound_models.dart';
import '../streak/services/streak_sound_manager.dart';

/// Phase 7 Animation Settings — speed, intensity, transition type,
/// effect area, global style aur har style ka alag on/off. Sab
/// turant laagu, pasand save (ThemeStudioConfig ke saath).
/// Default zabardast hai: Expressive intensity, sab style chalu.
class AnimationSettingsSection extends ConsumerWidget {
  const AnimationSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(settingsProvider);
    final theme = prefs.theme;
    final tokens = context.tokens;

    void apply(ThemeStudioConfig next) =>
        ref.read(settingsProvider.notifier).updateTheme(next);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
    );

    return KadakSurface(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label('Live Preview — dabaa ke dekho'),
            // Preview asal widgets se hai: Neon Pulse logo-ghara,
            // Elastic/global press button, Shimmer card, aur theme
            // badalne par Particle Burst yahin phootta hai.
            ParticleBurst(
              trigger:
                  '${theme.premiumColorTheme.name}-${theme.animeTheme?.name}',
              child: ShimmerSweep(
                borderRadius: 18,
                isHomeSurface: true,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(
                      colors: [
                        tokens.secondary.withValues(alpha: 0.35),
                        tokens.surface,
                        tokens.primary.withValues(alpha: 0.30),
                      ],
                    ),
                    border: Border.all(
                      color: tokens.primary.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    children: [
                      NeonPulse(
                        borderRadius: 999,
                        isHomeSurface: true,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [tokens.primary, tokens.secondary],
                            ),
                          ),
                          child: Icon(
                            Icons.bolt_rounded,
                            color: tokens.bgTop,
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${theme.globalAnimationStyle.label} • '
                          '${theme.animationIntensity.label} • '
                          '${theme.animationSpeed.label}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      ElasticBouncePress(
                        onTap: () {},
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Dabao',
                            style: TextStyle(
                              color: tokens.bgTop,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            label('Intensity (zabardast default hai)'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AnimationIntensity.values.map((intensity) {
                return ChoiceChip(
                  label: Text(intensity.label),
                  selected: theme.animationIntensity == intensity,
                  onSelected: (_) =>
                      apply(theme.copyWith(animationIntensity: intensity)),
                );
              }).toList(),
            ),
            label('Speed'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AnimationSpeed.values.map((speed) {
                return ChoiceChip(
                  label: Text(speed.label),
                  selected: theme.animationSpeed == speed,
                  onSelected: (_) =>
                      apply(theme.copyWith(animationSpeed: speed)),
                );
              }).toList(),
            ),
            label('Page Transition Type'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PageTransitionStyle.values.map((transition) {
                return ChoiceChip(
                  label: Text(transition.label),
                  selected: theme.pageTransition == transition,
                  onSelected: (_) =>
                      apply(theme.copyWith(pageTransition: transition)),
                );
              }).toList(),
            ),
            label('Effect Area — sajawat kahan lagegi'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AnimationEffectArea.values.map((area) {
                return ChoiceChip(
                  label: Text(area.label),
                  selected: theme.animationArea == area,
                  onSelected: (_) => apply(theme.copyWith(animationArea: area)),
                );
              }).toList(),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                theme.animationArea.description,
                style: TextStyle(color: tokens.textSecondary, fontSize: 12.5),
              ),
            ),
            label('Global Style — button/card dabane ka andaaz'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PremiumAnimationStyle.values.map((style) {
                return ChoiceChip(
                  label: Text(style.label),
                  selected: theme.globalAnimationStyle == style,
                  onSelected: (_) =>
                      apply(theme.copyWith(globalAnimationStyle: style)),
                );
              }).toList(),
            ),
            label('Har Style Alag On/Off (10)'),
            for (final style in PremiumAnimationStyle.values)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  style.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('${style.description} — ${style.whereLabel}'),
                value: !theme.disabledAnimationStyles.contains(style),
                onChanged: (on) {
                  final next = {...theme.disabledAnimationStyles};
                  if (on) {
                    next.remove(style);
                  } else {
                    next.add(style);
                  }
                  apply(theme.copyWith(disabledAnimationStyles: next));
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Phase 7 Sound Settings — master (default OFF), volume/mute aur
/// intro/button/download/install/update ke alag toggle. Streak/
/// mascot/BGM ki gehri setting apni screen par hai.
class SoundSettingsSection extends ConsumerWidget {
  const SoundSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sound = ref.watch(streakSoundProvider);
    final manager = ref.read(streakSoundProvider.notifier);
    final tokens = context.tokens;

    Future<void> apply(StreakSoundSettings next, {bool preview = false}) async {
      await manager.updateSettings(next);
      // Theme config ka purana enableSoundFx bhi sync rakho, taaki
      // Theme Studio wala toggle ulta na dikhe.
      final prefs = ref.read(settingsProvider);
      if (prefs.theme.enableSoundFx != next.masterEnabled) {
        await ref
            .read(settingsProvider.notifier)
            .updateTheme(
              prefs.theme.copyWith(enableSoundFx: next.masterEnabled),
            );
      }
      if (preview && next.masterEnabled) {
        await manager.playEvent(KadakSoundEvent.button);
      }
    }

    Widget toggle(
      String title,
      String subtitle,
      bool value,
      ValueChanged<bool> onChanged,
    ) {
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        value: value,
        onChanged: sound.masterEnabled ? onChanged : null,
      );
    }

    return KadakSurface(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                sound.masterEnabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                color: tokens.primary,
              ),
              title: const Text(
                'Sound ON/OFF',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text(
                'Default band rehta hai. ON karne par hi intro, button, '
                'download, install aur update ki awaaz bajegi.',
              ),
              value: sound.masterEnabled,
              onChanged: (v) =>
                  apply(sound.copyWith(masterEnabled: v), preview: v),
            ),
            Row(
              children: [
                const Icon(Icons.volume_down_rounded, size: 20),
                Expanded(
                  child: Slider(
                    value: sound.masterVolume,
                    onChanged: sound.masterEnabled
                        ? (v) => manager.updateSettings(
                            sound.copyWith(masterVolume: v),
                          )
                        : null,
                    onChangeEnd: sound.masterEnabled
                        ? (_) => manager.playEvent(KadakSoundEvent.button)
                        : null,
                  ),
                ),
                const Icon(Icons.volume_up_rounded, size: 20),
                const SizedBox(width: 8),
                Text(
                  '${(sound.masterVolume * 100).round()}%',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                IconButton(
                  tooltip: 'Mute karo',
                  onPressed: sound.masterEnabled && sound.masterVolume > 0
                      ? () => apply(sound.copyWith(masterVolume: 0))
                      : null,
                  icon: const Icon(Icons.volume_off_rounded),
                ),
              ],
            ),
            toggle(
              'Intro Sound',
              'App khulne par K Morph ki awaaz',
              sound.introEnabled,
              (v) => apply(sound.copyWith(introEnabled: v)),
            ),
            toggle(
              'Button / UI Sound',
              'Button, card, tab aur pop-up ki halki awaaz',
              sound.uiEffectsEnabled,
              (v) => apply(sound.copyWith(uiEffectsEnabled: v), preview: v),
            ),
            toggle(
              'Download Complete Sound',
              'Download poora hone par',
              sound.downloadEnabled,
              (v) => apply(sound.copyWith(downloadEnabled: v)),
            ),
            toggle(
              'Install Complete Sound',
              'App asal mein install ho jaane par',
              sound.installEnabled,
              (v) => apply(sound.copyWith(installEnabled: v)),
            ),
            toggle(
              'Update Sound',
              'KadakStore ka naya update aane par',
              sound.updateEnabled,
              (v) => apply(sound.copyWith(updateEnabled: v)),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.library_music_rounded, color: tokens.primary),
              title: const Text('Streak, Mascot aur BGM Sound'),
              subtitle: const Text(
                'Celebration, mascot voice, background music aur sound preview',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/streak/sound'),
            ),
          ],
        ),
      ),
    );
  }
}
