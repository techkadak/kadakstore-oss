import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/streak/models/streak_sound_models.dart';
import '../../features/streak/services/streak_sound_manager.dart';
import '../animations/kadak_motion_tokens.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';

/// Phase 7 — 10 animation style ki asal wiring.
///
/// Har widget Settings se band/chalu hota hai
/// ([KadakDesignTokens.styleEnabled]: style toggle + effect area +
/// intensity), system reduce-motion ka samman karta hai, chhupi
/// screen (TickerMode band) aur background (app lifecycle) mein
/// ruk jata hai. Default intensity Expressive hai — zabardast, par
/// koi nakli deri nahi: band matlab seedha static, kaam turant.
bool _styleOn(
  BuildContext context,
  PremiumAnimationStyle style, {
  bool isHomeSurface = false,
}) {
  if (KadakMotion.isReducedMotion(context)) return false;
  if (!KadakPerformance.of(context).allowDecorativeAnimation &&
      style.isDecorative) {
    return false;
  }
  return context.tokens.styleEnabled(style, isHomeSurface: isHomeSurface);
}

Duration _scaled(BuildContext context, int baseMs) {
  final speed = context.tokens.animationSpeed.scale;
  return Duration(milliseconds: (baseMs / speed).round().clamp(60, 3000));
}

/// Repeating animation ke liye lifecycle gate: app background mein
/// jaate hi rukta hai, wapas aane par [syncAmbient] dobara chalta hai.
mixin _AmbientGate<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  bool _appResumed = true;

  bool get appResumed => _appResumed;

  void initAmbientGate() => WidgetsBinding.instance.addObserver(this);

  void disposeAmbientGate() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    if (mounted) syncAmbient();
  }

  void syncAmbient();
}

// ---------------------------------------------------------------------
// 1. Liquid Morph — nav pill/tile ka fluid squash badlaav
// ---------------------------------------------------------------------
class LiquidMorph extends StatefulWidget {
  final Object? trigger;
  final Widget child;
  final double strength;

  const LiquidMorph({
    super.key,
    required this.trigger,
    required this.child,
    this.strength = 1.0,
  });

  @override
  State<LiquidMorph> createState() => _LiquidMorphState();
}

class _LiquidMorphState extends State<LiquidMorph>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrlInstance;
  AnimationController get _ctrl => _ctrlInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didUpdateWidget(covariant LiquidMorph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger &&
        _styleOn(context, PremiumAnimationStyle.liquidMorph)) {
      _ctrl.duration = _scaled(context, 520);
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrlInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_styleOn(context, PremiumAnimationStyle.liquidMorph)) {
      return widget.child;
    }
    final intensity = context.tokens.animationIntensity.scale;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final squash = math.sin(_ctrl.value * math.pi);
        final amount = squash * intensity * widget.strength;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..scaleByDouble(1 + 0.18 * amount, 1 - 0.12 * amount, 1, 1),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

// ---------------------------------------------------------------------
// 2. Neon Pulse — logo/main button par breathing glow
// ---------------------------------------------------------------------
class NeonPulse extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final Color? color;
  final bool isHomeSurface;

  const NeonPulse({
    super.key,
    required this.child,
    this.borderRadius = 16,
    this.color,
    this.isHomeSurface = false,
  });

  @override
  State<NeonPulse> createState() => _NeonPulseState();
}

class _NeonPulseState extends State<NeonPulse>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver, _AmbientGate {
  AnimationController? _ctrlInstance;
  AnimationController get _ctrl => _ctrlInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    initAmbientGate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncAmbient();
  }

  @override
  void syncAmbient() {
    final on =
        appResumed &&
        _styleOn(
          context,
          PremiumAnimationStyle.neonPulse,
          isHomeSurface: widget.isHomeSurface,
        );
    _ctrl.duration = _scaled(context, 1500);
    KadakMotion.syncRepeat(_ctrl, context, active: on, reverse: true);
  }

  @override
  void dispose() {
    disposeAmbientGate();
    _ctrlInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (!_styleOn(
      context,
      PremiumAnimationStyle.neonPulse,
      isHomeSurface: widget.isHomeSurface,
    )) {
      return widget.child;
    }
    final color = widget.color ?? tokens.primary;
    final intensity = tokens.animationIntensity.scale;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final pulse = Curves.easeInOut.transform(_ctrl.value);
        return Transform.scale(
          scale: 1 + 0.022 * pulse * intensity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              boxShadow: tokens.useGlow
                  ? [
                      BoxShadow(
                        color: color.withValues(
                          alpha: (0.10 + 0.20 * pulse) * intensity.clamp(0, 1),
                        ),
                        blurRadius: 8 + 12 * pulse * intensity,
                        spreadRadius: 0.5 * pulse,
                      ),
                    ]
                  : null,
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

// ---------------------------------------------------------------------
// 3. Glass Reveal — pop-up/card ka sheeshe jaisa entrance
// ---------------------------------------------------------------------
class GlassReveal extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final double borderRadius;

  const GlassReveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.borderRadius = 20,
  });

  @override
  State<GlassReveal> createState() => _GlassRevealState();
}

class _GlassRevealState extends State<GlassReveal>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrlInstance;
  AnimationController get _ctrl => _ctrlInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  Timer? _delayTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!_styleOn(context, PremiumAnimationStyle.glassReveal)) {
      _ctrl.value = 1;
      return;
    }
    _ctrl.duration = _scaled(context, 560);
    if (widget.delay == Duration.zero) {
      _ctrl.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _ctrlInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_styleOn(context, PremiumAnimationStyle.glassReveal)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_ctrl.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 16),
            child: Transform.scale(
              scale: 0.96 + 0.04 * t,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                child: Stack(
                  children: [
                    child!,
                    if (_ctrl.value < 1)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(-1.2 + 2.4 * t, -1),
                                end: Alignment(-0.2 + 2.4 * t, 1),
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withValues(
                                    alpha: 0.20 * (1 - t),
                                  ),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

// ---------------------------------------------------------------------
// 4. Particle Burst — complete/theme badlaav par dhamaka
// ---------------------------------------------------------------------
class ParticleBurst extends StatefulWidget {
  /// Value badalte hi (aur null na ho toh) burst chalega.
  final Object? trigger;
  final Widget child;
  final bool fireOnMount;
  final int particleCount;

  const ParticleBurst({
    super.key,
    required this.child,
    this.trigger,
    this.fireOnMount = false,
    this.particleCount = 24,
  });

  @override
  State<ParticleBurst> createState() => _ParticleBurstState();
}

class _ParticleBurstState extends State<ParticleBurst>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrlInstance;
  AnimationController get _ctrl => _ctrlInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );

  void _fire() {
    if (!mounted) return;
    if (!_styleOn(context, PremiumAnimationStyle.particleBurst)) return;
    _ctrl.duration = _scaled(context, 780);
    _ctrl.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    _ctrl.duration = const Duration(milliseconds: 780);
    if (widget.fireOnMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fire());
    }
  }

  @override
  void didUpdateWidget(covariant ParticleBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != null && oldWidget.trigger != widget.trigger) {
      _fire();
    }
  }

  @override
  void dispose() {
    _ctrlInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (!_styleOn(context, PremiumAnimationStyle.particleBurst)) {
      return widget.child;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                if (_ctrl.value == 0 || _ctrl.value >= 1) {
                  return const SizedBox.shrink();
                }
                return CustomPaint(
                  painter: _ParticlePainter(
                    progress: _ctrl.value,
                    count:
                        (widget.particleCount * tokens.animationIntensity.scale)
                            .round()
                            .clamp(8, 36),
                    colors: [
                      tokens.primary,
                      tokens.secondary,
                      tokens.success,
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final double progress;
  final int count;
  final List<Color> colors;

  const _ParticlePainter({
    required this.progress,
    required this.count,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxDist = math.max(size.width, size.height) * 0.72;
    final eased = Curves.easeOutCubic.transform(progress);
    for (var i = 0; i < count; i++) {
      // Deterministic pseudo-random: har burst ek jaisa, par bikhra.
      final seed = (i * 2654435761) % 1000 / 1000.0;
      final angle = (i / count) * math.pi * 2 + seed * 0.7;
      final dist = maxDist * (0.45 + 0.55 * seed) * eased;
      final pos =
          center +
          Offset(math.cos(angle) * dist, math.sin(angle) * dist) +
          Offset(0, 34 * progress * progress);
      final radius = (1 - progress) * 3.6 + 1.0;
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..color = colors[i % colors.length].withValues(
            alpha: (1 - progress).clamp(0.0, 1.0),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) =>
      old.progress != progress || old.count != count;
}

// ---------------------------------------------------------------------
// 5. Magnetic Hover — tile ungli ki taraf ubharta hai
// ---------------------------------------------------------------------
class MagneticHover extends StatefulWidget {
  final Widget child;
  final bool isHomeSurface;

  const MagneticHover({
    super.key,
    required this.child,
    this.isHomeSurface = true,
  });

  @override
  State<MagneticHover> createState() => _MagneticHoverState();
}

class _MagneticHoverState extends State<MagneticHover> {
  Offset _offset = Offset.zero;
  bool _active = false;

  void _update(Offset globalPosition) {
    if (!_styleOn(context, PremiumAnimationStyle.magneticHover)) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final local = box.globalToLocal(globalPosition);
    final center = Offset(box.size.width / 2, box.size.height / 2);
    final intensity = context.tokens.animationIntensity.scale;
    final dx = ((local.dx - center.dx) / box.size.width * 14 * intensity).clamp(
      -8.0,
      8.0,
    );
    final dy = ((local.dy - center.dy) / box.size.height * 12 * intensity)
        .clamp(-7.0, 7.0);
    setState(() {
      _active = true;
      _offset = Offset(dx, dy - 2);
    });
  }

  void _reset() {
    if (!_active && _offset == Offset.zero) return;
    setState(() {
      _active = false;
      _offset = Offset.zero;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_styleOn(context, PremiumAnimationStyle.magneticHover)) {
      return widget.child;
    }
    return Listener(
      // Opaque: poora tile area magnetic hai, sirf text/icon nahi.
      // Listener gesture arena nahi rokta, andar ka tap chalega.
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => _update(e.position),
      onPointerMove: (e) => _update(e.position),
      onPointerHover: (e) => _update(e.position),
      onPointerUp: (_) => _reset(),
      onPointerCancel: (_) => _reset(),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(end: _offset),
        duration: _scaled(context, _active ? 160 : 420),
        curve: _active ? Curves.easeOutCubic : Curves.elasticOut,
        builder: (context, offset, child) => Transform.translate(
          offset: offset,
          child: Transform.scale(scale: _active ? 1.045 : 1.0, child: child),
        ),
        child: widget.child,
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 6. Parallax Depth — hero/card scroll par dheere sarakta hai
// ---------------------------------------------------------------------
class ParallaxDepth extends StatefulWidget {
  final Widget child;
  final double factor;
  final double maxOffset;
  final bool isHomeSurface;

  const ParallaxDepth({
    super.key,
    required this.child,
    this.factor = 0.07,
    this.maxOffset = 18,
    this.isHomeSurface = true,
  });

  @override
  State<ParallaxDepth> createState() => _ParallaxDepthState();
}

class _ParallaxDepthState extends State<ParallaxDepth> {
  final ValueNotifier<double> _shift = ValueNotifier(0);
  ScrollPosition? _position;
  bool _enabled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = _styleOn(
      context,
      PremiumAnimationStyle.parallaxDepth,
      isHomeSurface: widget.isHomeSurface,
    );
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_onScroll);
      _position = position;
      _position?.addListener(_onScroll);
      _onScroll();
    }
  }

  void _onScroll() {
    if (!_enabled || _position == null || !_position!.hasPixels) {
      if (_shift.value != 0) _shift.value = 0;
      return;
    }
    final pixels = _position!.pixels;
    // Sirf upar ke hisse mein asar; gehrai mein jaane par band —
    // card apni jagah se bahut door na sarak jaye.
    final next = pixels <= 0
        ? 0.0
        : (pixels * widget.factor).clamp(0.0, widget.maxOffset);
    if ((next - _shift.value).abs() > 0.4) _shift.value = next;
  }

  @override
  void dispose() {
    _position?.removeListener(_onScroll);
    _shift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_styleOn(
      context,
      PremiumAnimationStyle.parallaxDepth,
      isHomeSurface: widget.isHomeSurface,
    )) {
      return widget.child;
    }
    return ValueListenableBuilder<double>(
      valueListenable: _shift,
      builder: (context, shift, child) => Transform.translate(
        offset: Offset(0, shift),
        child: Transform.scale(scale: 1 + shift / 900, child: child),
      ),
      child: RepaintBoundary(child: widget.child),
    );
  }
}

// ---------------------------------------------------------------------
// 7. Smooth Slide — page/drawer entrance + router transition
// ---------------------------------------------------------------------
class SmoothSlide extends StatefulWidget {
  final Widget child;
  final Duration delay;

  const SmoothSlide({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  @override
  State<SmoothSlide> createState() => _SmoothSlideState();
}

class _SmoothSlideState extends State<SmoothSlide>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrlInstance;
  AnimationController get _ctrl => _ctrlInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  Timer? _delayTimer;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!_styleOn(context, PremiumAnimationStyle.smoothSlide)) {
      _ctrl.value = 1;
      return;
    }
    _ctrl.duration = _scaled(context, 460);
    if (widget.delay == Duration.zero) {
      _ctrl.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _ctrlInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_styleOn(context, PremiumAnimationStyle.smoothSlide)) {
      return widget.child;
    }
    final curved = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// Router page transition ka Smooth Slide roop. Global style curve
/// ka andaaz badalta hai (elastic = bounce, liquid = back-overshoot).
Widget kadakSmoothSlideTransition(
  Animation<double> animation,
  Widget child, {
  PremiumAnimationStyle globalStyle = PremiumAnimationStyle.elasticBounce,
}) {
  final curve = switch (globalStyle) {
    PremiumAnimationStyle.elasticBounce => Curves.easeOutBack,
    PremiumAnimationStyle.liquidMorph => Curves.easeOutBack,
    _ => Curves.easeOutCubic,
  };
  final curved = CurvedAnimation(parent: animation, curve: curve);
  return FadeTransition(
    opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
    child: SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.10),
        end: Offset.zero,
      ).animate(curved),
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.98, end: 1.0).animate(curved),
        child: child,
      ),
    ),
  );
}

// ---------------------------------------------------------------------
// 8. Elastic Bounce — button/card tap (global style andaaz badalta hai)
// ---------------------------------------------------------------------
class ElasticBouncePress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool playButtonSound;
  final bool enableHaptics;

  const ElasticBouncePress({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.93,
    this.playButtonSound = true,
    this.enableHaptics = true,
  });

  @override
  State<ElasticBouncePress> createState() => _ElasticBouncePressState();
}

class _ElasticBouncePressState extends State<ElasticBouncePress> {
  bool _down = false;

  void _setDown(bool value) {
    if (_down == value || !mounted) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final enabled = _styleOn(context, PremiumAnimationStyle.elasticBounce);
    final global = tokens.globalAnimationStyle;
    final intensity = tokens.animationIntensity.scale;

    // Global style dabane ka andaaz tay karta hai; elastic default hai.
    final Matrix4 transform;
    if (!_down || !enabled) {
      transform = Matrix4.identity();
    } else {
      transform = switch (global) {
        PremiumAnimationStyle.liquidMorph =>
          Matrix4.identity()..scaleByDouble(1.06, 0.92, 1, 1),
        PremiumAnimationStyle.magneticHover =>
          Matrix4.identity()
            ..translateByDouble(0, -3, 0, 1)
            ..scaleByDouble(1.03, 1.03, 1, 1),
        PremiumAnimationStyle.smoothSlide =>
          Matrix4.identity()..translateByDouble(0, 3, 0, 1),
        _ =>
          Matrix4.identity()..scaleByDouble(
            1 - (1 - widget.pressedScale) * intensity.clamp(0.4, 1.2),
            1 - (1 - widget.pressedScale) * intensity.clamp(0.4, 1.2),
            1,
            1,
          ),
      };
    }

    return Semantics(
      button: widget.onTap != null,
      label: null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => _setDown(true),
        onTapCancel: () => _setDown(false),
        onTapUp: widget.onTap == null
            ? null
            : (_) {
                _setDown(false);
                if (widget.enableHaptics) {
                  HapticFeedback.selectionClick();
                }
                if (widget.playButtonSound) {
                  KadakSoundBus.playEvent(KadakSoundEvent.button);
                }
                widget.onTap?.call();
              },
        child: AnimatedContainer(
          duration: enabled
              ? _scaled(context, _down ? 110 : 520)
              : Duration.zero,
          curve: _down ? Curves.easeOutCubic : Curves.elasticOut,
          transform: transform,
          transformAlignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow:
                _down &&
                    enabled &&
                    global == PremiumAnimationStyle.neonPulse &&
                    tokens.useGlow
                ? [
                    BoxShadow(
                      color: tokens.primary.withValues(alpha: 0.30),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
// 9. Shimmer Sweep — khaas card par kabhi-kabhi chamak
// ---------------------------------------------------------------------
class ShimmerSweep extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final bool isHomeSurface;
  final Duration interval;

  const ShimmerSweep({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.isHomeSurface = true,
    this.interval = const Duration(seconds: 6),
  });

  @override
  State<ShimmerSweep> createState() => _ShimmerSweepState();
}

class _ShimmerSweepState extends State<ShimmerSweep>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver, _AmbientGate {
  AnimationController? _ctrlInstance;
  AnimationController get _ctrl => _ctrlInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    initAmbientGate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncAmbient();
  }

  @override
  void syncAmbient() {
    final on =
        appResumed &&
        TickerMode.valuesOf(context).enabled &&
        _styleOn(
          context,
          PremiumAnimationStyle.shimmerSweep,
          isHomeSurface: widget.isHomeSurface,
        );
    if (on && _timer == null) {
      // Pehli chamak thodi der mein, phir har interval par — lagatar
      // chamak nahi, kabhi-kabhi wali.
      _timer = Timer(const Duration(milliseconds: 1400), () {
        if (!mounted) return;
        _sweep();
        _timer = Timer.periodic(widget.interval, (_) => _sweep());
      });
    } else if (!on) {
      _timer?.cancel();
      _timer = null;
      if (_ctrl.isAnimating) _ctrl.stop();
    }
  }

  void _sweep() {
    if (!mounted || !appResumed) return;
    if (!TickerMode.valuesOf(context).enabled) return;
    _ctrl.duration = _scaled(context, 950);
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _timer?.cancel();
    disposeAmbientGate();
    _ctrlInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_styleOn(
      context,
      PremiumAnimationStyle.shimmerSweep,
      isHomeSurface: widget.isHomeSurface,
    )) {
      return widget.child;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (context, _) {
                  if (_ctrl.value == 0 || _ctrl.value >= 1) {
                    return const SizedBox.shrink();
                  }
                  return CustomPaint(
                    painter: _SheenPainter(progress: _ctrl.value),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheenPainter extends CustomPainter {
  final double progress;
  const _SheenPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final bandWidth = size.width * 0.45;
    final x = -bandWidth + (size.width + bandWidth * 2) * progress;
    final rect = Rect.fromLTWH(x, 0, bandWidth, size.height);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.35);
    canvas.translate(-size.width / 2, -size.height / 2);
    canvas.drawRect(
      rect.inflate(size.height * 0.4),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            Colors.white.withValues(alpha: 0.14),
            Colors.transparent,
          ],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SheenPainter old) => old.progress != progress;
}

// ---------------------------------------------------------------------
// 10. Aurora Flow — background neon leher (sirf dikhti screen par)
// ---------------------------------------------------------------------
class AuroraFlow extends StatefulWidget {
  final bool isHomeSurface;

  const AuroraFlow({super.key, this.isHomeSurface = false});

  @override
  State<AuroraFlow> createState() => _AuroraFlowState();
}

class _AuroraFlowState extends State<AuroraFlow>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver, _AmbientGate {
  AnimationController? _ctrlInstance;
  AnimationController get _ctrl => _ctrlInstance ??= AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void initState() {
    super.initState();
    initAmbientGate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncAmbient();
  }

  @override
  void syncAmbient() {
    final on =
        appResumed &&
        _styleOn(
          context,
          PremiumAnimationStyle.auroraFlow,
          isHomeSurface: widget.isHomeSurface,
        );
    KadakMotion.syncRepeat(_ctrl, context, active: on, reverse: true);
  }

  @override
  void dispose() {
    disposeAmbientGate();
    _ctrlInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (!_styleOn(
      context,
      PremiumAnimationStyle.auroraFlow,
      isHomeSurface: widget.isHomeSurface,
    )) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _AuroraPainter(
              t: _ctrl.value,
              primary: tokens.primary,
              secondary: tokens.secondary,
              intensity: tokens.animationIntensity.scale,
            ),
          ),
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double t;
  final Color primary;
  final Color secondary;
  final double intensity;

  const _AuroraPainter({
    required this.t,
    required this.primary,
    required this.secondary,
    required this.intensity,
  });

  void _ribbon(
    Canvas canvas,
    Size size,
    double baseY,
    Color color,
    double phase,
  ) {
    final path = Path()..moveTo(0, size.height);
    const segments = 24;
    for (var i = 0; i <= segments; i++) {
      final x = size.width * i / segments;
      final wave =
          math.sin((i / segments) * math.pi * 2 + phase + t * math.pi * 2) *
          size.height *
          0.045 *
          intensity;
      path.lineTo(x, baseY + wave);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.07 * intensity.clamp(0, 1)),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, baseY - 40, size.width, size.height)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    _ribbon(canvas, size, size.height * 0.30, primary, 0);
    _ribbon(canvas, size, size.height * 0.48, secondary, 2.1);
    _ribbon(canvas, size, size.height * 0.66, secondary, 4.2);
  }

  @override
  bool shouldRepaint(_AuroraPainter old) =>
      old.t != t || old.primary != primary || old.secondary != secondary;
}
