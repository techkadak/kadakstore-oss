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

import 'package:flutter/scheduler.dart';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../responsive/kadak_performance_mode.dart';
import '../theme/premium_design.dart';
import '../theme/theme_models.dart';

/// Home scroll se aane wali hawa: -1 (tez upar) .. 1 (tez neeche),
/// 0 = shaant. Discover screen ka scroll notification ise update
/// karta hai; [SnowfallEngine] ka painter ise padhta hai.
final ValueNotifier<double> winterScrollWind = ValueNotifier<double>(0);

/// Winter announcement — home headline ticker mein sabse pehle.
const String winterAnnouncement =
    'Frozen Winter Opening is Here! ❄️ Frost Fern Reveal, Ice Chime & 4 Frozen Looks';

/// Winter theme active hai ya nahi — preset ya premium colour theme,
/// dono mein se koi bhi winter ho toh barf giregi. Character theme
/// active ho toh character palette jeet ti hai (anime background
/// wala hi precedence niyam) — warna frozen layer character rangon
/// ke upar aadha-adhura lagta tha (CODEX QA v3.11.0). Character
/// band karte hi saved winter pasand wapas aa jaati hai.
bool isWinterConfig(ThemeStudioConfig config) =>
    config.characterTheme == null &&
    (config.preset == ThemePresetId.winterWonderland ||
        config.premiumColorTheme == PremiumColorTheme.winterWonderland);

bool _winterAssetsPrecached = false;

/// Winter art ek baar pehle se decode kar lo taaki pehle frame par
/// card bina frost ke flash na kare (migration ke baad pehli launch
/// hi winter hai). cacheWidth wahi jo widgets use karte hain, taaki
/// image cache hit ho. Fail ho toh chup-chaap — painter fallback hai.
void precacheWinterAssets(BuildContext context) {
  if (_winterAssetsPrecached) return;
  _winterAssetsPrecached = true;
  const specs = <(String, int)>[
    (WinterAssets.frostTexture, 512),
    (WinterAssets.iceCracks, 512),
    (WinterAssets.winterBg, 720),
    (WinterAssets.icicleStrip, 640),
  ];
  for (final (path, width) in specs) {
    precacheImage(
      ResizeImage(AssetImage(path), width: width),
      context,
      onError: (_, _) {},
    );
  }
}

/// Poori screen ke upar snowfall — sirf winter preset active ho tab.
/// [IgnorePointer] hai: tap/scroll kabhi nahi rukta.
class WinterOverlay extends StatelessWidget {
  final bool active;
  final WinterVariant variant;
  final Widget child;

  const WinterOverlay({
    super.key,
    required this.active,
    this.variant = WinterVariant.heavyFrost,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!active) return child;
    // Maximum Performance: snowfall bilkul band (battery) — frozen
    // palette/cap phir bhi rehte hain, sirf girti barf nahi.
    final perf = KadakPerformance.of(context).resolvedMode;
    if (perf == KadakPerformanceMode.maximumPerformance) return child;
    precacheWinterAssets(context);
    final perfFactor = perf == KadakPerformanceMode.balanced ? 0.5 : 1.0;
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: SnowfallEngine(variant: variant, perfFactor: perfFactor),
          ),
        ),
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

/// Variant + size + performance based particle count (v3.11.0).
/// Hard cap: High 130, Balanced 70 (perfFactor 0.5 par).
int winterFlakeCountForSize(
  Size size, {
  WinterVariant variant = WinterVariant.heavyFrost,
  double perfFactor = 1.0,
}) {
  if (size.isEmpty || perfFactor <= 0) return 0;
  final scaled = variant.spec.snowfallBase * (size.width / 400);
  final cap = perfFactor < 1 ? 70 : 130;
  return (scaled * perfFactor).round().clamp(0, cap);
}

/// Variant speed ko seamless rakho (CODEX QA v3.11.0): samay ko
/// speed se guna karne par 100s loop wrap par saare flakes ek saath
/// teleport karte the (speed 1.0 ke alawa har variant). Isliye speed
/// per-flake integer cycles par lagti hai — wrap par position wahi.
int winterSeamlessCycles(double baseCycles, double speed) =>
    math.max(1, (baseCycles * speed).round());

/// Sway frequency bhi 0.01 ke multiple mein quantize — 100s mein
/// integer chakkar, wrap par jump nahi.
double winterSeamlessSwayFreq(double baseFreq, double speed) =>
    math.max(1, (baseFreq * speed * 100).round()) / 100;

/// Snowstorm gust: 100s mein integer chakkar (7) taaki loop wrap par
/// hawa achanak na badle. [t] loop samay seconds mein (0..100).
double winterGustAt(double t) => math.sin(t / 100 * math.pi * 2 * 7) * 0.38;

class SnowfallEngine extends StatefulWidget {
  final WinterVariant variant;
  final double perfFactor;
  const SnowfallEngine({
    super.key,
    this.variant = WinterVariant.heavyFrost,
    this.perfFactor = 1.0,
  });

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
  final List<_Flake> _flakes = _makeFlakes(130);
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
          final count = winterFlakeCountForSize(
            size,
            variant: widget.variant,
            perfFactor: widget.perfFactor,
          );
          // Research pattern: painter ko controller `repaint:` listenable
          // ki tarah do — har frame widget rebuild nahi, sirf repaint.
          // Wind notifier painter seedha padhta hai (smoothing ke saath),
          // isliye scroll par widget rebuild bhi nahi hota.
          return CustomPaint(
            size: size,
            painter: _SnowfallPainter(
              flakes: _flakes,
              count: count,
              variant: widget.variant,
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
  final WinterVariant variant;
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
    this.variant = WinterVariant.heavyFrost,
    required this.animation,
    required this.staticFrame,
    required this.wind,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || count == 0) return;
    final paint = _fill;
    final spec = variant.spec;
    // Samay hamesha asal loop samay hai (frame-based nahi, 120Hz par
    // barf tez nahi girti); variant speed per-flake integer cycles
    // par lagti hai taaki 100s wrap seamless rahe (CODEX QA v3.11.0).
    final t = staticFrame ? 0.0 : animation.value * 100;
    // Tez scroll = tez hawa; kuch flakes kinare se "detach" hokar
    // zyada behte hain (simple detach: extra drift + spin boost).
    // Wind smoothed hai: scroll rukne par flakes teleport nahi karte.
    var windNow = staticFrame
        ? 0.0
        : wind.advance(
            animation.value * 100,
            winterScrollWind.value * spec.snowfallWind,
          );
    // Snowstorm gust: hawa khud sine se badhti-ghatti hai
    // (integer chakkar — loop wrap par discontinuity nahi).
    if (!staticFrame && variant == WinterVariant.snowstorm) {
      windNow += winterGustAt(t);
    }
    final gust = windNow.abs();
    for (var depth = 0; depth < 3; depth++) {
      for (var i = 0; i < count && i < flakes.length; i++) {
        final f = flakes[i];
        if (f.depth != depth) continue;
        final cycles = winterSeamlessCycles(f.fallCycles, spec.snowfallSpeed);
        final yFrac = (f.y + t * cycles / 100.0) % 1.0;
        final sway =
            math.sin(
              f.phase +
                  t *
                      winterSeamlessSwayFreq(f.swayFreq, spec.snowfallSpeed) *
                      math.pi *
                      2,
            ) *
            f.swayAmp;
        final detached = gust > 0.35 && i % 5 == 0;
        final windDrift = windNow * (18 + depth * 14) * (detached ? 2.6 : 1.0);
        var x = (f.x * size.width + sway + windDrift) % size.width;
        if (x < 0) x += size.width;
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
          final rScale = variant == WinterVariant.snowstorm ? 1.3 : 1.0;
          canvas.drawCircle(Offset(x, y), f.radius * rScale, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_SnowfallPainter old) =>
      old.wind != wind ||
      old.count != count ||
      old.variant != variant ||
      old.staticFrame != staticFrame;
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

/// Shared snow accumulation (v3.11.0): pehle har card ka apna
/// AnimationController tha (list mein darjanon) — ab ek hi shared
/// ticker poori app ki barf jamata hai. Theme ON hone par ek baar
/// 0->1, phir static full; scroll par naye card par barf pehle se
/// jami hui milti hai (jump nahi).
class _SharedSnowAccumulation extends ChangeNotifier {
  static final _SharedSnowAccumulation instance = _SharedSnowAccumulation._();
  _SharedSnowAccumulation._();

  double progress = 0;
  Ticker? _ticker;
  double _base = 0;
  int _refs = 0;
  bool _restartScheduled = false;

  /// SnowCap mount/enable par pakdo, dispose/disable par chhodo —
  /// aakhri cap jaate hi ticker ruk jaata hai (leak nahi).
  void acquire() => _refs++;
  void release() {
    _refs = (_refs - 1).clamp(0, 1 << 30);
    if (_refs == 0) _ticker?.stop();
  }

  void ensureStarted() {
    if (progress >= 1 || (_ticker?.isActive ?? false)) return;
    _base = progress;
    _startTicker();
  }

  void restart() {
    progress = 0;
    _base = 0;
    _ticker?.stop();
    // Ticker turant start (build phase mein scheduleFrameCallback
    // theek hai) — post-frame start karne se pehla tick ek frame
    // late hota aur accumulation atak sakta tha.
    _startTicker();
    // CODEX QA v3.11.0: restart didUpdateWidget (build phase) se
    // aata hai aur theme flip par darjanon cap ek saath bulate hain.
    // Build ke beech notifyListeners = "markNeedsBuild during
    // build" exception storm. Isliye sirf notify post-frame mein,
    // aur ek frame mein kitne bhi restart aayein, ek hi baar.
    if (_restartScheduled) return;
    _restartScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _restartScheduled = false;
      notifyListeners();
    });
  }

  void _startTicker() {
    _ticker ??= Ticker(_onTick);
    if (!_ticker!.isActive) _ticker!.start();
  }

  void _onTick(Duration elapsed) {
    // Ticker ka elapsed start se samay hai — seedha progress banta hai.
    progress = (_base + elapsed.inMilliseconds / 1100).clamp(0.0, 1.0);
    if (progress >= 1) _ticker?.stop();
    notifyListeners();
  }
}

class _SnowCapState extends State<SnowCap> {
  bool _holding = false;

  void _sync({bool restart = false}) {
    // MediaQuery hamesha padho taaki reduced-motion toggle par
    // didChangeDependencies fire ho.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (widget.enabled && !_holding) {
      _holding = true;
      _SharedSnowAccumulation.instance.acquire();
    } else if (!widget.enabled && _holding) {
      _holding = false;
      _SharedSnowAccumulation.instance.release();
    }
    // Maximum Performance par cap static full hai — shared ticker
    // chalana bekaar hai (CODEX QA v3.11.0).
    final maxPerf =
        KadakPerformance.of(context).resolvedMode ==
        KadakPerformanceMode.maximumPerformance;
    if (!widget.enabled || reduceMotion || maxPerf) return;
    if (restart) {
      // Theme badal kar winter ON: pehle se bane cards par bhi barf
      // dobara jamti dikhe (CODEX QA v3.10.0 regression ka ilaaj).
      _SharedSnowAccumulation.instance.restart();
    } else {
      _SharedSnowAccumulation.instance.ensureStarted();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SnowCap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !oldWidget.enabled) {
      _sync(restart: true);
    } else if (!widget.enabled && oldWidget.enabled) {
      _sync();
    }
  }

  @override
  void dispose() {
    if (_holding) _SharedSnowAccumulation.instance.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final maxPerf =
        KadakPerformance.of(context).resolvedMode ==
        KadakPerformanceMode.maximumPerformance;
    // Maximum Performance: patli static cap, koi animation nahi.
    final h = maxPerf ? widget.height * 0.6 : widget.height;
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
                animation: _SharedSnowAccumulation.instance,
                builder: (context, _) => CustomPaint(
                  painter: _SnowCapPainter(
                    progress: (reduceMotion || maxPerf)
                        ? 1.0
                        : Curves.easeOutCubic.transform(
                            _SharedSnowAccumulation.instance.progress,
                          ),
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
