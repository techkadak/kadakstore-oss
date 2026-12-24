// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kadakstore_oss/core/widgets/kadak_neon_button.dart';
import 'package:kadakstore_oss/features/character_themes/character_selection_screen.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('har character palette text contrast AA', () {
    for (final id in CharacterThemeId.values) {
      for (final b in Brightness.values) {
        final p = paletteForCharacter(id, b).palette;
        expect(
          contrast(p.textPrimary, p.bgTop),
          greaterThan(4.5),
          reason: '$id $b textPrimary',
        );
        expect(
          contrast(p.textSecondary, p.surface),
          greaterThan(3.0),
          reason: '$id $b textSecondary',
        );
      }
    }
  });

  test('config roundtrip + purana JSON migration', () {
    const config = ThemeStudioConfig(
      characterTheme: CharacterThemeId.redGirl,
      characterThemeChosen: true,
    );
    final back = ThemeStudioConfig.fromJson(config.toJson());
    expect(back.characterTheme, CharacterThemeId.redGirl);
    expect(back.characterThemeChosen, isTrue);
    final old = ThemeStudioConfig.fromJson(const {});
    expect(old.characterTheme, isNull);
    expect(old.characterThemeChosen, isFalse);
  });

  test('character theme buildKadakTheme tokens badalta hai', () {
    final theme = buildKadakTheme(
      const ThemeStudioConfig(
        characterTheme: CharacterThemeId.purpleGirl,
        themeMode: ThemeModeChoice.dark,
      ),
      platformBrightness: Brightness.light,
    );
    final tokens = theme.extension<KadakDesignTokens>()!;
    expect(tokens.characterTheme, CharacterThemeId.purpleGirl);
    expect(tokens.characterArtAsset, contains('character_purple'));
    expect(theme.brightness, Brightness.dark);
  });

  testWidgets('neon button variants render + tap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKadakTheme(
          const ThemeStudioConfig(characterTheme: CharacterThemeId.bluePurple),
          platformBrightness: Brightness.dark,
        ),
        home: Scaffold(
          body: Column(
            children: [
              for (final v in KadakNeonButtonVariant.values)
                KadakNeonButton(
                  label: v.name,
                  variant: v,
                  onPressed: () => taps++,
                ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('premiumCta'), findsOneWidget);
    await tester.tap(find.text('solidGradient'));
    expect(taps, 1);
  });

  // CODEX audit regression tests (v3.4.0).
  test(
    'legacy brightness: character null toh premium theme hi decide kare',
    () {
      for (final mode in ThemeModeChoice.values) {
        final theme = buildKadakTheme(
          ThemeStudioConfig(themeMode: mode),
          platformBrightness: Brightness.light,
        );
        // Default premium theme dark hai — mode/system se nahi badalna chahiye.
        expect(theme.brightness, Brightness.dark, reason: '$mode');
        expect(theme.extension<KadakDesignTokens>()!.characterTheme, isNull);
      }
    },
  );

  test('character dark/light/system palette badalta hai', () {
    Brightness b(ThemeModeChoice m, Brightness p) => buildKadakTheme(
      ThemeStudioConfig(
        characterTheme: CharacterThemeId.whiteSilver,
        themeMode: m,
      ),
      platformBrightness: p,
    ).brightness;
    expect(b(ThemeModeChoice.light, Brightness.dark), Brightness.light);
    expect(b(ThemeModeChoice.dark, Brightness.light), Brightness.dark);
    expect(b(ThemeModeChoice.system, Brightness.light), Brightness.light);
    expect(b(ThemeModeChoice.system, Brightness.dark), Brightness.dark);
  });

  test('share code character le jaata hai, unknown naam safe null', () {
    const config = ThemeStudioConfig(
      characterTheme: CharacterThemeId.bluePurple,
      characterThemeChosen: true,
    );
    final back = ThemeStudioConfig.tryParseShareCode(config.toShareCode());
    expect(back?.characterTheme, CharacterThemeId.bluePurple);
    final unknown = ThemeStudioConfig.fromJson(const {
      'characterTheme': 'koiNayaCharacter',
      'characterThemeChosen': true,
    });
    expect(unknown.characterTheme, isNull);
    expect(unknown.characterThemeChosen, isTrue);
  });

  testWidgets('selection screen 360/390/430 + textScale 1.3 overflow nahi', (
    tester,
  ) async {
    for (final size in const [Size(360, 640), Size(390, 780), Size(430, 860)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildKadakTheme(
              const ThemeStudioConfig(),
              platformBrightness: Brightness.dark,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const CharacterSelectionScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull, reason: '$size');
      expect(find.text('CHOOSE YOUR EXPERIENCE'), findsOneWidget);
    }
  });

  testWidgets('neon gradient button text contrast AA har character par', (
    tester,
  ) async {
    for (final id in CharacterThemeId.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            ThemeStudioConfig(
              characterTheme: id,
              themeMode: id.defaultBrightness == Brightness.light
                  ? ThemeModeChoice.light
                  : ThemeModeChoice.dark,
            ),
            platformBrightness: id.defaultBrightness,
          ),
          home: Scaffold(
            body: KadakNeonButton(
              label: 'Select',
              variant: KadakNeonButtonVariant.premiumCta,
              onPressed: () {},
            ),
          ),
        ),
      );
      final ink = tester.widget<Ink>(find.byType(Ink));
      final gradient =
          (ink.decoration! as BoxDecoration).gradient! as LinearGradient;
      final fg = tester.widget<Text>(find.text('Select')).style!.color!;
      for (final c in gradient.colors) {
        expect(
          contrast(fg, c),
          greaterThan(4.5),
          reason: '$id gradient $c par text',
        );
      }
    }
  });
}
