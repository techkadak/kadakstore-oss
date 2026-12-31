// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/animations/kadak_animation_catalog.dart';
import 'package:kadakstore_oss/core/i18n/kadak_language.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';

void main() {
  test('har category mein 15 animation', () {
    expect(KadakAnimCategory.values.length, 14);
    for (final c in KadakAnimCategory.values) {
      expect(kadakAnimationCatalog[c]!.length, 15, reason: c.label);
      expect(kadakAnimationCatalog[c]!.toSet().length, 15);
    }
  });

  test('research theme/navigation/headline/download 15-15', () {
    expect(PremiumColorTheme.values.length, 20); // 8 UI + 12 anime
    expect(NavDesign.values.length, 11);
    expect(HeadlineDesign.values.length, 15);
    expect(DownloadAnimStyle.values.length, 15);
  });

  test('language switch save/load', () {
    const cfg = ThemeStudioConfig(
      language: KadakLanguage.hindi,
      animationSelections: {'card': 4, 'navigation': 9},
    );
    final back = ThemeStudioConfig.fromJson(cfg.toJson());
    expect(back.language, KadakLanguage.hindi);
    expect(back.animationSelections['card'], 4);
    expect(const KadakStrings(KadakLanguage.english).languageLabel, 'Language');
    expect(
      const KadakStrings(KadakLanguage.hindi).splashTagline,
      contains('कड़क'),
    );
  });

  testWidgets('category animation render hota hai', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: KadakCategoryAnimation(
          category: KadakAnimCategory.rgbCard,
          index: 4,
          child: Text('Kadak'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Kadak'), findsOneWidget);
  });
}
