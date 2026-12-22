// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/kadak_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../models/streak_sound_models.dart';
import '../services/streak_sound_manager.dart';

class StreakSoundSettingsScreen extends ConsumerStatefulWidget {
  const StreakSoundSettingsScreen({super.key});

  @override
  ConsumerState<StreakSoundSettingsScreen> createState() => _StreakSoundSettingsScreenState();
}

class _StreakSoundSettingsScreenState extends ConsumerState<StreakSoundSettingsScreen> {
  late final StreakSoundManager _sound;
  StreakSoundCategory _previewCat = StreakSoundCategory.streak;
  StreakSoundId? _playingBgm;

  @override
  void initState() {
    super.initState();
    _sound = ref.read(streakSoundProvider.notifier);
  }

  @override
  void dispose() {
    if (_playingBgm != null) {
      _sound.stopBgm();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(streakSoundProvider);
    final tokens = context.tokens;

    final filteredSounds = StreakSoundId.values
        .where((id) => id.category == _previewCat)
        .toList(growable: false);

    return KadakGradientScaffold(
      appBar: AppBar(
        title: const Text('Sound & Audio Settings'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              _playingBgm = null;
              await _sound.resetSettings();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Audio settings restored to studio defaults.')),
                );
              }
            },
            icon: const Icon(Icons.restart_alt_rounded, size: 18),
            label: const Text('Reset'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      s.masterEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                      color: s.masterEnabled
                          ? tokens.primary
                          : tokens.textSecondary,
                    ),
                    title: const Text('Master Sound', style: TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: const Text('Default band hai — ON karne par hi saari awaaz bajegi (preview tap par sun sakte ho)'),
                    value: s.masterEnabled,
                    onChanged: (v) async {
                      await _sound.updateSettings(s.copyWith(masterEnabled: v));
                      if (v) {
                        await _sound.play(StreakSoundId.uiToggleOn);
                      }
                    },
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.graphic_eq_rounded, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Effects Volume (${(s.masterVolume * 100).round()}%)',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ],
                  ),
                  Slider(
                    value: s.masterVolume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 20,
                    label: '${(s.masterVolume * 100).round()}%',
                    onChanged: s.masterEnabled
                        ? (v) => _sound.updateSettings(s.copyWith(masterVolume: v))
                        : null,
                    onChangeEnd: s.masterEnabled
                        ? (_) => _sound.play(StreakSoundId.uiTap, bypassCooldown: true)
                        : null,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sound Categories', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('UI Sound Effects'),
                    subtitle: const Text('Taps, switches, card selections & popups'),
                    value: s.uiEffectsEnabled,
                    onChanged: s.masterEnabled
                        ? (v) async {
                            await _sound.updateSettings(s.copyWith(uiEffectsEnabled: v));
                            if (v) await _sound.play(StreakSoundId.uiToggleOn);
                          }
                        : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Daily Streak Sounds'),
                    subtitle: const Text('Fire ignition, counter flip & daily completion'),
                    value: s.streakSoundsEnabled,
                    onChanged: s.masterEnabled
                        ? (v) async {
                            await _sound.updateSettings(s.copyWith(streakSoundsEnabled: v));
                            await _sound.play(v ? StreakSoundId.uiToggleOn : StreakSoundId.uiToggleOff);
                          }
                        : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mascot Voice & Expressions'),
                    subtitle: const Text('Cute blob reactions, cheers & spoken phrases'),
                    value: s.mascotVoiceEnabled,
                    onChanged: s.masterEnabled
                        ? (v) async {
                            await _sound.updateSettings(s.copyWith(mascotVoiceEnabled: v));
                            if (v) await _sound.play(StreakSoundId.mascotHappy);
                          }
                        : null,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Celebration & Treasure Sounds'),
                    subtitle: const Text('Milestone fanfares, badges, XP & chest reveals'),
                    value: s.celebrationSoundsEnabled,
                    onChanged: s.masterEnabled
                        ? (v) async {
                            await _sound.updateSettings(s.copyWith(celebrationSoundsEnabled: v));
                            await _sound.play(v ? StreakSoundId.uiToggleOn : StreakSoundId.uiToggleOff);
                          }
                        : null,
                  ),
                  const Divider(height: 18),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Background Music (Optional)'),
                    subtitle: const Text('Subtle focus & celebration ambient loops (off by default)'),
                    value: s.backgroundMusicEnabled,
                    onChanged: s.masterEnabled
                        ? (v) async {
                            await _sound.updateSettings(s.copyWith(backgroundMusicEnabled: v));
                            await _sound.play(v ? StreakSoundId.uiToggleOn : StreakSoundId.uiToggleOff);
                            if (!v) {
                              setState(() => _playingBgm = null);
                            }
                          }
                        : null,
                  ),
                  if (s.backgroundMusicEnabled) ...[
                    Row(
                      children: [
                        const Icon(Icons.music_note_rounded, size: 17),
                        const SizedBox(width: 8),
                        Text(
                          'Music Volume (${(s.bgmVolume * 100).round()}%)',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ],
                    ),
                    Slider(
                      value: s.bgmVolume,
                      min: 0.05,
                      max: 0.80,
                      divisions: 15,
                      onChanged: s.masterEnabled
                          ? (v) => _sound.updateSettings(s.copyWith(bgmVolume: v))
                          : null,
                    ),
                  ],
                  const Divider(height: 18),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vibration Feedback'),
                    subtitle: const Text('Tactile pulses synchronized with streak fire & chests'),
                    value: s.vibrationEnabled,
                    onChanged: (v) async {
                      await _sound.updateSettings(s.copyWith(vibrationEnabled: v));
                      if (v) await _sound.vibrateLight(22);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Respect Device Silent Mode'),
                    subtitle: const Text('Automatically mute SFX & BGM when phone is Silent'),
                    value: s.respectSilentMode,
                    onChanged: (v) async {
                      await _sound.updateSettings(s.copyWith(respectSilentMode: v));
                      await _sound.play(v ? StreakSoundId.uiToggleOn : StreakSoundId.uiToggleOff);
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),
          Text(
            'Preview Original Sound Library (${StreakSoundId.values.length} Assets)',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: StreakSoundCategory.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final cat = StreakSoundCategory.values[idx];
                return ChoiceChip(
                  label: Text(cat.label, style: const TextStyle(fontSize: 11.5)),
                  selected: _previewCat == cat,
                  onSelected: (_) {
                    _sound.play(StreakSoundId.uiTabSwitch);
                    setState(() => _previewCat = cat);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          KadakSurface(
            padding: const EdgeInsets.all(10),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (final sound in filteredSounds)
                    ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: tokens.surfaceAlt,
                      child: Icon(
                        sound.isBgm
                            ? (_playingBgm == sound ? Icons.stop_rounded : Icons.music_note_rounded)
                            : Icons.play_arrow_rounded,
                        size: 18,
                        color: tokens.textSecondary,
                      ),
                    ),
                    title: Text(sound.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text(sound.key, style: const TextStyle(fontSize: 11)),
                    trailing: Text(
                      sound.isBgm
                          ? (_playingBgm == sound ? 'Stop' : 'Loop')
                          : 'Preview',
                      style: TextStyle(color: tokens.secondary, fontWeight: FontWeight.w800, fontSize: 12),
                    ),
                    onTap: () async {
                      if (sound.isBgm) {
                        if (_playingBgm == sound) {
                          await _sound.stopBgm();
                          setState(() => _playingBgm = null);
                        } else {
                          await _sound.startBgm(sound, previewOverride: true);
                          setState(() => _playingBgm = sound);
                        }
                      } else {
                        await _sound.play(sound, bypassCooldown: true, allowDuringPreview: true);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
