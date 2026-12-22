// Credit: MeeTube (yashoncode/meetube, GPLv3) ke UI effects ko
// Dart/Flutter mein port kiya gaya hai — Java code seedha copy-paste
// nahi chalta kyunki KadakStore Flutter hai, isliye wahi technique,
// spring numbers aur timing Dart mein utaare gaye hain. Lens
// refraction ka andaaz Kyant ke backdrop project (Apache-2.0) se
// prerit hai. KadakStore bhi open-source hai, licence ke saath.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../responsive/kadak_performance_mode.dart';
import 'effects_config.dart';
import 'kadak_motion_fx.dart';

/// Snow / Sakura / Stars particle layer — source ke numbers:
/// 400x850dp par snow 40, sakura 18, stars 56; frame gap
/// 30/30/48ms; snow girne ki speed 18+38*depth dp/s, sakura
/// 26+30*depth, ghoomna 30+40*depth deg/s. 3 gehrai: door
/// dhundhla, beech saaf, paas bada.
class ParticleField extends StatefulWidget {
  final ParticleEffect effect;

  const ParticleField({super.key, required this.effect});

  @override
  State<ParticleField> createState() => _ParticleFieldState();
}

class _Particle {
  double x;
  double y;
  final double depth;
  final double phase;
  final double size;

  _Particle(this.x, this.y, this.depth, this.phase, this.size);
}

class _ParticleFieldState extends State<ParticleField>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final List<_Particle> _particles = [];
  Duration _lastTick = Duration.zero;
  Duration _lastDraw = Duration.zero;
  Size _size = Size.zero;
  double _clock = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(ParticleField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.effect != widget.effect) {
      _particles.clear();
      _syncTicker();
    }
  }

  void _syncTicker() {
    final performance = KadakPerformance.of(context);
    final shouldRun =
        widget.effect != ParticleEffect.none &&
        performance.allowDecorativeAnimation &&
        !fxReducedMotion(context);
    if (shouldRun && !_ticker.isActive) {
      _lastTick = Duration.zero;
      _lastDraw = Duration.zero;
      _ticker.start();
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _seed(Size size) {
    final random = math.Random(7);
    final screens = (size.width * size.height) / (400 * 850);
    final count = (widget.effect.count * screens).round().clamp(0, 140);
    _particles.clear();
    for (var i = 0; i < count; i++) {
      final depth = random.nextDouble();
      _particles.add(
        _Particle(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
          depth,
          random.nextDouble() * math.pi * 2,
          switch (widget.effect) {
            ParticleEffect.snow => 2 + depth * 5,
            ParticleEffect.sakura => 6 + depth * 8,
            ParticleEffect.stars => 1 + depth * 2.2,
            ParticleEffect.none => 0,
          },
        ),
      );
    }
  }

  void _onTick(Duration elapsed) {
    if (_size == Size.zero) return;
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      _lastDraw = elapsed;
      return;
    }
    // Source ka frame gap: beech ke frame chhod do, kaam halka.
    if ((elapsed - _lastDraw).inMilliseconds < widget.effect.gapMs) {
      return;
    }
    final dt = (elapsed - _lastTick).inMilliseconds / 1000.0;
    _lastTick = elapsed;
    _lastDraw = elapsed;
    _clock += dt;
    for (final p in _particles) {
      switch (widget.effect) {
        case ParticleEffect.snow:
          p.y += (18 + 38 * p.depth) * dt;
          p.x += math.sin(_clock * 0.9 + p.phase) * 14 * dt;
        case ParticleEffect.sakura:
          p.y += (26 + 30 * p.depth) * dt;
          p.x += math.sin(_clock * 1.3 + p.phase) * 26 * dt;
        case ParticleEffect.stars:
        case ParticleEffect.none:
          break;
      }
      if (p.y > _size.height + 16) {
        p.y = -16;
        p.x = (p.x + 97) % _size.width;
      }
      if (p.x < -16) p.x = _size.width + 16;
      if (p.x > _size.width + 16) p.x = -16;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.effect == ParticleEffect.none) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          if (size != _size && size.width > 0 && size.height > 0) {
            _size = size;
            _seed(size);
          }
          return RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: _ParticlePainter(
                effect: widget.effect,
                particles: _particles,
                clock: _clock,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final ParticleEffect effect;
  final List<_Particle> particles;
  final double clock;

  const _ParticlePainter({
    required this.effect,
    required this.particles,
    required this.clock,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      switch (effect) {
        case ParticleEffect.snow:
          _paintSnow(canvas, p);
        case ParticleEffect.sakura:
          _paintSakura(canvas, p);
        case ParticleEffect.stars:
          _paintStar(canvas, p);
        case ParticleEffect.none:
          break;
      }
    }
  }

  void _paintSnow(Canvas canvas, _Particle p) {
    final alpha = 0.25 + p.depth * 0.65;
    final paint = Paint()..color = Colors.white.withValues(alpha: alpha);
    if (p.depth < 0.4) {
      // Door: dhundhla dot.
      paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
      canvas.drawCircle(Offset(p.x, p.y), p.size / 2, paint);
      return;
    }
    // Beech/paas: 6-baanh wala star/crystal.
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    final r = p.size;
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3 + clock * 0.15 * (0.5 + p.depth);
      canvas.drawLine(
        Offset(p.x, p.y),
        Offset(p.x + math.cos(angle) * r, p.y + math.sin(angle) * r),
        paint,
      );
    }
    canvas.drawCircle(
      Offset(p.x, p.y),
      1.2,
      Paint()..color = Colors.white.withValues(alpha: alpha),
    );
  }

  void _paintSakura(Canvas canvas, _Particle p) {
    final alpha = 0.35 + p.depth * 0.55;
    canvas.save();
    canvas.translate(p.x, p.y);
    canvas.rotate(p.phase + clock * (30 + 40 * p.depth) * math.pi / 180);
    final path = Path()
      ..moveTo(0, -p.size / 2)
      ..quadraticBezierTo(p.size / 2, -p.size / 4, 0, p.size / 2)
      ..quadraticBezierTo(-p.size / 2, -p.size / 4, 0, -p.size / 2);
    canvas.drawPath(
      path,
      Paint()..color = const Color(0xFFFFB7C5).withValues(alpha: alpha),
    );
    canvas.restore();
  }

  void _paintStar(Canvas canvas, _Particle p) {
    final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(clock * 1.6 + p.phase));
    final alpha = (0.2 + p.depth * 0.7) * twinkle;
    final paint = Paint()..color = Colors.white.withValues(alpha: alpha);
    canvas.drawCircle(Offset(p.x, p.y), p.size / 2, paint);
    if (p.depth > 0.75) {
      final glow = Paint()
        ..color = Colors.white.withValues(alpha: alpha * 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      canvas.drawCircle(Offset(p.x, p.y), p.size, glow);
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) => true;
}
