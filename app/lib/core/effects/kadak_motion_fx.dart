// Credit: MeeTube (yashoncode/meetube, GPLv3) ke UI effects ko
// Dart/Flutter mein port kiya gaya hai — Java code seedha copy-paste
// nahi chalta kyunki KadakStore Flutter hai, isliye wahi technique,
// spring numbers aur timing Dart mein utaare gaye hain. Lens
// refraction ka andaaz Kyant ke backdrop project (Apache-2.0) se
// prerit hai. KadakStore bhi open-source hai, licence ke saath.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// Motion tokens — MeeTube ke asal numbers (2026-12-22):
/// Material 3 emphasized curves, fade 150/90, enter 250, exit 200,
/// frost 320ms blur 14dp, pop 260ms (78% @35%, 112% @75%).
abstract final class KadakMotionFx {
  static const Curve emphasizedDecelerate = Cubic(0.05, 0.7, 0.1, 1.0);
  static const Curve emphasizedAccelerate = Cubic(0.3, 0.0, 0.8, 0.15);
  static const Curve standard = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve standardDecelerate = Cubic(0.0, 0.0, 0.0, 1.0);
  static const Curve standardAccelerate = Cubic(0.3, 0.0, 1.0, 1.0);

  static const Duration fadeIn = Duration(milliseconds: 150);
  static const Duration fadeOut = Duration(milliseconds: 90);
  static const Duration enter = Duration(milliseconds: 250);
  static const Duration exit = Duration(milliseconds: 200);
  static const Duration frost = Duration(milliseconds: 320);
  static const double frostBlur = 14.0;
  static const Duration pop = Duration(milliseconds: 260);
  static const Duration burst = Duration(milliseconds: 620);
  static const Duration siriGlow = Duration(milliseconds: 1400);
  static const Duration shimmerSweep = Duration(milliseconds: 900);
  static const Duration shimmerRest = Duration(milliseconds: 200);

  /// Pop scale keyframes: 1 -> 0.78 (35%) -> 1.12 (75%) -> 1.
  static double popScale(double t) {
    if (t <= 0.35) return 1.0 + (0.78 - 1.0) * (t / 0.35);
    if (t <= 0.75) return 0.78 + (1.12 - 0.78) * ((t - 0.35) / 0.40);
    return 1.12 + (1.0 - 1.12) * ((t - 0.75) / 0.25);
  }

  /// Nudge: poori bar ke liye halka pop 96.5% -> 101.5%.
  static double nudgeScale(double t) {
    if (t <= 0.35) return 1.0 + (0.965 - 1.0) * (t / 0.35);
    if (t <= 0.75) return 0.965 + (1.015 - 0.965) * ((t - 0.35) / 0.40);
    return 1.015 + (1.0 - 1.015) * ((t - 0.75) / 0.25);
  }
}

/// Spring (response seconds, damping fraction) — source ka andaaz:
/// stiffness = (2π/response)², damping ratio seedha.
@immutable
class SpringSpec {
  final double response;
  final double damping;

  const SpringSpec(this.response, this.damping);

  double get stiffness {
    final w = 2 * math.pi / response;
    return w * w;
  }

  SpringDescription get description => SpringDescription(
    mass: 1.0,
    stiffness: stiffness,
    damping: 2 * damping * math.sqrt(stiffness),
  );

  // Switch springs (source ke number).
  static const SpringSpec snap = SpringSpec(0.36, 0.72);
  static const SpringSpec drag = SpringSpec(0.12, 0.92);
  static const SpringSpec press = SpringSpec(0.26, 0.78);
  static const SpringSpec settle = SpringSpec(0.36, 0.68);
  static const SpringSpec jelly = SpringSpec(0.30, 0.50);
  static const SpringSpec fade = SpringSpec(0.25, 1.00);

  // Chip track: aage wala kinara overshoot, peeche wala dheere.
  static const SpringSpec chipLead = SpringSpec(0.11, 0.55);
  static const SpringSpec chipTrail = SpringSpec(0.22, 0.68);
  static const SpringSpec chipBounce = SpringSpec(0.42, 0.42);

  /// Seedha stiffness/damping wale spring (nav glide, overscroll).
  static SpringDescription raw(double stiffness, double dampingRatio) {
    return SpringDescription(
      mass: 1.0,
      stiffness: stiffness,
      damping: 2 * dampingRatio * math.sqrt(stiffness),
    );
  }

  /// Nav lens glide: stiffness 1000, damping 0.82 (~1% overshoot).
  static SpringDescription get navGlide => raw(1000, 0.82);

  /// Bounce overscroll wapas: stiffness 380, damping 0.55.
  static SpringDescription get overscroll => raw(380, 0.55);

  /// Bar stretch wobble: stiffness 420, damping 0.42.
  static SpringDescription get stretch => raw(420, 0.42);
}

/// Ek value ko spring par chalane wala chhota controller.
/// Velocity bhi deta hai — jelly stretch speed se banta hai.
class SpringValue {
  final AnimationController _controller;
  double _value;
  double _velocity = 0;

  SpringValue(TickerProvider vsync, double initial)
    : _value = initial,
      _controller = AnimationController.unbounded(vsync: vsync) {
    _controller.value = initial;
    _controller.addListener(() {
      _velocity = _controller.velocity;
      _value = _controller.value;
    });
  }

  double get value => _value;
  double get velocity => _velocity;
  Animation<double> get animation => _controller;
  bool get isAnimating => _controller.isAnimating;

  void animateTo(
    double target,
    SpringDescription description, {
    double? velocity,
  }) {
    final simulation = SpringSimulation(
      description,
      _controller.value,
      target,
      velocity ?? _controller.velocity,
      tolerance: const Tolerance(distance: 0.001, velocity: 0.001),
    );
    _controller.animateWith(simulation);
  }

  void jumpTo(double value) {
    _controller.stop();
    _controller.value = value;
    _value = value;
    _velocity = 0;
  }

  void dispose() => _controller.dispose();
}

/// Jelly stretch: zyada se zyada 14%, speed ~5 track-length/sec par
/// saturate (source: JELLY_MAX 0.14, JELLY_SPEED 5, tanh curve).
double jellyStretch(double velocityPerSecond) {
  return 0.14 * _tanh(velocityPerSecond.abs() / 5.0);
}

double _tanh(double x) {
  if (x > 20) return 1.0;
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

/// Reduced motion / battery-saver lite: spring seedha ant par
/// (source mein BatterySaver.lite par skipToEnd hota hai).
bool fxReducedMotion(BuildContext context) {
  return MediaQuery.disableAnimationsOf(context);
}
