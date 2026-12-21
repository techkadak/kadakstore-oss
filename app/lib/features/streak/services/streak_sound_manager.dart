import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/streak_models.dart';
import '../models/streak_sound_models.dart';
import '../providers/streak_provider.dart';

abstract class StreakAudioBackend {
  Future<void> preload(Map<String, String> assetMap);
  Future<bool> playSfx(String key, double volume, bool respectSilentMode);
  Future<void> stopAllSfx();
  Future<void> playBgm(String assetPath, double volume, bool respectSilentMode);
  Future<void> setBgmVolume(double volume);
  Future<void> stopBgm();
  Future<void> vibrate(int durationMs, bool respectSilentMode);
}

class MethodChannelAudioBackend implements StreakAudioBackend {
  static const MethodChannel _channel = MethodChannel(
    'com.techkadak.kadakstore/platform',
  );

  @override
  Future<void> preload(Map<String, String> assetMap) async {
    try {
      await _channel.invokeMethod('audioPreload', {'assets': assetMap});
    } catch (_) {}
  }

  @override
  Future<bool> playSfx(
    String key,
    double volume,
    bool respectSilentMode,
  ) async {
    try {
      return await _channel.invokeMethod<bool>('audioPlaySfx', {
            'id': key,
            'volume': volume,
            'respectSilentMode': respectSilentMode,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> stopAllSfx() async {
    try {
      await _channel.invokeMethod('audioStopAllSfx');
    } catch (_) {}
  }

  @override
  Future<void> playBgm(
    String assetPath,
    double volume,
    bool respectSilentMode,
  ) async {
    try {
      await _channel.invokeMethod('audioPlayBgm', {
        'assetPath': assetPath,
        'volume': volume,
        'respectSilentMode': respectSilentMode,
      });
    } catch (_) {}
  }

  @override
  Future<void> setBgmVolume(double volume) async {
    try {
      await _channel.invokeMethod('audioSetBgmVolume', {'volume': volume});
    } catch (_) {}
  }

  @override
  Future<void> stopBgm() async {
    try {
      await _channel.invokeMethod('audioStopBgm');
    } catch (_) {}
  }

  @override
  Future<void> vibrate(int durationMs, bool respectSilentMode) async {
    try {
      await _channel.invokeMethod('audioVibrate', {
        'durationMs': durationMs,
        'respectSilentMode': respectSilentMode,
      });
    } catch (_) {}
  }
}

class SoundDispatchEvent {
  final StreakSoundId soundId;
  final double effectiveVolume;
  final int timestampMs;
  final bool suppressed;
  final String? reason;

  const SoundDispatchEvent({
    required this.soundId,
    required this.effectiveVolume,
    required this.timestampMs,
    required this.suppressed,
    this.reason,
  });
}

/// Bina Riverpod wale widget (app card, nav, press button) ke liye
/// static raasta. Manager bante hi khud ko yahan register karta hai;
/// manager na ho (test) toh chup-chaap kuch nahi hota. Saare gate
/// (master default OFF, individual toggle, volume, cooldown) manager
/// ke andar hi lagte hain — bus sirf event pahunchaata hai.
class KadakSoundBus {
  KadakSoundBus._();
  static StreakSoundManager? _manager;

  static void register(StreakSoundManager manager) => _manager = manager;

  static void unregister(StreakSoundManager manager) {
    if (_manager == manager) _manager = null;
  }

  static void playEvent(KadakSoundEvent event) {
    final manager = _manager;
    if (manager == null) return;
    unawaited(manager.playEvent(event));
  }
}

class StreakSoundManager extends StateNotifier<StreakSoundSettings> {
  static const String _prefsKey = 'kadak_streak_sound_settings_v1';
  static const String _playedCelebrationsKey =
      'kadak_streak_played_celebrations_v1';

  final StreakAudioBackend _backend;
  final DateTime Function() _clock;
  final bool _autoInit;

  SharedPreferences? _prefs;
  bool _preloaded = false;
  final Map<StreakSoundId, int> _lastPlayedMs = {};
  final Set<String> _playedCelebrationKeys = <String>{};
  final Map<Object, List<Timer>> _screenTimers = {};
  final List<SoundDispatchEvent> debugHistory = [];

  StreakSoundId? _activeBgm;

  StreakSoundManager({
    StreakAudioBackend? backend,
    DateTime Function()? clock,
    bool autoInit = true,
  }) : _backend = backend ?? MethodChannelAudioBackend(),
       _clock = clock ?? DateTime.now,
       _autoInit = autoInit,
       super(const StreakSoundSettings()) {
    KadakSoundBus.register(this);
    if (_autoInit) {
      unawaited(init());
    }
  }

  Future<void> init() async {
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final raw = _prefs!.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        if (mounted) state = StreakSoundSettings.fromJson(decoded);
      }
      final played = _prefs!.getStringList(_playedCelebrationsKey);
      if (played != null) {
        _playedCelebrationKeys.addAll(played);
      }
    } catch (_) {}
    // Sound default OFF hai — band ho toh audio preload bhi nahi,
    // bekaar kaam nahi. ON karte hi updateSettings preload karega.
    if (mounted && state.masterEnabled) await preloadAllSfx();
  }

  Future<void> preloadAllSfx() async {
    if (_preloaded) return;
    _preloaded = true;
    final map = <String, String>{
      for (final s in StreakSoundId.sfxAssets) s.key: s.assetPath,
    };
    await _backend.preload(map);
  }

  bool isCategoryEnabled(StreakSoundCategory category) {
    if (!state.masterEnabled) return false;
    return switch (category) {
      StreakSoundCategory.ui => state.uiEffectsEnabled,
      StreakSoundCategory.streak => state.streakSoundsEnabled,
      StreakSoundCategory.celebration => state.celebrationSoundsEnabled,
      StreakSoundCategory.mascot => state.mascotVoiceEnabled,
      StreakSoundCategory.mascotVoice => state.mascotVoiceEnabled,
      StreakSoundCategory.reward =>
        state.celebrationSoundsEnabled || state.streakSoundsEnabled,
      StreakSoundCategory.bgm => state.backgroundMusicEnabled,
    };
  }

  Future<void> updateSettings(StreakSoundSettings next) async {
    state = next;
    try {
      _prefs ??= await SharedPreferences.getInstance();
      await _prefs!.setString(_prefsKey, next.toEncodedString());
    } catch (_) {}

    if (next.masterEnabled) {
      await preloadAllSfx();
    }
    if (!next.masterEnabled || !next.backgroundMusicEnabled) {
      await stopBgm();
    } else if (_activeBgm != null) {
      await _backend.setBgmVolume(
        (next.masterVolume * next.bgmVolume).clamp(0.0, 1.0),
      );
    }
  }

  Future<void> resetSettings() async {
    const defaults = StreakSoundSettings();
    await updateSettings(defaults);
    await play(StreakSoundId.uiSuccess, bypassCooldown: true);
  }

  void _record(
    StreakSoundId id,
    double vol,
    bool suppressed, [
    String? reason,
  ]) {
    debugHistory.add(
      SoundDispatchEvent(
        soundId: id,
        effectiveVolume: vol,
        timestampMs: _clock().millisecondsSinceEpoch,
        suppressed: suppressed,
        reason: reason,
      ),
    );
    if (debugHistory.length > 200) {
      debugHistory.removeAt(0);
    }
  }

  /// Phase 7 asal event sound — master/individual/volume gate ke
  /// saath. Band ho toh false, koi awaaz nahi.
  Future<bool> playEvent(KadakSoundEvent event) async {
    if (!mounted) return false;
    final id = kadakSoundIdForEvent(event);
    if (!state.isEventEnabled(event)) {
      _record(id, 0.0, true, 'event_disabled_${event.name}');
      return false;
    }
    // Category gate bhi lagega (ui category uiEffects se band hoti
    // hai; download/install/update ui category ke sound use karte
    // hain par unka apna toggle upar check ho chuka hai, isliye
    // category wala uiEffects unhe nahi rokna chahiye).
    final bypassCategory = switch (event) {
      KadakSoundEvent.downloadComplete ||
      KadakSoundEvent.installComplete ||
      KadakSoundEvent.updateAvailable => true,
      _ => false,
    };
    return play(id, allowDuringPreview: bypassCategory);
  }

  Future<bool> play(
    StreakSoundId id, {
    bool bypassCooldown = false,
    double volumeMultiplier = 1.0,
    bool allowDuringPreview = false,
  }) async {
    if (id.isBgm) {
      await startBgm(id, previewOverride: allowDuringPreview);
      return true;
    }

    if (!allowDuringPreview && !isCategoryEnabled(id.category)) {
      _record(id, 0.0, true, 'muted_${id.category.name}');
      return false;
    }

    final nowMs = _clock().millisecondsSinceEpoch;
    final last = _lastPlayedMs[id];
    if (!bypassCooldown && last != null && (nowMs - last) < id.cooldownMs) {
      _record(id, 0.0, true, 'cooldown');
      return false;
    }

    final effectiveVol = (state.masterVolume * volumeMultiplier).clamp(
      0.0,
      1.0,
    );
    if (effectiveVol <= 0.001) {
      _record(id, 0.0, true, 'zero_volume');
      return false;
    }

    _lastPlayedMs[id] = nowMs;
    _record(id, effectiveVol, false);
    if (!_preloaded) {
      unawaited(preloadAllSfx());
    }
    return _backend.playSfx(id.key, effectiveVol, state.respectSilentMode);
  }

  bool hasPlayedCelebration(String uniqueKey) =>
      _playedCelebrationKeys.contains(uniqueKey);

  Future<bool> playOnce(
    String uniqueKey,
    StreakSoundId id, {
    double volumeMultiplier = 1.0,
  }) async {
    if (_playedCelebrationKeys.contains(uniqueKey)) {
      _record(id, 0.0, true, 'already_played_$uniqueKey');
      return false;
    }
    _playedCelebrationKeys.add(uniqueKey);
    try {
      _prefs ??= await SharedPreferences.getInstance();
      final list = _playedCelebrationKeys.toList();
      final trimmed = list.length > 400
          ? list.sublist(list.length - 400)
          : list;
      await _prefs!.setStringList(_playedCelebrationsKey, trimmed);
    } catch (_) {}
    return play(id, bypassCooldown: true, volumeMultiplier: volumeMultiplier);
  }

  Future<void> vibrateLight([int durationMs = 18]) async {
    if (!state.vibrationEnabled || !state.masterEnabled) return;
    await _backend.vibrate(durationMs, state.respectSilentMode);
  }

  Future<void> startBgm(
    StreakSoundId bgmId, {
    bool previewOverride = false,
  }) async {
    if (!bgmId.isBgm) return;
    if (!previewOverride &&
        (!state.masterEnabled || !state.backgroundMusicEnabled)) {
      _record(bgmId, 0.0, true, 'bgm_disabled');
      return;
    }
    _activeBgm = bgmId;
    final vol = (state.masterVolume * state.bgmVolume).clamp(0.0, 1.0);
    _record(bgmId, vol, false);
    await _backend.playBgm(bgmId.assetPath, vol, state.respectSilentMode);
  }

  Future<void> stopBgm() async {
    _activeBgm = null;
    await _backend.stopBgm();
  }

  void _schedule(Object screenToken, int delayMs, VoidCallback action) {
    final timers = _screenTimers.putIfAbsent(screenToken, () => []);
    timers.add(Timer(Duration(milliseconds: delayMs), action));
  }

  void cancelScreenSequences(
    Object screenToken, {
    bool stopBgmToo = true,
    bool stopSfxToo = false,
  }) {
    final timers = _screenTimers.remove(screenToken);
    if (timers != null) {
      for (final t in timers) {
        t.cancel();
      }
    }
    if (stopSfxToo) {
      unawaited(_backend.stopAllSfx());
    }
    if (stopBgmToo) {
      unawaited(stopBgm());
    }
  }

  /// Synchronized 7-step Tech Kadak signature streak celebration sequence:
  /// 0ms soft activation -> 330ms fire ignition/transform -> 990ms counter flip & increase
  /// -> 1430ms milestone/goal victory + mascot voice -> 1850ms achievement/title/level reveal.
  void playCelebrationTimeline({
    required Object screenToken,
    required StreakCompletionOutcome outcome,
    required String dateYmd,
    required int currentLevel,
    required int previousLevel,
    bool previewMode = false,
  }) {
    final celebrationKey = 'streak_celebration_${dateYmd}_${outcome.newStreak}';
    if (!previewMode && hasPlayedCelebration(celebrationKey)) {
      return;
    }
    if (!previewMode) {
      unawaited(playOnce(celebrationKey, StreakSoundId.streakSignature));
    } else {
      unawaited(play(StreakSoundId.streakSignature, bypassCooldown: true));
    }

    unawaited(startBgm(StreakSoundId.bgmStreakCelebration));

    // Step 2 & 4: Mascot fire transformation & fire particle ignition (t = 0.15 -> 330ms)
    _schedule(screenToken, 330, () {
      unawaited(play(StreakSoundId.streakFireIgnition, bypassCooldown: true));
      unawaited(
        play(StreakSoundId.streakFireTransformation, bypassCooldown: true),
      );
      unawaited(vibrateLight(24));
    });

    // Step 3 & 5: Streak counter digit flips & streak increases (t = 0.45 -> 990ms)
    _schedule(screenToken, 990, () {
      unawaited(play(StreakSoundId.streakCounterTick, bypassCooldown: true));
      unawaited(play(StreakSoundId.streakIncrease, bypassCooldown: true));
      unawaited(vibrateLight(20));
    });

    // Step 6: Cheerful victory / milestone fanfare + optional mascot voice (t = 0.65 -> 1430ms)
    _schedule(screenToken, 1430, () {
      final m = outcome.unlockedMilestone;
      if (m != null) {
        final milestoneSound = StreakSoundId.forMilestoneDays(m.days);
        if (previewMode) {
          unawaited(play(milestoneSound, bypassCooldown: true));
        } else {
          unawaited(playOnce('milestone_${m.days}', milestoneSound));
        }
        if (m.days == 7) {
          unawaited(play(StreakSoundId.voiceSevenDays, bypassCooldown: true));
        } else {
          unawaited(play(StreakSoundId.voiceAmazing, bypassCooldown: true));
        }
      } else {
        unawaited(
          play(
            outcome.xpBoostActive
                ? StreakSoundId.streakPerfectDay
                : StreakSoundId.streakDailyGoal,
            bypassCooldown: true,
          ),
        );
        unawaited(
          play(
            outcome.newStreak >= 2
                ? StreakSoundId.voiceYouDidIt
                : StreakSoundId.voiceYay,
            bypassCooldown: true,
          ),
        );
      }
    });

    // Step 7: Achievement / Title / Level card chimes (1850ms)
    _schedule(screenToken, 1850, () {
      if (outcome.unlockedMilestone != null) {
        final titleKey = 'title_${outcome.unlockedMilestone!.title}';
        if (previewMode) {
          unawaited(play(StreakSoundId.titleUnlock, bypassCooldown: true));
        } else {
          unawaited(playOnce(titleKey, StreakSoundId.titleUnlock));
        }
      }
      if (currentLevel > previousLevel) {
        final lvlKey = 'level_$currentLevel';
        if (previewMode) {
          unawaited(play(StreakSoundId.levelUp, bypassCooldown: true));
        } else {
          unawaited(playOnce(lvlKey, StreakSoundId.levelUp));
        }
      }
      if (outcome.newlyUnlockedAchievements.isNotEmpty) {
        final firstAch = outcome.newlyUnlockedAchievements.first;
        final badgeSound = switch (firstAch.rarity) {
          BadgeRarity.legendary => StreakSoundId.badgeLegendaryUnlock,
          BadgeRarity.epic || BadgeRarity.rare => StreakSoundId.badgeRareUnlock,
          BadgeRarity.common => StreakSoundId.badgeUnlock,
        };
        if (previewMode) {
          unawaited(play(badgeSound, bypassCooldown: true));
        } else {
          unawaited(playOnce('ach_${firstAch.id}', badgeSound));
        }
        unawaited(play(StreakSoundId.voiceNewBadge, bypassCooldown: true));
      } else if (outcome.awardedXp > 0) {
        unawaited(play(StreakSoundId.xpReward, bypassCooldown: true));
      }
    });
  }

  /// Layered treasure chest sequence synced to tap-to-open -> charge -> unlock -> lid burst.
  void playChestOpeningSequence({
    required Object screenToken,
    required ChestRarity rarity,
    required String chestId,
    bool previewMode = false,
  }) {
    unawaited(play(StreakSoundId.chestCharge, bypassCooldown: true));
    unawaited(vibrateLight(20));

    _schedule(screenToken, 260, () {
      unawaited(play(StreakSoundId.chestUnlock, bypassCooldown: true));
      unawaited(vibrateLight(16));
    });

    _schedule(screenToken, 500, () {
      unawaited(play(StreakSoundId.chestOpen, bypassCooldown: true));
      unawaited(vibrateLight(36));
    });

    _schedule(screenToken, 920, () {
      final revealSound = switch (rarity) {
        ChestRarity.common => StreakSoundId.xpReward,
        ChestRarity.rare => StreakSoundId.rareRewardReveal,
        ChestRarity.epic ||
        ChestRarity.legendary ||
        ChestRarity.mega => StreakSoundId.legendaryReward,
      };
      if (previewMode) {
        unawaited(play(revealSound, bypassCooldown: true));
      } else {
        unawaited(playOnce('chest_reveal_$chestId', revealSound));
      }
      if (rarity == ChestRarity.epic ||
          rarity == ChestRarity.legendary ||
          rarity == ChestRarity.mega) {
        unawaited(play(StreakSoundId.voiceAmazing, bypassCooldown: true));
      } else {
        unawaited(play(StreakSoundId.voiceYay, bypassCooldown: true));
      }
    });
  }

  void playMascotReaction(KadakMascotAnimState anim) {
    unawaited(play(StreakSoundId.forMascotAnim(anim)));
    unawaited(vibrateLight(12));
  }

  @override
  void dispose() {
    KadakSoundBus.unregister(this);
    for (final token in _screenTimers.keys.toList()) {
      cancelScreenSequences(token, stopBgmToo: false, stopSfxToo: false);
    }
    unawaited(stopBgm());
    super.dispose();
  }
}

final streakSoundProvider =
    StateNotifierProvider<StreakSoundManager, StreakSoundSettings>((ref) {
      return StreakSoundManager();
    });
