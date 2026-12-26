// Frozen Winter (v3.11.0): frozen card layer stack.
//
// Performance niyam (research §4.1): per-card BackdropFilter NAHI —
// pre-rendered texture asset (ek baar decode, cacheWidth fixed) +
// seeded painter cracks/fern, sab IgnorePointer aur child ke NEECHE
// paint hota hai taaki text/icon hamesha saaf rahe. Asset load fail
// ho toh painter frost akela chalega, kabhi blank/crash nahi.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'winter_variant.dart';

/// Nested surface par double-frost rokta hai: bahari KadakSurface
/// frozen ho toh andar wali auto-frozen skip karti hai.
class FrozenDepth extends InheritedWidget {
  final int depth;
  const FrozenDepth({super.key, required this.depth, required super.child});

  static int of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FrozenDepth>()?.depth ?? 0;

  @override
  bool updateShouldNotify(FrozenDepth oldWidget) => depth != oldWidget.depth;
}

/// Card ke background par frost texture + cracks + corner fern.
/// Parent Stack mein Positioned.fill ki tarah rakho; khud clip karta hai.
class FrozenOverlay extends StatelessWidget {
  final WinterVariant variant;
  final int seed;
  final double radius;

  /// Balanced performance: texture rehta hai, fern/bubbles band.
  final bool reducedDetail;

  /// Beech mein texture halka karne wala rang (readability mask).
  final Color maskColor;

  const FrozenOverlay({
    super.key,
    required this.variant,
    this.seed = 0,
    this.radius = 20,
    this.reducedDetail = false,
    this.maskColor = const Color(0xFF0B2542),
  });

  @override
  Widget build(BuildContext context) {
    final spec = variant.spec;
    // Seed se flip/offset: har card thoda alag, scroll par jump nahi
    // (seed app id se aata hai, stable hai).
    final flipX = seed.isOdd;
    final flipY = (seed ~/ 7).isOdd;
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Frost texture: dark centre + chamakte kinare — normal
            // blend mein beech gehra (text saaf), kinare frosty.
            // Alpha Image color (modulate) se hai, Opacity widget se
            // nahi: Opacity har card par saveLayer lagata tha, list
            // scroll mein mehenga (CODEX QA v3.11.0).
            Transform.scale(
              scaleX: flipX ? -1 : 1,
              scaleY: flipY ? -1 : 1,
              child: Image.asset(
                WinterAssets.frostTexture,
                fit: BoxFit.cover,
                cacheWidth: 512,
                filterQuality: FilterQuality.low,
                color: Colors.white.withValues(alpha: spec.frostAlpha),
                colorBlendMode: BlendMode.modulate,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            // Crack texture sirf zyada-crack variant par (Ice Block /
            // Heavy / Snowstorm); Soft Frost par painter hi kaafi hai.
            if (spec.crackAlpha >= 0.3)
              Transform.scale(
                scaleX: flipY ? -1 : 1,
                child: Image.asset(
                  WinterAssets.iceCracks,
                  fit: BoxFit.cover,
                  cacheWidth: 512,
                  filterQuality: FilterQuality.low,
                  color: Colors.white.withValues(alpha: spec.crackAlpha * 0.45),
                  colorBlendMode: BlendMode.modulate,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            // Seeded crack polylines + bubbles + corner fern.
            RepaintBoundary(
              child: CustomPaint(
                painter: FrozenDetailPainter(
                  variant: variant,
                  seed: seed,
                  reducedDetail: reducedDetail,
                ),
              ),
            ),
            // Readability mask: beech mein gehra parda, kinaron par
            // bhi halka — bright frost patch par secondary text ka
            // contrast 4.5 se neeche ja raha tha (CODEX QA v3.11.0,
            // texture p90 brightness par naapa gaya).
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.95,
                  colors: [
                    maskColor.withValues(alpha: 0.30),
                    maskColor.withValues(alpha: 0.12),
                  ],
                  stops: const [0.0, 1.0],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Seeded cracks (kinaron se andar), ice bubbles aur corner
/// frost-fern (branching arcs). Static paint — animation nahi.
class FrozenDetailPainter extends CustomPainter {
  final WinterVariant variant;
  final int seed;
  final bool reducedDetail;

  const FrozenDetailPainter({
    required this.variant,
    required this.seed,
    this.reducedDetail = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final spec = variant.spec;
    final rng = math.Random(9100 + seed * 271);
    final w = size.width;
    final h = size.height;

    // Cracks: kinare se shuru hokar andar ki taraf tedhi-medhi line,
    // beech-beech mein chhoti shakha. Beech ka hissa khaali rakho
    // (readability) — crack lambai kinare se ~38% tak hi.
    final crackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFDFF6FF).withValues(alpha: spec.crackAlpha);
    final crackShadow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(
        0xFF65D9FF,
      ).withValues(alpha: spec.crackAlpha * 0.35);
    for (var i = 0; i < spec.crackCount; i++) {
      final edge = rng.nextInt(4);
      var p = switch (edge) {
        0 => Offset(rng.nextDouble() * w, 0),
        1 => Offset(w, rng.nextDouble() * h),
        2 => Offset(rng.nextDouble() * w, h),
        _ => Offset(0, rng.nextDouble() * h),
      };
      // Dis disha: kinare se kendra ki taraf, thoda bhatka hua.
      var dir = (Offset(w / 2, h / 2) - p);
      dir = dir / dir.distance;
      final path = Path()..moveTo(p.dx, p.dy);
      final steps = 3 + rng.nextInt(3);
      final stepLen = math.min(w, h) * (0.10 + rng.nextDouble() * 0.08);
      for (var s = 0; s < steps; s++) {
        final jitter = (rng.nextDouble() - 0.5) * 0.9;
        final cos = math.cos(jitter);
        final sin = math.sin(jitter);
        dir = Offset(dir.dx * cos - dir.dy * sin, dir.dx * sin + dir.dy * cos);
        p = p + dir * stepLen * (1 - s * 0.16);
        path.lineTo(p.dx, p.dy);
        // Chhoti shakha.
        if (rng.nextDouble() < 0.55) {
          final branchDir = Offset(-dir.dy, dir.dx) * (rng.nextBool() ? 1 : -1);
          final bp = p + branchDir * stepLen * 0.45;
          canvas.drawLine(p, bp, crackPaint);
        }
      }
      canvas.drawPath(path, crackShadow);
      canvas.drawPath(path, crackPaint);
    }

    // Bubbles: sirf Ice Block, kinaron ke paas chhote gole.
    if (spec.bubbles && !reducedDetail) {
      final bubblePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0xFFDFF6FF).withValues(alpha: 0.4);
      final bubbleFill = Paint()
        ..color = const Color(0xFFBDEBFF).withValues(alpha: 0.10);
      for (var i = 0; i < 16; i++) {
        final cx = rng.nextDouble() * w;
        final cy = rng.nextDouble() * h;
        // Beech ke text-zone mein bubble na aaye.
        if ((cx - w / 2).abs() < w * 0.28 && (cy - h / 2).abs() < h * 0.3) {
          continue;
        }
        final r = 1.2 + rng.nextDouble() * 3.2;
        canvas.drawCircle(Offset(cx, cy), r, bubbleFill);
        canvas.drawCircle(Offset(cx, cy), r, bubblePaint);
        canvas.drawCircle(
          Offset(cx - r * 0.35, cy - r * 0.35),
          r * 0.28,
          Paint()..color = Colors.white.withValues(alpha: 0.5),
        );
      }
    }

    // Corner frost-fern: kone se phailti shakha-daar rekhaayein.
    if (spec.cornerFerns > 0 && !reducedDetail) {
      final corners = <(Offset, double)>[
        (Offset.zero, math.pi / 4),
        (Offset(w, 0), math.pi * 3 / 4),
        (Offset(w, h), -math.pi * 3 / 4),
        (Offset(0, h), -math.pi / 4),
      ];
      // 2 corner: seed se chune hue aamne-saamne ke kone.
      final chosen = spec.cornerFerns >= 4
          ? corners
          : [corners[seed.abs() % 2], corners[2 + seed.abs() % 2]];
      final fernPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (final (origin, baseAngle) in chosen) {
        _paintFern(canvas, origin, baseAngle, rng, fernPaint);
      }
    }
  }

  void _paintFern(
    Canvas canvas,
    Offset origin,
    double baseAngle,
    math.Random rng,
    Paint paint,
  ) {
    // Ek mukhya tehni + uspar chhoti pattiyaan (fern jaisa).
    for (var stem = 0; stem < 3; stem++) {
      final angle = baseAngle + (stem - 1) * 0.42;
      final len = 26.0 + rng.nextDouble() * 22;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final tip = origin + dir * len;
      paint
        ..strokeWidth = 1.1
        ..color = const Color(0xFFE8FAFF).withValues(alpha: 0.5);
      canvas.drawLine(origin, tip, paint);
      for (var i = 1; i <= 5; i++) {
        final t = i / 6;
        final at = origin + dir * (len * t);
        final leafLen = len * 0.30 * (1 - t * 0.7);
        for (final side in [-1, 1]) {
          final leafAngle = angle + side * 0.85;
          final leafTip =
              at + Offset(math.cos(leafAngle), math.sin(leafAngle)) * leafLen;
          paint
            ..strokeWidth = 0.8
            ..color = const Color(0xFFE8FAFF).withValues(alpha: 0.38);
          canvas.drawLine(at, leafTip, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(FrozenDetailPainter old) =>
      old.variant != variant ||
      old.seed != seed ||
      old.reducedDetail != reducedDetail;
}

/// Card/nav ke neeche latakti icicles (painter, seeded).
/// [height] kul band unchai hai; icicle usi ke andar latakti hai.
/// Layout nahi badalta — parent Stack overflow mein rakho.
class IcicleStrip extends StatelessWidget {
  final WinterVariant variant;
  final int seed;
  final double height;

  /// Ginti/lambai ka scale (grid tile/nav ke liye chhota-bada).
  final double scale;

  const IcicleStrip({
    super.key,
    required this.variant,
    this.seed = 0,
    this.height = 14,
    this.scale = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(double.infinity, height),
          painter: IcicleStripPainter(
            variant: variant,
            seed: seed,
            scale: scale,
          ),
        ),
      ),
    );
  }
}

class IcicleStripPainter extends CustomPainter {
  final WinterVariant variant;
  final int seed;
  final double scale;

  const IcicleStripPainter({
    required this.variant,
    this.seed = 0,
    this.scale = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !size.width.isFinite) return;
    final spec = variant.spec;
    if (spec.icicleMax <= 0) return;
    final rng = math.Random(4700 + seed * 389);
    final count =
        (spec.icicleMin + rng.nextInt(spec.icicleMax - spec.icicleMin + 1))
            .clamp(0, 14);
    if (count == 0) return;
    final w = size.width;
    for (var i = 0; i < count; i++) {
      // Kinaron se thoda andar, beech mein phaili hui kataar.
      final fx = count == 1 ? 0.5 : i / (count - 1);
      final cx =
          w * (0.06 + 0.88 * fx) + (rng.nextDouble() - 0.5) * (w / count) * 0.5;
      final len =
          (spec.icicleLenMin +
              rng.nextDouble() * (spec.icicleLenMax - spec.icicleLenMin)) *
          scale;
      final cappedLen = math.min(len, size.height);
      final halfW = (2.0 + rng.nextDouble() * 2.2) * scale;
      final path = Path()
        ..moveTo(cx - halfW, 0)
        ..quadraticBezierTo(cx - halfW * 0.35, cappedLen * 0.55, cx, cappedLen)
        ..quadraticBezierTo(cx + halfW * 0.35, cappedLen * 0.55, cx + halfW, 0)
        ..close();
      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xE6DFF6FF), Color(0x998BE6FF)],
        ).createShader(Rect.fromLTWH(cx - halfW, 0, halfW * 2, cappedLen));
      canvas.drawPath(path, paint);
      // Chamkti rekha beech mein.
      canvas.drawLine(
        Offset(cx - halfW * 0.25, 1),
        Offset(cx, cappedLen * 0.8),
        Paint()
          ..strokeWidth = 0.8
          ..color = Colors.white.withValues(alpha: 0.65),
      );
    }
  }

  @override
  bool shouldRepaint(IcicleStripPainter old) =>
      old.variant != variant || old.seed != seed || old.scale != scale;
}

/// Nav tap par barf girne ka poof: snow-cap se particles phoot kar
/// neeche girte hain (gravity + phailaav + fade). [progress] 0..1,
/// [originX] 0..1 (tap hue tab ka kendra), [burst] har tap par badla
/// seed taaki har baar thoda alag lage.
class SnowPoofPainter extends CustomPainter {
  final double progress;
  final double originX;
  final int burst;
  final double slotWidth;

  const SnowPoofPainter({
    required this.progress,
    required this.originX,
    required this.burst,
    required this.slotWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1 || size.isEmpty) return;
    final rng = math.Random(26000 + burst * 977);
    final cx = originX * size.width;
    // Cap ki satah: overlay ka upari hissa (nav bar ke upar wali barf).
    final capY = size.height * 0.22;
    final paint = Paint()..style = PaintingStyle.fill;
    const particles = 30;
    for (var i = 0; i < particles; i++) {
      final startX = cx + (rng.nextDouble() - 0.5) * slotWidth * 0.95;
      final startY = capY + (rng.nextDouble() - 0.5) * 8;
      final vx = (rng.nextDouble() - 0.5) * 90;
      final vy = -(18 + rng.nextDouble() * 42); // pehle halka upar poof
      final t = progress;
      final x = startX + vx * t;
      // Gravity: neeche tezi se.
      final y = startY + vy * t + 150 * t * t;
      final fade = (1 - t).clamp(0.0, 1.0);
      final r = (1.4 + rng.nextDouble() * 3.0) * (1 - t * 0.35);
      // Kuch kann lime chamak wale (active tab ki roshni), baaki barf.
      final lime = i % 7 == 0;
      paint.color = (lime ? const Color(0xFFD8FF6A) : const Color(0xFFF5FBFF))
          .withValues(alpha: fade * (lime ? 0.85 : 0.92));
      canvas.drawCircle(Offset(x, y), r, paint);
      if (r > 2.6) {
        // Bade kann par halki chamak.
        paint.color = Colors.white.withValues(alpha: fade * 0.5);
        canvas.drawCircle(Offset(x - r * 0.3, y - r * 0.3), r * 0.35, paint);
      }
    }
    // Cap se seedha girti barf ki patli dhaar (tab ke saamne).
    for (var i = 0; i < 10; i++) {
      final startX = cx + (rng.nextDouble() - 0.5) * slotWidth * 0.7;
      final fall = (progress * (0.75 + rng.nextDouble() * 0.45)).clamp(
        0.0,
        1.0,
      );
      final y = capY + 6 + fall * size.height * 0.52;
      paint.color = const Color(
        0xFFEAF8FF,
      ).withValues(alpha: (1 - progress) * 0.75);
      canvas.drawCircle(Offset(startX, y), 1.1 + rng.nextDouble() * 1.4, paint);
    }
  }

  @override
  bool shouldRepaint(SnowPoofPainter old) =>
      old.progress != progress ||
      old.originX != originX ||
      old.burst != burst ||
      old.slotWidth != slotWidth;
}
