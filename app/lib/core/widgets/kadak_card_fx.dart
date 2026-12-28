// Card animation styles (v3.15.0): Rohit ke 3 — Rainbow Border,
// Card Snow, Light Sweep — aur 3 aur — Neon Glow, Sparkle,
// Gradient Wave. v3.16.0 mein 7va style Rainbow Snake: border
// par rainbow snake ghumta hai, scroll karne par speed badh
// jaati hai, scroll rukne par normal. User Settings/Theme
// Studio se chunta hai,
// selection persist hoti hai (ThemeStudioConfig.cardAnimationStyle,
// default Card Snow — winter theme se milta hai).
//
// Performance niyam:
//  * Ek hi shared ticker poore app ke cards chalata hai (per-card
//    AnimationController nahi). Ref-counted: koi card screen par
//    nahi toh ticker band.
//  * Sirf mounted (visible) cards animate hote hain — ListView ke
//    bahar wale cards bante hi nahi, scroll par dispose ho jaate
//    hain toh unka ref bhi chhoot jaata hai.
//  * Har card RepaintBoundary mein hai, painter halka hai (koi
//    blur/image nahi, sirf path/gradient/circle).
//  * Reduced-motion (MediaQuery.disableAnimations) ya Maximum
//    Performance par animation band — static halka frame, ticker
//    shuru hi nahi hota.
//  * App background jaaye toh ticker ruk jaata hai.
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../responsive/kadak_performance_mode.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';

/// Shared card-FX clock: phase 0..1 loop (~3.2s), ref-counted.
class _SharedCardFxClock extends ChangeNotifier with WidgetsBindingObserver {
  static final _SharedCardFxClock instance = _SharedCardFxClock._();
  _SharedCardFxClock._();

  double phase = 0;
  Ticker? _ticker;
  int _refs = 0;
  bool _observing = false;
  Duration? _lastTick;

  /// Scroll se mila speed boost (0 = normal, max 4 = 5x speed).
  /// Scroll rukte hi dheere-dheere ghata hai — snake ekdam se
  /// nahi rukta, smooth normal speed par wapas aata hai.
  double _scrollBoost = 0;
  double? _lastScrollOffset;
  int _lastScrollMs = 0;

  /// Koi visible Rainbow Snake card scroll hone par ye bulata
  /// hai. Scroll jitna tez, snake utna fast (max 5x).
  void reportScroll(double offset) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final last = _lastScrollOffset;
    final dtMs = nowMs - _lastScrollMs;
    if (last == null || dtMs <= 0) {
      _lastScrollOffset = offset;
      _lastScrollMs = nowMs;
      return;
    }
    if (offset == last) return; // doosre cards ki duplicate report
    final velocity = (offset - last).abs() / dtMs * 1000; // px/sec
    _lastScrollOffset = offset;
    _lastScrollMs = nowMs;
    final boost = (velocity / 500).clamp(0.0, 4.0);
    if (boost > _scrollBoost) _scrollBoost = boost;
  }

  void acquire() {
    _refs++;
    if (!_observing) {
      _observing = true;
      WidgetsBinding.instance.addObserver(this);
    }
    _start();
  }

  void release() {
    _refs = (_refs - 1).clamp(0, 1 << 30);
    if (_refs == 0) {
      _ticker?.stop();
      if (_observing) {
        _observing = false;
        WidgetsBinding.instance.removeObserver(this);
      }
    }
  }

  void _start() {
    if (_refs == 0) return;
    _ticker ??= Ticker(_onTick);
    if (!_ticker!.isActive) {
      _lastTick = null; // ticker elapsed dobara 0 se shuru hota hai
      _ticker!.start();
    }
  }

  void _onTick(Duration elapsed) {
    final last = _lastTick;
    _lastTick = elapsed;
    if (last != null) {
      final dtMs = (elapsed - last).inMilliseconds;
      if (dtMs > 0) {
        // Phase integrate hota hai taaki scroll boost par speed
        // badhe aur rukne par smooth normal ho — jump kabhi nahi.
        phase = (phase + dtMs / 3200 * (1 + _scrollBoost)) % 1.0;
        _scrollBoost *= math.exp(-dtMs / 350);
        if (_scrollBoost < 0.01) _scrollBoost = 0;
      }
    }
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _ticker?.stop();
    }
  }
}

/// Card ke upar chuna hua animation effect lagata hai. [child]
/// asal card hai; effect IgnorePointer overlay hai, tap/layout
/// kabhi nahi badalta.
class KadakCardFx extends StatefulWidget {
  final Widget child;

  /// Har card ka seed (app id hash) — effects sab cards par ek
  /// saath sync nahi hote, har card thoda alag phase par hai.
  final int seed;

  /// Test/preview ke liye style override; null = tokens ki pasand.
  final CardAnimationStyle? styleOverride;

  const KadakCardFx({
    super.key,
    required this.child,
    this.seed = 0,
    this.styleOverride,
  });

  @override
  State<KadakCardFx> createState() => _KadakCardFxState();
}

class _KadakCardFxState extends State<KadakCardFx> {
  bool _holding = false;
  ScrollPosition? _scrollPosition;

  void _onScroll() {
    final pos = _scrollPosition;
    if (pos != null && pos.hasPixels) {
      _SharedCardFxClock.instance.reportScroll(pos.pixels);
    }
  }

  void _syncScrollListener(BuildContext context) {
    final style = widget.styleOverride ?? context.tokens.cardAnimationStyle;
    final pos = style == CardAnimationStyle.rainbowSnake
        ? Scrollable.maybeOf(context)?.position
        : null;
    if (pos == _scrollPosition) return;
    _scrollPosition?.removeListener(_onScroll);
    _scrollPosition = pos;
    _scrollPosition?.addListener(_onScroll);
  }

  bool _shouldAnimate(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return false;
    final perf = KadakPerformance.of(context);
    if (!perf.allowDecorativeAnimation) return false;
    if (perf.resolvedMode == KadakPerformanceMode.maximumPerformance) {
      return false;
    }
    return true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncScrollListener(context);
    final animate = _shouldAnimate(context);
    if (animate && !_holding) {
      _holding = true;
      _SharedCardFxClock.instance.acquire();
    } else if (!animate && _holding) {
      _holding = false;
      _SharedCardFxClock.instance.release();
    }
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_onScroll);
    if (_holding) _SharedCardFxClock.instance.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final style = widget.styleOverride ?? tokens.cardAnimationStyle;
    final animate = _shouldAnimate(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: animate
                  ? AnimatedBuilder(
                      animation: _SharedCardFxClock.instance,
                      builder: (context, _) => CustomPaint(
                        key: Key('card-fx-${style.name}'),
                        painter: KadakCardFxPainter(
                          style: style,
                          phase: _SharedCardFxClock.instance.phase,
                          seed: widget.seed,
                          primary: tokens.primary,
                          secondary: tokens.secondary,
                          accent: tokens.accent,
                          radius: tokens.cardRadius,
                        ),
                      ),
                    )
                  : CustomPaint(
                      key: Key('card-fx-${style.name}'),
                      painter: KadakCardFxPainter(
                        style: style,
                        // Static halka frame — reduced-motion par
                        // bhi pasand ka rang dikhe, harkat nahi.
                        phase: 0.35,
                        seed: widget.seed,
                        primary: tokens.primary,
                        secondary: tokens.secondary,
                        accent: tokens.accent,
                        radius: tokens.cardRadius,
                        staticFrame: true,
                      ),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 7 styles ka ek hi halka painter. Phase 0..1 loop hai; seed se
/// har card ka offset/positions alag hain.
class KadakCardFxPainter extends CustomPainter {
  final CardAnimationStyle style;
  final double phase;
  final int seed;
  final Color primary;
  final Color secondary;
  final Color accent;
  final double radius;
  final bool staticFrame;

  const KadakCardFxPainter({
    required this.style,
    required this.phase,
    required this.seed,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.radius,
    this.staticFrame = false,
  });

  double get _t => (phase + (seed.abs() % 100) / 100) % 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(1),
      Radius.circular(radius),
    );
    canvas.save();
    canvas.clipRRect(rrect);
    switch (style) {
      case CardAnimationStyle.rainbowBorder:
        _rainbowBorder(canvas, rect, rrect);
      case CardAnimationStyle.cardSnow:
        _cardSnow(canvas, size);
      case CardAnimationStyle.lightSweep:
        _lightSweep(canvas, size);
      case CardAnimationStyle.neonGlow:
        _neonGlow(canvas, rrect);
      case CardAnimationStyle.sparkle:
        _sparkle(canvas, size);
      case CardAnimationStyle.gradientWave:
        _gradientWave(canvas, rect);
      case CardAnimationStyle.rainbowSnake:
        _rainbowSnake(canvas, rrect);
    }
    canvas.restore();
  }

  void _rainbowBorder(Canvas canvas, Rect rect, RRect rrect) {
    // Border par rainbow line ghumti hui (sweep gradient rotate).
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..shader = SweepGradient(
        colors: const [
          Color(0xFFFF5252),
          Color(0xFFFFB142),
          Color(0xFFFFE14D),
          Color(0xFF69F0AE),
          Color(0xFF40C4FF),
          Color(0xFF7C4DFF),
          Color(0xFFFF4081),
          Color(0xFFFF5252),
        ],
        transform: GradientRotation(_t * math.pi * 2),
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  void _cardSnow(Canvas canvas, Size size) {
    // Card ke beech halki barf girti hui (seeded flakes).
    final rng = math.Random(9100 + seed * 77);
    final paint = Paint()..color = Colors.white;
    for (var i = 0; i < 16; i++) {
      final x0 = rng.nextDouble();
      final y0 = rng.nextDouble();
      final speed = 0.5 + rng.nextDouble() * 0.8;
      final r = 0.9 + rng.nextDouble() * 1.7;
      final sway = math.sin((_t * 2 + y0) * math.pi * 2) * 4;
      final x = x0 * size.width + sway;
      final y = ((y0 + _t * speed) % 1.0) * size.height;
      paint.color = Colors.white.withValues(
        alpha: staticFrame ? 0.35 : 0.25 + rng.nextDouble() * 0.45,
      );
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  void _lightSweep(Canvas canvas, Size size) {
    // Roshni ki diagonal lehar card par guzarti hui.
    final sweepX = -0.35 + _t * 1.7;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: staticFrame ? 0.10 : 0.22),
          Colors.white.withValues(alpha: 0),
        ],
        stops: [
          (sweepX - 0.22).clamp(0.0, 1.0),
          sweepX.clamp(0.0, 1.0),
          (sweepX + 0.22).clamp(0.0, 1.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.32);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 1.6,
        height: size.height * 1.6,
      ),
      paint,
    );
    canvas.restore();
  }

  void _neonGlow(Canvas canvas, RRect rrect) {
    // Border neon pulse: bahari halki chamak + saaf line.
    final pulse = staticFrame ? 0.55 : 0.5 + 0.5 * math.sin(_t * math.pi * 2);
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = primary.withValues(alpha: 0.10 + 0.22 * pulse)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawRRect(rrect, glow);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = Color.lerp(
        secondary,
        primary,
        pulse,
      )!.withValues(alpha: 0.55 + 0.45 * pulse);
    canvas.drawRRect(rrect, line);
  }

  void _sparkle(Canvas canvas, Size size) {
    // Chhoti 4-point chamak, seeded jagah par twinkle.
    final rng = math.Random(4700 + seed * 131);
    for (var i = 0; i < 9; i++) {
      final cx = (0.06 + rng.nextDouble() * 0.88) * size.width;
      final cy = (0.10 + rng.nextDouble() * 0.80) * size.height;
      final twinkle = staticFrame
          ? 0.6
          : (0.5 + 0.5 * math.sin((_t * 2 + rng.nextDouble()) * math.pi * 2))
                .clamp(0.0, 1.0);
      if (twinkle < 0.15) continue;
      final r = 2.5 + 4.5 * twinkle;
      final paint = Paint()
        ..color = (i.isEven ? Colors.white : accent).withValues(
          alpha: 0.25 + 0.65 * twinkle,
        )
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx - r, cy), Offset(cx + r, cy), paint);
      canvas.drawLine(Offset(cx, cy - r), Offset(cx, cy + r), paint);
      canvas.drawCircle(Offset(cx, cy), 1.1, paint);
    }
  }

  void _gradientWave(Canvas canvas, Rect rect) {
    // Rangon ki lehar: gradient stops phase ke saath behti hain.
    final shift = _t;
    double stop(double base) => (base + shift) % 1.0;
    final stops = [stop(0), stop(0.33), stop(0.66), stop(1.0)]..sort();
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          primary.withValues(alpha: 0.16),
          secondary.withValues(alpha: 0.16),
          accent.withValues(alpha: 0.16),
          primary.withValues(alpha: 0.16),
        ],
        stops: stops,
      ).createShader(rect);
    canvas.drawRect(rect, paint);
  }

  void _rainbowSnake(Canvas canvas, RRect rrect) {
    // Rainbow snake: lamba snake card ke POORE border ko cover
    // karke chaaron taraf full chakkar ghumta hai (Rohit ki
    // correction — sirf ek hisse par nahi). Sir (head) mota aur
    // chamakdaar, poonchh (tail) patli aur halki, beech mein
    // chhota sa gap taaki ghumna saaf dikhe. Scroll par
    // shared clock ka boost phase tez kar deta hai, isliye
    // snake scroll ke saath fast daudta hai.
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.08);
    canvas.drawRRect(rrect, base);

    final path = Path()..addRRect(rrect);
    final metric = path.computeMetrics().first;
    final length = metric.length;
    if (length <= 0) return;
    final snakeLength = length * 0.94;
    final head = _t * length;
    const segments = 72;
    final segLength = snakeLength / segments;
    for (var i = 0; i < segments; i++) {
      final frac = i / (segments - 1); // 0 = tail, 1 = head
      var start = (head - snakeLength + i * segLength) % length;
      if (start < 0) start += length;
      final end = start + segLength + 1.5; // halka overlap, gap nahi
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.0 + 3.0 * frac
        ..color = HSVColor.fromAHSV(
          0.18 + 0.82 * frac,
          (frac * 0.85 + _t) % 1.0,
          0.85,
          1.0,
        ).toColor();
      if (end <= length) {
        canvas.drawPath(metric.extractPath(start, end), paint);
      } else {
        canvas.drawPath(metric.extractPath(start, length), paint);
        canvas.drawPath(metric.extractPath(0, end - length), paint);
      }
    }
    // Snake ka sir: glow + safed core.
    final tangent = metric.getTangentForOffset(head % length);
    if (tangent != null) {
      final glow = Paint()
        ..color = HSVColor.fromAHSV(0.55, (0.85 + _t) % 1.0, 0.85, 1.0)
            .toColor()
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(tangent.position, 5, glow);
      canvas.drawCircle(
        tangent.position,
        2.4,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(KadakCardFxPainter old) =>
      old.style != style ||
      old.phase != phase ||
      old.seed != seed ||
      old.primary != primary ||
      old.secondary != secondary ||
      old.accent != accent ||
      old.radius != radius ||
      old.staticFrame != staticFrame;
}
