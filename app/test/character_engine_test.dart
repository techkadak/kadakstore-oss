import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/character/character_engine.dart';
import 'package:kadakstore_oss/core/character/character_models.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('daily selection', () {
    // 2026-12-14 is a Monday; the week runs Mon 14 .. Sun 20.
    final week = <DateTime, CharacterVariantId>{
      DateTime(2026, 12, 14): CharacterVariantId.monNeon,
      DateTime(2026, 12, 15): CharacterVariantId.tueHacker,
      DateTime(2026, 12, 16): CharacterVariantId.wedCyberpunk,
      DateTime(2026, 12, 17): CharacterVariantId.thuNinja,
      DateTime(2026, 12, 18): CharacterVariantId.friWarrior,
      DateTime(2026, 12, 19): CharacterVariantId.satHeadphones,
      DateTime(2026, 12, 20): CharacterVariantId.sunLegendary,
    };

    test('each weekday maps to its own variant', () {
      week.forEach((date, expected) {
        expect(CharacterEngine.dailyVariant(date), expected, reason: '$date');
      });
    });

    test('deterministic: same date, any time, same character', () {
      final morning = DateTime(2026, 12, 19, 7, 5);
      final night = DateTime(2026, 12, 19, 23, 59);
      expect(
        CharacterEngine.dailyVariant(morning),
        CharacterEngine.dailyVariant(night),
      );
      // Repeated calls (refresh / relaunch) never re-roll.
      for (var i = 0; i < 20; i++) {
        expect(
          CharacterEngine.dailyVariant(morning),
          CharacterVariantId.satHeadphones,
        );
      }
    });

    test('weekly cycle repeats the following week', () {
      expect(
        CharacterEngine.dailyVariant(DateTime(2026, 12, 21)),
        CharacterVariantId.monNeon,
      );
      expect(
        CharacterEngine.dailyVariant(DateTime(2026, 12, 27)),
        CharacterVariantId.sunLegendary,
      );
    });

    test('seven variants cover weekdays 1..7 exactly once', () {
      final weekdays = CharacterVariantId.values.map((v) => v.weekday).toSet();
      expect(weekdays, {1, 2, 3, 4, 5, 6, 7});
      expect(CharacterEngine.weeklyOrder.length, 7);
      final assets = CharacterVariantId.values.map((v) => v.assetPath).toSet();
      expect(assets.length, 7);
      for (final path in assets) {
        expect(path, startsWith('assets/images/characters/'));
        // Phase 8: character art halki WebP hai.
        expect(path, endsWith('.webp'));
      }
    });
  });

  group('resolve: pinnedOverride vs auto-rotate', () {
    final saturday = DateTime(2026, 12, 19, 12);

    test('auto-rotate on follows the daily variant', () {
      expect(
        CharacterEngine.resolve(
          now: saturday,
          pinnedOverride: CharacterVariantId.thuNinja,
          autoRotate: true,
        ),
        CharacterVariantId.satHeadphones,
      );
    });

    test('pinned pinnedOverride wins while auto-rotate is off', () {
      expect(
        CharacterEngine.resolve(
          now: saturday,
          pinnedOverride: CharacterVariantId.thuNinja,
          autoRotate: false,
        ),
        CharacterVariantId.thuNinja,
      );
    });

    test('no pinnedOverride falls back to daily even with auto-rotate off', () {
      expect(
        CharacterEngine.resolve(
          now: saturday,
          pinnedOverride: null,
          autoRotate: false,
        ),
        CharacterVariantId.satHeadphones,
      );
    });
  });

  group('preferences persistence logic', () {
    test('map round-trip preserves pinnedOverride and toggle', () {
      const prefs = CharacterPreferences(
        pinnedOverride: CharacterVariantId.sunLegendary,
        autoRotate: false,
      );
      expect(CharacterPreferences.fromMap(prefs.toMap()), prefs);
    });

    test('empty / unknown stored values fall back safely', () {
      expect(
        CharacterPreferences.fromMap(const {}),
        const CharacterPreferences(),
      );
      expect(
        CharacterPreferences.fromMap(const {
          CharacterPreferences.overrideKey: 'notARealVariant',
        }).pinnedOverride,
        isNull,
      );
    });

    test('copyWith clearOverride drops the pin only', () {
      const prefs = CharacterPreferences(
        pinnedOverride: CharacterVariantId.friWarrior,
        autoRotate: false,
      );
      final cleared = prefs.copyWith(clearOverride: true, autoRotate: true);
      expect(cleared.pinnedOverride, isNull);
      expect(cleared.autoRotate, isTrue);
    });

    test('store saves and reloads through SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final store = CharacterStore();
      expect(await store.load(), const CharacterPreferences());

      const saved = CharacterPreferences(
        pinnedOverride: CharacterVariantId.wedCyberpunk,
        autoRotate: false,
      );
      await store.save(saved);
      expect(await CharacterStore().load(), saved);

      await store.save(const CharacterPreferences());
      final reloaded = await CharacterStore().load();
      expect(reloaded.pinnedOverride, isNull);
      expect(reloaded.autoRotate, isTrue);
    });
  });

  group('theme-variant mapping', () {
    test('every theme preset has a character style', () {
      for (final preset in ThemePresetId.values) {
        final style = CharacterEngine.styleForTheme(preset);
        expect(
          CharacterVariantId.values.contains(style.variant),
          isTrue,
          reason: preset.name,
        );
        expect(style.styleLabel, isNotEmpty, reason: preset.name);
      }
    });

    test('signature pairings stay on-brand', () {
      expect(
        CharacterEngine.styleForTheme(ThemePresetId.techKadak).variant,
        CharacterVariantId.monNeon,
      );
      expect(
        CharacterEngine.styleForTheme(ThemePresetId.cyberpunk).variant,
        CharacterVariantId.wedCyberpunk,
      );
      expect(
        CharacterEngine.styleForTheme(ThemePresetId.noorRamadanGold).variant,
        CharacterVariantId.sunLegendary,
      );
      expect(
        CharacterEngine.styleForTheme(ThemePresetId.midnightPurple).variant,
        CharacterVariantId.thuNinja,
      );
    });
  });
}
