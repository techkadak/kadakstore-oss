// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/character/character_models.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/theme/theme_presets.dart';

void main() {
  const streamingPresets = <ThemePresetId>[
    ThemePresetId.kadakVideo,
    ThemePresetId.kadakCinema,
    ThemePresetId.kadakTvPremium,
  ];

  group('v2.7 streaming themes', () {
    test('preset count is 38, streaming then winter appended last', () {
      expect(ThemePresetId.values.length, 38);
      // Appended after emerald; existing order must never shift because
      // presets persist by name for saved choices.
      expect(ThemePresetId.values[33], ThemePresetId.emerald);
      expect(ThemePresetId.values.sublist(34, 37), streamingPresets);
      expect(ThemePresetId.values.last, ThemePresetId.winterWonderland);
    });

    test('labels and descriptions match the streaming experiences', () {
      expect(ThemePresetId.kadakVideo.label, 'KadakPlay');
      expect(
        ThemePresetId.kadakVideo.description,
        'Video-first feed — bade thumbnails, chips aur Shorts-style rail',
      );
      expect(ThemePresetId.kadakCinema.label, 'KadakCinema');
      expect(
        ThemePresetId.kadakCinema.description,
        'Cinematic black, bada hero banner aur poster rails',
      );
      expect(ThemePresetId.kadakTvPremium.label, 'KadakTV');
      expect(
        ThemePresetId.kadakTvPremium.description,
        'Minimal TV — spacious hero, elegant type',
      );
    });

    test('each streaming preset has distinct dark and light palettes', () {
      for (final preset in streamingPresets) {
        final dark = paletteForPreset(
          preset,
          targetBrightness: Brightness.dark,
        );
        final light = paletteForPreset(
          preset,
          targetBrightness: Brightness.light,
        );

        expect(dark.defaultBrightness, Brightness.dark, reason: '$preset');
        expect(light.defaultBrightness, Brightness.light, reason: '$preset');
        expect(dark.primary, isNot(light.primary), reason: '$preset primary');
        expect(dark.bgTop, isNot(light.bgTop), reason: '$preset bgTop');
        expect(
          dark.bgBottom,
          isNot(light.bgBottom),
          reason: '$preset bgBottom',
        );
        expect(
          dark.textPrimary,
          isNot(light.textPrimary),
          reason: '$preset textPrimary',
        );
      }
    });

    test('streaming palette identities stay on-brief', () {
      final videoDark = paletteForPreset(
        ThemePresetId.kadakVideo,
        targetBrightness: Brightness.dark,
      );
      // Red accent in the #FF0033 family on a neutral dark canvas.
      expect(videoDark.primary, const Color(0xFFFF0033));
      expect(videoDark.bgTop, const Color(0xFF0F0F0F));

      final cinemaDark = paletteForPreset(
        ThemePresetId.kadakCinema,
        targetBrightness: Brightness.dark,
      );
      // Pure cinematic black with a deep cinema red.
      expect(cinemaDark.bgTop, const Color(0xFF000000));
      expect(cinemaDark.primary, const Color(0xFFE50914));

      final tvDark = paletteForPreset(
        ThemePresetId.kadakTvPremium,
        targetBrightness: Brightness.dark,
      );
      // Elegant white on dark grey/black, spacious corners, Inter type.
      expect(tvDark.primary, const Color(0xFFFFFFFF));
      expect(tvDark.bgTop, const Color(0xFF1C1C1E));
      expect(tvDark.suggestedCornerRadius, 18.0);
      expect(tvDark.suggestedFont, FontFamilyChoice.inter);

      final tvLight = paletteForPreset(
        ThemePresetId.kadakTvPremium,
        targetBrightness: Brightness.light,
      );
      expect(tvLight.suggestedCornerRadius, 18.0);
      expect(tvLight.suggestedFont, FontFamilyChoice.inter);
    });

    test('name-based persistence roundtrips kadakCinema', () {
      const config = ThemeStudioConfig(preset: ThemePresetId.kadakCinema);
      final json = config.toJson();
      // Persisted by enum name, never by index.
      expect(json['preset'], 'kadakCinema');

      final restored = ThemeStudioConfig.fromJson(json);
      expect(restored.preset, ThemePresetId.kadakCinema);
    });

    test('name-based persistence roundtrips all streaming presets', () {
      for (final preset in streamingPresets) {
        final restored = ThemeStudioConfig.fromJson(
          ThemeStudioConfig(preset: preset).toJson(),
        );
        expect(restored.preset, preset);
      }
    });

    test('character style exists for each streaming preset', () {
      for (final preset in streamingPresets) {
        final style = characterStyleForTheme(preset);
        expect(style.styleLabel, isNotEmpty, reason: '$preset');
        expect(
          CharacterVariantId.values,
          contains(style.variant),
          reason: '$preset',
        );
      }

      // Accents match each palette's signature colour.
      expect(
        characterStyleForTheme(ThemePresetId.kadakVideo).accent,
        const Color(0xFFFF0033),
      );
      expect(
        characterStyleForTheme(ThemePresetId.kadakCinema).accent,
        const Color(0xFFE50914),
      );
      expect(
        characterStyleForTheme(ThemePresetId.kadakTvPremium).accent,
        const Color(0xFFFFFFFF),
      );
    });
  });
}
