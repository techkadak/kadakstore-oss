import 'dart:convert';
import 'streak_models.dart';

enum StreakSoundCategory {
  ui('UI Interactions'),
  streak('Daily Streak'),
  celebration('Celebrations & Milestones'),
  mascot('Mascot Reactions'),
  mascotVoice('Mascot Voice Phrases'),
  reward('Badges, XP & Chests'),
  bgm('Background Music');

  final String label;
  const StreakSoundCategory(this.label);
}

enum StreakSoundId {
  // UI Interactions
  uiTap('ui_tap', 'assets/audio/ui/ui_tap.ogg', 'Button Tap', StreakSoundCategory.ui, 55),
  uiCardSelect('ui_card_select', 'assets/audio/ui/ui_card_select.ogg', 'Card Selection', StreakSoundCategory.ui, 75),
  uiToggleOn('ui_toggle_on', 'assets/audio/ui/ui_toggle_on.ogg', 'Toggle On', StreakSoundCategory.ui, 75),
  uiToggleOff('ui_toggle_off', 'assets/audio/ui/ui_toggle_off.ogg', 'Toggle Off', StreakSoundCategory.ui, 75),
  uiTabSwitch('ui_tab_switch', 'assets/audio/ui/ui_tab_switch.ogg', 'Tab Switch', StreakSoundCategory.ui, 110),
  uiPopupOpen('ui_popup_open', 'assets/audio/ui/ui_popup_open.ogg', 'Popup Open', StreakSoundCategory.ui, 110),
  uiPopupClose('ui_popup_close', 'assets/audio/ui/ui_popup_close.ogg', 'Popup Close', StreakSoundCategory.ui, 110),
  uiProgressComplete('ui_progress_complete', 'assets/audio/ui/ui_progress_complete.ogg', 'Progress Complete', StreakSoundCategory.ui, 200),
  uiSuccess('ui_success', 'assets/audio/ui/ui_success.ogg', 'Success Chime', StreakSoundCategory.ui, 160),
  uiError('ui_error', 'assets/audio/ui/ui_error.ogg', 'Error Thud', StreakSoundCategory.ui, 180),

  // Daily Streak
  streakSignature('streak_signature', 'assets/audio/streak/streak_signature.ogg', 'Tech Kadak Signature Chime', StreakSoundCategory.streak, 300),
  streakActivityComplete('streak_activity_complete', 'assets/audio/streak/streak_activity_complete.ogg', 'Daily Activity Complete', StreakSoundCategory.streak, 350),
  streakIncrease('streak_increase', 'assets/audio/streak/streak_increase.ogg', 'Streak Increased', StreakSoundCategory.streak, 350),
  streakFireIgnition('streak_fire_ignition', 'assets/audio/streak/streak_fire_ignition.ogg', 'Fire Ignition', StreakSoundCategory.streak, 350),
  streakFireTransformation('streak_fire_transformation', 'assets/audio/streak/streak_fire_transformation.ogg', 'Fire Transformation', StreakSoundCategory.streak, 400),
  streakCounterTick('streak_counter_tick', 'assets/audio/streak/streak_counter_tick.ogg', 'Streak Counter Flip', StreakSoundCategory.streak, 120),
  streakDailyGoal('streak_daily_goal', 'assets/audio/streak/streak_daily_goal.ogg', 'Daily Goal Completed', StreakSoundCategory.celebration, 400),
  streakPerfectDay('streak_perfect_day', 'assets/audio/streak/streak_perfect_day.ogg', 'Perfect Day Celebration', StreakSoundCategory.celebration, 400),

  // Milestone Celebrations
  streak3Days('streak_3_days', 'assets/audio/milestones/streak_3_days.ogg', '3-Day Streak Milestone', StreakSoundCategory.celebration, 500),
  streak7Days('streak_7_days', 'assets/audio/milestones/streak_7_days.ogg', '7-Day Streak Milestone', StreakSoundCategory.celebration, 500),
  streak14Days('streak_14_days', 'assets/audio/milestones/streak_14_days.ogg', '14-Day Streak Milestone', StreakSoundCategory.celebration, 500),
  streak21Days('streak_21_days', 'assets/audio/milestones/streak_21_days.ogg', '21-Day Streak Milestone', StreakSoundCategory.celebration, 500),
  streak30Days('streak_30_days', 'assets/audio/milestones/streak_30_days.ogg', '30-Day Streak Milestone', StreakSoundCategory.celebration, 500),
  streak50Days('streak_50_days', 'assets/audio/milestones/streak_50_days.ogg', '50-Day Streak Milestone', StreakSoundCategory.celebration, 500),
  streak100Days('streak_100_days', 'assets/audio/milestones/streak_100_days.ogg', '100-Day Streak Milestone', StreakSoundCategory.celebration, 500),
  streak365Days('streak_365_days', 'assets/audio/milestones/streak_365_days.ogg', '365-Day Legend Milestone', StreakSoundCategory.celebration, 500),

  // Mascot Reactions
  mascotHappy('mascot_happy', 'assets/audio/mascot/mascot_happy.ogg', 'Mascot Happy', StreakSoundCategory.mascot, 180),
  mascotExcited('mascot_excited', 'assets/audio/mascot/mascot_excited.ogg', 'Mascot Excited', StreakSoundCategory.mascot, 180),
  mascotCurious('mascot_curious', 'assets/audio/mascot/mascot_curious.ogg', 'Mascot Curious', StreakSoundCategory.mascot, 180),
  mascotThinking('mascot_thinking', 'assets/audio/mascot/mascot_thinking.ogg', 'Mascot Thinking', StreakSoundCategory.mascot, 180),
  mascotSurprised('mascot_surprised', 'assets/audio/mascot/mascot_surprised.ogg', 'Mascot Surprised', StreakSoundCategory.mascot, 180),
  mascotVictory('mascot_victory', 'assets/audio/mascot/mascot_victory.ogg', 'Mascot Victory', StreakSoundCategory.mascot, 220),
  mascotSad('mascot_sad', 'assets/audio/mascot/mascot_sad.ogg', 'Mascot Sad', StreakSoundCategory.mascot, 220),
  mascotSleep('mascot_sleep', 'assets/audio/mascot/mascot_sleep.ogg', 'Mascot Sleep', StreakSoundCategory.mascot, 260),
  mascotLaughing('mascot_laughing', 'assets/audio/mascot/mascot_laughing.ogg', 'Mascot Laughing', StreakSoundCategory.mascot, 220),
  mascotCelebrating('mascot_celebrating', 'assets/audio/mascot/mascot_celebrating.ogg', 'Mascot Celebrating', StreakSoundCategory.mascot, 240),

  // Mascot Vocal Reactions (separately mutable)
  voiceYay('voice_yay', 'assets/audio/mascot/voice_yay.ogg', 'Voice: "Yay!"', StreakSoundCategory.mascotVoice, 350),
  voiceAmazing('voice_amazing', 'assets/audio/mascot/voice_amazing.ogg', 'Voice: "Amazing!"', StreakSoundCategory.mascotVoice, 350),
  voiceYouDidIt('voice_you_did_it', 'assets/audio/mascot/voice_you_did_it.ogg', 'Voice: "You did it!"', StreakSoundCategory.mascotVoice, 350),
  voiceSevenDays('voice_seven_days', 'assets/audio/mascot/voice_seven_days.ogg', 'Voice: "Seven days! Fantastic!"', StreakSoundCategory.mascotVoice, 450),
  voiceKeepLearning('voice_keep_learning', 'assets/audio/mascot/voice_keep_learning.ogg', 'Voice: "Keep learning!"', StreakSoundCategory.mascotVoice, 350),
  voiceNewBadge('voice_new_badge', 'assets/audio/mascot/voice_new_badge.ogg', 'Voice: "New badge unlocked!"', StreakSoundCategory.mascotVoice, 350),

  // Badges, XP, Levels & Treasure Chests
  badgeUnlock('badge_unlock', 'assets/audio/rewards/badge_unlock.ogg', 'Badge Unlocked', StreakSoundCategory.reward, 300),
  badgeRareUnlock('badge_rare_unlock', 'assets/audio/rewards/badge_rare_unlock.ogg', 'Rare Badge Unlocked', StreakSoundCategory.reward, 350),
  badgeLegendaryUnlock('badge_legendary_unlock', 'assets/audio/rewards/badge_legendary_unlock.ogg', 'Legendary Badge Unlocked', StreakSoundCategory.reward, 400),
  titleUnlock('title_unlock', 'assets/audio/rewards/title_unlock.ogg', 'Milestone Title Unlocked', StreakSoundCategory.celebration, 400),
  xpReward('xp_reward', 'assets/audio/rewards/xp_reward.ogg', 'XP Earned', StreakSoundCategory.reward, 140),
  levelUp('level_up', 'assets/audio/rewards/level_up.ogg', 'Level Increased', StreakSoundCategory.celebration, 450),
  rewardCollected('reward_collected', 'assets/audio/rewards/reward_collected.ogg', 'Reward Collected', StreakSoundCategory.reward, 180),
  chestAppear('chest_appear', 'assets/audio/rewards/chest_appear.ogg', 'Treasure Chest Appears', StreakSoundCategory.reward, 250),
  chestShake('chest_shake', 'assets/audio/rewards/chest_shake.ogg', 'Treasure Chest Shakes', StreakSoundCategory.reward, 280),
  chestCharge('chest_charge', 'assets/audio/rewards/chest_charge.ogg', 'Magical Energy Charging', StreakSoundCategory.reward, 300),
  chestUnlock('chest_unlock', 'assets/audio/rewards/chest_unlock.ogg', 'Chest Unlocking', StreakSoundCategory.reward, 300),
  chestOpen('chest_open', 'assets/audio/rewards/chest_open.ogg', 'Treasure Chest Open', StreakSoundCategory.celebration, 350),
  rareRewardReveal('rare_reward_reveal', 'assets/audio/rewards/rare_reward_reveal.ogg', 'Rare Treasure Reveal', StreakSoundCategory.celebration, 350),
  legendaryReward('legendary_reward', 'assets/audio/rewards/legendary_reward.ogg', 'Legendary Treasure Reveal', StreakSoundCategory.celebration, 450),

  // Optional Loopable Background Music (OFF by default)
  bgmStreakCelebration('bgm_streak_celebration', 'assets/audio/bgm/bgm_streak_celebration.ogg', 'BGM: Streak Celebration', StreakSoundCategory.bgm, 0, isBgm: true),
  bgmLearningSession('bgm_learning_session', 'assets/audio/bgm/bgm_learning_session.ogg', 'BGM: Learning Focus', StreakSoundCategory.bgm, 0, isBgm: true),
  bgmAchievementScreen('bgm_achievement_screen', 'assets/audio/bgm/bgm_achievement_screen.ogg', 'BGM: Achievement Hall', StreakSoundCategory.bgm, 0, isBgm: true),
  bgmTreasureChest('bgm_treasure_chest', 'assets/audio/bgm/bgm_treasure_chest.ogg', 'BGM: Treasure Vault', StreakSoundCategory.bgm, 0, isBgm: true);

  final String key;
  final String assetPath;
  final String label;
  final StreakSoundCategory category;
  final int cooldownMs;
  final bool isBgm;

  const StreakSoundId(
    this.key,
    this.assetPath,
    this.label,
    this.category,
    this.cooldownMs, {
    this.isBgm = false,
  });

  static List<StreakSoundId> get sfxAssets =>
      values.where((s) => !s.isBgm).toList(growable: false);

  static List<StreakSoundId> get bgmAssets =>
      values.where((s) => s.isBgm).toList(growable: false);

  static StreakSoundId forMilestoneDays(int days) {
    if (days >= 365) return streak365Days;
    if (days >= 100) return streak100Days;
    if (days >= 50) return streak50Days;
    if (days >= 30) return streak30Days;
    if (days >= 21) return streak21Days;
    if (days >= 14) return streak14Days;
    if (days >= 7) return streak7Days;
    if (days >= 3) return streak3Days;
    return streakDailyGoal;
  }

  static StreakSoundId forMascotAnim(KadakMascotAnimState anim) => switch (anim) {
        KadakMascotAnimState.idleBreathing || KadakMascotAnimState.blinkingEyes => mascotHappy,
        KadakMascotAnimState.happyBouncing => mascotHappy,
        KadakMascotAnimState.excitedJumping || KadakMascotAnimState.running => mascotExcited,
        KadakMascotAnimState.thinking => mascotThinking,
        KadakMascotAnimState.curious => mascotCurious,
        KadakMascotAnimState.dancing => mascotLaughing,
        KadakMascotAnimState.celebrating || KadakMascotAnimState.treasureChestCelebration => mascotCelebrating,
        KadakMascotAnimState.sleeping => mascotSleep,
        KadakMascotAnimState.sad => mascotSad,
        KadakMascotAnimState.surprised => mascotSurprised,
        KadakMascotAnimState.fireTransformation => streakFireTransformation,
        KadakMascotAnimState.victory => mascotVictory,
      };
}

/// Phase 7 asal sound event — har sound kisi asal kaam par bajta
/// hai, bekaar nahi. Button/tab/pop-up UI category mein, download/
/// install/update/clean ke apne toggle hain.
enum KadakSoundEvent {
  button,
  cardSelect,
  tabSwitch,
  popupOpen,
  downloadComplete,
  installComplete,
  updateAvailable,
  cleanComplete,
}

StreakSoundId kadakSoundIdForEvent(KadakSoundEvent event) => switch (event) {
  KadakSoundEvent.button => StreakSoundId.uiTap,
  KadakSoundEvent.cardSelect => StreakSoundId.uiCardSelect,
  KadakSoundEvent.tabSwitch => StreakSoundId.uiTabSwitch,
  KadakSoundEvent.popupOpen => StreakSoundId.uiPopupOpen,
  KadakSoundEvent.downloadComplete => StreakSoundId.uiProgressComplete,
  KadakSoundEvent.installComplete => StreakSoundId.uiSuccess,
  KadakSoundEvent.updateAvailable => StreakSoundId.uiPopupOpen,
  KadakSoundEvent.cleanComplete => StreakSoundId.uiSuccess,
};

class StreakSoundSettings {
  final bool masterEnabled;
  final bool uiEffectsEnabled;
  final bool streakSoundsEnabled;
  final bool mascotVoiceEnabled;
  final bool celebrationSoundsEnabled;
  final bool backgroundMusicEnabled; // Explicitly OFF by default
  final double masterVolume;
  final double bgmVolume;
  final bool vibrationEnabled;
  final bool respectSilentMode;
  // Phase 7 individual toggle (master OFF ho toh sab band).
  final bool introEnabled;
  final bool downloadEnabled;
  final bool installEnabled;
  final bool updateEnabled;

  const StreakSoundSettings({
    // Phase 7 (Rohit rule): sound default OFF — Settings se ON hoga.
    this.masterEnabled = false,
    this.uiEffectsEnabled = true,
    this.streakSoundsEnabled = true,
    this.mascotVoiceEnabled = true,
    this.celebrationSoundsEnabled = true,
    this.backgroundMusicEnabled = false,
    this.masterVolume = 0.85,
    this.bgmVolume = 0.28,
    this.vibrationEnabled = true,
    this.respectSilentMode = true,
    this.introEnabled = true,
    this.downloadEnabled = true,
    this.installEnabled = true,
    this.updateEnabled = true,
  });

  /// Asal event bajega ya nahi — master + individual toggle + volume.
  bool isEventEnabled(KadakSoundEvent event) {
    if (!masterEnabled || masterVolume <= 0.001) return false;
    return switch (event) {
      KadakSoundEvent.button ||
      KadakSoundEvent.cardSelect ||
      KadakSoundEvent.tabSwitch ||
      KadakSoundEvent.popupOpen => uiEffectsEnabled,
      KadakSoundEvent.downloadComplete => downloadEnabled,
      KadakSoundEvent.installComplete => installEnabled,
      KadakSoundEvent.updateAvailable => updateEnabled,
      KadakSoundEvent.cleanComplete => uiEffectsEnabled,
    };
  }

  /// Intro sound ka gate — pehle master OFF par bhi bajta tha (bug).
  bool get introSoundAllowed =>
      masterEnabled && introEnabled && masterVolume > 0.001;

  StreakSoundSettings copyWith({
    bool? masterEnabled,
    bool? uiEffectsEnabled,
    bool? streakSoundsEnabled,
    bool? mascotVoiceEnabled,
    bool? celebrationSoundsEnabled,
    bool? backgroundMusicEnabled,
    double? masterVolume,
    double? bgmVolume,
    bool? vibrationEnabled,
    bool? respectSilentMode,
    bool? introEnabled,
    bool? downloadEnabled,
    bool? installEnabled,
    bool? updateEnabled,
  }) =>
      StreakSoundSettings(
        masterEnabled: masterEnabled ?? this.masterEnabled,
        uiEffectsEnabled: uiEffectsEnabled ?? this.uiEffectsEnabled,
        streakSoundsEnabled: streakSoundsEnabled ?? this.streakSoundsEnabled,
        mascotVoiceEnabled: mascotVoiceEnabled ?? this.mascotVoiceEnabled,
        celebrationSoundsEnabled: celebrationSoundsEnabled ?? this.celebrationSoundsEnabled,
        backgroundMusicEnabled: backgroundMusicEnabled ?? this.backgroundMusicEnabled,
        masterVolume: (masterVolume ?? this.masterVolume).clamp(0.0, 1.0),
        bgmVolume: (bgmVolume ?? this.bgmVolume).clamp(0.0, 1.0),
        vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
        respectSilentMode: respectSilentMode ?? this.respectSilentMode,
        introEnabled: introEnabled ?? this.introEnabled,
        downloadEnabled: downloadEnabled ?? this.downloadEnabled,
        installEnabled: installEnabled ?? this.installEnabled,
        updateEnabled: updateEnabled ?? this.updateEnabled,
      );

  Map<String, dynamic> toJson() => {
        'masterEnabled': masterEnabled,
        'uiEffectsEnabled': uiEffectsEnabled,
        'streakSoundsEnabled': streakSoundsEnabled,
        'mascotVoiceEnabled': mascotVoiceEnabled,
        'celebrationSoundsEnabled': celebrationSoundsEnabled,
        'backgroundMusicEnabled': backgroundMusicEnabled,
        'masterVolume': masterVolume,
        'bgmVolume': bgmVolume,
        'vibrationEnabled': vibrationEnabled,
        'respectSilentMode': respectSilentMode,
        'introEnabled': introEnabled,
        'downloadEnabled': downloadEnabled,
        'installEnabled': installEnabled,
        'updateEnabled': updateEnabled,
      };

  factory StreakSoundSettings.fromJson(Map<String, dynamic> j) => StreakSoundSettings(
        // Saved pasand hi chalegi; key na ho toh default OFF.
        masterEnabled: j['masterEnabled'] == true,
        uiEffectsEnabled: j['uiEffectsEnabled'] != false,
        streakSoundsEnabled: j['streakSoundsEnabled'] != false,
        mascotVoiceEnabled: j['mascotVoiceEnabled'] != false,
        celebrationSoundsEnabled: j['celebrationSoundsEnabled'] != false,
        backgroundMusicEnabled: j['backgroundMusicEnabled'] == true,
        masterVolume: ((j['masterVolume'] as num?)?.toDouble() ?? 0.85).clamp(0.0, 1.0),
        bgmVolume: ((j['bgmVolume'] as num?)?.toDouble() ?? 0.28).clamp(0.0, 1.0),
        vibrationEnabled: j['vibrationEnabled'] != false,
        respectSilentMode: j['respectSilentMode'] != false,
        introEnabled: j['introEnabled'] != false,
        downloadEnabled: j['downloadEnabled'] != false,
        installEnabled: j['installEnabled'] != false,
        updateEnabled: j['updateEnabled'] != false,
      );

  String toEncodedString() => jsonEncode(toJson());
}
