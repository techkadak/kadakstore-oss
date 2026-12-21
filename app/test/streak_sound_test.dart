// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/storage/local_database.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/streak/models/streak_models.dart';
import 'package:kadakstore_oss/features/streak/models/streak_sound_models.dart';
import 'package:kadakstore_oss/features/streak/providers/streak_provider.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_celebration_screen.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_chest_opening_screen.dart';
import 'package:kadakstore_oss/features/streak/screens/streak_sound_settings_screen.dart';
import 'package:kadakstore_oss/features/streak/services/streak_sound_manager.dart';

class _RecordingAudioBackend implements StreakAudioBackend {
  final Map<String, String> preloaded = {};
  final List<(String key, double volume, bool silent)> playedSfx = [];
  final List<(String path, double volume, bool silent)> playedBgm = [];
  final List<double> bgmVolumes = [];
  final List<int> vibrations = [];
  int stopAllSfxCount = 0;
  int stopBgmCount = 0;

  @override
  Future<void> preload(Map<String, String> assetMap) async {
    preloaded.addAll(assetMap);
  }

  @override
  Future<bool> playSfx(String key, double volume, bool respectSilentMode) async {
    playedSfx.add((key, volume, respectSilentMode));
    return true;
  }

  @override
  Future<void> stopAllSfx() async {
    stopAllSfxCount++;
  }

  @override
  Future<void> playBgm(String assetPath, double volume, bool respectSilentMode) async {
    playedBgm.add((assetPath, volume, respectSilentMode));
  }

  @override
  Future<void> setBgmVolume(double volume) async {
    bgmVolumes.add(volume);
  }

  @override
  Future<void> stopBgm() async {
    stopBgmCount++;
  }

  @override
  Future<void> vibrate(int durationMs, bool respectSilentMode) async {
    vibrations.add(durationMs);
  }
}

class _InMemoryLocalDb extends LocalDatabase {
  String? _snap;

  @override
  Future<String?> loadStreakSnapshot() async => _snap;

  @override
  Future<void> saveStreakSnapshot(String jsonPayload) async {
    _snap = jsonPayload;
  }

  @override
  Future<List<Map<String, dynamic>>> loadStreakDayRows() async => const [];

  @override
  Future<void> upsertStreakDayRow(Map<String, dynamic> row) async {}

  @override
  Future<List<Map<String, dynamic>>> loadLearningLogRows({int limit = 150}) async => const [];

  @override
  Future<void> insertLearningLogRow(Map<String, dynamic> row) async {}

  @override
  Future<List<Map<String, dynamic>>> loadFreezeHistoryRows({int limit = 60}) async => const [];

  @override
  Future<void> insertFreezeHistoryRow(Map<String, dynamic> row) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Original Sound Asset Library & Mappings', () {
    test('All 60 sound assets exist in bundle, have unique keys, and start with OggS', () async {
      final keys = <String>{};
      expect(StreakSoundId.values.length, 60);
      for (final sound in StreakSoundId.values) {
        expect(keys.add(sound.key), isTrue, reason: 'Duplicate key ${sound.key}');
        final data = await rootBundle.load(sound.assetPath);
        expect(data.lengthInBytes, greaterThan(500), reason: 'Empty asset ${sound.assetPath}');
        final header = String.fromCharCodes(data.buffer.asUint8List(0, 4));
        expect(header, 'OggS', reason: 'Invalid Vorbis header on ${sound.assetPath}');
      }
    });

    test('Every mascot animation & milestone tier maps cleanly', () {
      for (final anim in KadakMascotAnimState.values) {
        final mapped = StreakSoundId.forMascotAnim(anim);
        expect(mapped.isBgm, isFalse);
      }
      expect(StreakSoundId.forMilestoneDays(3), StreakSoundId.streak3Days);
      expect(StreakSoundId.forMilestoneDays(7), StreakSoundId.streak7Days);
      expect(StreakSoundId.forMilestoneDays(14), StreakSoundId.streak14Days);
      expect(StreakSoundId.forMilestoneDays(21), StreakSoundId.streak21Days);
      expect(StreakSoundId.forMilestoneDays(30), StreakSoundId.streak30Days);
      expect(StreakSoundId.forMilestoneDays(50), StreakSoundId.streak50Days);
      expect(StreakSoundId.forMilestoneDays(100), StreakSoundId.streak100Days);
      expect(StreakSoundId.forMilestoneDays(365), StreakSoundId.streak365Days);
    });
  });

  group('StreakSoundManager Core Mechanics', () {
    test('Preloads all SFX, enforces cooldowns, mutes, volume & persists across restart', () async {
      var now = DateTime(2026, 12, 12, 10, 0, 0);
      final backend = _RecordingAudioBackend();
      final mgr = StreakSoundManager(backend: backend, clock: () => now, autoInit: false);
      await mgr.init();

      // Phase 7: sound default OFF hai — init par na preload, na awaaz.
      expect(mgr.state.masterEnabled, isFalse);
      expect(backend.preloaded, isEmpty);
      expect(await mgr.play(StreakSoundId.uiTap), isFalse);
      await mgr.updateSettings(mgr.state.copyWith(masterEnabled: true));
      expect(backend.preloaded.length, StreakSoundId.sfxAssets.length);
      expect(mgr.state.backgroundMusicEnabled, isFalse);

      // Cooldown anti-overlap test
      expect(await mgr.play(StreakSoundId.uiTap), isTrue);
      now = now.add(const Duration(milliseconds: 20));
      expect(await mgr.play(StreakSoundId.uiTap), isFalse); // Suppressed within 55ms cooldown
      now = now.add(const Duration(milliseconds: 60));
      expect(await mgr.play(StreakSoundId.uiTap), isTrue);

      // Mascot voice separate mute without muting UI SFX
      await mgr.updateSettings(mgr.state.copyWith(mascotVoiceEnabled: false, masterVolume: 0.6));
      expect(await mgr.play(StreakSoundId.voiceYay), isFalse);
      expect(await mgr.play(StreakSoundId.mascotHappy), isFalse);
      expect(await mgr.play(StreakSoundId.uiSuccess, bypassCooldown: true), isTrue);
      expect(backend.playedSfx.last.$2, closeTo(0.6, 0.001));

      // BGM off by default, starts when enabled, stops immediately when muted
      await mgr.startBgm(StreakSoundId.bgmLearningSession);
      expect(backend.playedBgm, isEmpty);
      await mgr.updateSettings(mgr.state.copyWith(backgroundMusicEnabled: true));
      await mgr.startBgm(StreakSoundId.bgmLearningSession);
      expect(backend.playedBgm.length, 1);

      // Simulated app restart: new manager restores persisted preferences
      final restartedBackend = _RecordingAudioBackend();
      final restarted = StreakSoundManager(backend: restartedBackend, clock: () => now, autoInit: false);
      await restarted.init();
      expect(restarted.state.mascotVoiceEnabled, isFalse);
      expect(restarted.state.backgroundMusicEnabled, isTrue);
      expect(restarted.state.masterVolume, closeTo(0.6, 0.001));

      await restarted.resetSettings();
      expect(restarted.state.masterEnabled, isFalse);
      expect(restarted.state.mascotVoiceEnabled, isTrue);
      expect(restarted.state.backgroundMusicEnabled, isFalse);
      expect(restarted.state.masterVolume, closeTo(0.85, 0.001));
    });

    test('Celebration & milestone anti-replay guard survives app restart', () async {
      final now = DateTime(2026, 12, 12, 10, 0, 0);
      final backend1 = _RecordingAudioBackend();
      final mgr1 = StreakSoundManager(backend: backend1, clock: () => now, autoInit: false);
      await mgr1.init();
      // Phase 7 default OFF; celebration test ke liye ON karo.
      await mgr1.updateSettings(mgr1.state.copyWith(masterEnabled: true));

      expect(await mgr1.playOnce('milestone_7', StreakSoundId.streak7Days), isTrue);
      expect(await mgr1.playOnce('milestone_7', StreakSoundId.streak7Days), isFalse);

      // Simulated restart
      final backend2 = _RecordingAudioBackend();
      final mgr2 = StreakSoundManager(backend: backend2, clock: () => now, autoInit: false);
      await mgr2.init();
      expect(mgr2.hasPlayedCelebration('milestone_7'), isTrue);
      expect(await mgr2.playOnce('milestone_7', StreakSoundId.streak7Days), isFalse);
      expect(backend2.playedSfx, isEmpty);
    });

    test('Celebration & Chest timelines synchronize cues and cancel cleanly on close', () async {
      final now = DateTime(2026, 12, 12, 10, 0, 0);
      final backend = _RecordingAudioBackend();
      final mgr = StreakSoundManager(backend: backend, clock: () => now, autoInit: false);
      await mgr.init();
      await mgr.updateSettings(mgr.state.copyWith(masterEnabled: true));

      final token = Object();
      mgr.playCelebrationTimeline(
        screenToken: token,
        outcome: const StreakCompletionOutcome(
          streakIncremented: true,
          previousStreak: 6,
          newStreak: 7,
          awardedXp: 50,
          xpBoostActive: false,
          previousLevel: 1,
          newLevel: 2,
          unlockedMilestone: StreakMilestone(
            days: 7,
            title: 'Tech Explorer',
            badgeId: 'seven_day_warrior',
            description: '7 days!',
            mascotVariant: KadakMascotVariant.yellowAchievement,
            accentColor: Color(0xFFF5B700),
            chestRarity: ChestRarity.rare,
          ),
        ),
        dateYmd: '2026-12-12',
        currentLevel: 2,
        previousLevel: 1,
      );

      // Immediate 0ms signature chime
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(backend.playedSfx.map((e) => e.$1), contains('streak_signature'));

      // Fire ignition & transform at 330ms
      await Future<void>.delayed(const Duration(milliseconds: 380));
      expect(backend.playedSfx.map((e) => e.$1), containsAll(['streak_fire_ignition', 'streak_fire_transformation']));

      // Cancelling early stops remaining 990ms/1430ms/1850ms cues & clears SFX/BGM
      final countBeforeCancel = backend.playedSfx.length;
      mgr.cancelScreenSequences(token, stopBgmToo: true, stopSfxToo: true);
      expect(backend.stopAllSfxCount, greaterThanOrEqualTo(1));
      expect(backend.stopBgmCount, greaterThanOrEqualTo(1));
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(backend.playedSfx.length, countBeforeCancel);

      // Chest sequence full reveal check (Legendary tier)
      final chestToken = Object();
      mgr.playChestOpeningSequence(
        screenToken: chestToken,
        rarity: ChestRarity.legendary,
        chestId: 'chest_100',
      );
      await Future<void>.delayed(const Duration(milliseconds: 1050));
      expect(
        backend.playedSfx.map((e) => e.$1),
        containsAll(['chest_charge', 'chest_unlock', 'chest_open', 'legendary_reward', 'voice_amazing']),
      );
    });
  });

  group('Audio Settings & Synced Screen Widget Tests', () {
    testWidgets('StreakSoundSettingsScreen, StreakCelebrationScreen & StreakChestOpeningScreen render & preview cleanly',
        (tester) async {
      final backend = _RecordingAudioBackend();
      final db = _InMemoryLocalDb();

      Widget wrap(Widget child, Brightness b) => ProviderScope(
            overrides: [
              localDbProvider.overrideWithValue(db),
              streakSoundProvider.overrideWith((_) {
                return StreakSoundManager(backend: backend, autoInit: false);
              }),
            ],
            child: MaterialApp(
              theme: buildKadakTheme(
                const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
                platformBrightness: b,
              ),
              home: child,
            ),
          );

      // 1. Sound Settings Screen in Dark & Light + Preview tap
      await tester.pumpWidget(wrap(const StreakSoundSettingsScreen(), Brightness.dark));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.text('Sound & Audio Settings'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Tech Kadak Signature Chime'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Preview Original Sound Library (60 Assets)'), findsOneWidget);
      await tester.tap(find.text('Tech Kadak Signature Chime'));
      await tester.pump(const Duration(milliseconds: 30));
      expect(backend.playedSfx.any((e) => e.$1 == 'streak_signature'), isTrue);
      expect(tester.takeException(), isNull);

      // 2. Celebration Screen renders & cleans up timers on pop
      await tester.pumpWidget(wrap(
        const StreakCelebrationScreen(
          outcome: StreakCompletionOutcome(
            streakIncremented: true,
            previousStreak: 6,
            newStreak: 7,
            awardedXp: 50,
            xpBoostActive: false,
            previousLevel: 1,
            newLevel: 2,
          ),
        ),
        Brightness.light,
      ));
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);

      // 3. Treasure Chest Screen renders & cleans up shake timer on dispose
      await tester.pumpWidget(wrap(
        const StreakChestOpeningScreen(
          chest: StreakRewardChest(
            id: 'widget_chest_1',
            rarity: ChestRarity.mega,
            title: '30-Day Mega Chest',
            reason: 'Test',
            bonusXp: 150,
            grants2xBoost: true,
            createdAtMs: 1,
          ),
        ),
        Brightness.dark,
      ));
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);

      // Unmount cleanly so no pending timers remain
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
    });
  });
}
