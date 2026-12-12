import 'dart:convert';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

enum KadakMascotVariant {
  greenDefault('Green Mint', 'Default Companion', Color(0xFF8EF5AE), Color(0xFF2CC56F), Color(0xFF137A42)),
  yellowAchievement('Sunny Gold', 'Achievement Spark', Color(0xFFFFF08A), Color(0xFFF5B700), Color(0xFFB4690E)),
  purplePremium('Cosmic Grape', 'Master Glow', Color(0xFFE5C4FF), Color(0xFF8B5CF6), Color(0xFF4C1D95)),
  blueLearning('Sky Azure', 'Deep Focus', Color(0xFFA7D8FF), Color(0xFF2563EB), Color(0xFF1E3A8A)),
  orangeFireStreak('Blaze Coral', 'Fire Streak', Color(0xFFFFC58A), Color(0xFFFF7A00), Color(0xFFC2410C)),
  pinkCelebration('Blossom Berry', 'Celebration Pop', Color(0xFFFFB5DA), Color(0xFFEC4899), Color(0xFF9D174D));

  final String label;
  final String subtitle;
  final Color highlightColor;
  final Color midColor;
  final Color shadowColor;

  const KadakMascotVariant(
    this.label,
    this.subtitle,
    this.highlightColor,
    this.midColor,
    this.shadowColor,
  );
}

enum KadakMascotAnimState {
  idleBreathing('Idle Breathing'),
  blinkingEyes('Blinking'),
  happyBouncing('Happy Bounce'),
  excitedJumping('Excited Jump'),
  thinking('Thinking'),
  curious('Curious'),
  dancing('Dancing'),
  running('Running'),
  celebrating('Celebrating'),
  sleeping('Sleeping'),
  sad('Sad'),
  surprised('Surprised'),
  fireTransformation('Fire Form'),
  victory('Victory'),
  treasureChestCelebration('Treasure Joy');

  final String label;
  const KadakMascotAnimState(this.label);
}

enum QualifyingActivityType {
  lesson('lesson', 'Daily Tech Lesson', 40),
  tip('tip', 'Android Tip', 25),
  appGuide('appGuide', 'Featured App Guide', 30),
  quiz('quiz', 'Daily Tech Quiz', 50),
  aiChallenge('aiChallenge', 'AI Learning Challenge', 45),
  tutorial('tutorial', 'Practical Tutorial', 45),
  knowledgeTask('knowledgeTask', 'Knowledge Task', 35);

  final String wireKey;
  final String label;
  final int baseXp;

  const QualifyingActivityType(this.wireKey, this.label, this.baseXp);

  static QualifyingActivityType fromWire(String raw) {
    return QualifyingActivityType.values.firstWhere(
      (e) => e.wireKey == raw || e.name == raw,
      orElse: () => QualifyingActivityType.lesson,
    );
  }
}

enum DailyLearningCategory {
  androidTips('Android Tips & Tricks', Icons.phone_android_rounded, Color(0xFF2CC56F)),
  newApps('New Android Apps', Icons.new_releases_rounded, Color(0xFF0EA5E9)),
  openSource('Open-Source Apps', Icons.code_rounded, Color(0xFF10B981)),
  aiTools('AI Tools', Icons.auto_fix_high_rounded, Color(0xFF8B5CF6)),
  aiTech('AI Technology', Icons.memory_rounded, Color(0xFFA855F7)),
  smartphone('Smartphone Features', Icons.devices_rounded, Color(0xFF3B82F6)),
  productivity('Productivity', Icons.bolt_rounded, Color(0xFFF59E0B)),
  github('GitHub Projects', Icons.hub_rounded, Color(0xFF14B8A6)),
  cybersecurity('Cybersecurity', Icons.shield_rounded, Color(0xFFEF4444)),
  techNews('Technology Trends', Icons.newspaper_rounded, Color(0xFF6366F1)),
  usefulSoftware('Useful Software', Icons.widgets_rounded, Color(0xFFEC4899)),
  hiddenAndroid('Hidden Android Features', Icons.visibility_rounded, Color(0xFFFF7A00));

  final String label;
  final IconData icon;
  final Color color;

  const DailyLearningCategory(this.label, this.icon, this.color);
}

enum ChestRarity {
  common('Common', Color(0xFF38BDF8), 25, 0),
  rare('Rare', Color(0xFF22C55E), 50, 0),
  epic('Epic', Color(0xFFA855F7), 75, 0),
  legendary('Legendary', Color(0xFFF59E0B), 100, 1),
  mega('MEGA', Color(0xFFFF6D00), 150, 1);

  final String label;
  final Color color;
  final int bonusXp;
  final int freezesGranted;

  const ChestRarity(this.label, this.color, this.bonusXp, this.freezesGranted);

  static ChestRarity fromName(String raw) => ChestRarity.values.firstWhere(
        (r) => r.name.toLowerCase() == raw.toLowerCase(),
        orElse: () => ChestRarity.common,
      );
}

enum BadgeRarity {
  common('Common', Color(0xFF38BDF8)),
  rare('Rare', Color(0xFF22C55E)),
  epic('Epic', Color(0xFFA855F7)),
  legendary('Legendary', Color(0xFFF59E0B));

  final String label;
  final Color color;
  const BadgeRarity(this.label, this.color);
}

enum StreakLanguageMode {
  english('English'),
  hinglish('Hinglish');

  final String label;
  const StreakLanguageMode(this.label);
}

class StreakMilestone {
  final int days;
  final String title;
  final String badgeId;
  final String description;
  final KadakMascotVariant mascotVariant;
  final Color accentColor;
  final ChestRarity chestRarity;

  const StreakMilestone({
    required this.days,
    required this.title,
    required this.badgeId,
    required this.description,
    required this.mascotVariant,
    required this.accentColor,
    required this.chestRarity,
  });

  static const all = <StreakMilestone>[
    StreakMilestone(
      days: 1,
      title: 'Beginner',
      badgeId: 'first_step',
      description: 'Completed your very first qualifying daily learning activity!',
      mascotVariant: KadakMascotVariant.greenDefault,
      accentColor: Color(0xFF2CC56F),
      chestRarity: ChestRarity.common,
    ),
    StreakMilestone(
      days: 3,
      title: 'Curious Mind',
      badgeId: 'three_day_starter',
      description: 'Maintained a 3-day daily learning habit without missing.',
      mascotVariant: KadakMascotVariant.blueLearning,
      accentColor: Color(0xFF2563EB),
      chestRarity: ChestRarity.common,
    ),
    StreakMilestone(
      days: 7,
      title: 'Tech Explorer',
      badgeId: 'seven_day_warrior',
      description: 'Completed an entire 7-day learning streak & earned your first Rare Chest.',
      mascotVariant: KadakMascotVariant.yellowAchievement,
      accentColor: Color(0xFFF5B700),
      chestRarity: ChestRarity.rare,
    ),
    StreakMilestone(
      days: 14,
      title: 'Digital Learner',
      badgeId: 'two_week_champion',
      description: 'Two full weeks of consistent Android & open-source mastery.',
      mascotVariant: KadakMascotVariant.blueLearning,
      accentColor: Color(0xFF0EA5E9),
      chestRarity: ChestRarity.rare,
    ),
    StreakMilestone(
      days: 21,
      title: 'Knowledge Seeker',
      badgeId: 'perfect_week',
      description: '21 days turns learning into a superpower habit!',
      mascotVariant: KadakMascotVariant.purplePremium,
      accentColor: Color(0xFF8B5CF6),
      chestRarity: ChestRarity.epic,
    ),
    StreakMilestone(
      days: 30,
      title: 'Tech Warrior',
      badgeId: 'monthly_master',
      description: 'A legendary 30-day unbroken streak with Mega celebration unlock!',
      mascotVariant: KadakMascotVariant.orangeFireStreak,
      accentColor: Color(0xFFFF7A00),
      chestRarity: ChestRarity.epic,
    ),
    StreakMilestone(
      days: 50,
      title: 'Tech Master',
      badgeId: 'learning_champion',
      description: 'Fifty straight days mastering Android, GitHub, AI, and security.',
      mascotVariant: KadakMascotVariant.purplePremium,
      accentColor: Color(0xFF7C3AED),
      chestRarity: ChestRarity.epic,
    ),
    StreakMilestone(
      days: 75,
      title: 'Innovation Expert',
      badgeId: 'android_expert',
      description: '75 days of sharp technical curiosity and hands-on tutorials.',
      mascotVariant: KadakMascotVariant.pinkCelebration,
      accentColor: Color(0xFFEC4899),
      chestRarity: ChestRarity.legendary,
    ),
    StreakMilestone(
      days: 100,
      title: 'Tech Legend',
      badgeId: 'hundred_day_legend',
      description: 'Joined the 100-Day Hall of Fame in Tech Kadak!',
      mascotVariant: KadakMascotVariant.yellowAchievement,
      accentColor: Color(0xFFF59E0B),
      chestRarity: ChestRarity.legendary,
    ),
    StreakMilestone(
      days: 180,
      title: 'Elite Innovator',
      badgeId: 'perfect_month',
      description: 'Half a year of unstoppable daily growth and open-source exploration.',
      mascotVariant: KadakMascotVariant.purplePremium,
      accentColor: Color(0xFF9333EA),
      chestRarity: ChestRarity.mega,
    ),
    StreakMilestone(
      days: 365,
      title: 'Ultimate Tech Legend',
      badgeId: 'ultimate_tech_legend',
      description: '365 consecutive days! The pinnacle of Tech Kadak discipline.',
      mascotVariant: KadakMascotVariant.orangeFireStreak,
      accentColor: Color(0xFFFF6D00),
      chestRarity: ChestRarity.mega,
    ),
  ];

  static StreakMilestone currentMilestoneForTitles(List<String> unlockedTitles, int streak) {
    StreakMilestone best = all.first;
    for (final m in all) {
      if (unlockedTitles.contains(m.title) || streak >= m.days) {
        best = m;
      }
    }
    return best;
  }
}

class StreakAchievementDef {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final BadgeRarity rarity;
  final int maxProgress;
  final String categoryLabel;

  const StreakAchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.rarity,
    required this.maxProgress,
    required this.categoryLabel,
  });

  static const all = <StreakAchievementDef>[
    StreakAchievementDef(
      id: 'first_step',
      title: 'First Step',
      description: 'Complete your first daily learning activity.',
      icon: Icons.eco_rounded,
      rarity: BadgeRarity.common,
      maxProgress: 1,
      categoryLabel: 'Streak',
    ),
    StreakAchievementDef(
      id: 'three_day_starter',
      title: 'Three-Day Starter',
      description: 'Maintain a 3-day consecutive streak.',
      icon: Icons.bolt_rounded,
      rarity: BadgeRarity.common,
      maxProgress: 3,
      categoryLabel: 'Streak',
    ),
    StreakAchievementDef(
      id: 'seven_day_warrior',
      title: 'Seven-Day Warrior',
      description: 'Keep your streak alive for 7 straight days.',
      icon: Icons.local_fire_department_rounded,
      rarity: BadgeRarity.rare,
      maxProgress: 7,
      categoryLabel: 'Streak',
    ),
    StreakAchievementDef(
      id: 'two_week_champion',
      title: 'Two-Week Champion',
      description: 'Reach a 14-day unbroken learning streak.',
      icon: Icons.military_tech_rounded,
      rarity: BadgeRarity.rare,
      maxProgress: 14,
      categoryLabel: 'Streak',
    ),
    StreakAchievementDef(
      id: 'monthly_master',
      title: 'Monthly Master',
      description: 'Achieve a 30-day Tech Warrior streak.',
      icon: Icons.workspace_premium_rounded,
      rarity: BadgeRarity.epic,
      maxProgress: 30,
      categoryLabel: 'Streak',
    ),
    StreakAchievementDef(
      id: 'hundred_day_legend',
      title: '100-Day Legend',
      description: 'Reach 100 consecutive days of daily learning.',
      icon: Icons.emoji_events_rounded,
      rarity: BadgeRarity.legendary,
      maxProgress: 100,
      categoryLabel: 'Streak',
    ),
    StreakAchievementDef(
      id: 'perfect_week',
      title: 'Perfect Week',
      description: 'Complete all 7 days of a calendar week.',
      icon: Icons.calendar_view_week_rounded,
      rarity: BadgeRarity.rare,
      maxProgress: 7,
      categoryLabel: 'Calendar',
    ),
    StreakAchievementDef(
      id: 'perfect_month',
      title: 'Perfect Month',
      description: 'Complete 30 total learning days in a month.',
      icon: Icons.calendar_month_rounded,
      rarity: BadgeRarity.legendary,
      maxProgress: 30,
      categoryLabel: 'Calendar',
    ),
    StreakAchievementDef(
      id: 'learning_champion',
      title: 'Learning Champion',
      description: 'Complete 15 different tech lessons & guides.',
      icon: Icons.menu_book_rounded,
      rarity: BadgeRarity.epic,
      maxProgress: 15,
      categoryLabel: 'Learning',
    ),
    StreakAchievementDef(
      id: 'quiz_master',
      title: 'Quiz Master',
      description: 'Pass 5 daily technology quizzes with high accuracy.',
      icon: Icons.quiz_rounded,
      rarity: BadgeRarity.rare,
      maxProgress: 5,
      categoryLabel: 'Quizzes',
    ),
    StreakAchievementDef(
      id: 'app_explorer',
      title: 'App Explorer',
      description: 'Study 5 featured open-source Android app deep guides.',
      icon: Icons.explore_rounded,
      rarity: BadgeRarity.common,
      maxProgress: 5,
      categoryLabel: 'Apps',
    ),
    StreakAchievementDef(
      id: 'android_expert',
      title: 'Android Expert',
      description: 'Complete 5 Android & Hidden Features lessons.',
      icon: Icons.android_rounded,
      rarity: BadgeRarity.epic,
      maxProgress: 5,
      categoryLabel: 'Android',
    ),
    StreakAchievementDef(
      id: 'oss_enthusiast',
      title: 'Open Source Enthusiast',
      description: 'Complete 5 Open-Source or GitHub Project lessons.',
      icon: Icons.code_rounded,
      rarity: BadgeRarity.rare,
      maxProgress: 5,
      categoryLabel: 'Open Source',
    ),
    StreakAchievementDef(
      id: 'early_bird',
      title: 'Early Bird',
      description: 'Complete a qualifying lesson before 9:00 AM local time.',
      icon: Icons.wb_sunny_rounded,
      rarity: BadgeRarity.rare,
      maxProgress: 1,
      categoryLabel: 'Habit',
    ),
    StreakAchievementDef(
      id: 'night_learner',
      title: 'Night Learner',
      description: 'Complete a qualifying learning session after 9:00 PM.',
      icon: Icons.nights_stay_rounded,
      rarity: BadgeRarity.rare,
      maxProgress: 1,
      categoryLabel: 'Habit',
    ),
    StreakAchievementDef(
      id: 'ultimate_tech_legend',
      title: 'Ultimate 365',
      description: 'Reach a full 365-day streak milestone.',
      icon: Icons.auto_awesome_rounded,
      rarity: BadgeRarity.legendary,
      maxProgress: 365,
      categoryLabel: 'Streak',
    ),
  ];
}

class StreakAchievementProgress {
  final String id;
  final bool unlocked;
  final int progress;
  final int? unlockedAtMs;

  const StreakAchievementProgress({
    required this.id,
    this.unlocked = false,
    this.progress = 0,
    this.unlockedAtMs,
  });

  factory StreakAchievementProgress.fromJson(String id, Map<String, dynamic> j) => StreakAchievementProgress(
        id: id,
        unlocked: j['unlocked'] == true,
        progress: (j['progress'] as num?)?.toInt() ?? 0,
        unlockedAtMs: (j['unlockedAtMs'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'unlocked': unlocked,
        'progress': progress,
        'unlockedAtMs': unlockedAtMs,
      };
}

class StreakRewardChest {
  final String id;
  final ChestRarity rarity;
  final String title;
  final String reason;
  final bool claimed;
  final int bonusXp;
  final bool grants2xBoost;
  final int grantsFreezes;
  final String? unlockedCosmeticId;
  final String? unlockedCosmeticLabel;
  final int createdAtMs;
  final int? claimedAtMs;

  const StreakRewardChest({
    required this.id,
    required this.rarity,
    required this.title,
    required this.reason,
    this.claimed = false,
    required this.bonusXp,
    this.grants2xBoost = false,
    this.grantsFreezes = 0,
    this.unlockedCosmeticId,
    this.unlockedCosmeticLabel,
    required this.createdAtMs,
    this.claimedAtMs,
  });

  StreakRewardChest copyWith({
    bool? claimed,
    int? claimedAtMs,
  }) =>
      StreakRewardChest(
        id: id,
        rarity: rarity,
        title: title,
        reason: reason,
        claimed: claimed ?? this.claimed,
        bonusXp: bonusXp,
        grants2xBoost: grants2xBoost,
        grantsFreezes: grantsFreezes,
        unlockedCosmeticId: unlockedCosmeticId,
        unlockedCosmeticLabel: unlockedCosmeticLabel,
        createdAtMs: createdAtMs,
        claimedAtMs: claimedAtMs ?? this.claimedAtMs,
      );

  factory StreakRewardChest.fromJson(String id, Map<String, dynamic> j) => StreakRewardChest(
        id: id,
        rarity: ChestRarity.fromName(j['rarity']?.toString() ?? j['chestRarity']?.toString() ?? 'common'),
        title: j['title']?.toString() ?? 'Streak Reward Chest',
        reason: j['reason']?.toString() ?? 'Milestone Achievement',
        claimed: j['claimed'] == true,
        bonusXp: (j['bonusXp'] as num?)?.toInt() ?? 25,
        grants2xBoost: j['grants2xBoost'] == true,
        grantsFreezes: (j['grantsFreezes'] as num?)?.toInt() ?? 0,
        unlockedCosmeticId: j['unlockedCosmeticId']?.toString(),
        unlockedCosmeticLabel: j['unlockedCosmeticLabel']?.toString(),
        createdAtMs: (j['createdAtMs'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
        claimedAtMs: (j['claimedAtMs'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'rarity': rarity.name,
        'chestRarity': rarity.name,
        'title': title,
        'reason': reason,
        'claimed': claimed,
        'bonusXp': bonusXp,
        'grants2xBoost': grants2xBoost,
        'grantsFreezes': grantsFreezes,
        'unlockedCosmeticId': unlockedCosmeticId,
        'unlockedCosmeticLabel': unlockedCosmeticLabel,
        'createdAtMs': createdAtMs,
        'claimedAtMs': claimedAtMs,
      };
}

class StreakDayRecord {
  final String dateYmd;
  final bool completed;
  final bool frozen;
  final QualifyingActivityType activityType;
  final String activityId;
  final int earnedXp;
  final int completedAtMs;
  final bool synced;

  const StreakDayRecord({
    required this.dateYmd,
    this.completed = true,
    this.frozen = false,
    required this.activityType,
    this.activityId = '',
    this.earnedXp = 0,
    required this.completedAtMs,
    this.synced = false,
  });

  factory StreakDayRecord.fromDbRow(Map<String, dynamic> r) => StreakDayRecord(
        dateYmd: r['date_ymd']?.toString() ?? '',
        completed: (r['completed'] as num?)?.toInt() != 0,
        frozen: (r['frozen'] as num?)?.toInt() == 1,
        activityType: QualifyingActivityType.fromWire(r['activity_type']?.toString() ?? 'lesson'),
        activityId: r['activity_id']?.toString() ?? '',
        earnedXp: (r['earned_xp'] as num?)?.toInt() ?? 0,
        completedAtMs: (r['completed_at'] as num?)?.toInt() ?? 0,
        synced: (r['synced'] as num?)?.toInt() == 1,
      );

  Map<String, dynamic> toDbRow() => {
        'date_ymd': dateYmd,
        'completed': completed ? 1 : 0,
        'frozen': frozen ? 1 : 0,
        'activity_type': activityType.wireKey,
        'activity_id': activityId,
        'earned_xp': earnedXp,
        'completed_at': completedAtMs,
        'synced': synced ? 1 : 0,
      };
}

class LearningLogEntry {
  final String id;
  final String activityId;
  final QualifyingActivityType activityType;
  final String title;
  final String category;
  final int earnedXp;
  final int? quizScore;
  final int? quizTotal;
  final String dateYmd;
  final int completedAtMs;

  const LearningLogEntry({
    required this.id,
    required this.activityId,
    required this.activityType,
    required this.title,
    required this.category,
    required this.earnedXp,
    this.quizScore,
    this.quizTotal,
    required this.dateYmd,
    required this.completedAtMs,
  });

  factory LearningLogEntry.fromDbRow(Map<String, dynamic> r) => LearningLogEntry(
        id: r['id']?.toString() ?? '',
        activityId: r['activity_id']?.toString() ?? '',
        activityType: QualifyingActivityType.fromWire(r['activity_type']?.toString() ?? 'lesson'),
        title: r['title']?.toString() ?? '',
        category: r['category']?.toString() ?? '',
        earnedXp: (r['earned_xp'] as num?)?.toInt() ?? 0,
        quizScore: (r['quiz_score'] as num?)?.toInt(),
        quizTotal: (r['quiz_total'] as num?)?.toInt(),
        dateYmd: r['date_ymd']?.toString() ?? '',
        completedAtMs: (r['completed_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'activity_id': activityId,
        'activity_type': activityType.wireKey,
        'title': title,
        'category': category,
        'earned_xp': earnedXp,
        'quiz_score': quizScore,
        'quiz_total': quizTotal,
        'date_ymd': dateYmd,
        'completed_at': completedAtMs,
      };
}

class FreezeHistoryEntry {
  final String id;
  final String action; // activated | granted | expired
  final String dateYmd;
  final String note;
  final int createdAtMs;

  const FreezeHistoryEntry({
    required this.id,
    required this.action,
    required this.dateYmd,
    required this.note,
    required this.createdAtMs,
  });

  factory FreezeHistoryEntry.fromDbRow(Map<String, dynamic> r) => FreezeHistoryEntry(
        id: r['id']?.toString() ?? '',
        action: r['action']?.toString() ?? 'activated',
        dateYmd: r['date_ymd']?.toString() ?? '',
        note: r['note']?.toString() ?? '',
        createdAtMs: (r['created_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'action': action,
        'date_ymd': dateYmd,
        'note': note,
        'created_at': createdAtMs,
      };
}

class QuizQuestion {
  final String questionEn;
  final String questionHi;
  final List<String> optionsEn;
  final List<String> optionsHi;
  final int correctIndex;
  final String explanationEn;
  final String explanationHi;

  const QuizQuestion({
    required this.questionEn,
    required this.questionHi,
    required this.optionsEn,
    required this.optionsHi,
    required this.correctIndex,
    required this.explanationEn,
    required this.explanationHi,
  });
}

class DailyLesson {
  final String id;
  final DailyLearningCategory category;
  final QualifyingActivityType activityType;
  final int readMinutes;
  final String titleEn;
  final String titleHi;
  final String summaryEn;
  final String summaryHi;
  final String takeawayEn;
  final String takeawayHi;
  final List<String> stepsEn;
  final List<String> stepsHi;
  final List<QuizQuestion> quiz;
  final String? relatedAppRepo;

  const DailyLesson({
    required this.id,
    required this.category,
    required this.activityType,
    this.readMinutes = 2,
    required this.titleEn,
    required this.titleHi,
    required this.summaryEn,
    required this.summaryHi,
    required this.takeawayEn,
    required this.takeawayHi,
    this.stepsEn = const [],
    this.stepsHi = const [],
    this.quiz = const [],
    this.relatedAppRepo,
  });
}

class XpLevelSystem {
  static int totalXpForLevel(int level) {
    if (level <= 1) return 0;
    final l = level - 1;
    return (45 * l * (l + 1) / 2).floor();
  }

  static int computeLevel(int totalXp) {
    var lvl = 1;
    while (lvl < 100 && totalXp >= totalXpForLevel(lvl + 1)) {
      lvl++;
    }
    return lvl;
  }

  static double progressWithinLevel(int totalXp) {
    final lvl = computeLevel(totalXp);
    if (lvl >= 100) return 1.0;
    final base = totalXpForLevel(lvl);
    final next = totalXpForLevel(lvl + 1);
    final span = (next - base).clamp(1, 1000000);
    return ((totalXp - base) / span).clamp(0.0, 1.0);
  }

  static String rankLabelForLevel(int level) {
    if (level >= 100) return 'Legend';
    if (level >= 50) return 'Master';
    if (level >= 30) return 'Tech Expert';
    if (level >= 20) return 'Tech Enthusiast';
    if (level >= 10) return 'Learner';
    if (level >= 5) return 'Explorer';
    return 'Beginner';
  }
}

class StreakUserProfile {
  final int currentStreak;
  final int longestStreak;
  final int totalLearningDays;
  final int totalXP;
  final int currentLevel;
  final String currentTitle;
  final List<String> unlockedTitles;
  final Map<String, int> titleUnlockDatesMs;
  final String lastQualifiedActivityDate;
  final String timezone;
  final String selectedBadge;
  final KadakMascotVariant mascotVariant;
  final String activeSkin; // default | visor | crown | aura | scholar
  final String activeFrame; // none | neon | gold | cosmic | mint
  final List<String> unlockedCosmetics;
  final int streakFreezes;
  final int? freezeExpiresAtMs;
  final int xpBoostUntilMs;
  final Set<String> completedLessonIds;
  final Map<String, StreakAchievementProgress> achievements;
  final List<StreakRewardChest> rewards;
  final StreakLanguageMode languageMode;
  final bool streakPublicVisible;
  final bool dailyReminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final bool streakAtRiskReminders;
  final bool milestoneNotificationsEnabled;
  final bool badgeNotificationsEnabled;
  final bool chestNotificationsEnabled;
  final int joinedAtMs;

  const StreakUserProfile({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalLearningDays = 0,
    this.totalXP = 0,
    this.currentLevel = 1,
    this.currentTitle = 'Beginner',
    this.unlockedTitles = const [],
    this.titleUnlockDatesMs = const {},
    this.lastQualifiedActivityDate = '',
    this.timezone = 'Asia/Kolkata',
    this.selectedBadge = 'first_step',
    this.mascotVariant = KadakMascotVariant.greenDefault,
    this.activeSkin = 'default',
    this.activeFrame = 'none',
    this.unlockedCosmetics = const ['skin_default', 'frame_none'],
    this.streakFreezes = 1,
    this.freezeExpiresAtMs,
    this.xpBoostUntilMs = 0,
    this.completedLessonIds = const {},
    this.achievements = const {},
    this.rewards = const [],
    this.languageMode = StreakLanguageMode.english,
    this.streakPublicVisible = true,
    this.dailyReminderEnabled = true,
    this.reminderHour = 19,
    this.reminderMinute = 30,
    this.streakAtRiskReminders = true,
    this.milestoneNotificationsEnabled = true,
    this.badgeNotificationsEnabled = true,
    this.chestNotificationsEnabled = true,
    this.joinedAtMs = 0,
  });

  bool get hasActive2xBoost => xpBoostUntilMs > DateTime.now().millisecondsSinceEpoch;

  int get unclaimedChestCount => rewards.where((r) => !r.claimed).length;

  int get unlockedAchievementCount => achievements.values.where((a) => a.unlocked).length;

  StreakUserProfile copyWith({
    int? currentStreak,
    int? longestStreak,
    int? totalLearningDays,
    int? totalXP,
    int? currentLevel,
    String? currentTitle,
    List<String>? unlockedTitles,
    Map<String, int>? titleUnlockDatesMs,
    String? lastQualifiedActivityDate,
    String? timezone,
    String? selectedBadge,
    KadakMascotVariant? mascotVariant,
    String? activeSkin,
    String? activeFrame,
    List<String>? unlockedCosmetics,
    int? streakFreezes,
    int? Function()? freezeExpiresAtMs,
    int? xpBoostUntilMs,
    Set<String>? completedLessonIds,
    Map<String, StreakAchievementProgress>? achievements,
    List<StreakRewardChest>? rewards,
    StreakLanguageMode? languageMode,
    bool? streakPublicVisible,
    bool? dailyReminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? streakAtRiskReminders,
    bool? milestoneNotificationsEnabled,
    bool? badgeNotificationsEnabled,
    bool? chestNotificationsEnabled,
    int? joinedAtMs,
  }) =>
      StreakUserProfile(
        currentStreak: currentStreak ?? this.currentStreak,
        longestStreak: longestStreak ?? this.longestStreak,
        totalLearningDays: totalLearningDays ?? this.totalLearningDays,
        totalXP: totalXP ?? this.totalXP,
        currentLevel: currentLevel ?? this.currentLevel,
        currentTitle: currentTitle ?? this.currentTitle,
        unlockedTitles: unlockedTitles ?? this.unlockedTitles,
        titleUnlockDatesMs: titleUnlockDatesMs ?? this.titleUnlockDatesMs,
        lastQualifiedActivityDate: lastQualifiedActivityDate ?? this.lastQualifiedActivityDate,
        timezone: timezone ?? this.timezone,
        selectedBadge: selectedBadge ?? this.selectedBadge,
        mascotVariant: mascotVariant ?? this.mascotVariant,
        activeSkin: activeSkin ?? this.activeSkin,
        activeFrame: activeFrame ?? this.activeFrame,
        unlockedCosmetics: unlockedCosmetics ?? this.unlockedCosmetics,
        streakFreezes: streakFreezes ?? this.streakFreezes,
        freezeExpiresAtMs: freezeExpiresAtMs != null ? freezeExpiresAtMs() : this.freezeExpiresAtMs,
        xpBoostUntilMs: xpBoostUntilMs ?? this.xpBoostUntilMs,
        completedLessonIds: completedLessonIds ?? this.completedLessonIds,
        achievements: achievements ?? this.achievements,
        rewards: rewards ?? this.rewards,
        languageMode: languageMode ?? this.languageMode,
        streakPublicVisible: streakPublicVisible ?? this.streakPublicVisible,
        dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
        reminderHour: reminderHour ?? this.reminderHour,
        reminderMinute: reminderMinute ?? this.reminderMinute,
        streakAtRiskReminders: streakAtRiskReminders ?? this.streakAtRiskReminders,
        milestoneNotificationsEnabled:
            milestoneNotificationsEnabled ?? this.milestoneNotificationsEnabled,
        badgeNotificationsEnabled: badgeNotificationsEnabled ?? this.badgeNotificationsEnabled,
        chestNotificationsEnabled: chestNotificationsEnabled ?? this.chestNotificationsEnabled,
        joinedAtMs: joinedAtMs ?? this.joinedAtMs,
      );

  factory StreakUserProfile.fromJson(Map<String, dynamic> j) {
    final rawAchs = (j['achievements'] as Map?) ?? const {};
    final achs = <String, StreakAchievementProgress>{};
    for (final e in rawAchs.entries) {
      if (e.value is Map) {
        achs[e.key.toString()] = StreakAchievementProgress.fromJson(
          e.key.toString(),
          Map<String, dynamic>.from(e.value as Map),
        );
      }
    }

    final rawRewards = (j['rewards'] as List?) ?? const [];
    final rewardList = rawRewards
        .whereType<Map>()
        .map((m) => StreakRewardChest.fromJson(
              m['id']?.toString() ?? 'rew_${m.hashCode}',
              Map<String, dynamic>.from(m),
            ))
        .toList();

    final rawDates = (j['titleUnlockDatesMs'] as Map?) ?? const {};
    final dateMap = <String, int>{};
    for (final e in rawDates.entries) {
      final val = (e.value as num?)?.toInt();
      if (val != null) dateMap[e.key.toString()] = val;
    }

    final xp = (j['totalXP'] as num?)?.toInt() ?? 0;

    return StreakUserProfile(
      currentStreak: (j['currentStreak'] as num?)?.toInt() ?? 0,
      longestStreak: (j['longestStreak'] as num?)?.toInt() ?? 0,
      totalLearningDays: (j['totalLearningDays'] as num?)?.toInt() ?? 0,
      totalXP: xp,
      currentLevel: XpLevelSystem.computeLevel(xp),
      currentTitle: j['currentTitle']?.toString() ?? 'Beginner',
      unlockedTitles: (j['unlockedTitles'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      titleUnlockDatesMs: dateMap,
      lastQualifiedActivityDate: j['lastQualifiedActivityDate']?.toString() ?? '',
      timezone: j['timezone']?.toString().isNotEmpty == true ? j['timezone'].toString() : 'Asia/Kolkata',
      selectedBadge: j['selectedBadge']?.toString() ?? 'first_step',
      mascotVariant: KadakMascotVariant.values.firstWhere(
        (v) => v.name == j['selectedMascot']?.toString(),
        orElse: () => KadakMascotVariant.greenDefault,
      ),
      activeSkin: j['activeSkin']?.toString() ?? 'default',
      activeFrame: j['activeFrame']?.toString() ?? 'none',
      unlockedCosmetics: (j['unlockedCosmetics'] as List?)?.map((e) => e.toString()).toList() ??
          const ['skin_default', 'frame_none'],
      streakFreezes: ((j['streakFreezes'] as num?)?.toInt() ?? 1).clamp(0, 30),
      freezeExpiresAtMs: (j['freezeExpiresAtMs'] as num?)?.toInt(),
      xpBoostUntilMs: (j['xpBoostUntilMs'] as num?)?.toInt() ?? 0,
      completedLessonIds: (j['completedLessonIds'] as List?)?.map((e) => e.toString()).toSet() ?? const {},
      achievements: achs,
      rewards: rewardList,
      languageMode: j['languageMode']?.toString() == 'hinglish'
          ? StreakLanguageMode.hinglish
          : StreakLanguageMode.english,
      streakPublicVisible: j['streakPublicVisible'] != false,
      dailyReminderEnabled: j['dailyReminderEnabled'] != false,
      reminderHour: ((j['reminderHour'] as num?)?.toInt() ?? 19).clamp(0, 23),
      reminderMinute: ((j['reminderMinute'] as num?)?.toInt() ?? 30).clamp(0, 59),
      streakAtRiskReminders: j['streakAtRiskReminders'] != false,
      milestoneNotificationsEnabled: j['milestoneNotificationsEnabled'] != false,
      badgeNotificationsEnabled: j['badgeNotificationsEnabled'] != false,
      chestNotificationsEnabled: j['chestNotificationsEnabled'] != false,
      joinedAtMs: (j['joinedAtMs'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'totalLearningDays': totalLearningDays,
        'totalXP': totalXP,
        'currentLevel': currentLevel,
        'currentTitle': currentTitle,
        'unlockedTitles': unlockedTitles,
        'titleUnlockDatesMs': titleUnlockDatesMs,
        'lastQualifiedActivityDate': lastQualifiedActivityDate,
        'timezone': timezone,
        'selectedBadge': selectedBadge,
        'selectedMascot': mascotVariant.name,
        'activeSkin': activeSkin,
        'activeFrame': activeFrame,
        'unlockedCosmetics': unlockedCosmetics,
        'streakFreezes': streakFreezes,
        'freezeExpiresAtMs': freezeExpiresAtMs,
        'xpBoostUntilMs': xpBoostUntilMs,
        'completedLessonIds': completedLessonIds.toList(),
        'achievements': {for (final e in achievements.entries) e.key: e.value.toJson()},
        'rewards': rewards.map((r) => r.toJson()).toList(),
        'languageMode': languageMode.name,
        'streakPublicVisible': streakPublicVisible,
        'dailyReminderEnabled': dailyReminderEnabled,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'streakAtRiskReminders': streakAtRiskReminders,
        'milestoneNotificationsEnabled': milestoneNotificationsEnabled,
        'badgeNotificationsEnabled': badgeNotificationsEnabled,
        'chestNotificationsEnabled': chestNotificationsEnabled,
        'joinedAtMs': joinedAtMs,
      };

  String toEncodedString() => jsonEncode(toJson());
}
