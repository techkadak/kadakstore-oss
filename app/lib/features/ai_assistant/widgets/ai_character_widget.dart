import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../models/ai_models.dart';

class KadakAiCharacter extends StatefulWidget {
  final AiCharacterDesign design;
  final AiEmotion emotion;
  final AiCharacterAnimStyle animStyle;
  final AiCharacterAppearance appearance;
  final Color accentColor;
  final bool themeIsDark;
  final bool animationsEnabled;
  final double size;
  final double audioLevel; // 0.0..1.0 driven by real mic RMS or TTS cadence
  final bool showVoiceRings;
  final VoidCallback? onTap;

  const KadakAiCharacter({
    super.key,
    required this.design,
    required this.emotion,
    this.animStyle = AiCharacterAnimStyle.fluid3d,
    this.animEnabledFallback = true,
    this.appearance = AiCharacterAppearance.auto,
    required this.accentColor,
    required this.themeIsDark,
    this.animationsEnabled = true,
    this.size = 160,
    this.audioLevel = 0.0,
    this.showVoiceRings = false,
    this.onTap,
  });

  final bool animEnabledFallback;

  @override
  State<KadakAiCharacter> createState() => _KadakAiCharacterState();
}

class _KadakAiCharacterState extends State<KadakAiCharacter> with TickerProviderStateMixin {
  late final AnimationController _loopCtrl;
  late final AnimationController _pokeCtrl;
  double _smoothAudio = 0.0;

  @override
  void initState() {
    super.initState();
    _loopCtrl = AnimationController(
      vsync: this,
      duration: _durationForStyle(widget.animStyle),
    );
    _pokeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    if (widget.animationsEnabled) {
      _loopCtrl.repeat();
    }
  }

  Duration _durationForStyle(AiCharacterAnimStyle style) => switch (style) {
        AiCharacterAnimStyle.fluid3d => const Duration(milliseconds: 3600),
        AiCharacterAnimStyle.energeticBounce => const Duration(milliseconds: 2400),
        AiCharacterAnimStyle.calmZen => const Duration(milliseconds: 5200),
      };

  @override
  void didUpdateWidget(covariant KadakAiCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animStyle != widget.animStyle) {
      _loopCtrl.duration = _durationForStyle(widget.animStyle);
      if (widget.animationsEnabled) _loopCtrl.repeat();
    }
    if (oldWidget.animationsEnabled != widget.animationsEnabled) {
      if (widget.animationsEnabled) {
        _loopCtrl.repeat();
      } else {
        _loopCtrl.stop();
        _loopCtrl.value = 0.25;
      }
    }
    _smoothAudio = (_smoothAudio * 0.45) + (widget.audioLevel.clamp(0.0, 1.0) * 0.55);
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    _pokeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lightShell = switch (widget.appearance) {
      AiCharacterAppearance.light => true,
      AiCharacterAppearance.dark => false,
      AiCharacterAppearance.auto => !widget.themeIsDark,
    };

    return GestureDetector(
      onTap: () {
        if (widget.animationsEnabled) {
          _pokeCtrl.forward(from: 0);
        }
        widget.onTap?.call();
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_loopCtrl, _pokeCtrl]),
          builder: (context, _) {
            final t = widget.animationsEnabled ? _loopCtrl.value : 0.25;
            final poke = _pokeCtrl.isAnimating ? math.sin(_pokeCtrl.value * math.pi) : 0.0;
            return CustomPaint(
              painter: _KadakCharacterPainter(
                design: widget.design,
                emotion: widget.emotion,
                animStyle: widget.animStyle,
                lightShell: lightShell,
                accent: widget.accentColor,
                phase: t,
                poke: poke,
                audioLevel: widget.audioLevel.clamp(0.0, 1.0),
                showVoiceRings: widget.showVoiceRings,
                animationsEnabled: widget.animationsEnabled,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _KadakCharacterPainter extends CustomPainter {
  final AiCharacterDesign design;
  final AiEmotion emotion;
  final AiCharacterAnimStyle animStyle;
  final bool lightShell;
  final Color accent;
  final double phase;
  final double poke;
  final double audioLevel;
  final bool showVoiceRings;
  final bool animationsEnabled;

  _KadakCharacterPainter({
    required this.design,
    required this.emotion,
    required this.animStyle,
    required this.lightShell,
    required this.accent,
    required this.phase,
    required this.poke,
    required this.audioLevel,
    required this.showVoiceRings,
    required this.animationsEnabled,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final r = math.min(size.width, size.height) * 0.34;

    final tau = phase * 2 * math.pi;
    final floatAmp = !animationsEnabled
        ? 0.0
        : switch (animStyle) {
            AiCharacterAnimStyle.fluid3d => r * 0.075,
            AiCharacterAnimStyle.energeticBounce => r * 0.115,
            AiCharacterAnimStyle.calmZen => r * 0.045,
          };
    final floatDy = math.sin(tau) * floatAmp - (poke * r * 0.14);
    final breathScale = animationsEnabled ? (1.0 + math.sin(tau * 2) * 0.025 + audioLevel * 0.06 + poke * 0.05) : 1.0;

    final headTilt = !animationsEnabled
        ? 0.0
        : switch (emotion) {
            AiEmotion.curious => -0.09,
            AiEmotion.confused => 0.11,
            AiEmotion.sad => -0.05,
            AiEmotion.excited => math.sin(tau * 2) * 0.06,
            AiEmotion.listening => math.sin(tau) * 0.04,
            _ => math.sin(tau) * 0.025,
          };

    // Emotion-reactive secondary glow hue
    final auraColor = switch (emotion) {
      AiEmotion.happy || AiEmotion.celebrating => const Color(0xFFFFC857),
      AiEmotion.excited => const Color(0xFFFF59B2),
      AiEmotion.thinking || AiEmotion.focused => const Color(0xFF8C6BFF),
      AiEmotion.sad => const Color(0xFF56A8FF),
      AiEmotion.serious || AiEmotion.confused => const Color(0xFFFF885C),
      AiEmotion.listening || AiEmotion.speaking => accent,
      _ => accent,
    };

    // Audio-reactive orbital rings (Inspired by Reference #9 Voice Wave + #5 Pulse)
    if (showVoiceRings || audioLevel > 0.02 || emotion == AiEmotion.listening || emotion == AiEmotion.speaking) {
      _drawAudioToroidalWaves(canvas, Offset(cx, cy + floatDy), r, tau, auraColor);
    }

    // Soft ambient floor shadow that shrinks when floating upward
    final shadowW = r * (1.28 - (floatDy / (r * 0.9)).clamp(-0.15, 0.25));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + r * 1.18),
        width: shadowW,
        height: r * 0.26,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    canvas.save();
    canvas.translate(cx, cy + floatDy);
    canvas.rotate(headTilt);
    canvas.scale(breathScale, breathScale);

    switch (design) {
      case AiCharacterDesign.astraBot:
        _paintAstraBot(canvas, r, auraColor, tau);
        break;
      case AiCharacterDesign.echoMecha:
        _paintEchoMecha(canvas, r, auraColor, tau);
        break;
      case AiCharacterDesign.lumiOrb:
        _paintLumiOrb(canvas, r, auraColor, tau);
        break;
      case AiCharacterDesign.mochiCloud:
        _paintMochiCloud(canvas, r, auraColor, tau);
        break;
    }

    // Thought / Celebration / Curious micro overlays
    _paintMoodDecor(canvas, r, auraColor, tau);

    canvas.restore();
  }

  void _drawAudioToroidalWaves(Canvas canvas, Offset center, double r, double tau, Color aura) {
    final energy = (0.18 + audioLevel * 0.82).clamp(0.18, 1.0);
    for (int ring = 0; ring < 3; ring++) {
      final path = Path();
      final baseRadius = r * (1.16 + ring * 0.14 + energy * 0.16);
      const segments = 64;
      for (int i = 0; i <= segments; i++) {
        final angle = (i / segments) * 2 * math.pi;
        final wave = math.sin(angle * (3 + ring) + tau * (ring.isEven ? 2 : -2)) * (r * 0.07 * energy) +
            math.cos(angle * (5 + ring) - tau * 3) * (r * 0.035 * energy);
        final rad = baseRadius + wave;
        final px = center.dx + math.cos(angle) * rad;
        final py = center.dy + math.sin(angle) * rad;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (2.6 - ring * 0.5) * (0.8 + energy * 0.6)
          ..color = (ring == 1 ? const Color(0xFFB983FF) : aura).withValues(alpha: (0.45 - ring * 0.1) * energy),
      );
    }
  }

  void _paintAstraBot(Canvas canvas, double r, Color aura, double tau) {
    final shellLight = lightShell ? const Color(0xFFFDFBFF) : const Color(0xFF282D3E);
    final shellMid = lightShell ? const Color(0xFFDCD6EC) : const Color(0xFF171A26);
    final visorTop = const Color(0xFF20163B);
    final visorBottom = const Color(0xFF0E091E);

    // Subtle body hint below helmet (Reference #8 pearl torso)
    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, r * 0.86), width: r * 1.02, height: r * 0.56),
      Radius.circular(r * 0.36),
    );
    canvas.drawRRect(
      torsoRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [shellLight, shellMid],
        ).createShader(torsoRect.outerRect),
    );
    // Chest core glow dot
    canvas.drawCircle(
      Offset(0, r * 0.90),
      r * 0.085,
      Paint()
        ..color = aura.withValues(alpha: 0.75 + audioLevel * 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 6),
    );

    // Side headphone ear rings
    for (final side in [-1.0, 1.0]) {
      final earRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(side * r * 0.94, r * 0.04), width: r * 0.24, height: r * 0.54),
        Radius.circular(r * 0.12),
      );
      canvas.drawRRect(
        earRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [aura.withValues(alpha: 0.9), const Color(0xFFA77BFF)],
          ).createShader(earRect.outerRect),
      );
    }

    // Main spherical helmet
    final helmetRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: r * 1.84, height: r * 1.66),
      Radius.circular(r * 0.78),
    );
    canvas.drawRRect(
      helmetRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.42),
          radius: 1.05,
          colors: [shellLight, shellMid],
        ).createShader(helmetRect.outerRect),
    );
    canvas.drawRRect(
      helmetRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = aura.withValues(alpha: 0.36),
    );

    // Dark glass visor
    final visorRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, r * 0.04), width: r * 1.42, height: r * 1.08),
      Radius.circular(r * 0.48),
    );
    canvas.drawRRect(
      visorRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [visorTop, visorBottom],
        ).createShader(visorRect.outerRect),
    );
    // Specular glass streak on visor
    canvas.drawArc(
      Rect.fromCenter(center: Offset(-r * 0.25, -r * 0.20), width: r * 0.72, height: r * 0.34),
      math.pi * 1.08,
      math.pi * 0.62,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.055,
    );

    _paintFaceExpressions(canvas, r, aura, Colors.white, tau, offsetY: r * 0.04);
  }

  void _paintEchoMecha(Canvas canvas, double r, Color aura, double tau) {
    final shellTop = lightShell ? const Color(0xFFF6F7FC) : const Color(0xFF2B2444);
    final shellBot = lightShell ? const Color(0xFFD0D4E6) : const Color(0xFF171226);

    // Dual glowing antennas (Reference #9 left robot)
    for (final side in [-1.0, 1.0]) {
      final base = Offset(side * r * 0.42, -r * 0.72);
      final tip = Offset(side * r * 0.46, -r * 1.06);
      canvas.drawLine(
        base,
        tip,
        Paint()
          ..color = shellBot
          ..strokeWidth = r * 0.08
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        tip,
        r * 0.095,
        Paint()
          ..color = aura.withValues(alpha: 0.85)
          ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 5),
      );
    }

    // Mini hovering arms
    for (final side in [-1.0, 1.0]) {
      final armWave = animationsEnabled ? math.sin(tau * 2 + side) * r * 0.06 : 0.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(side * r * 0.86, r * 0.64 + armWave), width: r * 0.24, height: r * 0.44),
          Radius.circular(r * 0.12),
        ),
        Paint()..color = shellTop,
      );
    }

    // Mini body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, r * 0.68), width: r * 1.12, height: r * 0.72),
      Radius.circular(r * 0.30),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [shellTop, shellBot],
        ).createShader(bodyRect.outerRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(0, r * 0.68), width: r * 0.48, height: r * 0.16),
        Radius.circular(r * 0.08),
      ),
      Paint()..color = aura.withValues(alpha: 0.7 + audioLevel * 0.3),
    );

    // Rounded rectangular mecha head
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -r * 0.12), width: r * 1.72, height: r * 1.24),
      Radius.circular(r * 0.44),
    );
    canvas.drawRRect(
      headRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [shellTop, shellBot],
        ).createShader(headRect.outerRect),
    );

    // Glowing cyan border visor
    final screenRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(0, -r * 0.10), width: r * 1.38, height: r * 0.92),
      Radius.circular(r * 0.30),
    );
    canvas.drawRRect(screenRect, Paint()..color = const Color(0xFF0A0D1C));
    canvas.drawRRect(
      screenRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = aura.withValues(alpha: 0.8),
    );

    _paintFaceExpressions(canvas, r * 0.9, aura, aura, tau, offsetY: -r * 0.10);
  }

  void _paintLumiOrb(Canvas canvas, double r, Color aura, double tau) {
    final radius = r * 0.96;
    // Outer soft halo
    canvas.drawCircle(
      Offset.zero,
      radius * (1.14 + audioLevel * 0.12),
      Paint()
        ..color = aura.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    // Rich 3D multi-stop iridescent plasma sphere (References #4, #5, #6)
    final c1 = Color.lerp(aura, Colors.white, 0.26)!;
    final c2 = aura;
    final c3 = Color.lerp(aura, const Color(0xFF421C82), 0.72)!;
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(math.cos(tau) * 0.25 - 0.25, math.sin(tau) * 0.25 - 0.30),
          radius: 1.05,
          colors: [c1, c2, c3],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius)),
    );

    // Top-left glass rim reflection
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: radius * 0.84),
      math.pi * 1.12,
      math.pi * 0.55,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.06,
    );

    _paintFaceExpressions(canvas, r * 0.95, Colors.white, Colors.white, tau, offsetY: 0);
  }

  void _paintMochiCloud(Canvas canvas, double r, Color aura, double tau) {
    final baseCol = Color.lerp(aura, const Color(0xFF9BF0B8), 0.35)!;
    final highlightCol = Color.lerp(baseCol, Colors.white, 0.42)!;
    final shadowCol = Color.lerp(baseCol, const Color(0xFF1A4332), 0.45)!;

    // Organic sculpted multi-lobe 3D cloud contour (Reference #3)
    final path = Path();
    const lobes = 7;
    const steps = 90;
    for (int i = 0; i <= steps; i++) {
      final a = (i / steps) * 2 * math.pi;
      final wobble = math.sin(a * lobes + tau) * (r * 0.085) + math.cos(a * 3 - tau) * (r * 0.05);
      final rad = r * 0.94 + wobble;
      final x = math.cos(a) * rad;
      final y = math.sin(a) * rad;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.35),
          radius: 1.0,
          colors: [highlightCol, baseCol, shadowCol],
          stops: const [0.0, 0.58, 1.0],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.1)),
    );

    _paintFaceExpressions(
      canvas,
      r * 0.92,
      const Color(0xFF192420),
      const Color(0xFF192420),
      tau,
      offsetY: r * 0.02,
      darkInkFace: true,
    );
  }

  void _paintFaceExpressions(
    Canvas canvas,
    double r,
    Color glowAccent,
    Color faceInk,
    double tau, {
    double offsetY = 0,
    bool darkInkFace = false,
  }) {
    final eyeY = offsetY - r * 0.06;
    final eyeSpacing = r * 0.31;
    final mouthY = offsetY + r * 0.25;

    // Natural periodic blink near end of animation cycle
    final blinkGate = animationsEnabled && phase > 0.91 && emotion != AiEmotion.surprised && emotion != AiEmotion.listening;
    final blinkScaleY = blinkGate ? 0.12 : 1.0;

    final inkPaint = Paint()
      ..color = faceInk
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = faceInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.065
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Soft cheek glow on warm/happy emotions
    if (emotion == AiEmotion.happy || emotion == AiEmotion.celebrating || emotion == AiEmotion.excited) {
      for (final s in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(s * r * 0.42, offsetY + r * 0.14), width: r * 0.20, height: r * 0.10),
          Paint()..color = const Color(0xFFFF7AA8).withValues(alpha: 0.42),
        );
      }
    }

    // ---- Eyes ----
    for (int sideIdx = 0; sideIdx < 2; sideIdx++) {
      final side = sideIdx == 0 ? -1.0 : 1.0;
      final ex = side * eyeSpacing;
      final glanceX = emotion == AiEmotion.thinking ? r * 0.06 : 0.0;
      final glanceY = emotion == AiEmotion.thinking ? -r * 0.06 : 0.0;

      if (emotion == AiEmotion.happy || emotion == AiEmotion.celebrating) {
        // Joyful ^ ^ curved arcs
        canvas.drawArc(
          Rect.fromCenter(center: Offset(ex, eyeY + r * 0.03), width: r * 0.22, height: r * 0.18),
          math.pi * 1.12,
          math.pi * 0.76,
          false,
          strokePaint,
        );
      } else if (emotion == AiEmotion.sad) {
        // Soft downcast arcs
        canvas.drawArc(
          Rect.fromCenter(center: Offset(ex, eyeY), width: r * 0.22, height: r * 0.16),
          math.pi * 0.12,
          math.pi * 0.76,
          false,
          strokePaint,
        );
      } else if (emotion == AiEmotion.excited) {
        // Star-sparkle bright eyes
        _drawSparkleStar(canvas, Offset(ex, eyeY), r * 0.13, glowAccent, darkInkFace ? faceInk : Colors.white);
      } else {
        final w = switch (emotion) {
          AiEmotion.surprised => r * 0.20,
          AiEmotion.curious => side > 0 ? r * 0.19 : r * 0.14,
          AiEmotion.focused || AiEmotion.serious => r * 0.19,
          AiEmotion.listening => r * (0.16 + audioLevel * 0.05),
          _ => r * 0.15,
        };
        final h = switch (emotion) {
          AiEmotion.surprised => r * 0.24,
          AiEmotion.curious => side > 0 ? r * 0.26 : r * 0.19,
          AiEmotion.focused || AiEmotion.serious => r * 0.13,
          AiEmotion.listening => r * (0.24 + audioLevel * 0.06),
          _ => r * 0.23,
        } * blinkScaleY;

        final eyeRect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(ex + glanceX, eyeY + glanceY), width: w, height: h.clamp(2.5, r)),
          Radius.circular(w * 0.5),
        );
        if (!darkInkFace) {
          canvas.drawRRect(
            eyeRect,
            Paint()
              ..color = glowAccent.withValues(alpha: 0.45)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
          );
        }
        canvas.drawRRect(eyeRect, inkPaint);

        // Specular catchlight inside eye
        if (h > r * 0.12) {
          canvas.drawCircle(
            Offset(ex + glanceX - w * 0.16, eyeY + glanceY - h * 0.20),
            w * 0.18,
            Paint()..color = (darkInkFace ? Colors.white : glowAccent).withValues(alpha: 0.75),
          );
        }
      }

      // Expressive Brows for non-neutral states
      if (emotion == AiEmotion.serious ||
          emotion == AiEmotion.focused ||
          emotion == AiEmotion.confused ||
          emotion == AiEmotion.curious) {
        final tilt = switch (emotion) {
          AiEmotion.serious || AiEmotion.focused => side * -0.22,
          AiEmotion.confused => side > 0 ? -0.28 : 0.14,
          AiEmotion.curious => side > 0 ? -0.15 : 0.05,
          _ => 0.0,
        };
        final browY = eyeY - r * (emotion == AiEmotion.curious && side > 0 ? 0.22 : 0.18);
        canvas.save();
        canvas.translate(ex, browY);
        canvas.rotate(tilt);
        canvas.drawLine(
          Offset(-r * 0.10, 0),
          Offset(r * 0.10, 0),
          Paint()
            ..color = faceInk.withValues(alpha: 0.85)
            ..strokeWidth = r * 0.045
            ..strokeCap = StrokeCap.round,
        );
        canvas.restore();
      }
    }

    // ---- Mouth (Synced to audioLevel during Speaking / Explaining!) ----
    final mouthPaint = Paint()
      ..color = faceInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.058
      ..strokeCap = StrokeCap.round;

    if (emotion == AiEmotion.speaking || emotion == AiEmotion.explaining) {
      final openness = (0.18 + audioLevel * 0.82 + (animationsEnabled ? (math.sin(tau * 6).abs() * 0.25) : 0.0)).clamp(0.15, 1.0);
      final mouthRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, mouthY),
          width: r * (0.24 + openness * 0.08),
          height: r * (0.06 + openness * 0.14),
        ),
        Radius.circular(r * 0.12),
      );
      canvas.drawRRect(mouthRect, Paint()..color = faceInk);
    } else if (emotion == AiEmotion.surprised) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(0, mouthY), width: r * 0.16, height: r * 0.20),
        Paint()..color = faceInk,
      );
    } else if (emotion == AiEmotion.sad || emotion == AiEmotion.confused) {
      canvas.drawArc(
        Rect.fromCenter(center: Offset(0, mouthY + r * 0.06), width: r * 0.24, height: r * 0.14),
        math.pi * 1.15,
        math.pi * 0.70,
        false,
        mouthPaint,
      );
    } else if (emotion == AiEmotion.thinking || emotion == AiEmotion.serious || emotion == AiEmotion.focused) {
      canvas.drawLine(
        Offset(-r * 0.10, mouthY),
        Offset(r * 0.10, mouthY),
        mouthPaint,
      );
    } else if (emotion == AiEmotion.excited || emotion == AiEmotion.celebrating || emotion == AiEmotion.happy) {
      final path = Path()
        ..moveTo(-r * 0.16, mouthY - r * 0.02)
        ..quadraticBezierTo(0, mouthY + r * 0.16, r * 0.16, mouthY - r * 0.02);
      canvas.drawPath(path, mouthPaint);
    } else {
      // Calm / Curious / Listening gentle smile
      canvas.drawArc(
        Rect.fromCenter(center: Offset(0, mouthY - r * 0.03), width: r * 0.24, height: r * 0.14),
        math.pi * 0.15,
        math.pi * 0.70,
        false,
        mouthPaint,
      );
    }
  }

  void _drawSparkleStar(Canvas canvas, Offset c, double size, Color glow, Color core) {
    final p = Path()
      ..moveTo(c.dx, c.dy - size)
      ..quadraticBezierTo(c.dx + size * 0.22, c.dy - size * 0.22, c.dx + size, c.dy)
      ..quadraticBezierTo(c.dx + size * 0.22, c.dy + size * 0.22, c.dx, c.dy + size)
      ..quadraticBezierTo(c.dx - size * 0.22, c.dy + size * 0.22, c.dx - size, c.dy)
      ..quadraticBezierTo(c.dx - size * 0.22, c.dy - size * 0.22, c.dx, c.dy - size)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..color = glow.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(p, Paint()..color = core);
  }

  void _paintMoodDecor(Canvas canvas, double r, Color aura, double tau) {
    if (emotion == AiEmotion.thinking) {
      for (int i = 0; i < 3; i++) {
        final bounce = animationsEnabled ? math.sin(tau * 3 - i * 0.9) * r * 0.05 : 0.0;
        canvas.drawCircle(
          Offset(r * (0.72 + i * 0.18), -r * 0.72 - i * r * 0.10 + bounce),
          r * (0.055 + i * 0.015),
          Paint()..color = aura.withValues(alpha: 0.78),
        );
      }
    } else if (emotion == AiEmotion.celebrating || emotion == AiEmotion.excited) {
      for (int i = 0; i < 4; i++) {
        final a = tau + (i * math.pi / 2);
        final pos = Offset(math.cos(a) * r * 1.05, math.sin(a) * r * 0.85 - r * 0.15);
        _drawSparkleStar(
          canvas,
          pos,
          r * 0.10,
          i.isEven ? aura : const Color(0xFFFFD166),
          Colors.white,
        );
      }
    } else if (emotion == AiEmotion.explaining || emotion == AiEmotion.speaking) {
      // Mini floating voice-wave bubble beside character head (Reference #8!)
      final bubbleCenter = Offset(r * 1.02, -r * 0.62);
      canvas.drawCircle(
        bubbleCenter,
        r * 0.22,
        Paint()..color = aura.withValues(alpha: 0.22),
      );
      canvas.drawCircle(
        bubbleCenter,
        r * 0.22,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = aura.withValues(alpha: 0.65),
      );
      for (int b = -2; b <= 2; b++) {
        final barH = r * (0.05 + (0.08 + audioLevel * 0.10) * (1.0 - (b.abs() / 3.2)) * (0.6 + 0.4 * math.sin(tau * 6 + b).abs()));
        canvas.drawLine(
          Offset(bubbleCenter.dx + b * r * 0.055, bubbleCenter.dy - barH),
          Offset(bubbleCenter.dx + b * r * 0.055, bubbleCenter.dy + barH),
          Paint()
            ..color = Colors.white
            ..strokeWidth = r * 0.032
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KadakCharacterPainter oldDelegate) {
    return oldDelegate.design != design ||
        oldDelegate.emotion != emotion ||
        oldDelegate.animStyle != animStyle ||
        oldDelegate.lightShell != lightShell ||
        oldDelegate.accent != accent ||
        oldDelegate.phase != phase ||
        oldDelegate.poke != poke ||
        oldDelegate.audioLevel != audioLevel ||
        oldDelegate.showVoiceRings != showVoiceRings ||
        oldDelegate.animationsEnabled != animationsEnabled;
  }
}
