import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/theme_models.dart';
import 'character_models.dart';

/// Pure selection logic for the Dynamic Anime Character Engine.
///
/// Kept free of Flutter widgets so it is unit-testable: the daily pick
/// depends only on the calendar date (same date -> same character on
/// every refresh / relaunch), an explicit user pinnedOverride wins while
/// auto-rotate is off, and auto-rotate always follows the weekday.
abstract final class CharacterEngine {
  /// All variants in weekday order (Mon -> Sun).
  static const List<CharacterVariantId> weeklyOrder = [
    CharacterVariantId.monNeon,
    CharacterVariantId.tueHacker,
    CharacterVariantId.wedCyberpunk,
    CharacterVariantId.thuNinja,
    CharacterVariantId.friWarrior,
    CharacterVariantId.satHeadphones,
    CharacterVariantId.sunLegendary,
  ];

  /// Deterministic daily variant for [date] (local weekday based).
  static CharacterVariantId dailyVariant(DateTime date) {
    for (final variant in weeklyOrder) {
      if (variant.weekday == date.weekday) return variant;
    }
    // Unreachable: DateTime.weekday is always 1..7 and weeklyOrder
    // covers every weekday exactly once.
    return CharacterVariantId.monNeon;
  }

  /// Resolves which character to show right now.
  ///
  /// * auto-rotate ON  -> today's daily variant (pinnedOverride is kept
  ///   stored, just not shown, so toggling back restores the pin).
  /// * auto-rotate OFF -> the pinned [pinnedOverride] if set, else daily.
  static CharacterVariantId resolve({
    required DateTime now,
    required CharacterVariantId? pinnedOverride,
    required bool autoRotate,
  }) {
    if (!autoRotate && pinnedOverride != null) return pinnedOverride;
    return dailyVariant(now);
  }

  /// Theme-paired style for [preset] (see character_models.dart).
  static CharacterThemeStyle styleForTheme(ThemePresetId preset) =>
      characterStyleForTheme(preset);
}

/// Persisted user choice: pinned variant (nullable) + auto-rotate flag.
class CharacterPreferences {
  const CharacterPreferences({this.pinnedOverride, this.autoRotate = true});

  final CharacterVariantId? pinnedOverride;
  final bool autoRotate;

  static const String overrideKey = 'character_override_v1';
  static const String autoRotateKey = 'character_auto_rotate_v1';

  CharacterPreferences copyWith({
    CharacterVariantId? pinnedOverride,
    bool clearOverride = false,
    bool? autoRotate,
  }) {
    return CharacterPreferences(
      pinnedOverride: clearOverride
          ? null
          : (pinnedOverride ?? this.pinnedOverride),
      autoRotate: autoRotate ?? this.autoRotate,
    );
  }

  Map<String, Object?> toMap() => {
    overrideKey: pinnedOverride?.name,
    autoRotateKey: autoRotate,
  };

  factory CharacterPreferences.fromMap(Map<String, Object?> map) {
    return CharacterPreferences(
      pinnedOverride: CharacterVariantId.fromName(map[overrideKey] as String?),
      autoRotate: map[autoRotateKey] as bool? ?? true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CharacterPreferences &&
      other.pinnedOverride == pinnedOverride &&
      other.autoRotate == autoRotate;

  @override
  int get hashCode => Object.hash(pinnedOverride, autoRotate);
}

/// SharedPreferences-backed store for [CharacterPreferences].
class CharacterStore {
  CharacterStore([this._prefs]);

  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<CharacterPreferences> load() async {
    final prefs = await _instance();
    return CharacterPreferences(
      pinnedOverride: CharacterVariantId.fromName(
        prefs.getString(CharacterPreferences.overrideKey),
      ),
      autoRotate: prefs.getBool(CharacterPreferences.autoRotateKey) ?? true,
    );
  }

  Future<void> save(CharacterPreferences value) async {
    final prefs = await _instance();
    final pinnedOverride = value.pinnedOverride;
    if (pinnedOverride == null) {
      await prefs.remove(CharacterPreferences.overrideKey);
    } else {
      await prefs.setString(
        CharacterPreferences.overrideKey,
        pinnedOverride.name,
      );
    }
    await prefs.setBool(CharacterPreferences.autoRotateKey, value.autoRotate);
  }
}

/// Live character state exposed to widgets.
class CharacterState {
  const CharacterState({
    this.preferences = const CharacterPreferences(),
    this.loaded = false,
  });

  final CharacterPreferences preferences;

  /// False until the persisted choice has been read once; widgets can
  /// still render the daily variant meanwhile (no blank flash).
  final bool loaded;

  CharacterVariantId currentVariant([DateTime? now]) => CharacterEngine.resolve(
    now: now ?? DateTime.now(),
    pinnedOverride: preferences.pinnedOverride,
    autoRotate: preferences.autoRotate,
  );

  CharacterVariantId dailyVariant([DateTime? now]) =>
      CharacterEngine.dailyVariant(now ?? DateTime.now());

  CharacterState copyWith({CharacterPreferences? preferences, bool? loaded}) {
    return CharacterState(
      preferences: preferences ?? this.preferences,
      loaded: loaded ?? this.loaded,
    );
  }
}

class CharacterController extends StateNotifier<CharacterState> {
  CharacterController([CharacterStore? store])
    : _store = store ?? CharacterStore(),
      super(const CharacterState()) {
    _load();
  }

  final CharacterStore _store;

  Future<void> _load() async {
    final prefs = await _store.load();
    if (!mounted) return;
    state = CharacterState(preferences: prefs, loaded: true);
  }

  /// Pins [variant] as the user's character and pauses auto-rotate,
  /// so the pick they just made is the one they keep seeing.
  Future<void> select(CharacterVariantId variant) async {
    final next = state.preferences.copyWith(
      pinnedOverride: variant,
      autoRotate: false,
    );
    state = state.copyWith(preferences: next, loaded: true);
    await _store.save(next);
  }

  Future<void> setAutoRotate(bool enabled) async {
    final next = state.preferences.copyWith(autoRotate: enabled);
    state = state.copyWith(preferences: next, loaded: true);
    await _store.save(next);
  }

  /// Drops the pin and returns to the daily rotation.
  Future<void> clearOverride() async {
    final next = state.preferences.copyWith(
      clearOverride: true,
      autoRotate: true,
    );
    state = state.copyWith(preferences: next, loaded: true);
    await _store.save(next);
  }
}

final characterProvider =
    StateNotifierProvider<CharacterController, CharacterState>(
      (ref) => CharacterController(),
    );
