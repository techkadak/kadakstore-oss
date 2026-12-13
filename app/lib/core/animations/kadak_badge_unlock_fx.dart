import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import 'kadak_motion_tokens.dart';

/// Badge & Achievement showcase wrapper with real locked-to-unlocked visual
/// transformation, animated glow ring, bounce reveal, and sparkle particles.
/// Particles & glow ONLY render when [unlocked] is true (never for locked badges).
class KadakBadgeShowcaseCard extends StatefulWidget {
  final Widget child;
  final bool unlocked;
  final bool isLegendary;
  final Color? glowColor;
  final double borderRadius;

  const KadakBadgeShowcaseCard({
    super.key,
    required this.child,
    required this.unlocked,
    this.isLegendary = false,
    this.glowColor,
    this.borderRadius = 20,
  });

  @override
  State<KadakBadgeShowcaseCard> createState() => _KadakBadgeShowcaseCardState();
}

class _KadakBadgeShowcaseCardState extends State<KadakBadgeShowcaseCard>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _unlockBurstCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _unlockBurstCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLoops();
  }

  @override
  void didUpdateWidget(covariant KadakBadgeShowcaseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.unlocked && widget.unlocked) {
      if (!KadakMotion.isReducedMotion(context)) {
        _unlockBurstCtrl.forward(from: 0);
      }
    }
    if (oldWidget.unlocked != widget.unlocked ||
        oldWidget.isLegendary != widget.isLegendary) {
      _syncLoops();
    }
  }

  void _syncLoops() {
    final reduced = KadakMotion.isReducedMotion(context);
    if (widget.unlocked && !reduced) {
      if (!_pulseCtrl.isAnimating) _pulseCtrl.repeat(reverse: true);
    } else {
      if (_pulseCtrl.isAnimating) _pulseCtrl.stop();
    }
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _unlockBurstCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final reduced = KadakMotion.isReducedMotion(context);
    final accent = widget.glowColor ??
        (widget.isLegendary ? const Color(0xFFF59E0B) : tokens.primary);

    final content = AnimatedOpacity(
      opacity: widget.unlocked ? 1.0 : 0.56,
      duration: KadakMotion.duration(context, KadakMotion.msMedium),
      child: widget.unlocked
          ? widget.child
          : ColorFiltered(
              colorFilter: const ColorFilter.matrix(<double>[
                0.2126, 0.7152, 0.0722, 0, 0,
                0.2126, 0.7152, 0.0722, 0, 0,
                0.2126, 0.7152, 0.0722, 0, 0,
                0, 0, 0, 1, 0,
              ]),
              child: widget.child,
            ),
    );

    if (!widget.unlocked || reduced) {
      return content;
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulseCtrl, _unlockBurstCtrl]),
        builder: (context, child) {
          final pulse = _pulseCtrl.value;
          final burst = _unlockBurstCtrl.value;
          final bounceScale = burst > 0 && burst < 1
              ? 1.0 + math.sin(burst * math.pi) * 0.08
              : 1.0;

          return Transform.scale(
            scale: bounceScale,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.borderRadius),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(
                          alpha: (widget.isLegendary ? 0.34 : 0.20) + pulse * 0.14,
                        ),
                        blurRadius: 14 + pulse * 8,
                        spreadRadius: widget.isLegendary ? 1.5 : 0.5,
                      ),
                    ],
                  ),
                  child: child,
                ),
                if (widget.isLegendary || burst > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _SparkleParticlesPainter(
                          progress: burst > 0 ? burst : pulse,
                          color: accent,
                          count: widget.isLegendary ? 10 : 6,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
        child: content,
      ),
    );
  }
}

class _SparkleParticlesPainter extends CustomPainter {
  final double progress;
  final Color color;
  final int count;

  _SparkleParticlesPainter({
    required this.progress,
    required this.color,
    required this.count,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < count; i++) {
      final seed = (i + 1) * 1.6180339;
      final angle = seed * 2 * math.pi + progress * math.pi * 0.5;
      final rx = (math.cos(angle) * 0.42 + 0.5) * size.width;
      final ry = (math.sin(angle) * 0.42 + 0.5) * size.height;
      final alpha = (math.sin((progress + i * 0.2) * math.pi).abs()).clamp(0.15, 0.9);
      final r = 1.6 + (i % 3) * 0.8;
      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(rx, ry), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleParticlesPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Neo-Tactile & SoRoya inspired animated circular progress ring with glowing tip.
class KadakAnimatedRingProgress extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Color? color;
  final Color? secondaryColor;
  final Widget? center;

  const KadakAnimatedRingProgress({
    super.key,
    required this.progress,
    this.size = 110,
    this.strokeWidth = 10,
    this.color,
    this.secondaryColor,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final c1 = color ?? tokens.primary;
    final c2 = secondaryColor ?? tokens.accent;

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress.clamp(0.0, 1.0)),
        duration: KadakMotion.duration(context, KadakMotion.msSlow),
        curve: KadakMotion.smooth,
        builder: (context, val, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size),
                painter: _RingPainter(
                  progress: val,
                  strokeWidth: strokeWidth,
                  trackColor: tokens.border.withValues(alpha: 0.28),
                  c1: c1,
                  c2: c2,
                  glow: tokens.useGlow,
                ),
              ),
              ?child,
            ],
          );
        },
        child: center,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color c1;
  final Color c2;
  final bool glow;

  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.c1,
    required this.c2,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    final sweep = progress * 2 * math.pi;
    final fgPaint = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: -math.pi / 2 + sweep,
        colors: [c1, c2],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (glow) {
      final glowPaint = Paint()
        ..color = c1.withValues(alpha: 0.32)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawArc(rect, -math.pi / 2, sweep, false, glowPaint);
    }

    canvas.drawArc(rect, -math.pi / 2, sweep, false, fgPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.c1 != c1;
}
