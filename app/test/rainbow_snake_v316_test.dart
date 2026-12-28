// Rainbow Snake (v3.16.0): 7va selectable card animation —
// border par ghumta rainbow snake, scroll par fast.
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/kadak_card_fx.dart';

void main() {
  group('rainbow snake style', () {
    test('7va style hai, naam Rainbow Snake, persist roundtrip', () {
      expect(CardAnimationStyle.values.length, 7);
      expect(CardAnimationStyle.rainbowSnake.label, 'Rainbow Snake');
      const config = ThemeStudioConfig();
      final chosen = config.copyWith(
        cardAnimationStyle: CardAnimationStyle.rainbowSnake,
      );
      final restored = ThemeStudioConfig.fromJson(chosen.toJson());
      expect(restored.cardAnimationStyle, CardAnimationStyle.rainbowSnake);
      // Purani pasand (bina field) default Card Snow hi rahe.
      final oldJson = config.toJson()..remove('cardAnimationStyle');
      expect(
        ThemeStudioConfig.fromJson(oldJson).cardAnimationStyle,
        CardAnimationStyle.cardSnow,
      );
    });

    test('painter har phase par bina error paint karta hai', () {
      for (final phase in [0.0, 0.25, 0.5, 0.9, 0.99]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        KadakCardFxPainter(
          style: CardAnimationStyle.rainbowSnake,
          phase: phase,
          seed: 7,
          primary: Colors.green,
          secondary: Colors.teal,
          accent: Colors.lime,
          radius: 20,
        ).paint(canvas, const Size(320, 120));
        final picture = recorder.endRecording();
        expect(picture, isNotNull);
        picture.dispose();
      }
    });

    testWidgets('scroll wale card par snake effect lagta hai', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(
              cardAnimationStyle: CardAnimationStyle.rainbowSnake,
            ),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            body: ListView.builder(
              itemCount: 20,
              itemBuilder: (context, i) => SizedBox(
                height: 120,
                child: KadakCardFx(
                  seed: i,
                  child: Card(child: Text('Card $i')),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('card-fx-rainbowSnake')), findsWidgets);
      // Tez scroll — snake speed boost wala raasta chale, crash nahi.
      await tester.fling(find.byType(ListView), const Offset(0, -600), 3000);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    });
  });
}
