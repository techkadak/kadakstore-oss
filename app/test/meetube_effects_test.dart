import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/effects/fx_widgets.dart';
import 'package:kadakstore_oss/core/effects/jelly_controls.dart';
import 'package:kadakstore_oss/core/effects/kadak_loader.dart';
import 'package:kadakstore_oss/core/effects/kadak_motion_fx.dart';
import 'package:kadakstore_oss/core/effects/liquid_glass.dart';
import 'package:kadakstore_oss/core/effects/nav_lens.dart';
import 'package:kadakstore_oss/core/effects/particle_field.dart';
import 'package:kadakstore_oss/core/responsive/kadak_performance_mode.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';

Widget wrap(Widget child, {KadakEffectsConfig? fx}) {
  final config = ThemeStudioConfig(effects: fx ?? const KadakEffectsConfig());
  return MaterialApp(
    theme: buildKadakTheme(config, platformBrightness: Brightness.dark),
    home: KadakEffectsScope(
      config: config.effects,
      child: KadakPerformanceScope(
        mode: KadakPerformanceMode.high,
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  group('motion numbers source se match', () {
    test('spring stiffness response se banta hai', () {
      // snap .36/.72 -> stiffness (2pi/.36)^2
      final expected = math.pow(2 * math.pi / 0.36, 2);
      expect(SpringSpec.snap.stiffness, closeTo(expected, 0.01));
      expect(SpringSpec.snap.damping, 0.72);
      expect(SpringSpec.drag.response, 0.12);
      expect(SpringSpec.chipLead.response, 0.11);
      expect(SpringSpec.chipTrail.damping, 0.68);
    });

    test('durations', () {
      expect(KadakMotionFx.frost.inMilliseconds, 320);
      expect(KadakMotionFx.frostBlur, 14);
      expect(KadakMotionFx.pop.inMilliseconds, 260);
      expect(KadakMotionFx.burst.inMilliseconds, 620);
      expect(KadakMotionFx.siriGlow.inMilliseconds, 1400);
      expect(KadakMotionFx.enter.inMilliseconds, 250);
      expect(KadakMotionFx.exit.inMilliseconds, 200);
    });

    test('pop keyframes 78% @35%, 112% @75%', () {
      expect(KadakMotionFx.popScale(0), 1.0);
      expect(KadakMotionFx.popScale(0.35), closeTo(0.78, 0.001));
      expect(KadakMotionFx.popScale(0.75), closeTo(1.12, 0.001));
      expect(KadakMotionFx.popScale(1), 1.0);
    });

    test('jelly stretch max 14%, tanh curve', () {
      expect(jellyStretch(0), 0);
      expect(jellyStretch(5), closeTo(0.14 * 0.7616, 0.001));
      expect(jellyStretch(1000), closeTo(0.14, 0.001));
    });

    test('particle count/gap', () {
      expect(ParticleEffect.snow.count, 40);
      expect(ParticleEffect.sakura.count, 18);
      expect(ParticleEffect.stars.count, 56);
      expect(ParticleEffect.stars.gapMs, 48);
      expect(ParticleEffect.snow.gapMs, 30);
    });

    test('accent palette rang', () {
      expect(AccentPalette.ember.start, const Color(0xFFFF453A));
      expect(AccentPalette.ocean.end, const Color(0xFF40C8FF));
      expect(AccentPalette.kadakLime.start, const Color(0xFFB6FF00));
    });
  });

  group('config save/load', () {
    test('effects json round trip', () {
      const fx = KadakEffectsConfig(
        liquidGlass: false,
        particleEffect: ParticleEffect.snow,
        sheetStyle: GlassSheetStyle.mist,
        accentPalette: AccentPalette.ember,
        loaderStyle: LoaderStyle.cookie,
      );
      final restored = KadakEffectsConfig.fromJson(fx.toJson());
      expect(restored, fx);
    });

    test('purani pasand par default sab chalu', () {
      final config = ThemeStudioConfig.fromJson(const {});
      expect(config.effects.liquidGlass, isTrue);
      expect(config.effects.navLens, isTrue);
      expect(config.effects.jellyControls, isTrue);
    });

    test('theme config json mein effects bachta hai', () {
      const config = ThemeStudioConfig(
        effects: KadakEffectsConfig(particleEffect: ParticleEffect.sakura),
      );
      final restored = ThemeStudioConfig.fromJson(config.toJson());
      expect(restored.effects.particleEffect, ParticleEffect.sakura);
    });
  });

  group('widgets render hote hain', () {
    testWidgets('liquid glass', (tester) async {
      await tester.pumpWidget(
        wrap(
          const LiquidGlass(padding: EdgeInsets.all(16), child: Text('Glass')),
        ),
      );
      expect(find.text('Glass'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('jelly switch tap se badalta hai', (tester) async {
      var value = false;
      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) => JellySwitch(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(JellySwitch));
      await tester.pump();
      expect(value, isTrue);
      await tester.pump(const Duration(milliseconds: 600));
    });

    testWidgets('jelly chip track select', (tester) async {
      var selected = 0;
      await tester.pumpWidget(
        wrap(
          StatefulBuilder(
            builder: (context, setState) => JellyChipTrack(
              labels: const ['Ek', 'Do', 'Teen'],
              selectedIndex: selected,
              onSelected: (i) => setState(() => selected = i),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Teen'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(selected, 2);
    });

    testWidgets('nav lens pill glide', (tester) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 350,
            height: 90,
            child: Stack(
              clipBehavior: Clip.none,
              children: [NavLensPill(index: 2, slotWidth: 70, barHeight: 70)],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(NavLensPill), findsOneWidget);
    });

    testWidgets('particle field snow', (tester) async {
      await tester.pumpWidget(
        wrap(
          const SizedBox(
            width: 400,
            height: 850,
            child: ParticleField(effect: ParticleEffect.snow),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(ParticleField), findsOneWidget);
    });

    testWidgets('loader har style', (tester) async {
      for (final style in LoaderStyle.values) {
        await tester.pumpWidget(wrap(KadakLoader(style: style, size: 36)));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(KadakLoader), findsOneWidget);
      }
    });

    testWidgets('pop burst tap', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrap(
          PopBurst(
            onTap: () => tapped = true,
            child: const Icon(Icons.favorite_rounded, size: 32),
          ),
        ),
      );
      await tester.tap(find.byType(PopBurst));
      await tester.pump(const Duration(milliseconds: 700));
      expect(tapped, isTrue);
    });

    testWidgets('siri glow + frost in', (tester) async {
      await tester.pumpWidget(
        wrap(const SiriGlowBorder(child: FrostIn(child: Text('Search')))),
      );
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.text('Search'), findsOneWidget);
    });

    testWidgets('glass sheet khulta hai', (tester) async {
      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showKadakGlassSheet<void>(
                context: context,
                builder: (_) => const Text('Sheet andar'),
              ),
              child: const Text('Kholo'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Kholo'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Sheet andar'), findsOneWidget);
    });
  });
}
