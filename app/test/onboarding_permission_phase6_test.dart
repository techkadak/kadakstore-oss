// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kadakstore_oss/core/logic/phase6_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/kadak_empty_state.dart';
import 'package:kadakstore_oss/features/splash_onboarding/onboarding_screen.dart';
import 'package:kadakstore_oss/features/splash_onboarding/permission_setup_screen.dart';
import 'package:kadakstore_oss/features/updater/update_popup.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget themed(Widget child) {
  return ProviderScope(
    child: MaterialApp(
      theme: buildKadakTheme(
        const ThemeStudioConfig(),
        platformBrightness: Brightness.dark,
      ),
      home: child,
    ),
  );
}

GoRouter testRouter(Widget start) {
  return GoRouter(
    initialLocation: '/start',
    routes: [
      GoRoute(path: '/start', builder: (_, _) => start),
      GoRoute(
        path: '/permission-setup',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('SETUP-SCREEN'))),
      ),
      GoRoute(
        path: '/discover',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('DISCOVER-SCREEN'))),
      ),
      // v3.4.0: permission ke baad character selection (ek baar).
      GoRoute(
        path: '/character-themes',
        builder: (_, _) =>
            const Scaffold(body: Center(child: Text('CHARACTER-SCREEN'))),
      ),
    ],
  );
}

Widget routed(Widget start) {
  return ProviderScope(
    child: MaterialApp.router(
      theme: buildKadakTheme(
        const ThemeStudioConfig(),
        platformBrightness: Brightness.dark,
      ),
      routerConfig: testRouter(start),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 6 onboarding logic', () {
    test('6 slide, asal ginti, nakli daava nahi', () {
      final slides = buildOnboardingSlides(
        catalogAppCount: 278,
        directDownloadCount: 186,
        colorThemeCount:
            PremiumColorTheme.values.where((t) => !t.isAnime).length,
        animeThemeCount:
            PremiumColorTheme.values.where((t) => t.isAnime).length,
        navDesignCount: NavDesign.values.length,
      );
      expect(slides, hasLength(6));
      expect(slides[1].titleAccent, contains('278'));
      expect(slides[1].chips.join(' '), contains('186 direct download'));
      expect(slides[4].subtitle, contains('8 complete UI theme'));
      expect(slides[4].subtitle, contains('12 anime'));
      expect(slides[4].chips.join(' '), contains('12 anime themes'));
      expect(slides[4].subtitle, contains('11 bottom-nav'));
      final allText = slides
          .map(
            (s) => '${s.titleLead} ${s.titleAccent} ${s.subtitle} ${s.chips}',
          )
          .join(' ')
          .toLowerCase();
      for (final fake in [
        'huge',
        'top rated',
        'boost',
        '16-theme',
        '16 theme',
        'verified',
        '%',
      ]) {
        expect(allText, isNot(contains(fake)), reason: fake);
      }
      // Browser + Cleaner zikr asal hai.
      expect(allText, contains('miku browser'));
      expect(allText, contains('phone cleaner'));
    });

    test('ginti pata na ho toh number wala daava nahi banta', () {
      final slides = buildOnboardingSlides(
        catalogAppCount: 0,
        directDownloadCount: 0,
        colorThemeCount: 9,
        animeThemeCount: 9,
        navDesignCount: 6,
      );
      expect(slides[1].titleAccent, 'App Library');
      expect(slides[1].subtitle, isNot(contains('0 apps')));
      expect(slides[1].chips.join(' '), isNot(contains('direct download')));
    });
  });

  group('Phase 6 permission logic', () {
    test('sirf asal permission, storage/background nakli toggle nahi', () {
      expect(setupPermissionInfos, hasLength(3));
      final titles = setupPermissionInfos.map((i) => i.title).join(' ');
      expect(titles, isNot(contains('Storage')));
      expect(titles, isNot(contains('Background')));
      // Required sirf install hai; baaki recommended asal zaroorat se.
      final required = setupPermissionInfos.where((i) => i.isRequired);
      expect(required, hasLength(1));
      expect(required.single.kind, KadakSetupPermission.installUnknownApps);
      for (final info in setupPermissionInfos) {
        expect(info.reason, isNotEmpty);
        expect(info.deniedNote, isNotEmpty);
      }
    });

    test('permanent deny pehchan: pehle maanga + rationale band', () {
      expect(
        resolveGrantState(granted: false, askedBefore: false),
        PermissionGrantState.denied,
      );
      expect(
        resolveGrantState(
          granted: false,
          askedBefore: true,
          shouldShowRationale: true,
        ),
        PermissionGrantState.denied,
      );
      expect(
        resolveGrantState(
          granted: false,
          askedBefore: true,
          shouldShowRationale: false,
        ),
        PermissionGrantState.permanentlyDenied,
      );
      expect(
        resolveGrantState(granted: true, applicable: false),
        PermissionGrantState.notApplicable,
      );
      expect(
        resolveGrantState(granted: false, partial: true),
        PermissionGrantState.partial,
      );
    });

    test('agla action asal raaste par bhejta hai', () {
      expect(
        permissionNextAction(
          KadakSetupPermission.installUnknownApps,
          PermissionGrantState.denied,
        ),
        PermissionNextAction.openSystemScreen,
      );
      expect(
        permissionNextAction(
          KadakSetupPermission.notifications,
          PermissionGrantState.denied,
        ),
        PermissionNextAction.requestInApp,
      );
      expect(
        permissionNextAction(
          KadakSetupPermission.mediaLibrary,
          PermissionGrantState.permanentlyDenied,
        ),
        PermissionNextAction.openAppSettings,
      );
      expect(
        permissionNextAction(
          KadakSetupPermission.notifications,
          PermissionGrantState.granted,
        ),
        PermissionNextAction.none,
      );
    });

    test('native map se asal haalat banti hai', () {
      final status = SetupPermissionStatus.fromNativeMap({
        'sdkInt': 34,
        'installUnknownApps': {'granted': false, 'applicable': true},
        'notifications': {
          'granted': true,
          'applicable': true,
          'shouldShowRationale': false,
        },
        'mediaLibrary': {
          'granted': false,
          'partial': true,
          'applicable': true,
          'shouldShowRationale': true,
        },
      }, askedMedia: true);
      expect(status.installUnknownApps, PermissionGrantState.denied);
      expect(status.notifications, PermissionGrantState.granted);
      expect(status.mediaLibrary, PermissionGrantState.partial);
      expect(status.sdkInt, 34);
    });
  });

  group('Phase 6 update pop-up logic', () {
    test('changelog section + category, junk line hati', () {
      final sections = parseWhatsNew('''
[critical]
mandatory: true
### Kya Naya Hai
- **Phone Cleaner** — junk aur duplicate saaf karo
- Naye colour theme aaye
### Sudhaar
- Download speed tez hui
- Crash fix: app band hona theek
- SHA-256 signing check majboot
''');
      expect(sections, hasLength(2));
      final items = sections.expand((s) => s.items).toList();
      expect(items, hasLength(5));
      expect(items[0].lead, 'Phone Cleaner');
      expect(items[1].category, WhatsNewCategory.uiUpgrade);
      expect(items[2].category, WhatsNewCategory.performance);
      expect(items[3].category, WhatsNewCategory.bugFix);
      expect(items[4].category, WhatsNewCategory.security);
    });

    test('notes khaali/junk hon toh khaali list, nakli feature nahi', () {
      expect(parseWhatsNew(''), isEmpty);
      expect(parseWhatsNew('Signed release v2.9.0 on GitHub.'), isEmpty);
      expect(parseWhatsNew('[critical]\nmandatory: true'), isEmpty);
    });

    test('size asal ho tabhi label', () {
      expect(updateSizeLabel(0), isNull);
      expect(updateSizeLabel(-5), isNull);
      expect(updateSizeLabel(12 * 1024 * 1024), contains('MB'));
    });
  });

  group('Phase 6 empty/error copy', () {
    test('har haalat mein wajah + recovery action hai', () {
      for (final kind in KadakEmptyKind.values) {
        final copy = kadakEmptyCopy(kind);
        expect(copy.title, isNotEmpty, reason: '$kind');
        expect(copy.reason, isNotEmpty, reason: '$kind');
        expect(copy.actionLabel, isNotNull, reason: '$kind');
        expect(copy.actionLabel, isNotEmpty, reason: '$kind');
      }
    });

    test('detail asal wajah mein judta hai', () {
      expect(
        kadakEmptyCopy(KadakEmptyKind.noSearchResults, detail: 'xyzapp').reason,
        contains('xyzapp'),
      );
      expect(
        kadakEmptyCopy(
          KadakEmptyKind.downloadFailed,
          detail: 'Server ne 404 diya',
        ).reason,
        'Server ne 404 diya',
      );
    });
  });

  group('Phase 6 widget', () {
    testWidgets('onboarding 6 screen, Next se Get Started tak', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(routed(const OnboardingScreen()));
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.text('Welcome to'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.textContaining('Huge'), findsNothing);
      expect(find.textContaining('Top Rated'), findsNothing);
      expect(find.textContaining('Boost'), findsNothing);

      for (var i = 0; i < 5; i++) {
        await tester.tap(find.text('Next'));
        for (var f = 0; f < 12; f++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }
      expect(find.text('All Set!'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
      // Aakhri screen par Skip nahi — Get Started hi raasta hai.
      expect(find.text('Skip'), findsNothing);

      await tester.tap(find.text('Get Started'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('SETUP-SCREEN'), findsOneWidget);
    });

    testWidgets('Skip asal mein tour chhodkar setup par bhejta hai', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(routed(const OnboardingScreen()));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.tap(find.text('Skip'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('SETUP-SCREEN'), findsOneWidget);
    });

    testWidgets('permission toggle asal haalat dikhata hai, Maybe Later '
        'bina zabardasti aage bhejta hai', (tester) async {
      tester.view.physicalSize = const Size(390, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const channel = MethodChannel('com.techkadak.kadakstore/platform');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'permissionSetupStatus') {
          return {
            'sdkInt': 34,
            'installUnknownApps': {'granted': false, 'applicable': true},
            'notifications': {
              'granted': true,
              'applicable': true,
              'shouldShowRationale': false,
            },
            'mediaLibrary': {
              'granted': false,
              'partial': false,
              'applicable': true,
              'shouldShowRationale': false,
            },
          };
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );

      await tester.pumpWidget(routed(const PermissionSetupScreen()));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Install Unknown Apps'), findsOneWidget);
      expect(find.text('Allow'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Photos, Videos & Audio'), findsOneWidget);
      // Nakli storage/background toggle nahi hai.
      expect(find.text('Storage Access'), findsNothing);
      expect(
        find.textContaining('Storage permission hum maangte hi nahi'),
        findsOneWidget,
      );

      final switches = tester.widgetList<Switch>(find.byType(Switch)).toList();
      expect(switches, hasLength(2));
      // Notifications mili hai -> on; media nahi mili -> off (nakli on nahi).
      expect(switches[0].value, isTrue);
      expect(switches[1].value, isFalse);

      await tester.ensureVisible(find.text('Maybe Later'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Maybe Later'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('DISCOVER-SCREEN'), findsOneWidget);
    });

    testWidgets('update pop-up: asal version, size na ho toh chip nahi, '
        'category pill, auto-check tick', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const info = SelfUpdateInfo(
        latestVersion: '2.9.0',
        tagName: 'v2.9.0',
        releaseNotes:
            '### Kya Naya Hai\n'
            '- **Phone Cleaner** — junk saaf karo\n'
            '- Naye colour theme aaye\n'
            '- Crash fix theek hua',
        apkDownloadUrl: 'https://example.invalid/app.apk',
        apkSizeBytes: 0,
      );
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const KadakUpdatePopupDialog(info: info),
                ),
                child: const Text('OPEN'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OPEN'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.textContaining('App Update'), findsOneWidget);
      expect(find.textContaining('v2.9.0'), findsWidgets);
      expect(find.text("What's New?"), findsOneWidget);
      expect(find.text('Phone Cleaner'), findsOneWidget);
      expect(find.text('UI Upgrade'), findsOneWidget);
      expect(find.text('Bug Fixes'), findsOneWidget);
      expect(find.text('Baad Mein'), findsOneWidget);
      expect(find.text('Abhi Update Karo'), findsOneWidget);
      // Size asal nahi hai — MB chip/button mein nahi aayega.
      expect(find.textContaining('MB'), findsNothing);
      expect(find.textContaining('auto-check'), findsOneWidget);
      expect(find.byType(Checkbox), findsOneWidget);

      await tester.tap(find.text('Baad Mein'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text("What's New?"), findsNothing);
    });

    testWidgets('empty state wajah + recovery action chalata hai', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        themed(
          Scaffold(
            body: KadakEmptyState(
              kind: KadakEmptyKind.offline,
              onAction: () => tapped = true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Internet nahi mil raha'), findsOneWidget);
      await tester.tap(find.text('Phir Try Karo'));
      expect(tapped, isTrue);
    });
  });
}
