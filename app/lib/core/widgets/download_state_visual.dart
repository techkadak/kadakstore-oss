import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../animations/kadak_motion_tokens.dart';
import '../models/models.dart';
import '../theme/kadak_theme.dart';
import 'kadak_animation_styles.dart';

/// Phase 3 — download ki har asal haalat ka zabardast animated visual
/// (ui-ref-06): preparing (queue/Wi-Fi intezaar), downloading asal
/// percent ke saath gol ring, paused, verifying, completed hara tick,
/// installing, failed. Percent hamesha asal bytes se; preparing mein
/// koi percent nahi dikhta kyunki download shuru hi nahi hua.
class KadakDownloadStateVisual extends StatefulWidget {
  final DownloadStatus status;
  final bool waitingForWifi;

  /// Asal progress 0..1 (downloadedBytes/totalBytes). Total pata na
  /// ho toh null — ring ghumti rahegi, nakli percent nahi aayega.
  final double? progress;
  final double size;

  const KadakDownloadStateVisual({
    super.key,
    required this.status,
    this.waitingForWifi = false,
    this.progress,
    this.size = 56,
  });

  @override
  State<KadakDownloadStateVisual> createState() =>
      _KadakDownloadStateVisualState();
}

class _KadakDownloadStateVisualState extends State<KadakDownloadStateVisual>
    with TickerProviderStateMixin {
  late final AnimationController _spin;
  late final AnimationController _tick;

  bool get _animated =>
      widget.status == DownloadStatus.downloading ||
      widget.status == DownloadStatus.verifying ||
      widget.status == DownloadStatus.installing ||
      widget.status == DownloadStatus.queued;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _tick = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (widget.status == DownloadStatus.completed) {
      _tick.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant KadakDownloadStateVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status == DownloadStatus.completed &&
        oldWidget.status != DownloadStatus.completed) {
      _tick.forward(from: 0);
    }
    _syncAnimations();
  }

  void _syncAnimations() {
    KadakMotion.syncRepeat(_spin, context, active: _animated);
  }

  @override
  void dispose() {
    _spin.dispose();
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        tokens.animationIntensity.scale == 0;
    final progress = widget.progress?.clamp(0.0, 1.0);

    final (ringColor, icon, iconColor) = switch (widget.status) {
      DownloadStatus.completed => (
        tokens.success,
        Icons.check_rounded,
        tokens.success,
      ),
      DownloadStatus.failed => (
        tokens.danger,
        Icons.error_outline_rounded,
        tokens.danger,
      ),
      DownloadStatus.cancelled => (
        tokens.textSecondary,
        Icons.close_rounded,
        tokens.textSecondary,
      ),
      DownloadStatus.paused => (
        tokens.warning,
        Icons.pause_rounded,
        tokens.warning,
      ),
      DownloadStatus.verifying => (
        tokens.secondary,
        Icons.verified_user_rounded,
        tokens.secondary,
      ),
      DownloadStatus.installing => (
        tokens.secondary,
        Icons.install_mobile_rounded,
        tokens.secondary,
      ),
      DownloadStatus.queued => (
        tokens.textSecondary,
        widget.waitingForWifi
            ? Icons.wifi_off_rounded
            : Icons.hourglass_top_rounded,
        tokens.textSecondary,
      ),
      DownloadStatus.downloading => (
        tokens.primary,
        Icons.arrow_downward_rounded,
        tokens.primary,
      ),
    };

    // Phase 7 Particle Burst download complete hone par (status
    // badlaav hi trigger hai; pehle se completed khule toh nahi).
    return ParticleBurst(
      trigger: widget.status == DownloadStatus.completed ? 'completed' : null,
      particleCount: 20,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_spin, _tick]),
          builder: (context, _) {
            final phase = reduceMotion ? 0.0 : _spin.value;
            return Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(widget.size),
                  painter: _StateRingPainter(
                    status: widget.status,
                    progress: progress,
                    phase: phase,
                    tickProgress: reduceMotion ? 1 : _tick.value,
                    ringColor: ringColor,
                    trackColor: tokens.surfaceAlt,
                    glow: tokens.useGlow && !reduceMotion,
                  ),
                ),
                if (widget.status == DownloadStatus.downloading &&
                    progress != null)
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      fontSize: widget.size * 0.24,
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  )
                else if (widget.status != DownloadStatus.completed)
                  Transform.translate(
                    offset: Offset(
                      0,
                      widget.status == DownloadStatus.downloading &&
                              !reduceMotion
                          ? math.sin(phase * 2 * math.pi) * 2.2
                          : 0,
                    ),
                    child: Icon(
                      icon,
                      size: widget.size * 0.4,
                      color: iconColor,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StateRingPainter extends CustomPainter {
  final DownloadStatus status;
  final double? progress;
  final double phase;
  final double tickProgress;
  final Color ringColor;
  final Color trackColor;
  final bool glow;

  const _StateRingPainter({
    required this.status,
    required this.progress,
    required this.phase,
    required this.tickProgress,
    required this.ringColor,
    required this.trackColor,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final stroke = size.width * 0.09;

    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    Paint ringPaint(Color color) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      if (glow) {
        paint.maskFilter = const MaskFilter.blur(BlurStyle.solid, 3);
      }
      return paint;
    }

    switch (status) {
      case DownloadStatus.downloading:
        if (progress != null) {
          // Asal percent wala arc + aage ghumta chamakta sirra.
          canvas.drawArc(
            rect,
            -math.pi / 2,
            2 * math.pi * progress!,
            false,
            ringPaint(ringColor),
          );
          final tipAngle = -math.pi / 2 + 2 * math.pi * progress!;
          final tip = Offset(
            center.dx + math.cos(tipAngle) * radius,
            center.dy + math.sin(tipAngle) * radius,
          );
          canvas.drawCircle(tip, stroke * 0.75, Paint()..color = ringColor);
        } else {
          // Total pata nahi: ghumta arc, percent ka daava nahi.
          canvas.drawArc(
            rect,
            phase * 2 * math.pi,
            math.pi * 0.9,
            false,
            ringPaint(ringColor),
          );
        }
      case DownloadStatus.queued:
      case DownloadStatus.verifying:
      case DownloadStatus.installing:
        // Preparing/verifying/installing: teen ghumte bindu.
        for (var i = 0; i < 3; i++) {
          final angle = phase * 2 * math.pi + i * (2 * math.pi / 3);
          final dot = Offset(
            center.dx + math.cos(angle) * radius,
            center.dy + math.sin(angle) * radius,
          );
          canvas.drawCircle(
            dot,
            stroke * (0.55 + 0.2 * math.sin(angle * 2).abs()),
            Paint()..color = ringColor.withValues(alpha: 0.55 + i * 0.2),
          );
        }
        if (status == DownloadStatus.verifying && progress != null) {
          canvas.drawArc(
            rect,
            -math.pi / 2,
            2 * math.pi * progress!,
            false,
            ringPaint(ringColor.withValues(alpha: 0.35)),
          );
        }
      case DownloadStatus.paused:
        if (progress != null) {
          canvas.drawArc(
            rect,
            -math.pi / 2,
            2 * math.pi * progress!,
            false,
            ringPaint(ringColor),
          );
        }
      case DownloadStatus.completed:
        // Poora ring + tick khinchta hua (asal completion par hi).
        canvas.drawArc(
          rect,
          -math.pi / 2,
          2 * math.pi * tickProgress.clamp(0.0, 1.0),
          false,
          ringPaint(ringColor),
        );
        final t = Curves.easeOutBack.transform(tickProgress.clamp(0.0, 1.0));
        final p1 = Offset(center.dx - radius * 0.42, center.dy + radius * 0.02);
        final p2 = Offset(center.dx - radius * 0.12, center.dy + radius * 0.34);
        final p3 = Offset(center.dx + radius * 0.46, center.dy - radius * 0.34);
        final path = Path()..moveTo(p1.dx, p1.dy);
        if (t < 0.45) {
          final f = t / 0.45;
          path.lineTo(p1.dx + (p2.dx - p1.dx) * f, p1.dy + (p2.dy - p1.dy) * f);
        } else {
          path.lineTo(p2.dx, p2.dy);
          final f = (t - 0.45) / 0.55;
          path.lineTo(p2.dx + (p3.dx - p2.dx) * f, p2.dy + (p3.dy - p2.dy) * f);
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = ringColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke * 1.05
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      case DownloadStatus.failed:
      case DownloadStatus.cancelled:
        if (progress != null && progress! > 0) {
          canvas.drawArc(
            rect,
            -math.pi / 2,
            2 * math.pi * progress!,
            false,
            ringPaint(ringColor.withValues(alpha: 0.6)),
          );
        }
    }
  }

  @override
  bool shouldRepaint(covariant _StateRingPainter old) =>
      old.status != status ||
      old.progress != progress ||
      old.phase != phase ||
      old.tickProgress != tickProgress ||
      old.ringColor != ringColor;
}
