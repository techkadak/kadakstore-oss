// v3.14.0: New Year 2027 countdown (live tick, celebration,
// auto-expire). Samay hamesha inject hota hai — test asal date par
// nirbhar nahi.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/new_year_banner_carousel.dart';
import 'package:kadakstore_oss/core/widgets/new_year_celebration.dart';
import 'package:kadakstore_oss/core/widgets/new_year_countdown.dart';

Widget _app(DateTime now, {double width = 390}) {
  return ProviderScope(
    child: MaterialApp(
      theme: buildKadakTheme(
        const ThemeStudioConfig(),
        platformBrightness: Brightness.dark,
      ),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: NewYearCountdownCard(nowProvider: () => now),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('New Year phase (IST target, UTC tulna)', () {
    test('28 Dec 2026 ko countdown', () {
      expect(
        newYearPhaseFor(DateTime.utc(2026, 12, 28, 12)),
        NewYearPhase.countdown,
      );
    });

    test('1 Jan 2027 00:00 IST se pehle ka pal countdown hai', () {
      // 31 Dec 18:29:59 UTC = 31 Dec 23:59:59 IST.
      expect(
        newYearPhaseFor(DateTime.utc(2026, 12, 31, 18, 29, 59)),
        NewYearPhase.countdown,
      );
    });

    test('1 Jan 2027 00:00 IST par celebration shuru', () {
      expect(
        newYearPhaseFor(DateTime.utc(2026, 12, 31, 18, 30)),
        NewYearPhase.celebration,
      );
    });

    test('celebration window ke andar celebration, baad mein hidden', () {
      final end = newYear2027TargetUtc.add(newYearCelebrationWindow);
      expect(
        newYearPhaseFor(end.subtract(const Duration(seconds: 1))),
        NewYearPhase.celebration,
      );
      expect(newYearPhaseFor(end), NewYearPhase.hidden);
      expect(newYearPhaseFor(DateTime.utc(2027, 6, 1)), NewYearPhase.hidden);
    });

    test('2 January 2027 aate hi sab hidden (Rohit)', () {
      // 2 Jan 00:00 IST = 1 Jan 18:30 UTC.
      expect(
        newYearPhaseFor(DateTime.utc(2027, 1, 1, 18, 29, 59)),
        NewYearPhase.celebration,
      );
      expect(
        newYearPhaseFor(DateTime.utc(2027, 1, 1, 18, 30)),
        NewYearPhase.hidden,
      );
      expect(
        newYearPhaseFor(DateTime.utc(2027, 1, 2, 12)),
        NewYearPhase.hidden,
      );
    });

    test('phone timezone alag ho toh bhi IST pal sahi', () {
      // Wahi pal local DateTime mein (test machine ka timezone jo
      // bhi ho, toUtc tulna sahi rakhta hai).
      final istMidnightAsUtc = DateTime.utc(2026, 12, 31, 18, 30);
      expect(
        newYearPhaseFor(istMidnightAsUtc.toLocal()),
        NewYearPhase.celebration,
      );
    });
  });

  group('New Year remaining calculation', () {
    test('28 Dec 12:00 UTC par 3 din 6 ghante 30 minute', () {
      final r = newYearRemaining(DateTime.utc(2026, 12, 28, 12));
      expect(r.days, 3);
      expect(r.hours, 6);
      expect(r.minutes, 30);
      expect(r.seconds, 0);
    });

    test('aakhri second', () {
      final r = newYearRemaining(DateTime.utc(2026, 12, 31, 18, 29, 59));
      expect(r, (days: 0, hours: 0, minutes: 0, seconds: 1));
    });

    test('target ke baad sab zero, negative kabhi nahi', () {
      final r = newYearRemaining(DateTime.utc(2027, 1, 5));
      expect(r, (days: 0, hours: 0, minutes: 0, seconds: 0));
    });
  });

  group('New Year countdown card widget', () {
    testWidgets('countdown dikhta hai, din/ghante/minute/second ke saath', (
      tester,
    ) async {
      await tester.pumpWidget(_app(DateTime.utc(2026, 12, 28, 12)));
      await tester.pump();
      expect(find.text('New Year 2027 Countdown'), findsOneWidget);
      expect(find.text('03'), findsOneWidget); // din
      expect(find.text('06'), findsOneWidget); // ghante
      expect(find.text('30'), findsOneWidget); // minute
      expect(find.text('Days'), findsOneWidget);
      expect(find.text('Hours'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('har second tick hota hai', (tester) async {
      var now = DateTime.utc(2026, 12, 31, 18, 29, 50);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildKadakTheme(
              const ThemeStudioConfig(),
              platformBrightness: Brightness.dark,
            ),
            home: Scaffold(body: NewYearCountdownCard(nowProvider: () => now)),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('10'), findsOneWidget); // 10 second bache
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('09'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('celebration state mein Happy New Year dikhta hai', (
      tester,
    ) async {
      await tester.pumpWidget(_app(DateTime.utc(2027, 1, 1, 10)));
      await tester.pump();
      expect(find.textContaining('HAPPY NEW YEAR 2027'), findsOneWidget);
      expect(find.text('New Year 2027 Countdown'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('expire ke baad card khud hide (kuch render nahi)', (
      tester,
    ) async {
      await tester.pumpWidget(_app(DateTime.utc(2027, 1, 10)));
      await tester.pump();
      expect(find.text('New Year 2027 Countdown'), findsNothing);
      expect(find.textContaining('HAPPY NEW YEAR'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final width in [320.0, 360.0, 390.0, 430.0]) {
      testWidgets('${width}px par overflow nahi (auto-adjust)', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _app(DateTime.utc(2026, 12, 28, 12), width: width - 32),
        );
        await tester.pump();
        expect(find.text('New Year 2027 Countdown'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('chhoti screen par bhi labels saaf', (tester) async {
      await tester.pumpWidget(_app(DateTime.utc(2026, 12, 28, 12), width: 300));
      await tester.pump();
      expect(find.text('Days'), findsOneWidget);
      expect(find.text('Seconds'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('New Year full-screen celebration', () {
    Widget celebrationApp({bool preview = false}) {
      return ProviderScope(
        child: MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: NewYearCelebrationScreen(preview: preview, autoClose: false),
        ),
      );
    }

    testWidgets('bada Happy New Year 2027, mute aur close button', (
      tester,
    ) async {
      await tester.pumpWidget(celebrationApp());
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('HAPPY NEW YEAR'), findsOneWidget);
      expect(find.text('2027'), findsOneWidget);
      // Sound master default OFF: screen chup khulegi, unmute dikhega.
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(find.text('Jashn Shuru Karo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('preview mein PREVIEW pill dikhta hai', (tester) async {
      debugNewYearNowOverride = DateTime.utc(2026, 12, 28, 12);
      addTearDown(() => debugNewYearNowOverride = null);
      await tester.pumpWidget(celebrationApp(preview: true));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining('PREVIEW'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('banner tap par celebration khulta hai', (tester) async {
      await tester.pumpWidget(_app(DateTime.utc(2027, 1, 1, 10)));
      await tester.pump();
      await tester.tap(find.textContaining('HAPPY NEW YEAR 2027'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('2027'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
  group('New Year banner carousel (pages swap, live countdown)', () {
    Widget carouselApp(DateTime now, {double width = 390}) {
      return ProviderScope(
        child: MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: NewYearBannerCarousel(nowProvider: () => now),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('pehla page character banner, dots 3', (tester) async {
      await tester.pumpWidget(carouselApp(DateTime.utc(2026, 12, 28, 12)));
      await tester.pump();
      expect(find.text('New Year'), findsOneWidget);
      expect(find.text('2027'), findsOneWidget);
      expect(find.textContaining('New Year, New Apps'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('~4 second mein page khud swap hota hai', (tester) async {
      await tester.pumpWidget(carouselApp(DateTime.utc(2026, 12, 28, 12)));
      await tester.pump();
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      // Dusra page: bada live countdown.
      expect(find.text('New Year 2027 Countdown'), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('Days'), findsOneWidget);
      expect(find.text('Seconds'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('countdown page par second LIVE tick hota hai', (tester) async {
      var now = DateTime.utc(2026, 12, 31, 18, 29, 50);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildKadakTheme(
              const ThemeStudioConfig(),
              platformBrightness: Brightness.dark,
            ),
            home: Scaffold(
              body: NewYearLiveCountdownBoxes(nowProvider: () => now),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('10'), findsOneWidget);
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('09'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('swipe se page badalta hai, teesra page explore', (
      tester,
    ) async {
      await tester.pumpWidget(carouselApp(DateTime.utc(2026, 12, 28, 12)));
      await tester.pump();
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('New Year 2027 Countdown'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 1200);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.textContaining('Naye Saal, Naye Apps'), findsOneWidget);
      expect(find.text('Explore Karo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final width in [320.0, 360.0, 430.0]) {
      testWidgets('carousel ${width}px par overflow nahi', (tester) async {
        await tester.pumpWidget(
          carouselApp(DateTime.utc(2026, 12, 28, 12), width: width - 32),
        );
        await tester.pump();
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('2 January ko carousel khud hide', (tester) async {
      await tester.pumpWidget(carouselApp(DateTime.utc(2027, 1, 2, 12)));
      await tester.pump();
      expect(find.text('New Year'), findsNothing);
      expect(find.byType(PageView), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
