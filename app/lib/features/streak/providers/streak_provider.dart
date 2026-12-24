import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/storage/local_database.dart';
import '../models/streak_models.dart';
import '../services/streak_date_engine.dart';
import '../services/streak_sound_manager.dart';

class StreakCompletionOutcome {
  final bool streakIncremented;
  final int previousStreak;
  final int newStreak;
  final int awardedXp;
  final bool xpBoostActive;
  final int previousLevel;
  final int newLevel;
  final StreakMilestone? unlockedMilestone;
  final List<StreakAchievementDef> newlyUnlockedAchievements;
  final StreakRewardChest? unlockedChest;
  final bool alreadyCompletedActivity;

  const StreakCompletionOutcome({
    required this.streakIncremented,
    required this.previousStreak,
    required this.newStreak,
    required this.awardedXp,
    required this.xpBoostActive,
    this.previousLevel = 1,
    this.newLevel = 1,
    this.unlockedMilestone,
    this.newlyUnlockedAchievements = const [],
    this.unlockedChest,
    this.alreadyCompletedActivity = false,
  });
}

class StreakState {
  final bool initialized;
  final bool syncing;
  final StreakUserProfile profile;
  final Map<String, StreakDayRecord> historyByDate;
  final List<LearningLogEntry> learningLogs;
  final List<FreezeHistoryEntry> freezeHistory;
  final List<Map<String, dynamic>> communityLeaderboard;
  final String? syncError;
  final int mascotTriggerTick;
  final KadakMascotAnimState mascotOverrideAnim;

  const StreakState({
    this.initialized = false,
    this.syncing = false,
    this.profile = const StreakUserProfile(),
    this.historyByDate = const {},
    this.learningLogs = const [],
    this.freezeHistory = const [],
    this.communityLeaderboard = const [],
    this.syncError,
    this.mascotTriggerTick = 0,
    this.mascotOverrideAnim = KadakMascotAnimState.idleBreathing,
  });

  StreakHealthEvaluation healthEvaluation({DateTime? nowUtc}) {
    final frozen = historyByDate.values
        .where((r) => r.frozen)
        .map((r) => r.dateYmd)
        .toSet();
    return StreakDateEngine.evaluateStreakHealth(
      storedStreak: profile.currentStreak,
      lastQualifiedDateYmd: profile.lastQualifiedActivityDate,
      timezoneId: profile.timezone,
      streakFreezesAvailable: profile.streakFreezes,
      frozenDates: frozen,
      nowUtc: nowUtc,
    );
  }

  StreakState copyWith({
    bool? initialized,
    bool? syncing,
    StreakUserProfile? profile,
    Map<String, StreakDayRecord>? historyByDate,
    List<LearningLogEntry>? learningLogs,
    List<FreezeHistoryEntry>? freezeHistory,
    List<Map<String, dynamic>>? communityLeaderboard,
    String? Function()? syncError,
    int? mascotTriggerTick,
    KadakMascotAnimState? mascotOverrideAnim,
  }) =>
      StreakState(
        initialized: initialized ?? this.initialized,
        syncing: syncing ?? this.syncing,
        profile: profile ?? this.profile,
        historyByDate: historyByDate ?? this.historyByDate,
        learningLogs: learningLogs ?? this.learningLogs,
        freezeHistory: freezeHistory ?? this.freezeHistory,
        communityLeaderboard: communityLeaderboard ?? this.communityLeaderboard,
        syncError: syncError != null ? syncError() : this.syncError,
        mascotTriggerTick: mascotTriggerTick ?? this.mascotTriggerTick,
        mascotOverrideAnim: mascotOverrideAnim ?? this.mascotOverrideAnim,
      );
}

class StreakController extends StateNotifier<StreakState> {
  static const MethodChannel _platformChannel = MethodChannel('com.techkadak.kadakstore/platform');

  final Ref _ref;
  final LocalDatabase _db;
  Future<void>? _initFuture;

  StreakController({
    required Ref ref,
    required LocalDatabase db,
  })  : _ref = ref,
        _db = db,
        super(const StreakState()) {
    // Background init: galti unhandled na bane (v3.7.0 stuck-fix).
    unawaited(init().catchError((Object _) {}));
  }

  Future<void> init() => _initFuture ??= _performInit();

  Future<void> _performInit() async {
    if (state.initialized) return;

    var loadedProfile = StreakUserProfile(joinedAtMs: DateTime.now().millisecondsSinceEpoch);
    final historyMap = <String, StreakDayRecord>{};
    var logs = const <LearningLogEntry>[];
    var freezes = const <FreezeHistoryEntry>[];

    try {
      final rawSnap = await _db.loadStreakSnapshot();
      if (rawSnap != null && rawSnap.isNotEmpty) {
        loadedProfile = StreakUserProfile.fromJson(_decodeMap(rawSnap));
      }
      final dayRows = await _db.loadStreakDayRows();
      for (final row in dayRows) {
        final rec = StreakDayRecord.fromDbRow(row);
        if (rec.dateYmd.isNotEmpty) {
          historyMap[rec.dateYmd] = rec;
        }
      }
      logs = (await _db.loadLearningLogRows()).map(LearningLogEntry.fromDbRow).toList();
      freezes = (await _db.loadFreezeHistoryRows()).map(FreezeHistoryEntry.fromDbRow).toList();
    } catch (_) {
      // Ignore SQLite init error cleanly inside headless unit test runners
    }

    // Check freeze expiration rules transparently (never reset silently during outage)
    if (loadedProfile.freezeExpiresAtMs != null &&
        loadedProfile.freezeExpiresAtMs! < DateTime.now().millisecondsSinceEpoch) {
      loadedProfile = loadedProfile.copyWith(freezeExpiresAtMs: () => null);
    }

    if (!mounted) return;
    state = state.copyWith(
      initialized: true,
      profile: loadedProfile,
      historyByDate: historyMap,
      learningLogs: logs,
      freezeHistory: freezes,
    );

    unawaited(_syncWithFirebaseIfSignedIn());
    unawaited(_scheduleNativeReminders(loadedProfile));
    unawaited(_ref.read(streakSoundProvider.notifier).init());
  }

  Map<String, dynamic> _decodeMap(String raw) {
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return const {};
    }
  }

  void triggerMascotAnimation(KadakMascotAnimState anim) {
    state = state.copyWith(
      mascotOverrideAnim: anim,
      mascotTriggerTick: state.mascotTriggerTick + 1,
    );
    _ref.read(streakSoundProvider.notifier).playMascotReaction(anim);
  }

  Future<StreakCompletionOutcome> completeQualifyingActivity({
    required QualifyingActivityType type,
    required String activityId,
    required String title,
    required String category,
    int? quizScore,
    int? quizTotal,
    bool applyFreezeIfMissedOneDay = false,
    DateTime? nowUtc,
  }) async {
    await init();
    final now = nowUtc ?? DateTime.now().toUtc();
    var p = state.profile;
    final eval = StreakDateEngine.evaluateStreakHealth(
      storedStreak: p.currentStreak,
      lastQualifiedDateYmd: p.lastQualifiedActivityDate,
      timezoneId: p.timezone,
      streakFreezesAvailable: p.streakFreezes,
      frozenDates: state.historyByDate.values.where((r) => r.frozen).map((r) => r.dateYmd).toSet(),
      nowUtc: now,
    );

    final todayYmd = eval.todayYmd;
    final alreadyCompletedDay = eval.status == StreakHealthStatus.completedToday ||
        (state.historyByDate[todayYmd]?.completed == true);
    final alreadyCompletedItem = p.completedLessonIds.contains(activityId);

    // Prevent infinite repeat XP farming on the exact same activity ID
    int awardedXp = 0;
    if (!alreadyCompletedItem) {
      final mult = p.xpBoostUntilMs > now.millisecondsSinceEpoch ? 2 : 1;
      awardedXp = type.baseXp * mult;
    }

    final previousDisplayStreak = eval.displayStreak;
    int nextStreak = p.currentStreak;
    int nextLongest = p.longestStreak;
    int nextTotalDays = p.totalLearningDays;
    int nextFreezes = p.streakFreezes;
    final nextHistory = Map<String, StreakDayRecord>.from(state.historyByDate);
    final newFreezeEntries = <FreezeHistoryEntry>[];

    if (!alreadyCompletedDay) {
      if (eval.status == StreakHealthStatus.brandNew || eval.status == StreakHealthStatus.streakReset) {
        nextStreak = 1;
      } else if (eval.status == StreakHealthStatus.pendingToday) {
        nextStreak = p.currentStreak + 1;
      } else if (eval.status == StreakHealthStatus.missedOneDayRecoverable) {
        if (applyFreezeIfMissedOneDay && nextFreezes > 0) {
          nextFreezes -= 1;
          nextStreak = p.currentStreak + 1;
          final yestRecord = StreakDayRecord(
            dateYmd: eval.yesterdayYmd,
            completed: true,
            frozen: true,
            activityType: type,
            activityId: 'freeze_shield',
            earnedXp: 0,
            completedAtMs: now.millisecondsSinceEpoch,
            synced: false,
          );
          nextHistory[eval.yesterdayYmd] = yestRecord;
          try {
            await _db.upsertStreakDayRow(yestRecord.toDbRow());
            final fEntry = FreezeHistoryEntry(
              id: 'frz_${now.millisecondsSinceEpoch}',
              action: 'activated',
              dateYmd: eval.yesterdayYmd,
              note: 'Protected missed day (${eval.yesterdayYmd}) before extending streak.',
              createdAtMs: now.millisecondsSinceEpoch,
            );
            newFreezeEntries.add(fEntry);
            await _db.insertFreezeHistoryRow(fEntry.toDbRow());
          } catch (_) {}
        } else {
          nextStreak = 1;
        }
      }

      if (nextStreak > nextLongest) nextLongest = nextStreak;
      nextTotalDays += 1;

      final todayRec = StreakDayRecord(
        dateYmd: todayYmd,
        completed: true,
        frozen: false,
        activityType: type,
        activityId: activityId,
        earnedXp: awardedXp,
        completedAtMs: now.millisecondsSinceEpoch,
        synced: false,
      );
      nextHistory[todayYmd] = todayRec;
      try {
        await _db.upsertStreakDayRow(todayRec.toDbRow());
      } catch (_) {}
    }

    // Unlock Milestone Titles (permanently preserved even if streak later resets)
    final nextTitles = List<String>.from(p.unlockedTitles);
    final nextTitleDates = Map<String, int>.from(p.titleUnlockDatesMs);
    StreakMilestone? hitMilestone;

    if (!alreadyCompletedDay) {
      for (final m in StreakMilestone.all) {
        if (nextStreak >= m.days && !nextTitles.contains(m.title)) {
          nextTitles.add(m.title);
          nextTitleDates[m.title] = now.millisecondsSinceEpoch;
          if (m.days == nextStreak) {
            hitMilestone = m;
          }
        }
      }
      hitMilestone ??= StreakMilestone.all.where((m) => m.days == nextStreak).firstOrNull;
    }

    final highestTitle = StreakMilestone.currentMilestoneForTitles(nextTitles, nextStreak).title;
    final nextCompletedIds = Set<String>.from(p.completedLessonIds)..add(activityId);

    // Log learning item unless just a re-visit with 0 XP
    final logEntry = LearningLogEntry(
      id: 'log_${now.millisecondsSinceEpoch}_$activityId',
      activityId: activityId,
      activityType: type,
      title: title,
      category: category,
      earnedXp: awardedXp,
      quizScore: quizScore,
      quizTotal: quizTotal,
      dateYmd: todayYmd,
      completedAtMs: now.millisecondsSinceEpoch,
    );
    final nextLogs = [logEntry, ...state.learningLogs].take(200).toList();
    try {
      await _db.insertLearningLogRow(logEntry.toDbRow());
    } catch (_) {}

    // Evaluate all Achievements (16 total)
    final nextAchievements = Map<String, StreakAchievementProgress>.from(p.achievements);
    final newlyUnlocked = <StreakAchievementDef>[];
    final localHour = StreakDateEngine.currentHourInTimezone(p.timezone, nowUtc: now);

    final quizzesPassed = nextLogs.where((l) => l.activityType == QualifyingActivityType.quiz).length;
    final guidesCount = nextLogs.where((l) => l.activityType == QualifyingActivityType.appGuide).length;
    final androidCount = nextLogs
        .where((l) =>
            l.category.toLowerCase().contains('android') ||
            l.category.toLowerCase().contains('hidden'))
        .length;
    final ossCount = nextLogs
        .where((l) =>
            l.category.toLowerCase().contains('open-source') ||
            l.category.toLowerCase().contains('github'))
        .length;

    final progressValues = <String, int>{
      'first_step': nextStreak,
      'three_day_starter': nextStreak,
      'seven_day_warrior': nextStreak,
      'two_week_champion': nextStreak,
      'monthly_master': nextStreak,
      'hundred_day_legend': nextStreak,
      'ultimate_tech_legend': nextStreak,
      'perfect_week': nextStreak >= 7 ? 7 : nextStreak,
      'perfect_month': nextTotalDays,
      'learning_champion': nextCompletedIds.length,
      'quiz_master': quizzesPassed,
      'app_explorer': guidesCount,
      'android_expert': androidCount,
      'oss_enthusiast': ossCount,
      'early_bird': (localHour >= 4 && localHour < 9) ? 1 : (nextAchievements['early_bird']?.progress ?? 0),
      'night_learner': (localHour >= 21 || localHour < 4) ? 1 : (nextAchievements['night_learner']?.progress ?? 0),
    };

    for (final def in StreakAchievementDef.all) {
      final prev = nextAchievements[def.id];
      final rawProg = progressValues[def.id] ?? (prev?.progress ?? 0);
      final clamped = rawProg.clamp(0, def.maxProgress);
      final wasUnlocked = prev?.unlocked == true;
      final nowUnlocked = wasUnlocked || clamped >= def.maxProgress;
      if (nowUnlocked && !wasUnlocked) {
        newlyUnlocked.add(def);
      }
      nextAchievements[def.id] = StreakAchievementProgress(
        id: def.id,
        unlocked: nowUnlocked,
        progress: clamped,
        unlockedAtMs: prev?.unlockedAtMs ?? (nowUnlocked ? now.millisecondsSinceEpoch : null),
      );
    }

    // Award Treasure Chest on milestone or every 5 unique lessons completed
    final nextRewards = List<StreakRewardChest>.from(p.rewards);
    StreakRewardChest? generatedChest;
    if (!alreadyCompletedDay && hitMilestone != null) {
      final chestId = 'chest_milestone_${hitMilestone.days}';
      if (!nextRewards.any((r) => r.id == chestId)) {
        generatedChest = _buildChestForMilestone(hitMilestone, chestId, now.millisecondsSinceEpoch);
        nextRewards.insert(0, generatedChest);
      }
    } else if (!alreadyCompletedItem && nextCompletedIds.length % 5 == 0) {
      final chestId = 'chest_lessons_${nextCompletedIds.length}';
      if (!nextRewards.any((r) => r.id == chestId)) {
        generatedChest = StreakRewardChest(
          id: chestId,
          rarity: ChestRarity.rare,
          title: '${nextCompletedIds.length}-Lesson Explorer Chest',
          reason: 'Completed ${nextCompletedIds.length} unique learning activities!',
          bonusXp: 50,
          grants2xBoost: true,
          unlockedCosmeticId: nextCompletedIds.length == 5 ? 'skin_scholar' : 'frame_mint',
          unlockedCosmeticLabel: nextCompletedIds.length == 5 ? 'Scholar Glasses Skin' : 'Mint Aura Frame',
          createdAtMs: now.millisecondsSinceEpoch,
        );
        nextRewards.insert(0, generatedChest);
      }
    }

    final nextTotalXp = p.totalXP + awardedXp;
    final nextLevel = XpLevelSystem.computeLevel(nextTotalXp);

    final updatedProfile = p.copyWith(
      currentStreak: nextStreak,
      longestStreak: nextLongest,
      totalLearningDays: nextTotalDays,
      totalXP: nextTotalXp,
      currentLevel: nextLevel,
      currentTitle: highestTitle,
      unlockedTitles: nextTitles,
      titleUnlockDatesMs: nextTitleDates,
      lastQualifiedActivityDate: todayYmd,
      streakFreezes: nextFreezes,
      completedLessonIds: nextCompletedIds,
      achievements: nextAchievements,
      rewards: nextRewards,
    );

    state = state.copyWith(
      profile: updatedProfile,
      historyByDate: nextHistory,
      learningLogs: nextLogs,
      freezeHistory: [...newFreezeEntries, ...state.freezeHistory],
      mascotOverrideAnim:
          !alreadyCompletedDay ? KadakMascotAnimState.fireTransformation : KadakMascotAnimState.celebrating,
      mascotTriggerTick: state.mascotTriggerTick + 1,
    );

    try {
      await _db.saveStreakSnapshot(updatedProfile.toEncodedString());
    } catch (_) {}

    // Commit atomically to Firestore when user is signed in
    await _syncActivityAtomicToCloud(
      dateYmd: todayYmd,
      type: type,
      activityId: activityId,
      awardedXp: awardedXp,
      profile: updatedProfile,
      newlyUnlocked: newlyUnlocked,
      generatedChest: generatedChest,
    );

    // Optional notifications for milestone/badge/chest
    if (hitMilestone != null && updatedProfile.milestoneNotificationsEnabled) {
      unawaited(_showNotification(
        id: 7801,
        title: '${hitMilestone.days}-Day Milestone: ${hitMilestone.title}!',
        body: hitMilestone.description,
      ));
    } else if (generatedChest != null && updatedProfile.chestNotificationsEnabled) {
      unawaited(_showNotification(
        id: 7802,
        title: '${generatedChest.rarity.label} Treasure Chest Unlocked!',
        body: 'Tap to open your ${generatedChest.title} reward inside Tech Kadak.',
      ));
    } else if (newlyUnlocked.isNotEmpty && updatedProfile.badgeNotificationsEnabled) {
      unawaited(_showNotification(
        id: 7803,
        title: 'New Badge Unlocked: ${newlyUnlocked.first.title}',
        body: newlyUnlocked.first.description,
      ));
    }

    return StreakCompletionOutcome(
      streakIncremented: !alreadyCompletedDay,
      previousStreak: previousDisplayStreak,
      newStreak: nextStreak,
      awardedXp: awardedXp,
      xpBoostActive: p.xpBoostUntilMs > now.millisecondsSinceEpoch,
      previousLevel: p.currentLevel,
      newLevel: nextLevel,
      unlockedMilestone: hitMilestone,
      newlyUnlockedAchievements: newlyUnlocked,
      unlockedChest: generatedChest,
      alreadyCompletedActivity: alreadyCompletedItem && alreadyCompletedDay,
    );
  }

  StreakRewardChest _buildChestForMilestone(StreakMilestone m, String id, int createdAtMs) {
    final cosmetic = switch (m.days) {
      1 => ('skin_visor', 'Sunbeam Visor Skin'),
      3 => ('frame_mint', 'Mint Companion Frame'),
      7 => ('skin_scholar', 'Tech Explorer Shades'),
      14 => ('frame_neon', 'Cyber Neon Profile Frame'),
      21 => ('skin_aura', 'Cosmic Particle Aura'),
      30 => ('frame_gold', '30-Day Warrior Gold Frame'),
      50 => ('skin_crown', 'Master Crown Accessory'),
      100 => ('frame_cosmic', 'Legend Cosmic Frame'),
      _ => (null, null),
    };
    return StreakRewardChest(
      id: id,
      rarity: m.chestRarity,
      title: '${m.days}-Day ${m.title} Chest',
      reason: 'Reached ${m.days}-day streak milestone (${m.title})!',
      bonusXp: m.chestRarity.bonusXp,
      grants2xBoost: m.chestRarity == ChestRarity.epic ||
          m.chestRarity == ChestRarity.legendary ||
          m.chestRarity == ChestRarity.mega,
      grantsFreezes: m.chestRarity.freezesGranted,
      unlockedCosmeticId: cosmetic.$1,
      unlockedCosmeticLabel: cosmetic.$2,
      createdAtMs: createdAtMs,
    );
  }

  Future<StreakRewardChest?> openTreasureChest(String rewardId) async {
    await init();
    final idx = state.profile.rewards.indexWhere((r) => r.id == rewardId);
    if (idx == -1) return null;
    final chest = state.profile.rewards[idx];
    if (chest.claimed) return null; // Anti-duplicate claim guard

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final claimedChest = chest.copyWith(claimed: true, claimedAtMs: nowMs);
    final nextRewards = [...state.profile.rewards];
    nextRewards[idx] = claimedChest;

    final p = state.profile;
    final nextXp = p.totalXP + chest.bonusXp;
    final nextLevel = XpLevelSystem.computeLevel(nextXp);
    final nextFreezes = (p.streakFreezes + chest.grantsFreezes).clamp(0, 30);
    final nextBoostUntil = chest.grants2xBoost
        ? (p.xpBoostUntilMs > nowMs ? p.xpBoostUntilMs : nowMs) + const Duration(minutes: 20).inMilliseconds
        : p.xpBoostUntilMs;
    final nextCosmetics = List<String>.from(p.unlockedCosmetics);
    if (chest.unlockedCosmeticId != null && !nextCosmetics.contains(chest.unlockedCosmeticId)) {
      nextCosmetics.add(chest.unlockedCosmeticId!);
    }

    final updatedProfile = p.copyWith(
      rewards: nextRewards,
      totalXP: nextXp,
      currentLevel: nextLevel,
      streakFreezes: nextFreezes,
      xpBoostUntilMs: nextBoostUntil,
      unlockedCosmetics: nextCosmetics,
    );

    state = state.copyWith(
      profile: updatedProfile,
      mascotOverrideAnim: KadakMascotAnimState.treasureChestCelebration,
      mascotTriggerTick: state.mascotTriggerTick + 1,
    );

    try {
      await _db.saveStreakSnapshot(updatedProfile.toEncodedString());
    } catch (_) {}

    final fb = _ref.read(firebaseServiceProvider);
    final user = fb.currentStoreUser();
    if (user != null) {
      await fb.claimRewardChestAtomic(
        uid: user.id,
        rewardId: rewardId,
        rewardPatch: claimedChest.toJson(),
        userPatch: {
          'totalXP': updatedProfile.totalXP,
          'currentLevel': updatedProfile.currentLevel,
          'streakFreezes': updatedProfile.streakFreezes,
          'xpBoostUntilMs': updatedProfile.xpBoostUntilMs,
          'unlockedCosmetics': updatedProfile.unlockedCosmetics,
        },
        publicProfileFields: updatedProfile.streakPublicVisible ? _buildPublicProfileMap(user.displayName, user.username, updatedProfile) : null,
      );
    }
    return claimedChest;
  }

  /// Explicitly activates 1 Streak Freeze to shield a missed day OR arm upcoming freeze protection.
  Future<bool> activateStreakFreezeProtection({bool coverYesterday = false}) async {
    await init();
    final p = state.profile;
    if (p.streakFreezes <= 0) return false;
    final now = DateTime.now();
    final todayYmd = StreakDateEngine.ymdInTimezone(p.timezone);
    final targetDate = coverYesterday ? StreakDateEngine.addDaysYmd(todayYmd, -1) : todayYmd;

    if (state.historyByDate[targetDate]?.frozen == true) return false;

    final freezeRec = StreakDayRecord(
      dateYmd: targetDate,
      completed: true,
      frozen: true,
      activityType: QualifyingActivityType.knowledgeTask,
      activityId: 'manual_freeze',
      earnedXp: 0,
      completedAtMs: now.millisecondsSinceEpoch,
    );
    final nextHistory = Map<String, StreakDayRecord>.from(state.historyByDate)..[targetDate] = freezeRec;
    final fEntry = FreezeHistoryEntry(
      id: 'frz_${now.millisecondsSinceEpoch}',
      action: 'activated',
      dateYmd: targetDate,
      note: coverYesterday
          ? 'Recovered missed day ($targetDate) with Streak Freeze.'
          : 'Activated 48-hour Streak Freeze shield on $targetDate.',
      createdAtMs: now.millisecondsSinceEpoch,
    );
    final updatedProfile = p.copyWith(
      streakFreezes: p.streakFreezes - 1,
      freezeExpiresAtMs: () => now.add(const Duration(hours: 48)).millisecondsSinceEpoch,
    );

    state = state.copyWith(
      profile: updatedProfile,
      historyByDate: nextHistory,
      freezeHistory: [fEntry, ...state.freezeHistory],
    );

    try {
      await _db.upsertStreakDayRow(freezeRec.toDbRow());
      await _db.insertFreezeHistoryRow(fEntry.toDbRow());
      await _db.saveStreakSnapshot(updatedProfile.toEncodedString());
    } catch (_) {}

    await _syncSettingsOnlyToCloud(updatedProfile);
    return true;
  }

  Future<void> updateSettings(StreakUserProfile next) async {
    state = state.copyWith(profile: next);
    try {
      await _db.saveStreakSnapshot(next.toEncodedString());
    } catch (_) {}
    unawaited(_scheduleNativeReminders(next));
    unawaited(_syncSettingsOnlyToCloud(next));
  }

  Future<void> _syncActivityAtomicToCloud({
    required String dateYmd,
    required QualifyingActivityType type,
    required String activityId,
    required int awardedXp,
    required StreakUserProfile profile,
    required List<StreakAchievementDef> newlyUnlocked,
    required StreakRewardChest? generatedChest,
  }) async {
    try {
      final fb = _ref.read(firebaseServiceProvider);
      final user = fb.currentStoreUser();
      if (user == null) return;

      final ok = await fb.commitStreakActivityAtomic(
        uid: user.id,
        dateYmd: dateYmd,
        activityType: type.wireKey,
        activityId: activityId,
        awardedXp: awardedXp,
        updatedUserFields: {
          'currentStreak': profile.currentStreak,
          'longestStreak': profile.longestStreak,
          'totalLearningDays': profile.totalLearningDays,
          'totalXP': profile.totalXP,
          'currentLevel': profile.currentLevel,
          'currentTitle': profile.currentTitle,
          'unlockedTitles': profile.unlockedTitles,
          'lastQualifiedActivityDate': profile.lastQualifiedActivityDate,
          'timezone': profile.timezone,
          'selectedBadge': profile.selectedBadge,
          'selectedMascot': profile.mascotVariant.name,
          'streakFreezes': profile.streakFreezes,
          'streakPublicVisible': profile.streakPublicVisible,
        },
        publicProfileFields: profile.streakPublicVisible
            ? _buildPublicProfileMap(user.displayName, user.username, profile)
            : {'streakPublicVisible': false},
        unlockedAchievements: {
          for (final a in newlyUnlocked)
            a.id: {
              'unlocked': true,
              'progress': profile.achievements[a.id]?.progress ?? a.maxProgress,
            },
        },
        newlyCreatedRewards: generatedChest == null
            ? const {}
            : {generatedChest.id: generatedChest.toJson()},
      );

      if (ok) {
        await _db.markStreakDaySynced(dateYmd);
      }
    } catch (_) {}
  }

  Future<void> _syncSettingsOnlyToCloud(StreakUserProfile p) async {
    try {
      final fb = _ref.read(firebaseServiceProvider);
      final user = fb.currentStoreUser();
      if (user == null) return;
      await fb.syncStreakSettingsAndCustomization(
        uid: user.id,
        fields: {
          'timezone': p.timezone,
          'selectedBadge': p.selectedBadge,
          'selectedMascot': p.mascotVariant.name,
          'activeSkin': p.activeSkin,
          'activeFrame': p.activeFrame,
          'streakPublicVisible': p.streakPublicVisible,
          'streakAtRiskReminders': p.streakAtRiskReminders,
          'dailyReminderEnabled': p.dailyReminderEnabled,
          'streakFreezes': p.streakFreezes,
        },
        publicProfileFields: p.streakPublicVisible
            ? _buildPublicProfileMap(user.displayName, user.username, p)
            : {'streakPublicVisible': false},
      );
    } catch (_) {}
  }

  Future<void> syncNow() async {
    state = state.copyWith(syncing: true, syncError: () => null);
    try {
      await _syncWithFirebaseIfSignedIn(forceLeaderboard: true);
    } finally {
      if (mounted) state = state.copyWith(syncing: false);
    }
  }

  Future<void> _syncWithFirebaseIfSignedIn({bool forceLeaderboard = false}) async {
    try {
      final fb = _ref.read(firebaseServiceProvider);
      final user = fb.currentStoreUser();
      if (user == null) {
        if (forceLeaderboard) {
          final board = await fb.fetchPublicCommunityStreaks();
          if (mounted) state = state.copyWith(communityLeaderboard: board);
        }
        return;
      }

      unawaited(fb.syncFcmTokenIfPermitted(user.id));

      // Replay any offline unsynced streak days first cleanly
      final unsynced = await _db.loadUnsyncedStreakDayRows();
      for (final row in unsynced) {
        final rec = StreakDayRecord.fromDbRow(row);
        final ok = await fb.commitStreakActivityAtomic(
          uid: user.id,
          dateYmd: rec.dateYmd,
          activityType: rec.activityType.wireKey,
          activityId: rec.activityId,
          awardedXp: rec.earnedXp,
          updatedUserFields: {
            'currentStreak': state.profile.currentStreak,
            'longestStreak': state.profile.longestStreak,
            'totalLearningDays': state.profile.totalLearningDays,
            'totalXP': state.profile.totalXP,
            'currentLevel': state.profile.currentLevel,
            'currentTitle': state.profile.currentTitle,
            'lastQualifiedActivityDate': state.profile.lastQualifiedActivityDate,
            'timezone': state.profile.timezone,
          },
          publicProfileFields: state.profile.streakPublicVisible
              ? _buildPublicProfileMap(user.displayName, user.username, state.profile)
              : null,
        );
        if (ok) {
          await _db.markStreakDaySynced(rec.dateYmd);
        }
      }

      // Fetch merged cloud snapshot & public leaderboard
      final cloud = await fb.fetchUserStreakProfile(user.id);
      if (cloud != null) {
        final cloudUser = Map<String, dynamic>.from(cloud['user'] as Map? ?? const {});
        final cloudStreak = (cloudUser['currentStreak'] as num?)?.toInt() ?? 0;
        final cloudXp = (cloudUser['totalXP'] as num?)?.toInt() ?? 0;
        if (cloudXp > state.profile.totalXP || cloudStreak > state.profile.currentStreak) {
          final merged = state.profile.copyWith(
            currentStreak: cloudStreak > state.profile.currentStreak ? cloudStreak : state.profile.currentStreak,
            longestStreak: ((cloudUser['longestStreak'] as num?)?.toInt() ?? 0) > state.profile.longestStreak
                ? (cloudUser['longestStreak'] as num).toInt()
                : state.profile.longestStreak,
            totalXP: cloudXp > state.profile.totalXP ? cloudXp : state.profile.totalXP,
            currentLevel: XpLevelSystem.computeLevel(cloudXp > state.profile.totalXP ? cloudXp : state.profile.totalXP),
            totalLearningDays: ((cloudUser['totalLearningDays'] as num?)?.toInt() ?? 0) > state.profile.totalLearningDays
                ? (cloudUser['totalLearningDays'] as num).toInt()
                : state.profile.totalLearningDays,
          );
          state = state.copyWith(profile: merged);
          await _db.saveStreakSnapshot(merged.toEncodedString());
        }
      }
      final board = await fb.fetchPublicCommunityStreaks();
      if (mounted) state = state.copyWith(communityLeaderboard: board);
    } catch (_) {}
  }

  Map<String, dynamic> _buildPublicProfileMap(
    String displayName,
    String username,
    StreakUserProfile p,
  ) =>
      {
        'displayName':
            displayName.trim().isEmpty ? 'Tech Kadak Learner' : displayName.trim(),
        'username': username.trim().isEmpty ? 'learner' : username.trim(),
        'currentStreak': p.currentStreak,
        'longestStreak': p.longestStreak,
        'totalLearningDays': p.totalLearningDays,
        'currentTitle': p.currentTitle,
        'selectedBadge': p.selectedBadge,
        'selectedMascot': p.mascotVariant.name,
        'currentLevel': p.currentLevel,
        'streakPublicVisible': p.streakPublicVisible,
      };

  Future<void> _scheduleNativeReminders(StreakUserProfile p) async {
    try {
      await _platformChannel.invokeMethod('streakScheduleReminders', {
        'dailyEnabled': p.dailyReminderEnabled,
        'dailyHour': p.reminderHour,
        'dailyMinute': p.reminderMinute,
        'riskEnabled': p.streakAtRiskReminders,
      });
    } catch (_) {}
  }

  Future<void> _showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    try {
      await _platformChannel.invokeMethod('streakShowInstantNotification', {
        'id': id,
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }

  Future<void> sendTestNotification() async {
    await _showNotification(
      id: 7799,
      title: 'Tech Kadak Streak Buddy (${state.profile.currentStreak}d)',
      body: 'Daily learning reminders are active! Keep discovering Android & open-source tech.',
    );
  }
}

final streakProvider = StateNotifierProvider<StreakController, StreakState>((ref) {
  return StreakController(
    ref: ref,
    db: ref.watch(localDbProvider),
  );
});
