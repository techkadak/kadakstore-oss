import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../animations/kadak_motion_tokens.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';

class KadakDownloadVisualizer extends StatefulWidget {
  final double progress;
  final DownloadAnimStyle style;
  final bool active;
  final bool verifying;

  const KadakDownloadVisualizer({
    super.key,
    required this.progress,
    required this.style,
    this.active = true,
    this.verifying = false,
  });

  @override
  State<KadakDownloadVisualizer> createState() =>
      _KadakDownloadVisualizerState();
}

class _KadakDownloadVisualizerState extends State<KadakDownloadVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(
      _ctrl,
      context,
      active: widget.active || widget.verifying,
    );
  }

  @override
  void didUpdateWidget(covariant KadakDownloadVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    KadakMotion.syncRepeat(
      _ctrl,
      context,
      active: widget.active || widget.verifying,
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = widget.progress.clamp(0.0, 1.0);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final phase = tokens.animationIntensity.scale == 0
            ? 0.2
            : _ctrl.value * 2 * math.pi;
        return SizedBox(
          height: 32,
          width: double.infinity,
          child: CustomPaint(
            painter: _DownloadAnimPainter(
              progress: clamped,
              phase: phase,
              style: widget.style,
              primary: tokens.primary,
              secondary: tokens.secondary,
              accent: tokens.secondary,
              surfaceAlt: tokens.surfaceAlt,
              border: tokens.border,
              textPrimary: tokens.textPrimary,
            ),
          ),
        );
      },
    );
  }
}

class _DownloadAnimPainter extends CustomPainter {
  final double progress;
  final double phase;
  final DownloadAnimStyle style;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;

  const _DownloadAnimPainter({
    required this.progress,
    required this.phase,
    required this.style,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final trackRect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(12),
    );
    canvas.drawRRect(trackRect, Paint()..color = surfaceAlt);

    switch (style) {
      case DownloadAnimStyle.liquidWave:
        _paintLiquidWave(canvas, size, trackRect);
        break;
      case DownloadAnimStyle.neonPulseBar:
        _paintNeonPulse(canvas, size, trackRect);
        break;
      case DownloadAnimStyle.orbitalRadar:
        _paintOrbitalRadar(canvas, size);
        break;
      case DownloadAnimStyle.segmentedBlocks:
        _paintEqualizer(canvas, size);
        break;
      case DownloadAnimStyle.dnaHelix:
        _paintDnaHelix(canvas, size);
        break;
      case DownloadAnimStyle.speedometerArc:
        _paintSpeedometer(canvas, size);
        break;
      case DownloadAnimStyle.bouncingDots:
        _paintBouncingDots(canvas, size);
        break;
      case DownloadAnimStyle.particleStream:
        _paintParticleStream(canvas, size);
        break;
      case DownloadAnimStyle.shimmerRibbon:
        _paintShimmerRibbon(canvas, size, trackRect);
        break;
      case DownloadAnimStyle.rocketThrust:
        _paintRocketThrust(canvas, size, trackRect);
        break;
      case DownloadAnimStyle.brutalistBlocks:
        _paintBrutalist(canvas, size, trackRect);
        break;
      case DownloadAnimStyle.heartbeatEkg:
        _paintHeartbeatEkg(canvas, size);
        break;
      case DownloadAnimStyle.ringFill:
        _paintOrbitalRadar(canvas, size);
        break;
      case DownloadAnimStyle.waveTank:
        _paintLiquidWave(canvas, size, trackRect);
        break;
      case DownloadAnimStyle.cometTrail:
        _paintParticleStream(canvas, size);
        break;
    }
  }

  void _paintLiquidWave(Canvas canvas, Size size, RRect clip) {
    canvas.save();
    canvas.clipRRect(clip);
    final fillW = size.width * progress;
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= fillW; x += 4) {
      final y = size.height * 0.42 + math.sin((x / 20.0) + phase) * 5.0;
      path.lineTo(x, y);
    }
    path.lineTo(fillW, size.height);
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [primary, secondary],
        ).createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  void _paintNeonPulse(Canvas canvas, Size size, RRect clip) {
    final fillW = (size.width * progress).clamp(8.0, size.width);
    final fillRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 8, fillW, size.height - 16),
      const Radius.circular(999),
    );
    canvas.drawRRect(
      fillRect,
      Paint()
        ..color = primary
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4),
    );
    final cometX = ((phase / (2 * math.pi)) * fillW);
    canvas.drawCircle(
      Offset(cometX, size.height / 2),
      6,
      Paint()..color = accent,
    );
  }

  void _paintOrbitalRadar(Canvas canvas, Size size) {
    final center = Offset(size.height / 2 + 4, size.height / 2);
    final r = size.height * 0.38;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
    final sat = Offset(
      center.dx + math.cos(phase) * r,
      center.dy + math.sin(phase) * r,
    );
    canvas.drawCircle(sat, 3.2, Paint()..color = accent);

    final barLeft = center.dx + r + 14;
    final barW = (size.width - barLeft - 10) * progress;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          barLeft,
          size.height / 2 - 4,
          size.width - barLeft - 10,
          8,
        ),
        const Radius.circular(999),
      ),
      Paint()..color = border.withValues(alpha: 0.35),
    );
    if (barW > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barLeft, size.height / 2 - 4, barW, 8),
          const Radius.circular(999),
        ),
        Paint()..color = primary,
      );
    }
  }

  void _paintEqualizer(Canvas canvas, Size size) {
    const count = 20;
    final step = size.width / count;
    for (var i = 0; i < count; i++) {
      final lit = (i / count) <= progress;
      final h = 8 + (math.sin(phase + i * 0.55).abs() * 16);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(i * step + 2, (size.height - h) / 2, step - 4, h),
        const Radius.circular(4),
      );
      canvas.drawRRect(
        rect,
        Paint()..color = lit ? primary : border.withValues(alpha: 0.3),
      );
    }
  }

  void _paintDnaHelix(Canvas canvas, Size size) {
    final fillW = size.width * progress;
    for (double x = 8; x < size.width - 8; x += 12) {
      final active = x <= fillW;
      final y1 = size.height / 2 + math.sin((x / 18.0) + phase) * 8;
      final y2 = size.height / 2 - math.sin((x / 18.0) + phase) * 8;
      canvas.drawLine(
        Offset(x, y1),
        Offset(x, y2),
        Paint()
          ..color = (active ? secondary : border).withValues(alpha: 0.5)
          ..strokeWidth = 1.6,
      );
      canvas.drawCircle(
        Offset(x, y1),
        3,
        Paint()..color = active ? primary : border,
      );
      canvas.drawCircle(
        Offset(x, y2),
        3,
        Paint()..color = active ? accent : border.withValues(alpha: 0.5),
      );
    }
  }

  void _paintSpeedometer(Canvas canvas, Size size) {
    final barW = size.width * progress;
    for (var i = 0; i < 8; i++) {
      final frac = i / 8;
      final color = Color.lerp(secondary, primary, frac)!;
      final x = frac * size.width;
      final w = size.width / 8 - 3;
      if (x < barW) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 1, 6, w, size.height - 12),
            const Radius.circular(6),
          ),
          Paint()..color = color,
        );
      }
    }
    final pulseX = barW.clamp(6.0, size.width - 6);
    canvas.drawCircle(
      Offset(pulseX, size.height / 2),
      6 + math.sin(phase).abs() * 2,
      Paint()..color = accent,
    );
  }

  void _paintBouncingDots(Canvas canvas, Size size) {
    const dots = 7;
    final gap = size.width / (dots + 1);
    for (var i = 0; i < dots; i++) {
      final x = gap * (i + 1);
      final lit = (i / dots) <= progress;
      final dy = math.sin(phase - i * 0.7) * 7.0;
      canvas.drawCircle(
        Offset(x, size.height / 2 + dy),
        lit ? 5.5 : 3.5,
        Paint()..color = lit ? primary : border,
      );
    }
  }

  void _paintParticleStream(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(10, size.height / 2),
      Offset(size.width - 10, size.height / 2),
      Paint()
        ..color = border
        ..strokeWidth = 2,
    );
    final fillW = size.width * progress;
    canvas.drawLine(
      Offset(10, size.height / 2),
      Offset(fillW.clamp(10.0, size.width - 10), size.height / 2),
      Paint()
        ..color = primary
        ..strokeWidth = 4,
    );
    for (var i = 0; i < 5; i++) {
      final px = ((phase / (2 * math.pi) + i * 0.2) % 1.0) * size.width;
      canvas.drawCircle(
        Offset(px, size.height / 2),
        3.6,
        Paint()..color = accent,
      );
    }
  }

  void _paintShimmerRibbon(Canvas canvas, Size size, RRect clip) {
    canvas.save();
    canvas.clipRRect(clip);
    final w = size.width * progress;
    final shift = (phase / (2 * math.pi)) * 2 - 0.5;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, size.height),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(shift - 0.6, -1),
          end: Alignment(shift + 0.6, 1),
          colors: [primary, secondary],
        ).createShader(Offset.zero & size),
    );
    canvas.restore();
  }

  void _paintRocketThrust(Canvas canvas, Size size, RRect clip) {
    final fillW = (size.width * progress).clamp(16.0, size.width - 10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, size.height / 2 - 4, fillW - 4, 8),
        const Radius.circular(999),
      ),
      Paint()
        ..shader = LinearGradient(
          colors: [secondary, primary],
        ).createShader(Offset.zero & size),
    );
    // Thruster flame flicker + nose triangle
    final flameLen = 8 + math.sin(phase * 3).abs() * 8;
    canvas.drawCircle(
      Offset(fillW - flameLen / 2, size.height / 2),
      4.5,
      Paint()..color = accent,
    );
    final nose = Path()
      ..moveTo(fillW + 8, size.height / 2)
      ..lineTo(fillW - 5, size.height / 2 - 7)
      ..lineTo(fillW - 5, size.height / 2 + 7)
      ..close();
    canvas.drawPath(nose, Paint()..color = textPrimary);
  }

  void _paintBrutalist(Canvas canvas, Size size, RRect clip) {
    canvas.drawRRect(
      clip,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    final fillW = (size.width * progress).clamp(0.0, size.width);
    canvas.save();
    canvas.clipRRect(clip);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, fillW, size.height),
      Paint()..color = primary,
    );
    final offset = (phase / (2 * math.pi)) * 18;
    for (double x = -size.height + offset; x < fillW; x += 18) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + 10, 0),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.25)
          ..strokeWidth = 4,
      );
    }
    canvas.restore();
  }

  void _paintHeartbeatEkg(Canvas canvas, Size size) {
    final fillW = size.width * progress;
    final path = Path()..moveTo(0, size.height / 2);
    for (double x = 0; x < size.width; x += 6) {
      final mod = ((x + (phase * 14)) % 42);
      double y = size.height / 2;
      if (mod > 12 && mod < 18) y = size.height * 0.18;
      if (mod >= 18 && mod < 24) y = size.height * 0.85;
      if (mod >= 24 && mod < 30) y = size.height * 0.35;
      path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = border.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, fillW, size.height));
    canvas.drawPath(
      path,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DownloadAnimPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.phase != phase ||
      oldDelegate.style != style;
}
