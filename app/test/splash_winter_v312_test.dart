// v3.12.0 — Frost Fern Reveal winter opening tests.
// Winter active ho toh 3600ms fern opening (v3.15.0: barf ->
// icon reveal+hold -> home, hard cap 4000), baaki
// themes par purana text intro; tap-skip/reduced/intro-off/max-perf
// static ya turant exit; sound gates (master/intro/sync window) aur
// tap-skip par native stop. Fern generator seeded + budget mein.
import 'dart:async';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kadakstore_oss/core/network/app_catalog_service.dart';
import 'package:kadakstore_oss/core/network/backend_api_service.dart';
import 'package:kadakstore_oss/core/network/firebase_service.dart';
import 'package:kadakstore_oss/core/network/github_api_service.dart';
import 'package:kadakstore_oss/core/platform/android_platform_service.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/responsive/kadak_performance_mode.dart';
import 'package:kadakstore_oss/core/storage/local_database.dart';
import 'package:kadakstore_oss/core/storage/settings_controller.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/splash_onboarding/splash_onboarding_screen.dart';
import 'package:kadakstore_oss/features/splash_onboarding/winter_opening.dart';
import 'package:kadakstore_oss/features/streak/models/streak_sound_models.dart';
import 'package:kadakstore_oss/features/streak/providers/streak_provider.dart';
import 'package:kadakstore_oss/features/streak/services/streak_sound_manager.dart';

enum InitMode { ok, hang, throwError }

Future<void> behave(InitMode mode) => switch (mode) {
  InitMode.ok => Future<void>.value(),
  InitMode.hang => Completer<void>().future,
  InitMode.throwError => Future<void>.error(StateError('init fail')),
};

class FakeSettings extends SettingsController {
  final InitMode mode;
  FakeSettings(this.mode, AppPreferencesState preset) {
    state = preset;
  }
  @override
  Future<void> init() => behave(mode);
}

/// Settings der se load: pehle default (non-winter) state, gate khulne
/// par winter prefs — asal slow-settings launch jaisa.
class LateSettings extends SettingsController {
  final Completer<void> gate;
  final AppPreferencesState latePrefs;
  LateSettings(this.gate, this.latePrefs, AppPreferencesState initial) {
    state = initial;
  }
  @override
  Future<void> init() async {
    await gate.future;
    state = latePrefs;
  }
}

class FakeAuth extends AuthController {
  final InitMode mode;
  FakeAuth(SettingsController settings, this.mode)
    : super(BackendApiService(settings), FirebaseService(), settings);
  @override
  Future<void> init() => behave(mode);
}

class FakeDownloads extends DownloadManagerController {
  final InitMode mode;
  FakeDownloads(SettingsController settings, Ref ref, this.mode)
    : super(
        LocalDatabase(),
        AndroidPlatformService(),
        BackendApiService(settings),
        ref,
      );
  @override
  Future<void> init() => behave(mode);
}

class FakeStreak extends StreakController {
  final InitMode mode;
  FakeStreak(Ref ref, this.mode) : super(ref: ref, db: LocalDatabase());
  @override
  Future<void> init() => behave(mode);
}

class FakeSound extends StreakSoundManager {
  final Completer<void>? gate;
  FakeSound(StreakSoundSettings settings, {this.gate})
    : super(autoInit: false) {
    state = settings;
  }
  @override
  Future<void> init() => gate?.future ?? Future<void>.value();
}

class FakeCatalog extends CatalogController {
  FakeCatalog(SettingsController settings, Ref ref)
    : super(
        LocalDatabase(),
        GitHubApiService(readPat: () async => null),
        BackendApiService(settings),
        AndroidPlatformService(),
        AppCatalogService(),
        ref,
      );
  @override
  Future<void> init() async {}
}

class FakeUpdater extends SelfUpdaterController {
  FakeUpdater(SettingsController settings, Ref ref)
    : super(
        GitHubApiService(readPat: () async => null),
        AndroidPlatformService(),
        LocalDatabase(),
        ref,
      );
  @override
  Future<void> initAndCheck({bool autoOnly = true}) async {}
}

ThemeStudioConfig winterConfig([
  WinterVariant variant = WinterVariant.heavyFrost,
]) => ThemeStudioConfig(
  premiumColorTheme: PremiumColorTheme.winterWonderland,
  winterVariant: variant,
  characterThemeChosen: true,
);

AppPreferencesState preset({
  bool showIntro = true,
  ThemeStudioConfig? theme,
  KadakPerformanceMode performanceMode = KadakPerformanceMode.auto,
}) => AppPreferencesState(
  theme: theme ?? winterConfig(),
  onboardingCompleted: true,
  autoCheckSelfUpdates: false,
  showIntroAnimation: showIntro,
  performanceMode: performanceMode,
);

Widget harness({
  InitMode settingsMode = InitMode.ok,
  InitMode backgroundMode = InitMode.ok,
  AppPreferencesState? prefs,
  bool tickerEnabled = true,
  StreakSoundSettings sound = const StreakSoundSettings(),
  Completer<void>? soundGate,
  Completer<void>? settingsGate,
  AppPreferencesState? latePrefs,
}) {
  final effectivePrefs = prefs ?? preset();
  final SettingsController settings = settingsGate != null
      ? LateSettings(settingsGate, latePrefs ?? preset(), effectivePrefs)
      : FakeSettings(settingsMode, effectivePrefs);
  final router = GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) =>
            TickerMode(enabled: tickerEnabled, child: const SplashScreen()),
      ),
      GoRoute(
        path: '/discover',
        builder: (_, _) => const Scaffold(body: Text('HOME')),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const Scaffold(body: Text('ONBOARDING')),
      ),
      GoRoute(
        path: '/character-themes',
        builder: (_, _) => const Scaffold(body: Text('THEMES')),
      ),
    ],
  );
  return ProviderScope(
    overrides: [
      settingsProvider.overrideWith((ref) => settings),
      authProvider.overrideWith((ref) => FakeAuth(settings, backgroundMode)),
      downloadManagerProvider.overrideWith(
        (ref) => FakeDownloads(settings, ref, backgroundMode),
      ),
      streakProvider.overrideWith((ref) => FakeStreak(ref, backgroundMode)),
      streakSoundProvider.overrideWith(
        (ref) => FakeSound(sound, gate: soundGate),
      ),
      catalogProvider.overrideWith((ref) => FakeCatalog(settings, ref)),
      selfUpdaterProvider.overrideWith((ref) => FakeUpdater(settings, ref)),
    ],
    child: MaterialApp.router(
      theme: buildKadakTheme(
        effectivePrefs.theme,
        platformBrightness: Brightness.dark,
      ),
      routerConfig: router,
      builder: (context, child) => KadakPerformanceScope(
        mode: effectivePrefs.performanceMode,
        child: child ?? const SizedBox.shrink(),
      ),
    ),
  );
}

Future<void> pumpMs(WidgetTester tester, int totalMs) async {
  var elapsed = 0;
  while (elapsed < totalMs) {
    await tester.pump(const Duration(milliseconds: 100));
    elapsed += 100;
  }
}

/// Sound play asli file IO + channel se jaata hai — real async ko
/// mauka do, phir fake zone flush karo.
Future<void> flushRealAsync(WidgetTester tester) async {
  // Har IO step (exists -> write -> channel) ek real-async + fake-zone
  // microtask cycle maangta hai. 6 cycle CI ke slow runner par kabhi
  // kam pad jaate the (sound call assert se pehle nahi pahunchta tha),
  // isliye zyada cycle — assertion wahi sakht hai, sirf wait lamba hai.
  for (var i = 0; i < 24; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
}

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  final platformCalls = <MethodCall>[];
  late Directory tempDir;

  setUp(() {
    platformCalls.clear();
    tempDir = Directory.systemTemp.createTempSync('kadak_winter_test');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.techkadak.kadakstore/platform'),
      (call) async {
        platformCalls.add(call);
        return true;
      },
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => tempDir.path,
    );
  });

  tearDown(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.techkadak.kadakstore/platform'),
      null,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      null,
    );
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  List<MethodCall> callsNamed(String method) =>
      platformCalls.where((c) => c.method == method).toList();

  group('fern generator (shudh function)', () {
    const size = Size(360, 800);

    test('deterministic: same seed+size = same segments', () {
      final a = generateWinterOpeningGeometry(
        size: size,
        variant: WinterVariant.heavyFrost,
        balanced: false,
      );
      final b = generateWinterOpeningGeometry(
        size: size,
        variant: WinterVariant.heavyFrost,
        balanced: false,
      );
      expect(a.segments.length, b.segments.length);
      expect(a.segments.first.start, b.segments.first.start);
      expect(a.segments.last.end, b.segments.last.end);
      expect(a.segments, isNotEmpty);
    });

    test('budget: High ≤900, Balanced ≤450, har variant', () {
      for (final variant in WinterVariant.values) {
        final high = generateWinterOpeningGeometry(
          size: size,
          variant: variant,
          balanced: false,
        );
        final balanced = generateWinterOpeningGeometry(
          size: size,
          variant: variant,
          balanced: true,
        );
        expect(
          high.segments.length,
          lessThanOrEqualTo(900),
          reason: '$variant',
        );
        expect(
          balanced.segments.length,
          lessThanOrEqualTo(450),
          reason: '$variant balanced',
        );
        expect(high.flakes.length, lessThanOrEqualTo(90));
        expect(balanced.flakes.length, lessThanOrEqualTo(45));
        expect(high.sparkles.length, lessThanOrEqualTo(24));
        expect(balanced.sparkles.length, lessThanOrEqualTo(12));
      }
    });

    test('birth/grow samay beats ke andar, center zone saaf', () {
      for (final variant in WinterVariant.values) {
        final g = generateWinterOpeningGeometry(
          size: size,
          variant: variant,
          balanced: false,
        );
        for (final s in g.segments) {
          expect(s.birthMs, greaterThanOrEqualTo(500), reason: '$variant');
          expect(s.birthMs + s.growMs, lessThanOrEqualTo(1900));
          expect(winterOpeningInClearZone(s.start, size), isFalse);
          expect(winterOpeningInClearZone(s.end, size), isFalse);
        }
      }
    });

    test('generation taper: bachche patle, density variant ke hisaab se', () {
      final g = generateWinterOpeningGeometry(
        size: size,
        variant: WinterVariant.heavyFrost,
        balanced: false,
      );
      double maxWidth(int gen) => g.segments
          .where((s) => s.generation == gen)
          .map((s) => s.width)
          .fold(0.0, (a, b) => a > b ? a : b);
      expect(maxWidth(0), greaterThan(maxWidth(1)));
      expect(maxWidth(1), greaterThan(maxWidth(2)));

      int count(WinterVariant v) => generateWinterOpeningGeometry(
        size: size,
        variant: v,
        balanced: false,
      ).segments.length;
      expect(
        count(WinterVariant.snowstorm),
        greaterThan(count(WinterVariant.softFrost)),
      );
    });

    test('har variant ke tagline rang navy par readable', () {
      for (final variant in WinterVariant.values) {
        expect(
          contrast(const Color(0xFFBFE3F5), variant.spec.bgBottom),
          greaterThan(4.5),
          reason: '$variant tagline',
        );
        expect(
          contrast(Colors.white, variant.spec.bgTop),
          greaterThan(4.5),
          reason: '$variant wordmark',
        );
      }
    });
  });

  testWidgets('winter active: barf -> icon hold -> 3600ms par home', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pump();
    expect(find.byType(WinterOpeningView), findsOneWidget);
    expect(find.byType(Image), findsWidgets); // scene + texture + logo
    expect(find.bySemanticsLabel('Kadak Store'), findsOneWidget);
    // Icon reveal/hold ke dauraan home nahi khulna chahiye —
    // icon proper dikhe, gayab na ho (v3.15.0 Rohit fix).
    await pumpMs(tester, 2400);
    expect(find.text('HOME'), findsNothing);
    expect(find.byKey(const Key('winter-opening-logo')), findsOneWidget);
    await pumpMs(tester, 900); // kul ~3.3s, icon abhi hold mein
    expect(find.text('HOME'), findsNothing);
    await pumpMs(tester, 700); // kul ~4s ke andar home pakka
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('splash scene uses the winter logo with soft ring glow', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pump();
    await pumpMs(tester, 2400); // barf ke baad icon reveal/hold
    // Barf/fern painter scene mein exactly ek hai.
    final paints = find.descendant(
      of: find.byType(WinterOpeningView),
      matching: find.byType(CustomPaint),
    );
    expect(paints, findsOneWidget);
    expect(
      tester.widget<CustomPaint>(paints).painter,
      isA<WinterOpeningPainter>(),
    );
    // Asal winter logo frost ring + soft glow ke saath dikhta hai.
    final logo = find.byKey(const Key('winter-opening-logo'));
    expect(logo, findsOneWidget);
    final container = tester.widget<Container>(logo);
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.border, isNotNull);
    expect(decoration.boxShadow, isNotEmpty);
    expect(decoration.boxShadow!.single.blurRadius, greaterThan(0));
    expect(
      find.descendant(of: logo, matching: find.byType(Image)),
      findsOneWidget,
    );
    await pumpMs(tester, 1600);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('non-winter theme: purana text intro, fern nahi', (tester) async {
    await tester.pumpWidget(
      harness(
        prefs: preset(
          theme: const ThemeStudioConfig(characterThemeChosen: true),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(WinterOpeningView), findsNothing);
    expect(find.byType(Image), findsNothing);
    await pumpMs(tester, 1900);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('winter hard cap: ticker atki ho toh 4000ms par home', (
    tester,
  ) async {
    await tester.pumpWidget(harness(tickerEnabled: false));
    await tester.pump();
    await pumpMs(tester, 3700);
    expect(find.text('HOME'), findsNothing);
    await pumpMs(tester, 500);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('tap-skip winter: turant home + sound stop call', (tester) async {
    await tester.pumpWidget(
      harness(sound: const StreakSoundSettings(masterEnabled: true)),
    );
    await tester.pump();
    await pumpMs(tester, 600);
    await tester.tapAt(const Offset(200, 400));
    await tester.pump();
    await flushRealAsync(tester);
    expect(find.text('HOME'), findsOneWidget);
    expect(callsNamed('stopSoundFile'), isNotEmpty);
  });

  testWidgets('reduced motion + winter: static frame, jaldi exit, no sound', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(
      harness(sound: const StreakSoundSettings(masterEnabled: true)),
    );
    await tester.pump();
    expect(find.byType(WinterOpeningView), findsOneWidget);
    await pumpMs(tester, 600);
    await flushRealAsync(tester);
    expect(find.text('HOME'), findsOneWidget);
    expect(callsNamed('playSoundFile'), isEmpty);
  });

  testWidgets('intro OFF + winter: static, jaldi exit', (tester) async {
    await tester.pumpWidget(harness(prefs: preset(showIntro: false)));
    await tester.pump();
    expect(find.byType(WinterOpeningView), findsOneWidget);
    await pumpMs(tester, 600);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('Maximum Performance + winter: static frame', (tester) async {
    await tester.pumpWidget(
      harness(
        prefs: preset(performanceMode: KadakPerformanceMode.maximumPerformance),
      ),
    );
    await tester.pump();
    expect(find.byType(WinterOpeningView), findsOneWidget);
    await pumpMs(tester, 600);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('init throw + winter: splash phir bhi nikal jaye', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        settingsMode: InitMode.throwError,
        backgroundMode: InitMode.throwError,
      ),
    );
    await tester.pump();
    await pumpMs(tester, 3900);
    expect(find.text('HOME'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chaaron variant 360x800 par render, overflow nahi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    for (final variant in WinterVariant.values) {
      await tester.pumpWidget(
        harness(prefs: preset(theme: winterConfig(variant))),
      );
      await tester.pump();
      await pumpMs(tester, 900);
      expect(
        find.byType(WinterOpeningView),
        findsOneWidget,
        reason: '$variant',
      );
      expect(tester.takeException(), isNull, reason: '$variant');
      await pumpMs(tester, 3000);
      expect(find.text('HOME'), findsOneWidget, reason: '$variant');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  testWidgets('landscape winter: overflow nahi, home mile', (tester) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness());
    await tester.pump();
    await pumpMs(tester, 1200);
    expect(find.byType(WinterOpeningView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await pumpMs(tester, 2700);
    expect(find.text('HOME'), findsOneWidget);
  });

  group('sound gates', () {
    testWidgets('master ON + winter: winter sound play call', (tester) async {
      await tester.pumpWidget(
        harness(sound: const StreakSoundSettings(masterEnabled: true)),
      );
      await tester.pump();
      await flushRealAsync(tester);
      final plays = callsNamed('playSoundFile');
      expect(plays, hasLength(1));
      final args = plays.single.arguments as Map;
      expect(args['path'] as String, contains('intro_winter_frost.ogg'));
      await pumpMs(tester, 3900);
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('master OFF (default): koi play nahi', (tester) async {
      await tester.pumpWidget(harness());
      await tester.pump();
      await flushRealAsync(tester);
      expect(callsNamed('playSoundFile'), isEmpty);
      await pumpMs(tester, 3900);
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('intro sound OFF: master ON par bhi chup', (tester) async {
      await tester.pumpWidget(
        harness(
          sound: const StreakSoundSettings(
            masterEnabled: true,
            introEnabled: false,
          ),
        ),
      );
      await tester.pump();
      await flushRealAsync(tester);
      expect(callsNamed('playSoundFile'), isEmpty);
      await pumpMs(tester, 3900);
      expect(find.text('HOME'), findsOneWidget);
    });

    testWidgets('sound prefs der se (>400ms): sync ke liye skip', (
      tester,
    ) async {
      final gate = Completer<void>();
      await tester.pumpWidget(
        harness(
          sound: const StreakSoundSettings(masterEnabled: true),
          soundGate: gate,
        ),
      );
      await tester.pump();
      await pumpMs(tester, 700);
      gate.complete();
      await tester.pump();
      await flushRealAsync(tester);
      expect(callsNamed('playSoundFile'), isEmpty);
      await pumpMs(tester, 3300);
      expect(find.text('HOME'), findsOneWidget);
    });
  });

  // CODEX QA v3.12.0 regression: settings 150ms fallback ke baad aaye
  // toh text intro lock ho chuka hota hai — winter prefs baad mein
  // milne par bhi winter chime text intro par nahi bajni chahiye aur
  // hard cap 2500 hi rehna chahiye (4000 sirf asal winter path par).
  testWidgets('late settings: text intro lock, winter sound nahi', (
    tester,
  ) async {
    final gate = Completer<void>();
    await tester.pumpWidget(
      harness(
        prefs: preset(
          theme: const ThemeStudioConfig(characterThemeChosen: true),
        ),
        settingsGate: gate,
        sound: const StreakSoundSettings(masterEnabled: true),
      ),
    );
    await tester.pump();
    await pumpMs(tester, 200); // 150ms fallback: text intro lock
    expect(find.byType(WinterOpeningView), findsNothing);
    gate.complete();
    await tester.pump();
    await flushRealAsync(tester);
    final plays = callsNamed('playSoundFile');
    expect(plays, hasLength(1));
    final args = plays.single.arguments as Map;
    expect(args['path'] as String, contains('intro_k_morph.ogg'));
    expect(find.byType(WinterOpeningView), findsNothing);
    await pumpMs(tester, 2100); // cap (2500) se pehle home
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('late settings: hard cap 2500 hi, 4000 nahi', (tester) async {
    final gate = Completer<void>();
    await tester.pumpWidget(
      harness(
        prefs: preset(
          theme: const ThemeStudioConfig(characterThemeChosen: true),
        ),
        settingsGate: gate,
        tickerEnabled: false, // animation atki, sirf hard cap nikale
      ),
    );
    await tester.pump();
    await pumpMs(tester, 200);
    gate.complete();
    await tester.pump();
    await pumpMs(tester, 2200); // kul ~2400ms
    expect(find.text('HOME'), findsNothing);
    await pumpMs(tester, 300); // kul ~2700ms > 2500 cap
    expect(find.text('HOME'), findsOneWidget);
  });
}
