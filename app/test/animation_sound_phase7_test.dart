// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/download_state_visual.dart';
import 'package:kadakstore_oss/core/widgets/kadak_animation_styles.dart';
import 'package:kadakstore_oss/features/settings/animation_sound_settings.dart';
import 'package:kadakstore_oss/features/streak/models/streak_sound_models.dart';
import 'package:kadakstore_oss/features/streak/services/streak_sound_manager.dart';

class _FakeBackend implements StreakAudioBackend {
  final List<String> played = [];
  int preloadCalls = 0;

  @override
  Future<void> preload(Map<String, String> assetMap) async => preloadCalls++;
  @override
  Future<bool> playSfx(String key, double volume, bool silent) async {
    played.add(key);
    return true;
  }

  @override
  Future<void> stopAllSfx() async {}
  @override
  Future<void> playBgm(String path, double volume, bool silent) async {}
  @override
  Future<void> setBgmVolume(double volume) async {}
  @override
  Future<void> stopBgm() async {}
  @override
  Future<void> vibrate(int durationMs, bool silent) async {}
}

Widget _wrap(Widget child, {ThemeStudioConfig? config, bool reduce = false}) {
  return MaterialApp(
    theme: buildKadakTheme(
      config ?? const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
      platformBrightness: Brightness.dark,
    ),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 7 animation style faisla', () {
    bool allowed(
      PremiumAnimationStyle style, {
      Set<PremiumAnimationStyle> disabled = const {},
      AnimationEffectArea area = AnimationEffectArea.everywhere,
      double intensity = 1.2,
      bool reduce = false,
      bool home = false,
    }) => kadakAnimationStyleAllowed(
      style: style,
      disabledStyles: disabled,
      area: area,
      intensityScale: intensity,
      reduceMotion: reduce,
      isHomeSurface: home,
    );

    test('default sab 10 style chalu, zabardast', () {
      for (final style in PremiumAnimationStyle.values) {
        expect(allowed(style), isTrue, reason: style.label);
        expect(style.whereLabel, isNotEmpty);
      }
      expect(PremiumAnimationStyle.values.length, 10);
    });

    test('band style, reduce-motion aur intensity off sab rokta hai', () {
      expect(
        allowed(
          PremiumAnimationStyle.neonPulse,
          disabled: {PremiumAnimationStyle.neonPulse},
        ),
        isFalse,
      );
      expect(
        allowed(PremiumAnimationStyle.elasticBounce, reduce: true),
        isFalse,
      );
      expect(allowed(PremiumAnimationStyle.smoothSlide, intensity: 0), isFalse);
    });

    test('essentials mein sirf kaam ke style, sajawat band', () {
      const area = AnimationEffectArea.essentials;
      expect(allowed(PremiumAnimationStyle.smoothSlide, area: area), isTrue);
      expect(allowed(PremiumAnimationStyle.elasticBounce, area: area), isTrue);
      expect(allowed(PremiumAnimationStyle.liquidMorph, area: area), isTrue);
      expect(allowed(PremiumAnimationStyle.glassReveal, area: area), isTrue);
      expect(
        allowed(PremiumAnimationStyle.auroraFlow, area: area, home: true),
        isFalse,
      );
      expect(
        allowed(PremiumAnimationStyle.shimmerSweep, area: area, home: true),
        isFalse,
      );
      expect(allowed(PremiumAnimationStyle.particleBurst, area: area), isFalse);
      expect(allowed(PremiumAnimationStyle.magneticHover, area: area), isFalse);
    });

    test('homeFocus mein sajawat sirf home par, feedback har jagah', () {
      const area = AnimationEffectArea.homeFocus;
      expect(allowed(PremiumAnimationStyle.neonPulse, area: area), isFalse);
      expect(
        allowed(PremiumAnimationStyle.neonPulse, area: area, home: true),
        isTrue,
      );
      expect(allowed(PremiumAnimationStyle.elasticBounce, area: area), isTrue);
      expect(allowed(PremiumAnimationStyle.particleBurst, area: area), isTrue);
    });

    test('config default Expressive + JSON round-trip + purana JSON', () {
      const config = ThemeStudioConfig();
      expect(config.animationIntensity, AnimationIntensity.expressive);
      expect(config.animationArea, AnimationEffectArea.everywhere);
      expect(config.disabledAnimationStyles, isEmpty);
      expect(config.globalAnimationStyle, PremiumAnimationStyle.elasticBounce);

      final changed = config.copyWith(
        globalAnimationStyle: PremiumAnimationStyle.liquidMorph,
        animationArea: AnimationEffectArea.homeFocus,
        disabledAnimationStyles: {
          PremiumAnimationStyle.auroraFlow,
          PremiumAnimationStyle.shimmerSweep,
        },
      );
      final restored = ThemeStudioConfig.fromJson(changed.toJson());
      expect(restored.globalAnimationStyle, PremiumAnimationStyle.liquidMorph);
      expect(restored.animationArea, AnimationEffectArea.homeFocus);
      expect(restored.disabledAnimationStyles, {
        PremiumAnimationStyle.auroraFlow,
        PremiumAnimationStyle.shimmerSweep,
      });

      // Purani saved pasand (Phase 7 fields nahi) crash nahi karegi.
      final legacy = ThemeStudioConfig.fromJson({'preset': 'techKadak'});
      expect(legacy.disabledAnimationStyles, isEmpty);
      expect(legacy.animationArea, AnimationEffectArea.everywhere);
    });
  });

  group('Phase 7 sound gate', () {
    test('default OFF, intro band, saved ON bacha rehta hai', () {
      const settings = StreakSoundSettings();
      expect(settings.masterEnabled, isFalse);
      expect(settings.introSoundAllowed, isFalse);
      expect(settings.isEventEnabled(KadakSoundEvent.button), isFalse);

      expect(StreakSoundSettings.fromJson({}).masterEnabled, isFalse);
      expect(
        StreakSoundSettings.fromJson({'masterEnabled': true}).masterEnabled,
        isTrue,
      );
      final on = settings.copyWith(masterEnabled: true);
      expect(on.introSoundAllowed, isTrue);
      expect(on.copyWith(introEnabled: false).introSoundAllowed, isFalse);
      expect(on.copyWith(masterVolume: 0).introSoundAllowed, isFalse);
    });

    test('individual toggle sirf apna event rokta hai', () {
      final on = const StreakSoundSettings().copyWith(masterEnabled: true);
      final noDownload = on.copyWith(downloadEnabled: false);
      expect(
        noDownload.isEventEnabled(KadakSoundEvent.downloadComplete),
        isFalse,
      );
      expect(
        noDownload.isEventEnabled(KadakSoundEvent.installComplete),
        isTrue,
      );
      expect(
        on
            .copyWith(updateEnabled: false)
            .isEventEnabled(KadakSoundEvent.updateAvailable),
        isFalse,
      );
      expect(
        on
            .copyWith(uiEffectsEnabled: false)
            .isEventEnabled(KadakSoundEvent.button),
        isFalse,
      );
      // Download toggle UI toggle se alag hai.
      expect(
        on
            .copyWith(uiEffectsEnabled: false)
            .isEventEnabled(KadakSoundEvent.downloadComplete),
        isTrue,
      );
    });

    test('manager asal event par bajta hai, band ho toh chup', () async {
      final backend = _FakeBackend();
      final mgr = StreakSoundManager(backend: backend, autoInit: false);
      await mgr.init();
      expect(backend.preloadCalls, 0);
      expect(await mgr.playEvent(KadakSoundEvent.button), isFalse);
      expect(await mgr.playEvent(KadakSoundEvent.downloadComplete), isFalse);
      expect(backend.played, isEmpty);

      await mgr.updateSettings(mgr.state.copyWith(masterEnabled: true));
      expect(backend.preloadCalls, 1);
      expect(await mgr.playEvent(KadakSoundEvent.button), isTrue);
      expect(await mgr.playEvent(KadakSoundEvent.downloadComplete), isTrue);
      expect(backend.played, contains('ui_tap'));
      expect(backend.played, contains('ui_progress_complete'));

      await mgr.updateSettings(mgr.state.copyWith(downloadEnabled: false));
      expect(await mgr.playEvent(KadakSoundEvent.downloadComplete), isFalse);
      expect(await mgr.playEvent(KadakSoundEvent.installComplete), isTrue);

      await mgr.updateSettings(mgr.state.copyWith(masterVolume: 0));
      expect(await mgr.playEvent(KadakSoundEvent.button), isFalse);
      mgr.dispose();
    });
  });

  group('Phase 7 animation widget', () {
    testWidgets('NeonPulse/Aurora band style par static, chalu par render', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const NeonPulse(child: Text('logo')),
          config: const ThemeStudioConfig(
            fontFamily: FontFamilyChoice.system,
            disabledAnimationStyles: {PremiumAnimationStyle.neonPulse},
          ),
        ),
      );
      expect(find.text('logo'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NeonPulse),
          matching: find.byType(AnimatedBuilder),
        ),
        findsNothing,
      );

      await tester.pumpWidget(
        _wrap(const SizedBox(width: 200, height: 200, child: AuroraFlow())),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(CustomPaint), findsWidgets);

      await tester.pumpWidget(
        _wrap(
          const SizedBox(width: 200, height: 200, child: AuroraFlow()),
          config: const ThemeStudioConfig(
            fontFamily: FontFamilyChoice.system,
            animationArea: AnimationEffectArea.essentials,
          ),
        ),
      );
      // Theme badlaav AnimatedTheme se lerp hota hai.
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.descendant(
          of: find.byType(AuroraFlow),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    });

    testWidgets(
      'ParticleBurst trigger badalne par phootta hai, band par nahi',
      (tester) async {
        Widget burst(Object? trigger, {bool disabled = false}) => _wrap(
          ParticleBurst(
            trigger: trigger,
            child: const SizedBox(width: 80, height: 80, child: Text('x')),
          ),
          config: ThemeStudioConfig(
            fontFamily: FontFamilyChoice.system,
            disabledAnimationStyles: disabled
                ? {PremiumAnimationStyle.particleBurst}
                : const {},
          ),
        );

        Finder paints() => find.descendant(
          of: find.byType(ParticleBurst),
          matching: find.byType(CustomPaint),
        );
        await tester.pumpWidget(burst(null));
        expect(paints(), findsNothing);
        await tester.pumpWidget(burst('theme-a'));
        await tester.pump(const Duration(milliseconds: 120));
        expect(paints(), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));

        await tester.pumpWidget(burst(null, disabled: true));
        await tester.pumpWidget(burst('theme-b', disabled: true));
        await tester.pump(const Duration(milliseconds: 120));
        expect(paints(), findsNothing);
      },
    );

    testWidgets('ElasticBouncePress tap chalata hai, Glass/Smooth settle', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElasticBouncePress(
                onTap: () => taps++,
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Dabao'),
                ),
              ),
              const GlassReveal(child: Text('glass')),
              const SmoothSlide(child: Text('slide')),
              const LiquidMorph(trigger: 1, child: Text('morph')),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Dabao'));
      expect(taps, 1);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('glass'), findsOneWidget);
      expect(find.text('slide'), findsOneWidget);
      final opacity = tester.widget<Opacity>(
        find.ancestor(of: find.text('glass'), matching: find.byType(Opacity)),
      );
      expect(opacity.opacity, closeTo(1, 0.01));
    });

    testWidgets('reduce-motion par entrance static, koi deri nahi', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const GlassReveal(child: Text('static')), reduce: true),
      );
      // Ek hi frame mein poora dikhna chahiye.
      expect(find.text('static'), findsOneWidget);
      expect(find.byType(Opacity), findsNothing);
    });

    testWidgets('MagneticHover ungli ki taraf sarakta hai', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const MagneticHover(
            child: SizedBox(width: 100, height: 80, child: Text('tile')),
          ),
        ),
      );
      final center = tester.getCenter(find.text('tile'));
      final gesture = await tester.startGesture(center + const Offset(40, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final transforms = tester
          .widgetList<Transform>(find.byType(Transform))
          .where((t) => t.transform.getTranslation().x != 0);
      expect(transforms, isNotEmpty);
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets('ParallaxDepth scroll par hero sarakta hai', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _wrap(
          ListView(
            controller: controller,
            children: const [
              ParallaxDepth(child: SizedBox(height: 160, child: Text('hero'))),
              SizedBox(height: 1400, child: Text('neeche')),
            ],
          ),
        ),
      );
      controller.jumpTo(120);
      await tester.pump();
      final shifted = tester
          .widgetList<Transform>(find.byType(Transform))
          .where((t) => t.transform.getTranslation().y > 1);
      expect(shifted, isNotEmpty);
    });

    testWidgets('download complete par particle burst dikhta hai', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const KadakDownloadStateVisual(
            status: DownloadStatus.downloading,
            progress: 0.9,
          ),
        ),
      );
      await tester.pumpWidget(
        _wrap(const KadakDownloadStateVisual(status: DownloadStatus.completed)),
      );
      await tester.pump(const Duration(milliseconds: 150));
      // Ring painter + particle painter.
      expect(find.byType(CustomPaint), findsAtLeastNWidgets(2));
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('Phase 7 Settings section', () {
    testWidgets('Animation + Sound settings asal toggle ke saath', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildKadakTheme(
              const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
              platformBrightness: Brightness.dark,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    AnimationSettingsSection(),
                    SoundSettingsSection(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Live Preview — dabaa ke dekho'), findsOneWidget);
      expect(
        find.text('Global Style — button/card dabane ka andaaz'),
        findsOneWidget,
      );
      expect(find.text('Har Style Alag On/Off (10)'), findsOneWidget);
      expect(find.text('Sound ON/OFF'), findsOneWidget);
      expect(find.text('Intro Sound'), findsOneWidget);
      expect(find.text('Download Complete Sound'), findsOneWidget);
      expect(find.text('Install Complete Sound'), findsOneWidget);
      expect(find.text('Update Sound'), findsOneWidget);

      // Sound default OFF dikhna chahiye.
      expect(container.read(streakSoundProvider).masterEnabled, isFalse);

      // Ek style band karo — pasand save/state mein dikhe.
      final auroraTile = find.ancestor(
        of: find.text('Aurora Flow'),
        matching: find.byType(SwitchListTile),
      );
      await tester.ensureVisible(auroraTile);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(
        find.descendant(of: auroraTile, matching: find.byType(Switch)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        container.read(settingsProvider).theme.disabledAnimationStyles,
        contains(PremiumAnimationStyle.auroraFlow),
      );

      // Master sound ON karo.
      final masterTile = find.ancestor(
        of: find.text('Sound ON/OFF'),
        matching: find.byType(SwitchListTile),
      );
      await tester.ensureVisible(masterTile);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(
        find.descendant(of: masterTile, matching: find.byType(Switch)),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(container.read(streakSoundProvider).masterEnabled, isTrue);
    });
  });
}
