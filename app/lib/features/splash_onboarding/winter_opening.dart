// v3.12.0 — Frost Fern Reveal winter opening; v3.15.0 mein
// 3600ms (Rohit: "barf aa rahi hai fir app ka icon aa nahi
// raha, gayab ho ja raha hai" — pehle logo reveal 1800-2350ms
// tha aur kul samay 2400, icon dikhne se pehle hi splash khatm).
// Ab sequence: barf/fern pehle, phir app icon proper reveal,
// phir icon poora dikhta hua hold, phir home. Icon beech mein
// gayab bilkul nahi hota.
//
// Winter theme active ho tabhi ye opening chalti hai; baaki themes par
// purana 1200ms text intro waise ka waisa. Fern ek baar seeded
// segments mein precompute hoti hai (har segment ka birth time hai,
// growth tip ke peeche-peeche failti hai), painter har frame sirf
// partial/full segment draw karta hai — PathMetrics/blur kuch nahi,
// cold start par halka. Center ellipse hamesha saaf rehta hai taaki
// logo/text par fern kabhi na chadhe.
//
// Beats (v3.15.0): 0-700 navy void + scene fade, 500-1700 fern
// + snowfall full, 1500-2200 app icon/logo reveal, 2200-3600
// icon poora visible hold (barf girti rehti hai), exit fade
// aakhri 200ms mein overlap. Kul 3.6s, hard cap 4s — app trap
// kabhi nahi hota, tap-skip hamesha hai.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/winter/winter_variant.dart';

/// Winter opening ki kul lambai ms mein (v3.15.0: 3.6s).
const double winterOpeningDurationMs = 3600;

/// App icon/logo reveal kab shuru/khatm hota hai — iske baad
/// icon [winterOpeningDurationMs] tak poora dikhta hai, gayab
/// nahi hota.
const double winterLogoRevealStartMs = 1500;
const double winterLogoRevealEndMs = 2200;

/// Ek fern segment: [birthMs] par ugna shuru, [growMs] mein pura.
@immutable
class WinterFernSegment {
  final Offset start;
  final Offset end;
  final int generation;
  final double birthMs;
  final double growMs;
  final double width;
  final double alpha;

  const WinterFernSegment({
    required this.start,
    required this.end,
    required this.generation,
    required this.birthMs,
    required this.growMs,
    required this.width,
    required this.alpha,
  });
}

/// Neeche ke konon par ice crystal shard (painter polygon).
@immutable
class WinterCrystalShard {
  final List<Offset> points;

  /// Scale ka anchor (shard ka base center).
  final Offset base;
  final double alpha;
  final double delayMs;

  const WinterCrystalShard({
    required this.points,
    required this.base,
    required this.alpha,
    required this.delayMs,
  });
}

@immutable
class WinterSparkle {
  final Offset position;
  final double phase;
  final double radius;

  const WinterSparkle({
    required this.position,
    required this.phase,
    required this.radius,
  });
}

@immutable
class WinterOpeningFlake {
  final double x; // 0..1
  final double y; // 0..1
  final int depth; // 0 door, 2 paas
  final double radius;
  final double fallPxPerSec;
  final double swayAmp;
  final double swayFreq;
  final double phase;
  final double opacity;

  const WinterOpeningFlake({
    required this.x,
    required this.y,
    required this.depth,
    required this.radius,
    required this.fallPxPerSec,
    required this.swayAmp,
    required this.swayFreq,
    required this.phase,
    required this.opacity,
  });
}

@immutable
class WinterOpeningGeometry {
  final List<WinterFernSegment> segments;
  final List<WinterCrystalShard> crystals;
  final List<WinterSparkle> sparkles;
  final List<WinterOpeningFlake> flakes;

  const WinterOpeningGeometry({
    required this.segments,
    required this.crystals,
    required this.sparkles,
    required this.flakes,
  });

  static const empty = WinterOpeningGeometry(
    segments: [],
    crystals: [],
    sparkles: [],
    flakes: [],
  );
}

/// Variant ke hisaab se fern density (REQUIREMENTS §5.4).
double winterFernDensity(WinterVariant variant) => switch (variant) {
  WinterVariant.heavyFrost => 1.0,
  WinterVariant.iceBlock => 0.8,
  WinterVariant.snowstorm => 1.25,
  WinterVariant.softFrost => 0.55,
};

/// Segment budget (REQUIREMENTS §7): High ≤900, Balanced ≤450.
int winterFernSegmentCap({required bool balanced}) => balanced ? 450 : 900;

/// Snowflake count: variant base, High cap 90, Balanced cap 45.
int winterOpeningFlakeCount(WinterVariant variant, {required bool balanced}) {
  final base = variant.spec.snowfallBase;
  return balanced ? math.min(45, (base / 2).ceil()) : math.min(90, base);
}

/// Center clear zone: logo/wordmark ke aas-paas ka ellipse (80% × 38%).
/// Fern tips iske andar kabhi nahi jaati.
bool winterOpeningInClearZone(Offset p, Size size) {
  final dx = (p.dx - size.width / 2) / (size.width * 0.40);
  final dy = (p.dy - size.height / 2) / (size.height * 0.19);
  return dx * dx + dy * dy < 1.0;
}

class _Branch {
  final Offset pos;
  final double heading;
  final double range;
  final int generation;
  final double birthMs;

  /// Is stem se nikalne wale leaflets ki max lambai (tip ki ore taper).
  final double leafletMax;

  /// Har step heading kitna mude (fern ka natural arc).
  final double curve;
  const _Branch(
    this.pos,
    this.heading,
    this.range,
    this.generation,
    this.birthMs,
    this.leafletMax,
    this.curve,
  );
}

/// Poori opening geometry ek baar seeded RNG se — same size/variant/
/// tier par har launch ek jaisi fern (rebuild par jump nahi).
WinterOpeningGeometry generateWinterOpeningGeometry({
  required Size size,
  required WinterVariant variant,
  required bool balanced,
}) {
  final rng = math.Random(20261226);
  final density = winterFernDensity(variant) * (balanced ? 0.45 : 1.0);
  final cap = winterFernSegmentCap(balanced: balanced);
  final shortest = math.min(size.width, size.height);
  final diagonal = math.sqrt(
    size.width * size.width + size.height * size.height,
  );
  final alphaScale = switch (variant) {
    WinterVariant.softFrost => 0.7,
    WinterVariant.iceBlock => 1.0,
    _ => 0.92,
  };
  const genWidths = [2.4, 1.4, 0.9, 0.7];
  const genAlphas = [0.92, 0.78, 0.62, 0.5];
  const genSpawnP = [0.9, 0.55, 0.3, 0.0];

  // Nucleation points: konon/kinaron se andar ki ore.
  final w = size.width, h = size.height;
  final center = Offset(w / 2, h / 2);
  final seeds = <(Offset, double, int)>[]; // (pos, birthMs, stems)
  switch (variant) {
    case WinterVariant.snowstorm:
      seeds.addAll([
        (const Offset(0, 0), 560, 2),
        (Offset(w, 0), 620, 2),
        (Offset(0, h), 580, 2),
        (Offset(w, h), 640, 2),
        (Offset(0, h * 0.55), 860, 1),
        (Offset(w, h * 0.45), 900, 1),
      ]);
    case WinterVariant.softFrost:
      seeds.addAll([(Offset(0, h), 640, 2), (Offset(w, 0), 700, 2)]);
    case WinterVariant.heavyFrost:
    case WinterVariant.iceBlock:
      seeds.addAll([
        (Offset(0, h), 580, 2),
        (Offset(w, 0), 640, 2),
        (Offset(0, h * 0.16), 920, 1),
        (Offset(w, h * 0.84), 960, 1),
      ]);
  }

  final queue = <_Branch>[];
  for (final (pos, birth, stems) in seeds) {
    final inward = math.atan2(center.dy - pos.dy, center.dx - pos.dx);
    for (var i = 0; i < stems; i++) {
      final spread = (i - (stems - 1) / 2) * 0.46;
      queue.add(
        _Branch(
          pos,
          inward + spread + (rng.nextDouble() - 0.5) * 0.12,
          diagonal * 0.42 * (0.85 + rng.nextDouble() * 0.3),
          0,
          birth + i * 70,
          shortest * 0.24 * (0.85 + rng.nextDouble() * 0.3),
          (rng.nextDouble() - 0.5) * 0.007,
        ),
      );
    }
  }

  // Zyada primaries (Snowstorm) par leaflet spawn ghatao taaki cap
  // ke andar saare konon ko barabar fern mile.
  final spawnScale = math.min(1.0, 5.5 / queue.length);
  final segments = <WinterFernSegment>[];
  var qi = 0;
  while (qi < queue.length && segments.length < cap) {
    final branch = queue[qi++];
    if (branch.birthMs > 1750 || branch.generation > 3) continue;
    var pos = branch.pos;
    var heading = branch.heading;
    var remaining = branch.range;
    var t = branch.birthMs;
    // Tip speed: primary ~1100ms mein full extent, bachche thode dheeme.
    final speed = (shortest * 0.00105) * (1.0 - branch.generation * 0.1);
    final stepBase = [15.0, 13.0, 11.0, 9.0][branch.generation];
    var side = rng.nextBool() ? 1 : -1;
    while (remaining > 6 && segments.length < cap && t < 1800) {
      final step = math.min(remaining, stepBase + rng.nextDouble() * 5);
      heading += branch.curve + (rng.nextDouble() - 0.5) * 0.05;
      final next = pos + Offset(math.cos(heading), math.sin(heading)) * step;
      final mid = Offset((pos.dx + next.dx) / 2, (pos.dy + next.dy) / 2);
      if (winterOpeningInClearZone(next, size) ||
          winterOpeningInClearZone(mid, size)) {
        break; // center saaf — fern logo ko frame kare, cross nahi.
      }
      if (next.dx < -24 ||
          next.dx > w + 24 ||
          next.dy < -24 ||
          next.dy > h + 24) {
        break;
      }
      final growMs = step / speed;
      segments.add(
        WinterFernSegment(
          start: pos,
          end: next,
          generation: branch.generation,
          birthMs: t,
          growMs: growMs,
          width:
              genWidths[branch.generation] *
              (variant == WinterVariant.iceBlock ? 1.12 : 1.0),
          alpha: (genAlphas[branch.generation] * alphaScale).clamp(0.0, 1.0),
        ),
      );
      // Leaflets: stem ke peeche se jode mein phootte hain, aage ki ore
      // 55-70° jhuke (fern pinnae), lambai base par chhoti, beech mein
      // sabse lambi, tip par taper — yahi asal fern ki pehchan hai.
      final progress = 1 - remaining / branch.range;
      if (branch.generation < 3 && progress > 0.05) {
        final taper =
            math.pow(1 - progress, 0.65).toDouble() *
            math.min(1.0, 0.3 + progress * 3.2);
        final leafletRange = branch.leafletMax * taper;
        if (leafletRange > 15 &&
            rng.nextDouble() <
                genSpawnP[branch.generation] * density * spawnScale) {
          final sides = branch.generation <= 1 ? const [-1, 1] : [side = -side];
          for (final sd in sides) {
            final range = leafletRange * (0.8 + rng.nextDouble() * 0.4);
            queue.add(
              _Branch(
                pos,
                heading + sd * (0.96 + rng.nextDouble() * 0.26),
                range,
                branch.generation + 1,
                t + growMs * 0.5,
                range * 0.42,
                -sd * 0.012,
              ),
            );
          }
        }
      }
      pos = next;
      remaining -= step;
      t += growMs;
    }
  }

  // Bottom-corner crystal clusters (Soft Frost: minimal).
  final crystals = <WinterCrystalShard>[];
  final perCorner = switch (variant) {
    WinterVariant.softFrost => 3,
    WinterVariant.snowstorm => 9,
    _ => 7,
  };
  final shardCount = balanced ? (perCorner / 2).ceil() : perCorner;
  for (final cornerX in [0.0, w]) {
    final dir = cornerX == 0 ? 1.0 : -1.0;
    for (var i = 0; i < shardCount; i++) {
      final baseX = cornerX + dir * (6 + rng.nextDouble() * shortest * 0.20);
      final height = shortest * (0.15 + rng.nextDouble() * 0.17);
      final halfW = 7 + rng.nextDouble() * 13;
      final lean = dir * (rng.nextDouble() * 14 - 4);
      final base = Offset(baseX, h + 4);
      final tip = Offset(baseX + lean, h - height);
      crystals.add(
        WinterCrystalShard(
          points: [
            Offset(baseX - halfW, h + 4),
            Offset(baseX - halfW * 0.45, h - height * 0.55),
            tip,
            Offset(baseX + halfW * 0.5, h - height * 0.48),
            Offset(baseX + halfW, h + 4),
          ],
          base: base,
          alpha: (0.6 + rng.nextDouble() * 0.35) * alphaScale,
          delayMs: i * 45.0,
        ),
      );
    }
  }

  final sparkleCount = balanced ? 12 : 24;
  final sparkles = <WinterSparkle>[];
  var guard = 0;
  while (sparkles.length < sparkleCount && guard++ < 300) {
    final p = Offset(rng.nextDouble() * w, rng.nextDouble() * h);
    if (winterOpeningInClearZone(p, size)) continue;
    sparkles.add(
      WinterSparkle(
        position: p,
        phase: rng.nextDouble() * math.pi * 2,
        radius: 3 + rng.nextDouble() * 5,
      ),
    );
  }

  final flakeCount = winterOpeningFlakeCount(variant, balanced: balanced);
  final flakes = <WinterOpeningFlake>[
    for (var i = 0; i < flakeCount; i++)
      () {
        final depth = i % 3;
        return WinterOpeningFlake(
          x: rng.nextDouble(),
          y: rng.nextDouble(),
          depth: depth,
          radius: [0.8, 1.4, 2.2][depth] * (0.7 + rng.nextDouble() * 0.6),
          fallPxPerSec: [26.0, 44.0, 68.0][depth] * variant.spec.snowfallSpeed,
          swayAmp: 6 + rng.nextDouble() * 14,
          swayFreq: 0.5 + rng.nextDouble() * 0.9,
          phase: rng.nextDouble() * math.pi * 2,
          opacity: [0.3, 0.45, 0.65][depth],
        );
      }(),
  ];

  return WinterOpeningGeometry(
    segments: segments,
    crystals: crystals,
    sparkles: sparkles,
    flakes: flakes,
  );
}

class WinterOpeningPainter extends CustomPainter {
  final double tMs;
  final WinterOpeningGeometry geometry;
  final WinterVariant variant;
  final bool staticFrame;

  WinterOpeningPainter({
    required this.tMs,
    required this.geometry,
    required this.variant,
    required this.staticFrame,
  });

  static const _core = Color(0xFFE8FAFF);
  static const _glow = Color(0xFF7FD4FF);
  final Paint _paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _fill = Paint()..style = PaintingStyle.fill;

  double _seg(double from, double to) => Curves.easeOutCubic.transform(
    ((tMs - from) / (to - from)).clamp(0.0, 1.0),
  );

  @override
  void paint(Canvas canvas, Size size) {
    _paintFern(canvas);
    _paintSnow(canvas, size);
    _paintCrystals(canvas);
    _paintSparkles(canvas);
  }

  void _paintFern(Canvas canvas) {
    // Growth ke baad halki ageing brighten (1700ms ke baad).
    final age = 0.86 + 0.14 * _seg(1700, 2200);
    for (final pass in [0, 1]) {
      for (final s in geometry.segments) {
        if (tMs < s.birthMs) continue;
        final frac = Curves.easeOutCubic.transform(
          ((tMs - s.birthMs) / s.growMs).clamp(0.0, 1.0),
        );
        final end = Offset.lerp(s.start, s.end, frac)!;
        if (pass == 0) {
          _paint
            ..color = _glow.withValues(alpha: s.alpha * 0.16 * age)
            ..strokeWidth = s.width * 3.2;
        } else {
          _paint
            ..color = _core.withValues(alpha: s.alpha * age)
            ..strokeWidth = s.width;
        }
        canvas.drawLine(s.start, end, _paint);
      }
    }
  }

  void _paintSnow(Canvas canvas, Size size) {
    // Density ramp 25% -> 100% (0-1800ms); static par jami hui barf.
    final ramp = staticFrame ? 1.0 : 0.25 + 0.75 * (tMs / 1800).clamp(0.0, 1.0);
    final visible = (geometry.flakes.length * ramp).round();
    final tSec = staticFrame ? 0.0 : tMs / 1000;
    final wind = variant.spec.snowfallWind;
    for (var i = 0; i < visible; i++) {
      final f = geometry.flakes[i];
      final y = staticFrame
          ? f.y * size.height
          : (f.y * size.height + f.fallPxPerSec * tSec) % (size.height + 16) -
                8;
      final x =
          f.x * size.width +
          math.sin(f.phase + tSec * f.swayFreq) * f.swayAmp +
          (staticFrame ? 0 : math.sin(tSec * 0.7) * 6 * wind);
      _fill.color = Colors.white.withValues(alpha: f.opacity);
      canvas.drawCircle(Offset(x, y), f.radius, _fill);
    }
  }

  void _paintCrystals(Canvas canvas) {
    for (final shard in geometry.crystals) {
      final reveal = _seg(1800 + shard.delayMs, 2300 + shard.delayMs);
      if (reveal <= 0) continue;
      final scale = 0.7 + 0.3 * reveal;
      final path = Path();
      for (var i = 0; i < shard.points.length; i++) {
        final p = shard.base + (shard.points[i] - shard.base) * scale;
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      _fill.color = const Color(
        0xFF9ADFFF,
      ).withValues(alpha: shard.alpha * 0.5 * reveal);
      canvas.drawPath(path, _fill);
      _paint
        ..color = _core.withValues(alpha: shard.alpha * 0.8 * reveal)
        ..strokeWidth = 1.1;
      canvas.drawPath(path, _paint);
    }
  }

  void _paintSparkles(Canvas canvas) {
    final reveal = _seg(1600, 2000);
    if (reveal <= 0) return;
    for (final s in geometry.sparkles) {
      final pulse = staticFrame
          ? 0.55
          : math
                .pow(math.max(0.0, math.sin(s.phase + tMs / 300)), 3)
                .toDouble();
      final alpha = pulse * reveal;
      if (alpha < 0.03) continue;
      final r = s.radius * (0.6 + 0.4 * pulse);
      _paint
        ..color = _core.withValues(alpha: alpha * 0.9)
        ..strokeWidth = 1.2;
      canvas.drawLine(
        s.position + Offset(-r, 0),
        s.position + Offset(r, 0),
        _paint,
      );
      canvas.drawLine(
        s.position + Offset(0, -r),
        s.position + Offset(0, r),
        _paint,
      );
      _fill.color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(s.position, 1.4, _fill);
    }
  }

  @override
  bool shouldRepaint(WinterOpeningPainter old) =>
      old.tMs != tMs ||
      old.geometry != geometry ||
      old.variant != variant ||
      old.staticFrame != staticFrame;
}

/// Winter opening ki poori layer stack (gradient -> scene -> texture ->
/// fern/snow/crystal painter -> logo reveal -> loading bar).
class WinterOpeningView extends StatefulWidget {
  /// Animation samay ms mein (0..3600); static frame par 3600.
  final double tMs;
  final WinterVariant variant;
  final bool balanced;
  final bool staticFrame;
  final String tagline;
  final bool waiting;

  const WinterOpeningView({
    super.key,
    required this.tMs,
    required this.variant,
    required this.balanced,
    required this.staticFrame,
    required this.tagline,
    required this.waiting,
  });

  @override
  State<WinterOpeningView> createState() => _WinterOpeningViewState();
}

class _WinterOpeningViewState extends State<WinterOpeningView> {
  WinterOpeningGeometry _geometry = WinterOpeningGeometry.empty;
  String _geometryKey = '';

  WinterOpeningGeometry _geometryFor(Size size) {
    final key =
        '${size.width.round()}x${size.height.round()}-'
        '${widget.variant.name}-${widget.balanced}';
    if (key != _geometryKey) {
      _geometryKey = key;
      try {
        _geometry = generateWinterOpeningGeometry(
          size: size,
          variant: widget.variant,
          balanced: widget.balanced,
        );
      } catch (_) {
        // Decorative layer kabhi startup crash na kare — static logo
        // frame phir bhi dikhega, splash samay par niklega.
        _geometry = WinterOpeningGeometry.empty;
      }
    }
    return _geometry;
  }

  double _seg(double from, double to) => Curves.easeOutCubic.transform(
    ((widget.tMs - from) / (to - from)).clamp(0.0, 1.0),
  );

  @override
  Widget build(BuildContext context) {
    final spec = widget.variant.spec;
    final reveal = _seg(winterLogoRevealStartMs, winterLogoRevealEndMs);
    final sweep = _seg(1600, 2300);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final geometry = _geometryFor(size);
        return Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [spec.bgTop, spec.bgBottom],
                ),
              ),
            ),
            // Winter scene (aurora/pine) beat 01 mein fade-in.
            Opacity(
              opacity: _seg(0, 700) * spec.bgSceneAlpha * 0.8,
              child: Image.asset(
                WinterAssets.winterBg,
                fit: BoxFit.cover,
                cacheWidth: 720,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            // Frost texture kinaron par texture ke liye — alpha cap hai
            // taaki logo/text contrast na bigde.
            Opacity(
              opacity: _seg(1000, 1700) * spec.frostAlpha * 0.45,
              child: Image.asset(
                WinterAssets.frostTexture,
                fit: BoxFit.cover,
                cacheWidth: 512,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            if (widget.variant == WinterVariant.iceBlock)
              Opacity(
                opacity: _seg(1000, 1700) * spec.crackAlpha * 0.55,
                child: Image.asset(
                  WinterAssets.iceCracks,
                  fit: BoxFit.cover,
                  cacheWidth: 512,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            // Logo ke peeche "barf ke neeche" radial glow (icon
            // reveal se thoda pehle, ~1300ms se).
            Center(
              child: Opacity(
                opacity: _seg(1300, 2000),
                child: Container(
                  width: 360,
                  height: 360,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Color.lerp(
                          const Color(0xFF3FA9E0),
                          const Color(0xFFFFC98A),
                          spec.warmGlowAlpha.clamp(0.0, 1.0),
                        )!.withValues(alpha: 0.34),
                        const Color(0x003FA9E0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            RepaintBoundary(
              child: CustomPaint(
                painter: WinterOpeningPainter(
                  tMs: widget.tMs,
                  geometry: geometry,
                  variant: widget.variant,
                  staticFrame: widget.staticFrame,
                ),
                size: size,
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Semantics(
                  label: 'Kadak Store',
                  child: ExcludeSemantics(
                    child: Opacity(
                      opacity: reveal,
                      child: Transform.translate(
                        offset: Offset(0, (1 - reveal) * 10),
                        child: Transform.scale(
                          scale: 0.96 + 0.04 * reveal,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Asal app logo, frost ring ke andar. Logo
                              // gol badge hai kaale square par — ClipOval
                              // se navy par saaf baithta hai.
                              Container(
                                key: const Key('winter-opening-logo'),
                                width: 112,
                                height: 112,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(
                                      0xFFBFEFFF,
                                    ).withValues(alpha: 0.75),
                                    width: 1.6,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF6FD3FF,
                                      ).withValues(alpha: 0.45 * reveal),
                                      blurRadius: 28,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/images/kadakstore_logo.webp',
                                    fit: BoxFit.cover,
                                    cacheWidth: 256,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.ac_unit,
                                      size: 56,
                                      color: Color(0xFFE8FAFF),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              ShaderMask(
                                shaderCallback: (rect) {
                                  final center = -0.25 + sweep * 1.5;
                                  return LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: const [
                                      Color(0xFFE8FAFF),
                                      Color(0xFF8BE6FF),
                                      Color(0xFF3FA9E0),
                                      Color(0xFFE8FAFF),
                                    ],
                                    stops: [
                                      (center - 0.45).clamp(0.0, 1.0),
                                      (center - 0.12).clamp(0.0, 1.0),
                                      (center + 0.12).clamp(0.0, 1.0),
                                      (center + 0.45).clamp(0.0, 1.0),
                                    ],
                                  ).createShader(rect);
                                },
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'KADAK STORE',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'KadakOrbitron',
                                      fontSize: 36,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 3,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Transform.scale(
                                scaleX: _seg(1850, 2300),
                                child: Container(
                                  width: 72,
                                  height: 3,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF8BE6FF),
                                        Color(0xFFB6FF2E),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Opacity(
                                opacity: _seg(2000, 2500),
                                child: Text(
                                  widget.tagline,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFBFE3F5),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (widget.waiting)
              Positioned(
                left: 0,
                right: 0,
                bottom: 64,
                child: Center(
                  child: SizedBox(
                    width: 120,
                    height: 2,
                    child: LinearProgressIndicator(
                      minHeight: 2,
                      backgroundColor: const Color(
                        0xFFBFE3F5,
                      ).withValues(alpha: 0.2),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF8BE6FF),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
