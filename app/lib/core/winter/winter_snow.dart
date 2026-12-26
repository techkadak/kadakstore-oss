// Winter Wonderland (v3.10.0): snowfall overlay + snow caps.
//
// Design notes:
//  * Ek hi AnimationController poori snowfall chalata hai (per-flake
//    controller nahi) — CustomPainter 3 depth layers paint karta hai.
//  * Reduced-motion (MediaQuery.disableAnimations) par snowfall static
//    frame par ruk jaati hai, SnowCap bina animation ke full dikhta hai.
//  * App background jaaye toh controller pause (battery), wapas aane
//    par resume — WidgetsBindingObserver se.
//  * Particle count size-based hai, cap ~90: chhoti/low-end screen par
//    kam flakes, badi screen par bhi 90 se zyada kabhi nahi.
//  * Scroll wind: home scroll [winterScrollWind] update karta hai,
//    painter flakes ko hawa ki disha mein dhakelta hai; tez hawa par
//    kuch flakes "detach" hokar zyada drift + spin lete hain.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/premium_design.dart';
import '../theme/theme_models.dart';

/// Home scroll se aane wali hawa: -1 (tez upar) .. 1 (tez neeche),
/// 0 = shaant. Discover screen ka scroll notification ise update
/// karta hai; [SnowfallEngine] ka painter ise padhta hai.
final ValueNotifier<double> winterScrollWind = ValueNotifier<double>(0);

/// Winter announcement — home headline ticker mein sabse pehle.
const String winterAnnouncement =
    'Winter Update is Here! ❄️ New UI, Snow Effects & Exclusive Apps';

/// Winter theme active hai ya nahi — preset ya premium colour theme,
/// dono mein se koi bhi winter ho toh barf giregi.
bool isWinterConfig(ThemeStudioConfig config) =>
    config.preset == ThemePresetId.winterWonderland ||
    config.premiumColorTheme == PremiumColorTheme.winterWonderland;

/// Poori screen ke upar snowfall — sirf winter preset active ho tab.
/// [IgnorePointer] hai: tap/scroll kabhi nahi rukta.
class WinterOverlay extends StatelessWidget {
  final bool active;
  final Widget child;

  const WinterOverlay({super.key, required this.active, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!active) return child;
    return Stack(
      children: [
        child,
        const Positioned.fill(child: IgnorePointer(child: SnowfallEngine())),
      ],
    );
  }
}

class _Flake {
  final double x; // 0..1 seed position
  final double y; // 0..1 seed position
  final int depth; // 0 = door (chhota/dheema), 2 = paas (bada/tez)
  final double radius;
  final double fallCycles; // per 100s loop (integer = seamless wrap)
  final double swayFreq; // per second, 0.01 ke multiple (seamless)
  final double swayAmp; // px
  final double phase;
  final double opacity;
  final double spinTurns; // per 100s loop, signed

  const _Flake({
    required this.x,
    required this.y,
    required this.depth,
    required this.radius,
    required this.fallCycles,
    required this.swayFreq,
    required this.swayAmp,
    required this.phase,
    required this.opacity,
    required this.spinTurns,
  });
}

List<_Flake> _makeFlakes(int count) {
  // Fixed seed: har rebuild par wahi flakes, jump nahi.
  final rng = math.Random(20261226);
  return List.generate(count, (i) {
    final depth = i % 3;
    final depthScale = [0.55, 0.8, 1.15][depth];
    return _Flake(
      x: rng.nextDouble(),
      y: rng.nextDouble(),
      depth: depth,
      radius: (1.1 + rng.nextDouble() * 2.4) * depthScale,
      // Integer cycles/100s taaki controller loop par position jump na ho.
      fallCycles: (7 + rng.nextInt(11) + depth * 3).toDouble(),
      swayFreq: (20 + rng.nextInt(50)) / 100.0,
      swayAmp: (6 + rng.nextDouble() * 16) * depthScale,
      phase: rng.nextDouble() * math.pi * 2,
      opacity: (0.35 + rng.nextDouble() * 0.55) * (0.6 + depth * 0.2),
      spinTurns: (rng.nextInt(9) - 4).toDouble(),
    );
  });
}

/// Size-based particle count, hard cap 90 (low-end friendly).
int winterFlakeCountForSize(Size size) {
  if (size.isEmpty) return 0;
  final byWidth = (size.width / 4.6).round();
  return byWidth.clamp(24, 90);
}

class SnowfallEngine extends StatefulWidget {
  const SnowfallEngine({super.key});

  @override
  State<SnowfallEngine> createState() => _SnowfallEngineState();
}

/// Scroll-wind smoothing (CODEX QA v3.10.0): wind target scroll se
/// achanak badalta hai (ScrollEnd par seedha 0) — bina smoothing ke
/// flakes ek frame mein 100px+ teleport karte the. Painter har frame
/// [step] se shown wind ko target ki taraf dheere le jaata hai.
class WinterWindSmoother {
  double shown = 0;
  double? _lastT;

  /// [t] snowfall loop ka samay (seconds, 0..100 wrap ke saath).
  double advance(double t, double target) {
    final last = _lastT;
    _lastT = t;
    if (last == null) return shown;
    var dt = t - last;
    if (dt < 0) dt += 100; // 100s loop wrap
    return step(dt.clamp(0.0, 0.1), target);
  }

  double step(double dt, double target) {
    // ~6/s rate: tez scroll par hawa turant mehsoos, rukne par
    // ~0.5s mein shaant — snap kabhi nahi.
    final k = 1 - math.exp(-6 * dt);
    shown += (target.clamp(-1.0, 1.0) - shown) * k;
    if ((target - shown).abs() < 0.001) shown = target.clamp(-1.0, 1.0);
    return shown;
  }
}

class _SnowfallEngineState extends State<SnowfallEngine>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // 100 second ka loop; flake speeds iske integer cycles mein hain,
  // isliye wrap par koi jump nahi dikhta.
  late final AnimationController _controller;
  final List<_Flake> _flakes = _makeFlakes(90);
  final WinterWindSmoother _wind = WinterWindSmoother();
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 100),
    );
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncRunning();
  }

  void _syncRunning() {
    final reduceMotion = mounted && MediaQuery.disableAnimationsOf(context);
    final shouldRun = _appResumed && !reduceMotion;
    if (shouldRun && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!shouldRun && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncRunning();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final count = winterFlakeCountForSize(size);
          // Research pattern: painter ko controller `repaint:` listenable
          // ki tarah do — har frame widget rebuild nahi, sirf repaint.
          // Wind notifier painter seedha padhta hai (smoothing ke saath),
          // isliye scroll par widget rebuild bhi nahi hota.
          return CustomPaint(
            size: size,
            painter: _SnowfallPainter(
              flakes: _flakes,
              count: count,
              animation: _controller,
              // Reduced-motion: static frame (t=0), hawa bhi band.
              staticFrame: reduceMotion,
              wind: _wind,
            ),
          );
        },
      ),
    );
  }
}

class _SnowfallPainter extends CustomPainter {
  final List<_Flake> flakes;
  final int count;
  final Animation<double> animation;
  final bool staticFrame;
  final WinterWindSmoother wind;

  // Research pattern: Paint objects painter fields mein rakho,
  // paint() ke andar har frame allocate mat karo.
  final Paint _fill = Paint()..style = PaintingStyle.fill;
  final Paint _arm = Paint()
    ..strokeWidth = 1.1
    ..strokeCap = StrokeCap.round;

  _SnowfallPainter({
    required this.flakes,
    required this.count,
    required this.animation,
    required this.staticFrame,
    required this.wind,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || count == 0) return;
    final paint = _fill;
    final t = staticFrame ? 0.0 : animation.value * 100;
    // Tez scroll = tez hawa; kuch flakes kinare se "detach" hokar
    // zyada behte hain (simple detach: extra drift + spin boost).
    // Wind smoothed hai: scroll rukne par flakes teleport nahi karte.
    final windNow = staticFrame ? 0.0 : wind.advance(t, winterScrollWind.value);
    final gust = windNow.abs();
    for (var depth = 0; depth < 3; depth++) {
      for (var i = 0; i < count && i < flakes.length; i++) {
        final f = flakes[i];
        if (f.depth != depth) continue;
        final yFrac = (f.y + t * f.fallCycles / 100.0) % 1.0;
        final sway =
            math.sin(f.phase + t * f.swayFreq * math.pi * 2) * f.swayAmp;
        final detached = gust > 0.35 && i % 5 == 0;
        final windDrift = windNow * (18 + depth * 14) * (detached ? 2.6 : 1.0);
        final x = (f.x * size.width + sway + windDrift) % size.width;
        final y = yFrac * (size.height + 24) - 12;
        final alpha = (f.opacity * (detached ? 0.85 : 1.0)).clamp(0.0, 1.0);
        paint.color = const Color(0xFFF5FBFF).withValues(alpha: alpha);
        if (depth == 2 && f.radius > 2.6) {
          // Paas wale bade flakes: halka 6-spoke snowflake, rotation ke saath.
          final spin =
              (f.spinTurns * t / 100.0) * math.pi * 2 * (detached ? 2.2 : 1.0);
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(spin);
          final arm = _arm..color = paint.color;
          for (var a = 0; a < 3; a++) {
            final ang = a * math.pi / 3;
            canvas.drawLine(
              Offset(
                -math.cos(ang) * f.radius * 1.7,
                -math.sin(ang) * f.radius * 1.7,
              ),
              Offset(
                math.cos(ang) * f.radius * 1.7,
                math.sin(ang) * f.radius * 1.7,
              ),
              arm,
            );
          }
          canvas.restore();
        } else {
          canvas.drawCircle(Offset(x, y), f.radius, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SnowfallPainter old) =>
      old.wind != wind || old.count != count || old.staticFrame != staticFrame;
}

/// Child ke top edge par jami hui barf: uneven snow path + chhoti
/// icicles. Snow band top edge ko straddle karta hai (zyada hissa
/// child ke upar, sirf kinara andar) — content cover nahi hota,
/// layout bhi nahi badalta (Stack overflow, IgnorePointer).
/// [enabled] false ho toh child jaisa hai waisa hi.
class SnowCap extends StatefulWidget {
  final Widget child;
  final bool enabled;

  /// Snow band ki kul unchai (px).
  final double height;

  /// Har card ki barf thodi alag dikhe — seed badal do.
  final int seed;
  final bool icicles;

  const SnowCap({
    super.key,
    required this.child,
    this.enabled = true,
    this.height = 15,
    this.seed = 0,
    this.icicles = true,
  });

  @override
  State<SnowCap> createState() => _SnowCapState();
}

class _SnowCapState extends State<SnowCap> with SingleTickerProviderStateMixin {
  late final AnimationController _accumulate;

  @override
  void initState() {
    super.initState();
    // Accumulation: barf dheere-dheere jamti hai (0 -> 1).
    _accumulate = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  void _syncAccumulation({bool restart = false}) {
    // MediaQuery hamesha padho (disabled par bhi) taaki reduced-motion
    // toggle par didChangeDependencies fire ho.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!widget.enabled) return;
    if (reduceMotion) {
      _accumulate.value = 1;
    } else if (restart) {
      // CODEX QA v3.10.0: theme badal kar winter ON karne par purane
      // (state-bache) cards par barf jamni chahiye — pehle
      // didUpdateWidget hi nahi tha, progress 0 par atka rehta tha
      // aur snow caps dikhte hi nahi the.
      _accumulate.forward(from: 0);
    } else if (_accumulate.value == 0 && !_accumulate.isAnimating) {
      _accumulate.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAccumulation();
  }

  @override
  void didUpdateWidget(SnowCap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !oldWidget.enabled) {
      _syncAccumulation(restart: true);
    }
  }

  @override
  void dispose() {
    _accumulate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final h = widget.height;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned(
          // Band ka ~60% child ke upar, ~40% top edge ke andar.
          top: -h * 0.6,
          left: 3,
          right: 3,
          height: h,
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _accumulate,
                builder: (context, _) => CustomPaint(
                  painter: _SnowCapPainter(
                    progress: Curves.easeOutCubic.transform(_accumulate.value),
                    seed: widget.seed,
                    icicles: widget.icicles,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SnowCapPainter extends CustomPainter {
  final double progress; // 0..1 accumulation
  final int seed;
  final bool icicles;

  const _SnowCapPainter({
    required this.progress,
    required this.seed,
    required this.icicles,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || progress <= 0) return;
    final rng = math.Random(7300 + seed * 131);
    final w = size.width;
    final h = size.height;
    // Uneven top profile: chhote-chhote bumps, kinaron par patli barf.
    const bumps = 9;
    final tops = List<double>.generate(bumps + 1, (i) {
      final edge = math.sin(i / bumps * math.pi); // kinare patle
      return h * (0.62 - 0.5 * edge * (0.55 + rng.nextDouble() * 0.45));
    });
    final path = Path()..moveTo(0, h);
    for (var i = 0; i <= bumps; i++) {
      final x = w * i / bumps;
      final y = h - (h - tops[i]) * progress;
      if (i == 0) {
        path.lineTo(x, y);
      } else {
        final prevX = w * (i - 1) / bumps;
        final prevY = h - (h - tops[i - 1]) * progress;
        path.quadraticBezierTo(
          (prevX + x) / 2,
          math.min(prevY, y) - h * 0.16 * progress,
          x,
          y,
        );
      }
    }
    path
      ..lineTo(w, h)
      ..close();
    // Snow body: safed se halki ice-blue gradient.
    final snowPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFF5FBFF), Color(0xFFCFEFFF)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, snowPaint);
    // Halki ice chamak kinare par.
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFF8BE6FF).withValues(alpha: 0.55),
    );
    if (!icicles || progress < 0.55) return;
    // Chhoti icicles neeche latakti hain — sirf kuch jagah, content
    // ke upar zyada nahi jaati (band ke andar hi rehti hain).
    final icePaint = Paint()
      ..color = const Color(0xFFBDEBFF).withValues(alpha: 0.85);
    final count = (w / 64).floor().clamp(2, 7);
    for (var i = 0; i < count; i++) {
      final cx =
          w * (0.12 + 0.76 * (count == 1 ? 0.5 : i / (count - 1))) +
          (rng.nextDouble() - 0.5) * 10;
      final len = h * (0.32 + rng.nextDouble() * 0.3) * progress;
      final halfW = 2.2 + rng.nextDouble() * 1.6;
      final icicle = Path()
        ..moveTo(cx - halfW, h - 1)
        ..lineTo(cx + halfW, h - 1)
        ..lineTo(cx, h - 1 + len)
        ..close();
      canvas.drawPath(icicle, icePaint);
    }
  }

  @override
  bool shouldRepaint(_SnowCapPainter old) =>
      old.progress != progress || old.seed != seed || old.icicles != icicles;
}
