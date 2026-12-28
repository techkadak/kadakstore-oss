// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/logic/featured_logic.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/headline_ticker.dart';

Widget themed(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: buildKadakTheme(
        const ThemeStudioConfig(),
        platformBrightness: Brightness.dark,
      ),
      home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
    ),
  );
}

const announcement =
    '📢 Rohit ka announcement: kal se roz naye free open-source apps '
    'KadakStore mein sabse pehle milenge, website par bhi live honge!';
const headlines = [
  announcement,
  '367 apps library mein hain',
  'Aaj ke naye apps aa gaye',
];

void main() {
  group('headline announcement ticker (v3.15.1)', () {
    testWidgets('classic marquee: lambi headline copies overlap nahi karti', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        themed(
          const HeadlineTicker(
            headlines: headlines,
            design: HeadlineDesign.classicMarquee,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      final joined = headlines.join('   •   ');
      final copies = find.text(joined);
      expect(copies, findsWidgets);
      // Har copy ki chaudaai aur agle copy se doori: doori
      // chaudaai se kam hui toh text ek dusre par chadhega.
      final rects = [
        for (var i = 0; i < copies.evaluate().length; i++)
          tester.getRect(copies.at(i)),
      ]..sort((a, b) => a.left.compareTo(b.left));
      for (var i = 1; i < rects.length; i++) {
        expect(
          rects[i].left - rects[i - 1].left,
          greaterThanOrEqualTo(rects[i - 1].width),
          reason: 'copy $i pichli copy par chadhi hui hai',
        );
      }
      // Announcement poora text mein hai, kata hua nahi.
      expect(joined, contains('Rohit ka announcement'));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('scroll hota hai: samay ke saath text khisakta hai', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        themed(
          const HeadlineTicker(
            headlines: headlines,
            design: HeadlineDesign.classicMarquee,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      final joined = headlines.join('   •   ');
      final before = tester.getRect(find.text(joined).first).left;
      await tester.pump(const Duration(seconds: 2));
      final after = tester.getRect(find.text(joined).first).left;
      expect(after, lessThan(before), reason: 'ticker scroll nahi ho raha');
      await tester.pumpWidget(const SizedBox.shrink());
    });

    for (final design in [
      HeadlineDesign.waveGlowMarquee,
      HeadlineDesign.boldBannerRotation,
      HeadlineDesign.slideCardNews,
      HeadlineDesign.typewriterReveal,
    ]) {
      testWidgets('${design.name}: lambi headline kat-ti nahi, scroll hoti hai', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          themed(HeadlineTicker(headlines: headlines, design: design)),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: design.name);
        // Marquee fallback: poora joined text maujood hai.
        expect(
          find.text(headlines.join('   •   ')),
          findsWidgets,
          reason: '${design.name} mein announcement kat raha hai',
        );
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }

    testWidgets('chip marquee: copies overlap nahi karti', (tester) async {
      tester.view.physicalSize = const Size(390, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        themed(
          const HeadlineTicker(
            headlines: headlines,
            design: HeadlineDesign.neonChipMarquee,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      final chips = find.text(announcement);
      expect(chips, findsWidgets);
      final rects = [
        for (var i = 0; i < chips.evaluate().length; i++)
          tester.getRect(chips.at(i)),
      ]..sort((a, b) => a.left.compareTo(b.left));
      for (var i = 1; i < rects.length; i++) {
        expect(
          rects[i].left,
          greaterThanOrEqualTo(rects[i - 1].right),
          reason: 'chip copy $i overlap kar rahi hai',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });

    test('expiry: untilDate guzra toh headline active nahi', () {
      const h = CatalogHeadline(text: 'x', untilDate: '2026-12-29');
      expect(isHeadlineActive(h, DateTime(2026, 12, 29, 23, 59)), isTrue);
      expect(isHeadlineActive(h, DateTime(2026, 12, 30)), isFalse);
      // Clear = null headline, kabhi active nahi.
      expect(isHeadlineActive(null, DateTime(2026, 12, 28)), isFalse);
    });
  });
}
