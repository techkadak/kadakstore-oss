import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../models/ai_models.dart';
import '../theme/ai_theme.dart';

class RiddhiFloatingActivationView extends StatefulWidget {
  final RiddhiFloatingVariant variant;
  final VoiceInteractionState voiceState;
  final double audioLevel;
  final double glowIntensity;
  final double animSpeed;
  final double transparency;
  final double size;
  final VoidCallback? onTap;

  const RiddhiFloatingActivationView({
    super.key,
    required this.variant,
    this.voiceState = VoiceInteractionState.idle,
    this.audioLevel = 0.0,
    this.glowIntensity = 0.9,
    this.animSpeed = 1.0,
    this.transparency = 0.95,
    this.size = 112,
    this.onTap,
  });

  @override
  State<RiddhiFloatingActivationView> createState() => _RiddhiFloatingActivationViewState();
}

class _RiddhiFloatingActivationViewState extends State<RiddhiFloatingActivationView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (2400 / widget.animSpeed.clamp(0.5, 2.0)).round()),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant RiddhiFloatingActivationView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.animSpeed - widget.animSpeed).abs() > 0.05) {
      _ctrl.duration = Duration(milliseconds: (2400 / widget.animSpeed.clamp(0.5, 2.0)).round());
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Opacity(
        opacity: widget.transparency.clamp(0.45, 1.0),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              return CustomPaint(
                painter: _RiddhiFloatingPainter(
                  variant: widget.variant,
                  phase: _ctrl.value,
                  audioLevel: widget.audioLevel,
                  glow: widget.glowIntensity,
                  voiceState: widget.voiceState,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RiddhiFloatingPainter extends CustomPainter {
  final RiddhiFloatingVariant variant;
  final double phase;
  final double audioLevel;
  final double glow;
  final VoiceInteractionState voiceState;

  const _RiddhiFloatingPainter({
    required this.variant,
    required this.phase,
    required this.audioLevel,
    required this.glow,
    required this.voiceState,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.shortestSide * 0.42;
    final angle = phase * math.pi * 2;
    final boost = 1.0 + (audioLevel.clamp(0.0, 1.0) * 0.16);
    final isActive = voiceState == VoiceInteractionState.listening ||
        voiceState == VoiceInteractionState.speechRecognition ||
        voiceState == VoiceInteractionState.speaking;
    final primary = switch (voiceState) {
      VoiceInteractionState.listening || VoiceInteractionState.speechRecognition => const Color(0xFF00E5FF),
      VoiceInteractionState.speaking => const Color(0xFFB983FF),
      VoiceInteractionState.thinking || VoiceInteractionState.generating => const Color(0xFFFF7A45),
      VoiceInteractionState.error => Colors.redAccent,
      _ => const Color(0xFF6B8BFF),
    };

    // Soft outer glow halo
    final haloPaint = Paint()
      ..color = primary.withValues(alpha: (0.18 + audioLevel * 0.25) * glow)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawCircle(center, r * boost * 1.15, haloPaint);

    switch (variant) {
      case RiddhiFloatingVariant.floatingNeonOrb:
        _drawNeonOrb(canvas, center, r * boost, primary, angle);
        break;
      case RiddhiFloatingVariant.jarvisHoloCircle:
        _drawJarvisHud(canvas, center, r * boost, primary, angle);
        break;
      case RiddhiFloatingVariant.liquidGlassPill:
        _drawLiquidPill(canvas, center, r, primary, angle, isActive);
        break;
      case RiddhiFloatingVariant.roboticFace3d:
      case RiddhiFloatingVariant.expressiveRobotHead:
        _drawRobotFace(canvas, center, r * boost, primary, angle, variant == RiddhiFloatingVariant.expressiveRobotHead);
        break;
      case RiddhiFloatingVariant.animatedAiWave:
        _drawWaveOrb(canvas, center, r, primary, angle);
        break;
      case RiddhiFloatingVariant.purpleGalaxyOrb:
        _drawGalaxyOrb(canvas, center, r * boost, angle);
        break;
      case RiddhiFloatingVariant.minimalFloatingBar:
        _drawMinimalBar(canvas, center, r, primary, angle);
        break;
      case RiddhiFloatingVariant.futuristicRadar:
        _drawRadar(canvas, center, r * boost, primary, angle);
        break;
      case RiddhiFloatingVariant.holographicAiRing:
        _drawHoloRing(canvas, center, r * boost, angle);
        break;
    }
  }

  void _drawNeonOrb(Canvas canvas, Offset c, double r, Color primary, double angle) {
    final shader = RadialGradient(
      colors: [Colors.white, primary, const Color(0xFF1A103D)],
      stops: const [0.0, 0.52, 1.0],
    ).createShader(Rect.fromCircle(center: c, radius: r * 0.85));
    canvas.drawCircle(c, r * 0.78, Paint()..shader = shader);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = primary.withValues(alpha: 0.78);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.96), angle, math.pi * 1.4, false, ring);
  }

  void _drawJarvisHud(Canvas canvas, Offset c, double r, Color primary, double angle) {
    final hudPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0xFF00E5FF);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.95), angle, math.pi * 0.7, false, hudPaint);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.95), angle + math.pi, math.pi * 0.7, false, hudPaint);
    final innerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = primary.withValues(alpha: 0.85);
    canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.65), -angle * 1.4, math.pi * 1.35, false, innerPaint);
    canvas.drawCircle(c, r * (0.28 + audioLevel * 0.14), Paint()..color = const Color(0xFF00E5FF));
  }

  void _drawLiquidPill(Canvas canvas, Offset c, double r, Color primary, double angle, bool active) {
    final w = active ? r * 2.0 : r * 2.25;
    final h = active ? r * 1.35 : r * 0.92;
    final rect = RRect.fromRectAndRadius(Rect.fromCenter(center: c, width: w, height: h), Radius.circular(h / 2));
    final shader = LinearGradient(
      colors: [const Color(0xCC3B1D8E), const Color(0xCC0D4F8B), primary.withValues(alpha: 0.85)],
      transform: GradientRotation(angle * 0.35),
    ).createShader(rect.outerRect);
    canvas.drawRRect(rect, Paint()..shader = shader);
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = Colors.white.withValues(alpha: 0.65),
    );
    canvas.drawCircle(
      c + Offset(math.sin(angle) * r * 0.35, 0),
      r * (0.2 + audioLevel * 0.12),
      Paint()..color = const Color(0xFF3EE5FF),
    );
  }

  void _drawRobotFace(Canvas canvas, Offset c, double r, Color primary, double angle, bool fullHead) {
    if (fullHead) {
      // Ear pods
      final earPaint = Paint()..color = primary;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(-r * 0.92, 0), width: r * 0.24, height: r * 0.62), const Radius.circular(6)),
        earPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(r * 0.92, 0), width: r * 0.24, height: r * 0.62), const Radius.circular(6)),
        earPaint,
      );
    }
    final head = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: r * 1.65, height: r * 1.38),
      Radius.circular(r * 0.56),
    );
    canvas.drawRRect(head, Paint()..color = const Color(0xFFF3EEFF));
    final visor = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: r * 1.24, height: r * 0.88),
      Radius.circular(r * 0.32),
    );
    canvas.drawRRect(visor, Paint()..color = const Color(0xFF0E1326));
    final eyePaint = Paint()..color = const Color(0xFF00E5FF);
    final blink = (math.sin(angle * 2) > 0.95) ? 0.25 : 1.0;
    canvas.drawOval(Rect.fromCenter(center: c + Offset(-r * 0.28, -r * 0.08), width: r * 0.2, height: r * 0.26 * blink), eyePaint);
    canvas.drawOval(Rect.fromCenter(center: c + Offset(r * 0.28, -r * 0.08), width: r * 0.2, height: r * 0.26 * blink), eyePaint);
    final mouthH = (3.5 + audioLevel * 10.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, r * 0.22), width: r * 0.44, height: mouthH), const Radius.circular(6)),
      Paint()..color = primary,
    );
  }

  void _drawWaveOrb(Canvas canvas, Offset c, double r, Color primary, double angle) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = primary.withValues(alpha: 0.4);
    canvas.drawCircle(c, r * 0.9, ring);
    final p1 = Path();
    final amp = r * (0.18 + audioLevel * 0.42);
    for (var i = 0; i <= 40; i++) {
      final t = i / 40.0;
      final x = c.dx - r * 0.8 + t * r * 1.6;
      final env = math.sin(t * math.pi);
      final y = c.dy + math.sin(t * math.pi * 4 + angle * 2) * amp * env;
      if (i == 0) {
        p1.moveTo(x, y);
      } else {
        p1.lineTo(x, y);
      }
    }
    canvas.drawPath(
      p1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF00E5FF),
    );
  }

  void _drawGalaxyOrb(Canvas canvas, Offset c, double r, double angle) {
    final shader = SweepGradient(
      colors: const [Color(0xFF9C42FF), Color(0xFF2870FF), Color(0xFF00E5FF), Color(0xFFFF3DA6), Color(0xFF9C42FF)],
      transform: GradientRotation(angle),
    ).createShader(Rect.fromCircle(center: c, radius: r * 0.85));
    canvas.drawCircle(c, r * 0.82, Paint()..shader = shader);
    canvas.drawCircle(c, r * 0.46, Paint()..color = const Color(0xFF140B29));
  }

  void _drawMinimalBar(Canvas canvas, Offset c, double r, Color primary, double angle) {
    final bar = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: r * 2.15, height: r * 0.56),
      const Radius.circular(999),
    );
    canvas.drawRRect(bar, Paint()..color = const Color(0xDD101626));
    canvas.drawRRect(
      bar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = primary,
    );
    for (var i = -2; i <= 2; i++) {
      final bh = (r * 0.14) + ((math.sin(angle * 2 + i * 0.9).abs() * (0.2 + audioLevel * 0.8)) * r * 0.25);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c + Offset(i * r * 0.28, 0), width: 4.5, height: bh),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF00E5FF),
      );
    }
  }

  void _drawRadar(Canvas canvas, Offset c, double r, Color primary, double angle) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = primary.withValues(alpha: 0.45);
    canvas.drawCircle(c, r * 0.9, ring);
    canvas.drawCircle(c, r * 0.55, ring);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.9),
      angle,
      math.pi * 0.45,
      true,
      Paint()..color = primary.withValues(alpha: 0.35),
    );
    canvas.drawCircle(c, 5, Paint()..color = Colors.white);
  }

  void _drawHoloRing(Canvas canvas, Offset c, double r, double angle) {
    final sweep = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..shader = SweepGradient(
        colors: const [Color(0xFF00E5FF), Color(0xFFB983FF), Color(0xFFFF59B4), Color(0xFF00E5FF)],
        transform: GradientRotation(angle),
      ).createShader(Rect.fromCircle(center: c, radius: r * 0.8));
    canvas.drawCircle(c, r * 0.78, sweep);
  }

  @override
  bool shouldRepaint(covariant _RiddhiFloatingPainter old) =>
      old.phase != phase ||
      old.audioLevel != audioLevel ||
      old.variant != variant ||
      old.voiceState != voiceState;
}

class RiddhiFloatingVariantPickerGrid extends StatelessWidget {
  final AiThemeTokens theme;
  final RiddhiFloatingVariant selected;
  final ValueChanged<RiddhiFloatingVariant> onSelected;

  const RiddhiFloatingVariantPickerGrid({
    super.key,
    required this.theme,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 126,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: RiddhiFloatingVariant.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final v = RiddhiFloatingVariant.values[index];
          final active = v == selected;
          return GestureDetector(
            onTap: () => onSelected(v),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 110,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: active ? theme.accent.withValues(alpha: 0.16) : theme.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: active ? theme.accent : theme.cardBorder,
                  width: active ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  RiddhiFloatingActivationView(
                    variant: v,
                    voiceState: VoiceInteractionState.listening,
                    audioLevel: active ? 0.55 : 0.2,
                    size: 62,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    v.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontSize: 10.5,
                      fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
