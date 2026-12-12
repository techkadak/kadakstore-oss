// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/storage/local_database.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/streak/data/streak_curriculum.dart';
import 'package:kadakstore_oss/features/streak/models/streak_models.dart';
import 'package:kadakstore_oss/features/streak/providers/streak_provider.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_calendar_xp_screens.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_celebration_screen.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_chest_opening_screen.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_collection_screens.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_dashboard_screen.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_learn_quiz_screens.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_profile_settings_screens.dart';
import 'package:kadakstore_oss/features/streak/services/streak_date_engine.dart';
import 'package:kadakstore_oss/features/streak/widgets/kadak_mascot_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryLocalDb extends LocalDatabase {
  String? _snapshot;
  final Map<String, Map<String, dynamic>> _days = {};
  final List<Map<String, dynamic>> _logs = [];
  final List<Map<String, dynamic>> _freezes = [];

  @override
  Future<void> saveStreakSnapshot(String jsonPayload) async {
    _snapshot = jsonPayload;
  }

  @override
  Future<String?> loadStreakSnapshot() async => _snapshot;

  @override
  Future<void> upsertStreakDayRow(Map<String, dynamic> row) async {
    _days[row['date_ymd'] as String] = Map<String, dynamic>.from(row);
  }

  @override
  Future<List<Map<String, dynamic>>> loadStreakDayRows() async => _days.values.toList();

  @override
  Future<List<Map<String, dynamic>>> loadUnsyncedStreakDayRows() async => const [];

  @override
  Future<void> markStreakDaySynced(String dateYmd) async {
    final row = _days[dateYmd];
    if (row != null) row['synced'] = 1;
  }

  @override
  Future<void> insertLearningLogRow(Map<String, dynamic> row) async {
    _logs.insert(0, Map<String, dynamic>.from(row));
  }

  @override
  Future<List<Map<String, dynamic>>> loadLearningLogRows({int limit = 200}) async => _logs;

  @override
  Future<void> insertFreezeHistoryRow(Map<String, dynamic> row) async {
    _freezes.insert(0, Map<String, dynamic>.from(row));
  }

  @override
  Future<List<Map<String, dynamic>>> loadFreezeHistoryRows() async => _freezes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StreakDateEngine — Timezone, DST, Freeze & Missed-Day Logic', () {
    test('Handles Asia/Kolkata & US Eastern DST transitions without skipping or duplicating days', () {
      // US Eastern spring forward: 2026-03-08 02:00 jumps to 03:00 (23-hour civil day)
      final beforeDst = DateTime.utc(2026, 3, 7, 18, 0); // 13:00 EST
      final onDstDay = DateTime.utc(2026, 3, 8, 18, 0); // 14:00 EDT
      final y1 = StreakDateEngine.ymdInTimezone('America/New_York', nowUtc: beforeDst);
      final y2 = StreakDateEngine.ymdInTimezone('America/New_York', nowUtc: onDstDay);
      expect(y1, '2026-03-07');
      expect(y2, '2026-03-08');
      expect(StreakDateEngine.daysBetweenYmd(y1, y2), 1);

      // Fall back: 2026-11-01 (25-hour civil day)
      final nov1 = DateTime.utc(2026, 11, 1, 20, 0);
      final nov2 = DateTime.utc(2026, 11, 2, 20, 0);
      expect(
        StreakDateEngine.daysBetweenYmd(
          StreakDateEngine.ymdInTimezone('America/New_York', nowUtc: nov1),
          StreakDateEngine.ymdInTimezone('America/New_York', nowUtc: nov2),
        ),
        1,
      );

      // IST midnight crossing
      final istLate = DateTime.utc(2026, 12, 12, 18, 20); // 23:50 IST on Dec 12
      final istPastMidnight = DateTime.utc(2026, 12, 12, 18, 40); // 00:10 IST on Dec 13
      expect(StreakDateEngine.ymdInTimezone('Asia/Kolkata', nowUtc: istLate), '2026-12-12');
      expect(StreakDateEngine.ymdInTimezone('Asia/Kolkata', nowUtc: istPastMidnight), '2026-12-13');
    });

    test('Consecutive, missed-one-day recoverable, frozen, and broken reset evaluations', () {
      final today = DateTime.utc(2026, 12, 12, 10, 0);
      expect(
        StreakDateEngine.evaluateStreakHealth(
          storedStreak: 5,
          lastQualifiedDateYmd: '2026-12-12',
          timezoneId: 'UTC',
          streakFreezesAvailable: 1,
          nowUtc: today,
        ).status,
        StreakHealthStatus.completedToday,
      );

      expect(
        StreakDateEngine.evaluateStreakHealth(
          storedStreak: 5,
          lastQualifiedDateYmd: '2026-12-11',
          timezoneId: 'UTC',
          streakFreezesAvailable: 1,
          nowUtc: today,
        ).status,
        StreakHealthStatus.pendingToday,
      );

      final recov = StreakDateEngine.evaluateStreakHealth(
        storedStreak: 5,
        lastQualifiedDateYmd: '2026-12-10',
        timezoneId: 'UTC',
        streakFreezesAvailable: 1,
        nowUtc: today,
      );
      expect(recov.status, StreakHealthStatus.missedOneDayRecoverable);
      expect(recov.canUseFreezeToRecover, isTrue);

      final broken = StreakDateEngine.evaluateStreakHealth(
        storedStreak: 5,
        lastQualifiedDateYmd: '2026-12-08',
        timezoneId: 'UTC',
        streakFreezesAvailable: 1,
        nowUtc: today,
      );
      expect(broken.status, StreakHealthStatus.streakReset);
      expect(broken.displayStreak, 0);
    });
  });

  group('StreakController — Consecutive Days, Duplicate Prevention, Milestones, Freezes & Chests', () {
    test('Tracks consecutive progression, blocks same-day & same-lesson farming, preserves permanent titles, claims chests once', () async {
      final db = _InMemoryLocalDb();
      final container = ProviderContainer(
        overrides: [localDbProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(streakProvider.notifier);
      await ctrl.init();

      // Day 1: Complete Lesson 1 -> Streak = 1, Beginner unlocked + Day 1 Chest
      final d1 = DateTime.utc(2026, 12, 10, 9, 0);
      final out1 = await ctrl.completeQualifyingActivity(
        type: QualifyingActivityType.tip,
        activityId: 'tip_1',
        title: 'Private DNS',
        category: 'Android Tips & Tricks',
        nowUtc: d1,
      );
      expect(out1.streakIncremented, isTrue);
      expect(out1.newStreak, 1);
      expect(out1.awardedXp, 25);
      expect(out1.unlockedMilestone?.title, 'Beginner');
      expect(out1.unlockedChest, isNotNull);

      // Same day second activity with DIFFERENT lesson -> XP earned, streak stays 1 (no double increment!)
      final out1b = await ctrl.completeQualifyingActivity(
        type: QualifyingActivityType.lesson,
        activityId: 'lesson_2',
        title: 'Aegis 2FA',
        category: 'Cybersecurity',
        nowUtc: d1.add(const Duration(hours: 2)),
      );
      expect(out1b.streakIncremented, isFalse);
      expect(out1b.newStreak, 1);
      expect(out1b.awardedXp, 40);

      // Re-doing exact same lessonId yields 0 XP (anti-XP-farming guard)
      final outRepeat = await ctrl.completeQualifyingActivity(
        type: QualifyingActivityType.tip,
        activityId: 'tip_1',
        title: 'Private DNS',
        category: 'Android Tips & Tricks',
        nowUtc: d1.add(const Duration(hours: 3)),
      );
      expect(outRepeat.awardedXp, 0);
      expect(outRepeat.alreadyCompletedActivity, isTrue);

      // Day 2 & Day 3 -> Streak hits 3 ("Curious Mind" milestone!)
      await ctrl.completeQualifyingActivity(
        type: QualifyingActivityType.quiz,
        activityId: 'quiz_d2',
        title: 'Day 2 Quiz',
        category: 'Daily Quiz',
        quizScore: 3,
        quizTotal: 3,
        nowUtc: DateTime.utc(2026, 12, 11, 9, 0),
      );
      final out3 = await ctrl.completeQualifyingActivity(
        type: QualifyingActivityType.appGuide,
        activityId: 'guide_d3',
        title: 'LocalSend Guide',
        category: 'Open-Source Apps',
        nowUtc: DateTime.utc(2026, 12, 12, 9, 0),
      );
      expect(out3.newStreak, 3);
      expect(out3.unlockedMilestone?.title, 'Curious Mind');

      // Miss Day 4 (Dec 13), recover on Day 5 (Dec 14) using Streak Freeze -> Streak becomes 4!
      final out5 = await ctrl.completeQualifyingActivity(
        type: QualifyingActivityType.lesson,
        activityId: 'lesson_d5',
        title: 'Organic Maps',
        category: 'Open-Source Apps',
        applyFreezeIfMissedOneDay: true,
        nowUtc: DateTime.utc(2026, 12, 14, 9, 0),
      );
      expect(out5.newStreak, 4);
      expect(container.read(streakProvider).profile.streakFreezes, 0);

      // Open milestone chest once -> second attempt returns null (anti-duplicate reward claim!)
      final chestId = out1.unlockedChest!.id;
      final xpBeforeChest = container.read(streakProvider).profile.totalXP;
      final claim1 = await ctrl.openTreasureChest(chestId);
      final claim2 = await ctrl.openTreasureChest(chestId);
      expect(claim1, isNotNull);
      expect(claim2, isNull);
      expect(container.read(streakProvider).profile.totalXP, xpBeforeChest + claim1!.bonusXp);

      // Miss 4 days -> streak resets to 1 on next lesson, BUT permanent titles ('Beginner', 'Curious Mind') stay unlocked!
      final afterBreak = await ctrl.completeQualifyingActivity(
        type: QualifyingActivityType.lesson,
        activityId: 'lesson_comeback',
        title: 'KDE Connect',
        category: 'Useful Software',
        nowUtc: DateTime.utc(2026, 12, 20, 9, 0),
      );
      expect(afterBreak.newStreak, 1);
      final pAfter = container.read(streakProvider).profile;
      expect(pAfter.longestStreak, 4);
      expect(pAfter.unlockedTitles, containsAll(['Beginner', 'Curious Mind']));
    });

    test('All 12 categories have bilingual curriculum lessons & quizzes', () {
      expect(StreakCurriculum.lessons.length, greaterThanOrEqualTo(12));
      for (final lesson in StreakCurriculum.lessons) {
        expect(lesson.titleEn, isNotEmpty);
        expect(lesson.titleHi, isNotEmpty);
        expect(lesson.quiz, isNotEmpty);
      }
      expect(StreakMilestone.all.length, 11);
      expect(StreakAchievementDef.all.length, 16);
      expect(KadakMascotVariant.values.length, 6);
      expect(KadakMascotAnimState.values.length, 15);
    });
  });

  group('Mascot & All 14 Streak Screens Widget Tests', () {
    testWidgets('All 6 Mascot variants & key Streak screens render smoothly in Light & Dark themes', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final db = _InMemoryLocalDb();

      Widget wrap(Widget child, Brightness brightness) => ProviderScope(
            overrides: [localDbProvider.overrideWithValue(db)],
            child: MaterialApp(
              theme: buildKadakTheme(
                const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
                platformBrightness: brightness,
              ),
              home: child,
            ),
          );

      for (final variant in KadakMascotVariant.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: KadakMascotWidget(
                  variant: variant,
                  animState: KadakMascotAnimState.fireTransformation,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 30));
        expect(find.byType(KadakMascotWidget), findsOneWidget);
      }

      final screens = <Widget>[
        const Scaffold(body: StreakDashboardScreen()),
        const StreakDailyLearnScreen(),
        const StreakDailyQuizScreen(),
        const StreakCalendarScreen(),
        const StreakAchievementsScreen(),
        const StreakBadgesScreen(),
        const StreakTitlesScreen(),
        const StreakChestsScreen(),
        const StreakFreezeScreen(),
        const StreakLearningHistoryScreen(),
        const StreakXpLevelScreen(),
        const StreakProfileScreen(),
        const StreakSettingsScreen(),
        const StreakNotificationSettingsScreen(),
        const StreakCelebrationScreen(
          outcome: StreakCompletionOutcome(
            streakIncremented: true,
            previousStreak: 29,
            newStreak: 30,
            awardedXp: 50,
            xpBoostActive: false,
          ),
        ),
        StreakChestOpeningScreen(
          chest: StreakRewardChest(
            id: 'test_mega',
            rarity: ChestRarity.mega,
            title: '30-Day Mega Chest',
            reason: 'Test',
            bonusXp: 150,
            grants2xBoost: true,
            createdAtMs: 1,
          ),
        ),
      ];

      for (var i = 0; i < screens.length; i++) {
        await tester.pumpWidget(wrap(screens[i], i.isEven ? Brightness.dark : Brightness.light));
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull, reason: 'Unexpected layout/render exception on screen #$i');
      }
    });
  });
}
