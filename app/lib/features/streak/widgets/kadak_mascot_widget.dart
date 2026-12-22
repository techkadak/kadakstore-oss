import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../../core/animations/kadak_motion_tokens.dart';
import '../models/streak_models.dart';

class KadakMascotWidget extends StatefulWidget {
  final KadakMascotVariant variant;
  final KadakMascotAnimState animState;
  final String skinId;
  final String frameId;
  final double size;
  final bool reduceMotion;
  final VoidCallback? onTap;

  const KadakMascotWidget({
    super.key,
    this.variant = KadakMascotVariant.greenDefault,
    this.animState = KadakMascotAnimState.idleBreathing,
    this.skinId = 'default',
    this.frameId = 'none',
    this.size = 156,
    this.reduceMotion = false,
    this.onTap,
  });

  @override
  State<KadakMascotWidget> createState() => _KadakMascotWidgetState();
}

class _KadakMascotWidgetState extends State<KadakMascotWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: _durationForAnim(widget.animState),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(
      _ctrl,
      context,
      active: !widget.reduceMotion,
    );
  }

  Duration _durationForAnim(KadakMascotAnimState st) => switch (st) {
        KadakMascotAnimState.excitedJumping ||
        KadakMascotAnimState.dancing ||
        KadakMascotAnimState.running =>
          const Duration(milliseconds: 1100),
        KadakMascotAnimState.fireTransformation ||
        KadakMascotAnimState.victory ||
        KadakMascotAnimState.treasureChestCelebration =>
          const Duration(milliseconds: 1500),
        _ => const Duration(milliseconds: 2600),
      };

  @override
  void didUpdateWidget(covariant KadakMascotWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animState != widget.animState) {
      _ctrl.duration = _durationForAnim(widget.animState);
    }
    if (oldWidget.reduceMotion != widget.reduceMotion ||
        oldWidget.animState != widget.animState) {
      KadakMotion.syncRepeat(_ctrl, context, active: !widget.reduceMotion);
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
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final t = widget.reduceMotion ? 0.0 : _ctrl.value;
            return CustomPaint(
              painter: _KadakBlobMascotPainter(
                variant: widget.variant,
                animState: widget.animState,
                skinId: widget.skinId,
                frameId: widget.frameId,
                phase: t,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _KadakBlobMascotPainter extends CustomPainter {
  final KadakMascotVariant variant;
  final KadakMascotAnimState animState;
  final String skinId;
  final String frameId;
  final double phase;

  const _KadakBlobMascotPainter({
    required this.variant,
    required this.animState,
    required this.skinId,
    required this.frameId,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final angle = phase * math.pi * 2;
    final center = Offset(w * 0.5, h * 0.5);
    final baseR = w * 0.34;

    // 1. Optional Equipped Frame Halo
    if (frameId != 'none') {
      _drawProfileFrame(canvas, center, w * 0.46, angle);
    }

    // 2. Motion offsets per animation state
    double dy = math.sin(angle) * (h * 0.025);
    double dx = 0;
    double scaleX = 1.0 + math.sin(angle) * 0.02;
    double scaleY = 1.0 - math.sin(angle) * 0.02;
    double rot = 0.0;

    switch (animState) {
      case KadakMascotAnimState.happyBouncing:
        dy = -math.sin(angle).abs() * (h * 0.08);
        scaleY = 0.94 + math.sin(angle).abs() * 0.12;
        break;
      case KadakMascotAnimState.excitedJumping:
      case KadakMascotAnimState.treasureChestCelebration:
      case KadakMascotAnimState.victory:
        dy = -math.sin(angle * 2).abs() * (h * 0.12);
        rot = math.sin(angle * 2) * 0.08;
        scaleX = 1.0 + math.sin(angle * 2) * 0.06;
        break;
      case KadakMascotAnimState.dancing:
        dx = math.sin(angle * 2) * (w * 0.05);
        rot = math.sin(angle * 2) * 0.14;
        dy = -math.cos(angle * 2).abs() * (h * 0.04);
        break;
      case KadakMascotAnimState.running:
        dx = math.sin(angle * 2) * (w * 0.06);
        rot = 0.15 + math.sin(angle * 4) * 0.06;
        dy = -math.sin(angle * 4).abs() * (h * 0.05);
        break;
      case KadakMascotAnimState.thinking:
      case KadakMascotAnimState.curious:
        rot = math.sin(angle * 0.5) * 0.09;
        break;
      case KadakMascotAnimState.sleeping:
        dy = math.sin(angle) * (h * 0.015) + h * 0.04;
        scaleY = 0.92 + math.sin(angle) * 0.03;
        scaleX = 1.06;
        break;
      case KadakMascotAnimState.sad:
        dy = h * 0.045;
        scaleY = 0.94;
        break;
      case KadakMascotAnimState.fireTransformation:
      case KadakMascotAnimState.celebrating:
        dy = -math.sin(angle * 2).abs() * (h * 0.06);
        scaleX = 1.03 + math.sin(angle * 2) * 0.05;
        scaleY = 1.03 + math.cos(angle * 2) * 0.05;
        break;
      case KadakMascotAnimState.surprised:
        dy = -h * 0.04;
        scaleX = 0.95;
        scaleY = 1.08;
        break;
      case KadakMascotAnimState.idleBreathing:
      case KadakMascotAnimState.blinkingEyes:
        break;
    }

    // 3. Fire Transformation Backdrop Flame Aura
    if (animState == KadakMascotAnimState.fireTransformation ||
        variant == KadakMascotVariant.orangeFireStreak) {
      _drawBackFireAura(canvas, center + Offset(0, dy * 0.6), baseR, angle);
    }

    // 4. Soft grounded ambient shadow
    final shadowW = w * 0.42 * (1.0 - (-dy / h).clamp(0.0, 0.35));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5 + dx * 0.5, h * 0.89), width: shadowW, height: h * 0.085),
      Paint()
        ..color = variant.shadowColor.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    canvas.save();
    canvas.translate(center.dx + dx, center.dy + dy);
    canvas.rotate(rot);
    canvas.scale(scaleX, scaleY);

    // 5. Draw signature soft 3D multi-lobed organic cloud-blob body (reference photo silhouette)
    final hi = animState == KadakMascotAnimState.fireTransformation
        ? const Color(0xFFFFEE7A)
        : variant.highlightColor;
    final mid = animState == KadakMascotAnimState.fireTransformation
        ? const Color(0xFFFF8800)
        : variant.midColor;
    final sh = animState == KadakMascotAnimState.fireTransformation
        ? const Color(0xFFD93800)
        : variant.shadowColor;

    // Back velvet depth lobes
    final blobPath = _buildOrganicBlobPath(baseR, angle);
    canvas.drawPath(
      blobPath.shift(const Offset(0, 4)),
      Paint()..color = sh.withValues(alpha: 0.35),
    );

    final bodyGradient = RadialGradient(
      center: const Alignment(-0.35, -0.45),
      radius: 1.05,
      colors: [hi, mid, sh],
      stops: const [0.0, 0.58, 1.0],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: baseR * 1.35));

    canvas.drawPath(blobPath, Paint()..shader = bodyGradient);

    // Subsurface frosted mint/pastel petal fold across the upper-right face (reference photo detail!)
    final foldPath = Path()
      ..moveTo(-baseR * 0.72, -baseR * 0.12)
      ..quadraticBezierTo(-baseR * 0.25, -baseR * 0.88, baseR * 0.48, -baseR * 0.46)
      ..quadraticBezierTo(baseR * 0.92, -baseR * 0.05, baseR * 0.42, baseR * 0.32)
      ..quadraticBezierTo(-baseR * 0.06, -baseR * 0.04, -baseR * 0.44, baseR * 0.22)
      ..quadraticBezierTo(-baseR * 0.78, baseR * 0.16, -baseR * 0.72, -baseR * 0.12)
      ..close();
    canvas.drawPath(
      foldPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.48),
            hi.withValues(alpha: 0.35),
            mid.withValues(alpha: 0.05),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: baseR)),
    );

    // Crisp rim sheen
    canvas.drawPath(
      blobPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.42),
    );

    // Glossy top-left drop highlight
    canvas.save();
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-baseR * 0.18, -baseR * 0.52), width: baseR * 0.38, height: baseR * 0.16),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();

    // 6. Face: Expressive dark oval eyes & reactive mouth
    _drawFace(canvas, baseR, angle);

    // 7. Equipped Skin / Fire Glasses / Crown Accessory
    _drawCosmeticOverlay(canvas, baseR, angle);

    canvas.restore();

    // 8. State-specific floating sparkles, Zzz or Question mark
    if (animState == KadakMascotAnimState.sleeping) {
      _drawTextGlyph(canvas, 'Z z', center + Offset(baseR * 0.75, -baseR * 0.88), sh);
    } else if (animState == KadakMascotAnimState.thinking || animState == KadakMascotAnimState.curious) {
      _drawTextGlyph(canvas, animState == KadakMascotAnimState.thinking ? '•••' : '?', center + Offset(baseR * 0.85, -baseR * 0.78), sh);
    } else if (animState == KadakMascotAnimState.celebrating ||
        animState == KadakMascotAnimState.treasureChestCelebration ||
        animState == KadakMascotAnimState.victory) {
      _drawCelebrationSparkles(canvas, center, baseR * 1.45, angle, hi);
    }
  }

  Path _buildOrganicBlobPath(double r, double angle) {
    final p = Path();
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final a = (i / steps) * math.pi * 2;
      // 5-lobe cloud silhouette with gentle organic wobble
      final wobble = 1.0 + 0.14 * math.cos(5 * a - 0.35) + 0.04 * math.sin(3 * a + angle);
      final px = math.cos(a) * r * wobble;
      final py = math.sin(a) * r * wobble * 0.96;
      if (i == 0) {
        p.moveTo(px, py);
      } else {
        p.lineTo(px, py);
      }
    }
    p.close();
    return p;
  }

  void _drawFace(Canvas canvas, double r, double angle) {
    final eyeColor = const Color(0xFF14241B);
    final eyePaint = Paint()..color = eyeColor;
    final leftCenter = Offset(-r * 0.25, -r * 0.08);
    final rightCenter = Offset(r * 0.25, -r * 0.04);

    final isBlink = animState == KadakMascotAnimState.sleeping ||
        (animState == KadakMascotAnimState.blinkingEyes && math.sin(angle * 2) > 0.4) ||
        math.sin(angle * 1.5) > 0.94;

    if (animState == KadakMascotAnimState.sleeping) {
      final arcP = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.075
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(Rect.fromCircle(center: leftCenter, radius: r * 0.11), 0.15, math.pi - 0.3, false, arcP);
      canvas.drawArc(Rect.fromCircle(center: rightCenter, radius: r * 0.11), 0.15, math.pi - 0.3, false, arcP);
    } else if (isBlink) {
      final lidPaint = Paint()
        ..color = eyeColor
        ..strokeWidth = r * 0.08
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(leftCenter + Offset(-r * 0.1, 0), leftCenter + Offset(r * 0.1, 0), lidPaint);
      canvas.drawLine(rightCenter + Offset(-r * 0.1, 0), rightCenter + Offset(r * 0.1, 0), lidPaint);
    } else if (animState == KadakMascotAnimState.celebrating || animState == KadakMascotAnimState.victory) {
      // Happy ^ ^ eyes
      final arcP = Paint()
        ..color = eyeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.08
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(Rect.fromCircle(center: leftCenter + Offset(0, r * 0.04), radius: r * 0.11), math.pi + 0.25, math.pi - 0.5, false, arcP);
      canvas.drawArc(Rect.fromCircle(center: rightCenter + Offset(0, r * 0.04), radius: r * 0.11), math.pi + 0.25, math.pi - 0.5, false, arcP);
    } else {
      // Signature cute plump dark oval eyes from green reference image!
      final eyeH = animState == KadakMascotAnimState.surprised ? r * 0.28 : r * 0.23;
      final eyeW = r * 0.14;
      canvas.drawOval(Rect.fromCenter(center: leftCenter, width: eyeW, height: eyeH), eyePaint);
      canvas.drawOval(Rect.fromCenter(center: rightCenter, width: eyeW, height: eyeH), eyePaint);
      // Tiny eye catchlights
      canvas.drawCircle(leftCenter + Offset(-eyeW * 0.2, -eyeH * 0.22), r * 0.032, Paint()..color = Colors.white.withValues(alpha: 0.9));
      canvas.drawCircle(rightCenter + Offset(-eyeW * 0.2, -eyeH * 0.22), r * 0.032, Paint()..color = Colors.white.withValues(alpha: 0.9));
    }

    // Soft rosy cheeks
    final cheekPaint = Paint()..color = const Color(0xFFFF82A9).withValues(alpha: 0.35);
    canvas.drawOval(Rect.fromCenter(center: Offset(-r * 0.4, r * 0.1), width: r * 0.16, height: r * 0.09), cheekPaint);
    canvas.drawOval(Rect.fromCenter(center: Offset(r * 0.4, r * 0.13), width: r * 0.16, height: r * 0.09), cheekPaint);

    // Mouth expression
    final mouthPaint = Paint()
      ..color = eyeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.07
      ..strokeCap = StrokeCap.round;

    final mouthCenter = Offset(0, r * 0.14);
    if (animState == KadakMascotAnimState.surprised) {
      canvas.drawCircle(mouthCenter + Offset(0, r * 0.04), r * 0.09, Paint()..color = eyeColor);
    } else if (animState == KadakMascotAnimState.sad) {
      canvas.drawArc(
        Rect.fromCenter(center: mouthCenter + Offset(0, r * 0.14), width: r * 0.24, height: r * 0.16),
        math.pi + 0.25,
        math.pi - 0.5,
        false,
        mouthPaint,
      );
    } else if (animState == KadakMascotAnimState.thinking || animState == KadakMascotAnimState.sleeping) {
      canvas.drawLine(mouthCenter + Offset(-r * 0.08, 0), mouthCenter + Offset(r * 0.08, 0), mouthPaint);
    } else {
      canvas.drawArc(
        Rect.fromCenter(center: mouthCenter, width: r * 0.26, height: r * 0.2),
        0.2,
        math.pi - 0.4,
        false,
        mouthPaint,
      );
    }
  }

  void _drawCosmeticOverlay(Canvas canvas, double r, double angle) {
    final useFireShades = animState == KadakMascotAnimState.fireTransformation ||
        skinId == 'skin_visor' ||
        skinId == 'skin_scholar';
    if (useFireShades) {
      final glassPaint = Paint()..color = const Color(0xFF0F172A);
      final sheenPaint = Paint()..color = Colors.white.withValues(alpha: 0.32);
      final leftRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-r * 0.26, -r * 0.07), width: r * 0.36, height: r * 0.22),
        const Radius.circular(6),
      );
      final rightRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(r * 0.26, -r * 0.04), width: r * 0.36, height: r * 0.22),
        const Radius.circular(6),
      );
      if (skinId == 'skin_scholar' && animState != KadakMascotAnimState.fireTransformation) {
        final frameP = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = const Color(0xFF1E293B);
        canvas.drawCircle(Offset(-r * 0.25, -r * 0.07), r * 0.19, frameP);
        canvas.drawCircle(Offset(r * 0.25, -r * 0.04), r * 0.19, frameP);
        canvas.drawLine(Offset(-r * 0.06, -r * 0.06), Offset(r * 0.06, -r * 0.05), frameP);
      } else {
        canvas.drawRRect(leftRect, glassPaint);
        canvas.drawRRect(rightRect, glassPaint);
        canvas.drawLine(Offset(-r * 0.08, -r * 0.08), Offset(r * 0.08, -r * 0.06), glassPaint..strokeWidth = 3);
        canvas.drawLine(Offset(-r * 0.36, -r * 0.12), Offset(-r * 0.2, -r * 0.01), sheenPaint..strokeWidth = 2.5);
        canvas.drawLine(Offset(r * 0.16, -r * 0.09), Offset(r * 0.32, r * 0.02), sheenPaint);
      }
    }

    if (skinId == 'skin_crown') {
      final crown = Path()
        ..moveTo(-r * 0.34, -r * 0.78)
        ..lineTo(-r * 0.4, -r * 1.12)
        ..lineTo(-r * 0.14, -r * 0.94)
        ..lineTo(0, -r * 1.18)
        ..lineTo(r * 0.14, -r * 0.94)
        ..lineTo(r * 0.4, -r * 1.12)
        ..lineTo(r * 0.34, -r * 0.78)
        ..close();
      canvas.drawPath(crown, Paint()..color = const Color(0xFFFBBF24));
      canvas.drawCircle(Offset(0, -r * 0.92), r * 0.06, Paint()..color = const Color(0xFFEF4444));
    }

    if (skinId == 'skin_aura') {
      final auraP = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFA855F7).withValues(alpha: 0.75);
      canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: r * 1.24), angle, math.pi * 1.4, false, auraP);
    }
  }

  void _drawProfileFrame(Canvas canvas, Offset center, double radius, double angle) {
    final colors = switch (frameId) {
      'frame_gold' => const [Color(0xFFFFD700), Color(0xFFF59E0B), Color(0xFFFFF08A)],
      'frame_neon' => const [Color(0xFF00E5FF), Color(0xFF3B82F6), Color(0xFF00E5FF)],
      'frame_cosmic' => const [Color(0xFFA855F7), Color(0xFFEC4899), Color(0xFF38BDF8)],
      _ => const [Color(0xFF8EF5AE), Color(0xFF2CC56F), Color(0xFF8EF5AE)],
    };
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..shader = SweepGradient(
        colors: colors,
        transform: GradientRotation(angle * 0.5),
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  void _drawBackFireAura(Canvas canvas, Offset center, double r, double angle) {
    final flamePath = Path()
      ..moveTo(center.dx - r * 1.05, center.dy + r * 0.35)
      ..quadraticBezierTo(center.dx - r * 1.35, center.dy - r * 0.45, center.dx - r * 0.45, center.dy - r * 1.25 - math.sin(angle * 2) * 8)
      ..quadraticBezierTo(center.dx + r * 0.05, center.dy - r * 1.65 - math.cos(angle * 2) * 10, center.dx + r * 0.55, center.dy - r * 1.18)
      ..quadraticBezierTo(center.dx + r * 1.35, center.dy - r * 0.35, center.dx + r * 1.02, center.dy + r * 0.45)
      ..quadraticBezierTo(center.dx, center.dy + r * 1.15, center.dx - r * 1.05, center.dy + r * 0.35)
      ..close();
    canvas.drawPath(
      flamePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF04D), Color(0xFFFF7A00), Color(0xFFFF3D00)],
        ).createShader(Rect.fromCircle(center: center, radius: r * 1.5)),
    );
  }

  void _drawCelebrationSparkles(Canvas canvas, Offset c, double r, double angle, Color tint) {
    final p = Paint()..color = tint;
    for (var i = 0; i < 6; i++) {
      final a = angle + (i * math.pi / 3);
      final pos = c + Offset(math.cos(a) * r * 0.9, math.sin(a) * r * 0.9);
      canvas.drawCircle(pos, i.isEven ? 4.0 : 2.5, p);
    }
  }

  void _drawTextGlyph(Canvas canvas, String text, Offset offset, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _KadakBlobMascotPainter old) =>
      old.phase != phase ||
      old.variant != variant ||
      old.animState != animState ||
      old.skinId != skinId ||
      old.frameId != frameId;
}

/// Frosted pastel-mint mascot hero card inspired directly by the Recenter reference image.
class KadakMascotHeroStage extends StatelessWidget {
  final KadakMascotVariant variant;
  final KadakMascotAnimState animState;
  final String skinId;
  final String frameId;
  final String topLeftTag;
  final String topRightTag;
  final String bottomCaption;
  final int currentStreak;
  final VoidCallback? onTapMascot;

  const KadakMascotHeroStage({
    super.key,
    required this.variant,
    required this.animState,
    this.skinId = 'default',
    this.frameId = 'none',
    required this.topLeftTag,
    required this.topRightTag,
    required this.bottomCaption,
    required this.currentStreak,
    this.onTapMascot,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgTop = isDark
        ? variant.shadowColor.withValues(alpha: 0.18)
        : variant.highlightColor.withValues(alpha: 0.34);
    final bgBottom = isDark
        ? const Color(0xFF101822)
        : Colors.white.withValues(alpha: 0.92);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bgTop, bgBottom],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: variant.midColor.withValues(alpha: isDark ? 0.32 : 0.30),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: variant.midColor.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _FloatingBadgeChip(
                icon: Icons.circle,
                iconColor: const Color(0xFF35D399),
                iconSize: 9,
                label: 'Active now',
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF7A00).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFFF7A00).withValues(alpha: 0.45)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF7A00), size: 15),
                    const SizedBox(width: 4),
                    Text(
                      '$currentStreak Day Streak',
                      style: const TextStyle(
                        color: Color(0xFFFF7A00),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 172,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 0,
                  top: 22,
                  child: Transform.rotate(
                    angle: -0.07,
                    child: _FloatingBadgeChip(
                      icon: Icons.psychology_outlined,
                      iconColor: variant.midColor,
                      label: topLeftTag,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 24,
                  child: Transform.rotate(
                    angle: 0.07,
                    child: _FloatingBadgeChip(
                      icon: Icons.trending_up_rounded,
                      iconColor: variant.midColor,
                      label: topRightTag,
                    ),
                  ),
                ),
                KadakMascotWidget(
                  variant: variant,
                  animState: animState,
                  skinId: skinId,
                  frameId: frameId,
                  size: 162,
                  onTap: onTapMascot,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            bottomCaption,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _FloatingBadgeChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final double iconSize;
  final String label;

  const _FloatingBadgeChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.iconSize = 14,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xCC1B2432) : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: iconSize),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : const Color(0xFF14241B),
            ),
          ),
        ],
      ),
    );
  }
}
