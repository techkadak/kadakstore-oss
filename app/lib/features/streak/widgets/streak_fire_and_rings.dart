import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class StreakConfettiPainter extends CustomPainter {
  final double progress;
  final List<Color> palette;

  const StreakConfettiPainter({
    required this.progress,
    this.palette = const [
      Color(0xFFFFD54F),
      Color(0xFFFFFFFF),
      Color(0xFF2CC56F),
      Color(0xFF38BDF8),
      Color(0xFFFF5252),
    ],
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(42);
    for (var i = 0; i < 36; i++) {
      final startX = rng.nextDouble() * size.width;
      final startY = rng.nextDouble() * size.height * 0.45 + size.height * 0.1;
      final vx = (rng.nextDouble() - 0.5) * 160;
      final vy = -rng.nextDouble() * 140 + progress * 220;
      final pos = Offset(startX + vx * progress, startY + vy * progress);
      if (pos.dy < 0 || pos.dy > size.height) continue;
      final alpha = (1.0 - progress).clamp(0.0, 1.0);
      final paint = Paint()..color = palette[i % palette.length].withValues(alpha: alpha * 0.9);
      if (i % 3 == 0) {
        canvas.drawCircle(pos, 4.5, paint);
      } else {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(progress * 6 + i);
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-4, -2.5, 8, 5), const Radius.circular(1.5)),
          paint,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant StreakConfettiPainter old) => old.progress != progress;
}

class StreakTreasureChestVisual extends StatelessWidget {
  final Color accentColor;
  final double openFraction; // 0 = closed, 1 = lid open
  final double shakePhase;
  final double size;

  const StreakTreasureChestVisual({
    super.key,
    required this.accentColor,
    this.openFraction = 0.0,
    this.shakePhase = 0.0,
    this.size = 180,
  });

  @override
  Widget build(BuildContext context) {
    final tilt = (openFraction < 0.05) ? math.sin(shakePhase * math.pi * 6) * 0.06 : 0.0;
    return Transform.rotate(
      angle: tilt,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _ChestPainter(accentColor: accentColor, openFraction: openFraction, phase: shakePhase),
        ),
      ),
    );
  }
}

class _ChestPainter extends CustomPainter {
  final Color accentColor;
  final double openFraction;
  final double phase;

  const _ChestPainter({
    required this.accentColor,
    required this.openFraction,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    // 1. Vertical radiant light beam when chest opens (matches Mega Chest reference video!)
    if (openFraction > 0.08) {
      final beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            Colors.white.withValues(alpha: 0.85 * openFraction),
            const Color(0xFFFFF59D).withValues(alpha: 0.45 * openFraction),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(cx - w * 0.36, 0, w * 0.72, h * 0.68));
      final beamPath = Path()
        ..moveTo(cx - w * 0.2, h * 0.52)
        ..lineTo(cx - w * 0.38, 0)
        ..lineTo(cx + w * 0.38, 0)
        ..lineTo(cx + w * 0.2, h * 0.52)
        ..close();
      canvas.drawPath(beamPath, beamPaint);
    }

    // 2. Shadow under chest
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, h * 0.88), width: w * 0.68, height: h * 0.1),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    // 3. Chest lower base (striped coral/amber/gold box inspired by reference video 2)
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, h * 0.66), width: w * 0.62, height: h * 0.34),
      const Radius.circular(18),
    );
    canvas.drawRRect(bodyRect, Paint()..color = const Color(0xFFD9381E));
    // Vertical golden straps
    canvas.drawRect(Rect.fromLTWH(cx - w * 0.22, h * 0.49, w * 0.08, h * 0.34), Paint()..color = const Color(0xFFFFC107));
    canvas.drawRect(Rect.fromLTWH(cx + w * 0.14, h * 0.49, w * 0.08, h * 0.34), Paint()..color = const Color(0xFFFFC107));
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = const Color(0xFFFFD54F),
    );

    // 4. Chest curved lid (lifts up & tilts back cleanly as openFraction -> 1)
    canvas.save();
    canvas.translate(cx, h * 0.5 - openFraction * h * 0.14);
    canvas.rotate(-openFraction * 0.32);
    final lidRect = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset(0, -h * 0.09), width: w * 0.66, height: h * 0.22),
      topLeft: const Radius.circular(28),
      topRight: const Radius.circular(28),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    canvas.drawRRect(lidRect, Paint()..color = const Color(0xFFE5482E));
    canvas.drawRect(Rect.fromLTWH(-w * 0.23, -h * 0.2, w * 0.085, h * 0.22), Paint()..color = const Color(0xFFFFCA28));
    canvas.drawRect(Rect.fromLTWH(w * 0.145, -h * 0.2, w * 0.085, h * 0.22), Paint()..color = const Color(0xFFFFCA28));
    canvas.drawRRect(
      lidRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = const Color(0xFFFFE082),
    );
    // Heart clasp in center
    canvas.drawCircle(Offset(0, h * 0.01), w * 0.065, Paint()..color = Colors.white);
    canvas.restore();

    // 5. Sparkling diamond stars around chest
    final starP = Paint()..color = Colors.white.withValues(alpha: 0.75 + 0.25 * math.sin(phase * math.pi * 2));
    final pts = [Offset(w * 0.14, h * 0.36), Offset(w * 0.87, h * 0.32), Offset(w * 0.84, h * 0.72)];
    for (final pt in pts) {
      final path = Path()
        ..moveTo(pt.dx, pt.dy - 9)
        ..lineTo(pt.dx + 4, pt.dy)
        ..lineTo(pt.dx, pt.dy + 9)
        ..lineTo(pt.dx - 4, pt.dy)
        ..close();
      canvas.drawPath(path, starP);
    }
  }

  @override
  bool shouldRepaint(covariant _ChestPainter old) =>
      old.openFraction != openFraction || old.phase != phase || old.accentColor != accentColor;
}

class StreakProgressRing extends StatelessWidget {
  final double progress;
  final Color color;
  final double size;
  final double strokeWidth;
  final Widget center;

  const StreakProgressRing({
    super.key,
    required this.progress,
    required this.color,
    this.size = 86,
    this.strokeWidth = 8,
    required this.center,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (_, val, _) => CustomPaint(
              size: Size(size, size),
              painter: _RingPainter(progress: val, color: color, strokeWidth: strokeWidth),
            ),
          ),
          center,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;

  const _RingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = (size.shortestSide - strokeWidth) / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = color.withValues(alpha: 0.16),
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress || old.color != color;
}
