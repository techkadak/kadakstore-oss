import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// MEEKU ke 16 emotions — v2 Kotlin face wala hi andaaz, Dart Canvas mein.
enum Emotion {
  idle,
  happy,
  laugh,
  shy,
  love,
  surprised,
  thinking,
  listening,
  sad,
  angry,
  sleepy,
  success,
  nakhre,
  wink,
  cry,
  excited,
}

Emotion emotionFromName(String name) {
  for (final e in Emotion.values) {
    if (e.name.toUpperCase() == name.toUpperCase()) return e;
  }
  return Emotion.happy;
}

class _P {
  double eyeOpen = 1, eyeArc = 0, eyeTilt = 0, eyeSize = 1, wink = 0;
  double heart = 0, mouthCurve = 0.5, mouthOpen = 0, mouthW = 1;
  double cheek = 0.25, tear = 0, halo = 0, lookY = 0, brow = 0;

  _P copy() => _P()
    ..eyeOpen = eyeOpen
    ..eyeArc = eyeArc
    ..eyeTilt = eyeTilt
    ..eyeSize = eyeSize
    ..wink = wink
    ..heart = heart
    ..mouthCurve = mouthCurve
    ..mouthOpen = mouthOpen
    ..mouthW = mouthW
    ..cheek = cheek
    ..tear = tear
    ..halo = halo
    ..lookY = lookY
    ..brow = brow;

  void lerpTo(_P t, double k) {
    eyeOpen += (t.eyeOpen - eyeOpen) * k;
    eyeArc += (t.eyeArc - eyeArc) * k;
    eyeTilt += (t.eyeTilt - eyeTilt) * k;
    eyeSize += (t.eyeSize - eyeSize) * k;
    wink += (t.wink - wink) * k;
    heart += (t.heart - heart) * k;
    mouthCurve += (t.mouthCurve - mouthCurve) * k;
    mouthOpen += (t.mouthOpen - mouthOpen) * k;
    mouthW += (t.mouthW - mouthW) * k;
    cheek += (t.cheek - cheek) * k;
    tear += (t.tear - tear) * k;
    halo += (t.halo - halo) * k;
    lookY += (t.lookY - lookY) * k;
    brow += (t.brow - brow) * k;
  }
}

_P _paramsFor(Emotion e) {
  final p = _P();
  switch (e) {
    case Emotion.idle:
      break;
    case Emotion.happy:
      p.eyeArc = 0.55;
      p.mouthCurve = 0.85;
      p.cheek = 0.55;
    case Emotion.laugh:
      p.eyeArc = 1;
      p.eyeOpen = 0.25;
      p.mouthCurve = 1;
      p.mouthOpen = 0.75;
      p.cheek = 0.8;
    case Emotion.shy:
      p.eyeOpen = 0.55;
      p.lookY = 0.55;
      p.mouthCurve = 0.65;
      p.cheek = 1;
    case Emotion.love:
      p.heart = 1;
      p.mouthCurve = 0.9;
      p.cheek = 0.9;
    case Emotion.surprised:
      p.eyeSize = 1.35;
      p.mouthOpen = 0.85;
      p.mouthCurve = 0.1;
      p.mouthW = 0.45;
      p.brow = 0.7;
    case Emotion.thinking:
      p.lookY = -0.6;
      p.eyeTilt = 0.25;
      p.mouthCurve = 0.25;
      p.brow = 0.4;
    case Emotion.listening:
      p.eyeSize = 1.15;
      p.mouthCurve = 0.45;
      p.brow = 0.3;
    case Emotion.sad:
      p.eyeOpen = 0.6;
      p.eyeTilt = -0.45;
      p.mouthCurve = -0.7;
      p.lookY = 0.4;
    case Emotion.angry:
      p.eyeTilt = 0.8;
      p.brow = -0.9;
      p.mouthCurve = -0.55;
      p.cheek = 0.5;
    case Emotion.sleepy:
      p.eyeOpen = 0.12;
      p.mouthOpen = 0.35;
      p.mouthW = 0.5;
      p.lookY = 0.3;
    case Emotion.success:
      p.eyeArc = 0.9;
      p.mouthCurve = 1;
      p.mouthOpen = 0.45;
      p.halo = 1;
      p.cheek = 0.7;
    case Emotion.nakhre:
      p.wink = 0.6;
      p.eyeTilt = 0.35;
      p.mouthCurve = 0.75;
      p.cheek = 0.85;
      p.lookY = -0.2;
    case Emotion.wink:
      p.wink = 1;
      p.mouthCurve = 0.9;
      p.cheek = 0.7;
    case Emotion.cry:
      p.eyeOpen = 0.5;
      p.eyeTilt = -0.6;
      p.mouthCurve = -0.9;
      p.tear = 1;
    case Emotion.excited:
      p.eyeSize = 1.25;
      p.eyeArc = 0.35;
      p.mouthCurve = 1;
      p.mouthOpen = 0.65;
      p.cheek = 0.85;
  }
  return p;
}

/// Cute jeeta-jagta robot face — safed helmet shell, gehri neeli LED screen,
/// neele chamakte expression, ear-pod, palak, saans, tap par bounce.
class RobotFace extends StatefulWidget {
  final Emotion emotion;
  final bool speaking;
  final bool listening;
  final double size;
  const RobotFace({
    super.key,
    required this.emotion,
    this.speaking = false,
    this.listening = false,
    this.size = 260,
  });

  @override
  State<RobotFace> createState() => _RobotFaceState();
}

class _RobotFaceState extends State<RobotFace>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tick;
  final _P _cur = _paramsFor(Emotion.idle);
  double _bounce = 0;
  Offset _look = Offset.zero;

  @override
  void initState() {
    super.initState();
    _tick = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat();
    _tick.addListener(() {
      _cur.lerpTo(_paramsFor(widget.emotion), 0.09);
      _bounce *= 0.88;
    });
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _bounce = 1),
      onPanUpdate: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final local = box.globalToLocal(d.globalPosition);
        setState(() {
          _look = Offset(
            ((local.dx / box.size.width) - 0.5) * 2,
            ((local.dy / box.size.height) - 0.5) * 2,
          );
        });
      },
      onPanEnd: (_) => setState(() => _look = Offset.zero),
      child: AnimatedBuilder(
        animation: _tick,
        builder: (context, _) {
          final t = DateTime.now().millisecondsSinceEpoch / 1000.0;
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _FacePainter(
              p: _cur.copy(),
              t: t,
              speaking: widget.speaking,
              listening: widget.listening,
              bounce: _bounce,
              look: _look,
              emotion: widget.emotion,
            ),
          );
        },
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  final _P p;
  final double t;
  final bool speaking;
  final bool listening;
  final double bounce;
  final Offset look;
  final Emotion emotion;

  _FacePainter({
    required this.p,
    required this.t,
    required this.speaking,
    required this.listening,
    required this.bounce,
    required this.look,
    required this.emotion,
  });

  static const _led = Color(0xFF54E0FF);
  static const _ledDeep = Color(0xFF0A1B3D);
  static const _shell = Color(0xFFF4F7FF);
  static const _teal = Color(0xFF00E5C7);
  static const _pink = Color(0xFFFF7EB6);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final cx = w / 2;
    final floatY = math.sin(t * 1.6) * w * 0.012;
    final squash = 1 - bounce * 0.08 * math.sin(bounce * math.pi);
    final cy = w / 2 + floatY - bounce * w * 0.03;

    canvas.save();
    canvas.translate(cx, cy);
    canvas.scale(1 / squash, squash);
    canvas.translate(-cx, -cy);

    final headR = w * 0.40;

    // Sunte waqt wave ring
    if (listening) {
      for (var i = 0; i < 2; i++) {
        final phase = ((t * 0.9) + i * 0.5) % 1.0;
        final ring = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = _teal.withValues(alpha: (1 - phase) * 0.55);
        canvas.drawCircle(Offset(cx, cy), headR * (1.08 + phase * 0.22), ring);
      }
    }

    // Halo (kaam ho gaya)
    if (p.halo > 0.05) {
      final halo = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..color = const Color(0xFFFFD54F).withValues(alpha: p.halo * 0.95)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy - headR * 1.12),
          width: headR * 0.95,
          height: headR * 0.30,
        ),
        halo,
      );
    }

    // Ear-pod
    for (final s in [-1.0, 1.0]) {
      final podC = Offset(cx + s * headR * 1.02, cy + headR * 0.08);
      canvas.drawCircle(podC, headR * 0.20, Paint()..color = _shell);
      canvas.drawCircle(
        podC,
        headR * 0.20,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.012
          ..color = _teal.withValues(alpha: 0.85),
      );
      canvas.drawCircle(podC, headR * 0.085, Paint()..color = _teal);
    }

    // Helmet shell
    final shellRect = Rect.fromCircle(center: Offset(cx, cy), radius: headR);
    canvas.drawCircle(
      Offset(cx, cy),
      headR,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.5),
          colors: [Colors.white, Color(0xFFDCE6FF), Color(0xFFB9C8F2)],
        ).createShader(shellRect),
    );
    // Upar teal nishan
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: headR * 0.97),
      -math.pi * 0.72,
      math.pi * 0.44,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..strokeCap = StrokeCap.round
        ..color = _teal,
    );

    // LED screen
    final screenRect = Rect.fromCenter(
      center: Offset(cx, cy + headR * 0.04),
      width: headR * 1.62,
      height: headR * 1.34,
    );
    final screenRRect = RRect.fromRectAndRadius(
      screenRect,
      Radius.circular(headR * 0.52),
    );
    canvas.drawRRect(
      screenRRect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.3),
          colors: [Color(0xFF14306B), _ledDeep, Color(0xFF050D24)],
        ).createShader(screenRect),
    );
    // Scanline
    canvas.save();
    canvas.clipRRect(screenRRect);
    final scan = Paint()..color = Colors.white.withValues(alpha: 0.045);
    for (var y = screenRect.top; y < screenRect.bottom; y += 7) {
      canvas.drawRect(
        Rect.fromLTWH(screenRect.left, y, screenRect.width, 2),
        scan,
      );
    }
    // Sheeshe ki chamak
    final gloss = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white.withValues(alpha: 0.20), Colors.transparent],
        stops: const [0, 0.45],
      ).createShader(screenRect);
    canvas.drawRect(screenRect, gloss);
    canvas.restore();

    // Palak jhapakna
    final blinkCycle = t % 3.7;
    final blink = blinkCycle < 0.12
        ? math.sin(blinkCycle / 0.12 * math.pi)
        : 0.0;
    final lookX = (look.dx * 0.5 + math.sin(t * 0.5) * 0.12) * headR * 0.10;
    final lookY = (look.dy * 0.5 + p.lookY * 0.6) * headR * 0.10;

    _drawEye(
      canvas,
      cx - headR * 0.36 + lookX,
      cy - headR * 0.10 + lookY,
      headR,
      blink,
      false,
    );
    _drawEye(
      canvas,
      cx + headR * 0.36 + lookX,
      cy - headR * 0.10 + lookY,
      headR,
      blink,
      true,
    );

    // Gaal
    if (p.cheek > 0.05) {
      for (final s in [-1.0, 1.0]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx + s * headR * 0.52, cy + headR * 0.34),
            width: headR * 0.34,
            height: headR * 0.18,
          ),
          Paint()
            ..color = _pink.withValues(alpha: p.cheek * 0.55)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
      }
    }

    // Munh — bolte waqt voice ke saath hilta hai
    final talk = speaking
        ? (0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 17) * math.sin(t * 7.3)))
        : 0.0;
    final mouthOpen = math.max(p.mouthOpen, talk * 0.8);
    final mw = headR * 0.34 * p.mouthW;
    final my = cy + headR * 0.36;
    final mouthPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.020
      ..strokeCap = StrokeCap.round
      ..color = _led
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    if (mouthOpen > 0.18) {
      final mh = headR * 0.30 * mouthOpen;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, my), width: mw * 1.5, height: mh),
        Paint()..color = _led.withValues(alpha: 0.92),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, my + mh * 0.18),
          width: mw * 0.8,
          height: mh * 0.45,
        ),
        Paint()..color = _pink.withValues(alpha: 0.85),
      );
    } else {
      final path = Path()
        ..moveTo(cx - mw, my)
        ..quadraticBezierTo(cx, my + headR * 0.30 * p.mouthCurve, cx + mw, my);
      canvas.drawPath(path, mouthPaint);
    }

    // Aansu
    if (p.tear > 0.05) {
      for (final s in [-1.0, 1.0]) {
        final dropY = ((t * 0.7) % 1.0) * headR * 0.55;
        canvas.drawCircle(
          Offset(cx + s * headR * 0.36, cy + headR * 0.12 + dropY),
          headR * 0.045,
          Paint()..color = _led.withValues(alpha: p.tear * 0.9),
        );
      }
    }

    canvas.restore();

    // Aas-paas ke nishan: dil, sitaare, Zzz, sochne ke gole
    if (emotion == Emotion.love) _particles(canvas, size, t, heart: true);
    if (emotion == Emotion.excited || emotion == Emotion.success) {
      _particles(canvas, size, t, heart: false);
    }
    if (emotion == Emotion.sleepy) {
      _text(
        canvas,
        'Z z z',
        Offset(cx + headR * 0.75, cy - headR * 0.95),
        w * 0.09,
        _led.withValues(alpha: 0.8),
      );
    }
    if (emotion == Emotion.thinking) {
      for (var i = 0; i < 3; i++) {
        final a = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 4 - i * 0.9));
        canvas.drawCircle(
          Offset(
            cx + headR * (0.55 + i * 0.22),
            cy - headR * (0.85 + i * 0.14),
          ),
          headR * (0.045 + i * 0.02),
          Paint()..color = _led.withValues(alpha: a),
        );
      }
    }
  }

  void _drawEye(
    Canvas canvas,
    double ex,
    double ey,
    double headR,
    double blink,
    bool right,
  ) {
    var open = p.eyeOpen * (1 - blink * 0.92);
    if (right) open *= (1 - p.wink * 0.92);
    final ew = headR * 0.20 * p.eyeSize;
    final eh = headR * 0.30 * p.eyeSize * open.clamp(0.04, 1.2);
    final tilt = p.eyeTilt * (right ? -1 : 1) * 0.45;

    canvas.save();
    canvas.translate(ex, ey);
    canvas.rotate(tilt);

    if (p.heart > 0.4) {
      _heartPath(canvas, ew * 1.15, _pink);
      canvas.restore();
      return;
    }
    if (p.eyeArc > 0.45 && open < 0.75) {
      // ^ ^ khushi wali aankh
      final path = Path()
        ..moveTo(-ew, eh * 0.4)
        ..quadraticBezierTo(0, -eh * 1.1, ew, eh * 0.4);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = headR * 0.075
          ..strokeCap = StrokeCap.round
          ..color = _led
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.restore();
      return;
    }
    // LED aankh
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: ew * 2, height: eh * 2),
      Paint()
        ..color = _led
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: ew * 1.55, height: eh * 1.7),
      Paint()..color = const Color(0xFFBFF2FF),
    );
    // Chamak
    canvas.drawCircle(
      Offset(-ew * 0.3, -eh * 0.35),
      ew * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
    // Bhaun (brow)
    if (p.brow.abs() > 0.15) {
      final by = -eh - headR * 0.14 - p.brow * headR * 0.05;
      final path = Path()
        ..moveTo(-ew, by + (right ? 1 : -1) * p.brow * headR * 0.06)
        ..lineTo(ew, by - (right ? 1 : -1) * p.brow * headR * 0.06);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = headR * 0.055
          ..strokeCap = StrokeCap.round
          ..color = _led.withValues(alpha: 0.9),
      );
    }
    canvas.restore();
  }

  void _heartPath(Canvas canvas, double s, Color color) {
    final path = Path()
      ..moveTo(0, s * 0.85)
      ..cubicTo(-s * 1.3, -s * 0.1, -s * 0.75, -s * 1.05, 0, -s * 0.35)
      ..cubicTo(s * 0.75, -s * 1.05, s * 1.3, -s * 0.1, 0, s * 0.85)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  void _particles(Canvas canvas, Size size, double t, {required bool heart}) {
    final w = size.width;
    for (var i = 0; i < 7; i++) {
      final seed = i * 1.618;
      final phase = ((t * 0.28) + seed) % 1.0;
      final x =
          w * (0.12 + 0.76 * ((seed * 7) % 1.0)) +
          math.sin(t * 2 + seed * 9) * w * 0.02;
      final y = w * (0.92 - phase * 0.85);
      final alpha = math.sin(phase * math.pi) * 0.9;
      canvas.save();
      canvas.translate(x, y);
      if (heart) {
        _heartPath(canvas, w * 0.028, _pink.withValues(alpha: alpha));
      } else {
        final s = w * 0.030;
        final path = Path()
          ..moveTo(0, -s)
          ..lineTo(s * 0.28, -s * 0.28)
          ..lineTo(s, 0)
          ..lineTo(s * 0.28, s * 0.28)
          ..lineTo(0, s)
          ..lineTo(-s * 0.28, s * 0.28)
          ..lineTo(-s, 0)
          ..lineTo(-s * 0.28, -s * 0.28)
          ..close();
        canvas.drawPath(
          path,
          Paint()..color = const Color(0xFFFFD54F).withValues(alpha: alpha),
        );
      }
      canvas.restore();
    }
  }

  void _text(Canvas canvas, String s, Offset at, double fontSize, Color c) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          color: c,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, at);
  }

  @override
  bool shouldRepaint(covariant _FacePainter old) => true;
}
