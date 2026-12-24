// v3.7.0 — text-only intro + stuck-fix tests.
// Splash kabhi atakna nahi chahiye: init hang/throw kare tab bhi
// hard cap par home khule, intro mein koi Image na ho, reduced
// motion/intro-off par static frame jaldi nikle, aur rang character
// theme ke tokens se aayein.
import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kadakstore_oss/core/effects/kadak_loader.dart';
import 'package:kadakstore_oss/core/network/app_catalog_service.dart';
import 'package:kadakstore_oss/core/network/backend_api_service.dart';
import 'package:kadakstore_oss/core/network/firebase_service.dart';
import 'package:kadakstore_oss/core/network/github_api_service.dart';
import 'package:kadakstore_oss/core/platform/android_platform_service.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/storage/local_database.dart';
import 'package:kadakstore_oss/core/storage/settings_controller.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/splash_onboarding/splash_onboarding_screen.dart';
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
  final Completer<void>? gate;
  FakeSettings(this.mode, AppPreferencesState preset, {this.gate}) {
    state = preset;
  }
  @override
  Future<void> init() => gate?.future ?? behave(mode);
}

class FakeAuth extends AuthController {
  final InitMode mode;
  final void Function()? onInit;
  FakeAuth(SettingsController settings, this.mode, {this.onInit})
    : super(BackendApiService(settings), FirebaseService(), settings);
  @override
  Future<void> init() {
    onInit?.call();
    return behave(mode);
  }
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
  FakeSound() : super(autoInit: false);
  @override
  Future<void> init() async {}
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

AppPreferencesState preset({
  bool showIntro = true,
  ThemeStudioConfig theme = const ThemeStudioConfig(characterThemeChosen: true),
}) => AppPreferencesState(
  theme: theme,
  onboardingCompleted: true,
  autoCheckSelfUpdates: false,
  showIntroAnimation: showIntro,
);

Widget harness({
  InitMode settingsMode = InitMode.ok,
  InitMode backgroundMode = InitMode.ok,
  AppPreferencesState? prefs,
  ThemeData? theme,
  bool tickerEnabled = true,
  Completer<void>? settingsGate,
  void Function()? onAuthInit,
}) {
  final settings = FakeSettings(
    settingsMode,
    prefs ?? preset(),
    gate: settingsGate,
  );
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
      authProvider.overrideWith(
        (ref) => FakeAuth(settings, backgroundMode, onInit: onAuthInit),
      ),
      downloadManagerProvider.overrideWith(
        (ref) => FakeDownloads(settings, ref, backgroundMode),
      ),
      streakProvider.overrideWith((ref) => FakeStreak(ref, backgroundMode)),
      streakSoundProvider.overrideWith((ref) => FakeSound()),
      catalogProvider.overrideWith((ref) => FakeCatalog(settings, ref)),
      selfUpdaterProvider.overrideWith((ref) => FakeUpdater(settings, ref)),
    ],
    child: MaterialApp.router(
      theme:
          theme ??
          buildKadakTheme(
            const ThemeStudioConfig(characterThemeChosen: true),
            platformBrightness: Brightness.dark,
          ),
      routerConfig: router,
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

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  testWidgets('text-only intro: koi Image nahi, animation ke baad home', (
    tester,
  ) async {
    await tester.pumpWidget(harness());
    await tester.pump();
    expect(find.byType(Image), findsNothing);
    expect(find.bySemanticsLabel('Kadak Store'), findsOneWidget);
    expect(find.text('Tech dekho nahi, tech ko kadak banao!'), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
    await pumpMs(tester, 1800);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('sab init hang: tap-skip jawab de, timeout par home', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(settingsMode: InitMode.hang, backgroundMode: InitMode.hang),
    );
    await tester.pump();
    await pumpMs(tester, 400);
    expect(find.text('HOME'), findsNothing);
    // Tap: animation final frame par jump, ready na ho toh patli
    // indeterminate bar — frozen screen nahi.
    await tester.tapAt(const Offset(400, 300));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
    // Settings 800ms timeout par gate khul jata hai — hard cap se
    // pehle hi home, chahe koi init kabhi complete na ho.
    await pumpMs(tester, 700);
    expect(find.text('HOME'), findsOneWidget);
    // Auth grace timer (3s) bhi nikal jaye, pending na bache.
    await pumpMs(tester, 2200);
  });

  testWidgets('hard cap: animation atki ho tab bhi 2500ms par home', (
    tester,
  ) async {
    // Ticker band = intro animation kabhi complete nahi hogi —
    // hard cap hi bachaega.
    await tester.pumpWidget(harness(tickerEnabled: false));
    await tester.pump();
    await pumpMs(tester, 2400);
    expect(find.text('HOME'), findsNothing);
    await pumpMs(tester, 300);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('init throw karein toh bhi splash nikal jaye', (tester) async {
    await tester.pumpWidget(
      harness(
        settingsMode: InitMode.throwError,
        backgroundMode: InitMode.throwError,
      ),
    );
    await tester.pump();
    await pumpMs(tester, 1900);
    expect(find.text('HOME'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion: static frame, jaldi exit', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(harness());
    await tester.pump();
    expect(find.byType(Image), findsNothing);
    await pumpMs(tester, 600);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('intro setting OFF: static frame, jaldi exit', (tester) async {
    await tester.pumpWidget(harness(prefs: preset(showIntro: false)));
    await tester.pump();
    await pumpMs(tester, 600);
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('character theme rang tokens se (White Silver light)', (
    tester,
  ) async {
    const config = ThemeStudioConfig(
      characterTheme: CharacterThemeId.whiteSilver,
      characterThemeChosen: true,
      themeMode: ThemeModeChoice.light,
    );
    final theme = buildKadakTheme(config, platformBrightness: Brightness.dark);
    final tokens = theme.extension<KadakDesignTokens>()!;
    await tester.pumpWidget(
      harness(
        settingsMode: InitMode.hang,
        prefs: preset(theme: config),
        theme: theme,
      ),
    );
    await tester.pump();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, tokens.bgTop);
    final tagline = tester.widget<Text>(
      find.text('Tech dekho nahi, tech ko kadak banao!'),
    );
    expect(tagline.style?.color, tokens.textSecondary);
    expect(contrast(tokens.textPrimary, tokens.bgTop), greaterThan(4.5));
    // Hard cap + auth grace se saaf band karo, pending timer na bache.
    await pumpMs(tester, 3200);
    expect(find.text('HOME'), findsOneWidget);
  });

  test('har character theme ke intro rang readable hain', () {
    for (final id in CharacterThemeId.values) {
      for (final mode in ThemeModeChoice.values) {
        if (mode == ThemeModeChoice.system) continue;
        final theme = buildKadakTheme(
          ThemeStudioConfig(
            characterTheme: id,
            characterThemeChosen: true,
            themeMode: mode,
          ),
          platformBrightness: Brightness.dark,
        );
        final tokens = theme.extension<KadakDesignTokens>()!;
        expect(
          contrast(tokens.textPrimary, tokens.bgTop),
          greaterThan(4.5),
          reason: '$id $mode title',
        );
        expect(
          contrast(tokens.textSecondary, tokens.bgBottom),
          greaterThan(3.0),
          reason: '$id $mode tagline',
        );
      }
    }
  });

  // QA regression (v3.7.1): settings splash-exit ke BAAD complete ho
  // toh bhi auth/cloud-sync shuru hona chahiye — disposed splash ke
  // ref se auth kabhi start hi nahi hota tha.
  testWidgets('settings late complete: exit ke baad bhi auth shuru', (
    tester,
  ) async {
    final gate = Completer<void>();
    var authCalls = 0;
    await tester.pumpWidget(
      harness(settingsGate: gate, onAuthInit: () => authCalls++),
    );
    await tester.pump();
    await tester.tapAt(const Offset(400, 300)); // tap-skip
    await pumpMs(tester, 900); // 800ms settings timeout par home
    expect(find.text('HOME'), findsOneWidget);
    expect(authCalls, 0);
    gate.complete(); // settings ab load hui, splash dispose ho chuka
    await tester.pump();
    await tester.pump();
    expect(authCalls, 1);
    expect(tester.takeException(), isNull);
  });

  // QA regression (v3.7.1): settings kabhi complete na ho toh auth
  // poori launch ke liye band nahi rehna chahiye — grace ke baad
  // background mein shuru ho jaye.
  testWidgets('settings hang: grace ke baad auth phir bhi shuru', (
    tester,
  ) async {
    var authCalls = 0;
    await tester.pumpWidget(
      harness(
        settingsMode: InitMode.hang,
        onAuthInit: () => authCalls++,
      ),
    );
    await tester.pump();
    await tester.tapAt(const Offset(400, 300));
    await pumpMs(tester, 900);
    expect(find.text('HOME'), findsOneWidget);
    expect(authCalls, 0);
    await pumpMs(tester, 2600); // auth grace (3s) paar
    expect(authCalls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('360px chhoti screen: KADAK STORE overflow nahi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness(settingsMode: InitMode.hang));
    await tester.pump();
    await pumpMs(tester, 600);
    expect(find.bySemanticsLabel('Kadak Store'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await pumpMs(tester, 2700); // hard cap + auth grace se saaf band
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('LaunchFxOverlay splash par suppress', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LaunchFxOverlay(suppressLaunch: true, child: Text('SPLASH')),
      ),
    );
    await tester.pump();
    expect(find.text('SPLASH'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(LaunchFxOverlay),
        matching: find.byType(CustomPaint),
      ),
      findsNothing,
    );
  });
}
