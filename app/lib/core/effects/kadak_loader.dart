// Credit: MeeTube (yashoncode/meetube, GPLv3) ke UI effects ko
// Dart/Flutter mein port kiya gaya hai — Java code seedha copy-paste
// nahi chalta kyunki KadakStore Flutter hai, isliye wahi technique,
// spring numbers aur timing Dart mein utaare gaye hain. Lens
// refraction ka andaaz Kyant ke backdrop project (Apache-2.0) se
// prerit hai. KadakStore bhi open-source hai, licence ke saath.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import 'effects_config.dart';
import 'kadak_motion_fx.dart';
import 'liquid_glass.dart';

/// 8 loader style — source ke size/timing: neon/frosted 24dp
/// 1300ms arc, cookie 48dp 1400+700 reverse, liquid ring 2200ms,
/// glass orb 1800+4000, morphing blob 1200ms x3 reverse,
/// glass orbit 2500ms.
class KadakLoader extends StatefulWidget {
  final LoaderStyle? style;
  final double size;

  const KadakLoader({super.key, this.style, this.size = 24});

  @override
  State<KadakLoader> createState() => _KadakLoaderState();
}

class _KadakLoaderState extends State<KadakLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Duration get _duration {
    final style = widget.style ?? KadakEffectsScope.of(context).loaderStyle;
    return switch (style) {
      LoaderStyle.neonRing ||
      LoaderStyle.frosted => const Duration(milliseconds: 1300),
      LoaderStyle.cookie ||
      LoaderStyle.frostedCookie => const Duration(milliseconds: 2100),
      LoaderStyle.liquidRing => const Duration(milliseconds: 2200),
      LoaderStyle.glassOrb => const Duration(milliseconds: 5800),
      LoaderStyle.morphingBlob => const Duration(milliseconds: 3600),
      LoaderStyle.glassOrbit => const Duration(milliseconds: 2500),
    };
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.duration = _duration;
    if (fxReducedMotion(context)) {
      _controller.value = 0.3;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fx = KadakEffectsScope.of(context);
    final style = widget.style ?? fx.loaderStyle;
    final size = style == LoaderStyle.cookie ? 48.0 : widget.size;
    final accent = fx.accentPalette.start;
    final accentEnd = fx.accentPalette.end;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        Widget painter = CustomPaint(
          size: Size.square(size),
          painter: _LoaderPainter(
            style: style,
            progress: t,
            accent: accent,
            accentEnd: accentEnd,
            track: tokens.surfaceAlt,
          ),
        );
        if (style == LoaderStyle.frosted ||
            style == LoaderStyle.frostedCookie) {
          painter = LiquidGlass(
            borderRadius: 999,
            blurSigma: 12,
            child: painter,
          );
        }
        return SizedBox.square(dimension: size, child: painter);
      },
    );
  }
}

class _LoaderPainter extends CustomPainter {
  final LoaderStyle style;
  final double progress;
  final Color accent;
  final Color accentEnd;
  final Color track;

  const _LoaderPainter({
    required this.style,
    required this.progress,
    required this.accent,
    required this.accentEnd,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 3;
    switch (style) {
      case LoaderStyle.neonRing:
      case LoaderStyle.frosted:
        _arc(canvas, centre, radius, progress, accent, glow: true);
      case LoaderStyle.cookie:
      case LoaderStyle.frostedCookie:
        _cookie(canvas, centre, radius, progress);
      case LoaderStyle.liquidRing:
        _arc(canvas, centre, radius, progress, accent, glow: true);
        _arc(
          canvas,
          centre,
          radius * 0.68,
          1 - progress,
          accentEnd,
          glow: false,
        );
      case LoaderStyle.glassOrb:
        _orb(canvas, centre, radius, progress);
      case LoaderStyle.morphingBlob:
        _blob(canvas, centre, radius, progress);
      case LoaderStyle.glassOrbit:
        _orbit(canvas, centre, radius, progress);
    }
  }

  void _arc(
    Canvas canvas,
    Offset centre,
    double radius,
    double t,
    Color color, {
    required bool glow,
  }) {
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = track;
    canvas.drawCircle(centre, radius, trackPaint);
    // Arc trim 0.1 -> 0.85, offset 0 -> 0.25 (source).
    final sweep =
        (0.1 + 0.75 * (0.5 + 0.5 * math.sin(t * math.pi * 2))) * math.pi * 2;
    final start = t * math.pi * 2 * 1.25 - math.pi / 2;
    if (glow) {
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
          ..color = color.withValues(alpha: 0.45),
      );
    }
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [color, accentEnd, color],
        ).createShader(rect),
    );
  }

  void _cookie(Canvas canvas, Offset centre, double radius, double t) {
    // 1400ms aage, 700ms reverse.
    final phase = t < 2 / 3 ? t / (2 / 3) : 1 - (t - 2 / 3) / (1 / 3);
    final wobble = 1 + 0.12 * math.sin(phase * math.pi * 2);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [accentEnd, accent],
      ).createShader(Rect.fromCircle(center: centre, radius: radius));
    canvas.drawCircle(centre, radius * 0.82 * wobble, paint);
    for (var i = 0; i < 5; i++) {
      final angle = i * math.pi * 2 / 5 + phase * math.pi;
      final dot = Offset(
        centre.dx + math.cos(angle) * radius * 0.45,
        centre.dy + math.sin(angle) * radius * 0.45,
      );
      canvas.drawCircle(
        dot,
        radius * 0.11,
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
    }
  }

  void _orb(Canvas canvas, Offset centre, double radius, double t) {
    final pulse = 0.85 + 0.15 * math.sin(t * math.pi * 2 * 3.2);
    final rect = Rect.fromCircle(center: centre, radius: radius * pulse);
    canvas.drawCircle(
      centre,
      radius * pulse,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: [
            Colors.white.withValues(alpha: 0.9),
            accentEnd.withValues(alpha: 0.7),
            accent.withValues(alpha: 0.9),
          ],
        ).createShader(rect),
    );
    canvas.drawCircle(
      Offset(centre.dx - radius * 0.35, centre.dy - radius * 0.4),
      radius * 0.18,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  void _blob(Canvas canvas, Offset centre, double radius, double t) {
    final path = Path();
    const points = 8;
    for (var i = 0; i <= points; i++) {
      final angle = i * math.pi * 2 / points;
      final wobble = 1 + 0.22 * math.sin(angle * 3 + t * math.pi * 2 * 3);
      final point = Offset(
        centre.dx + math.cos(angle) * radius * 0.8 * wobble,
        centre.dy + math.sin(angle) * radius * 0.8 * wobble,
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [accent, accentEnd],
        ).createShader(Rect.fromCircle(center: centre, radius: radius)),
    );
  }

  void _orbit(Canvas canvas, Offset centre, double radius, double t) {
    canvas.drawCircle(
      centre,
      radius * 0.32,
      Paint()..color = accent.withValues(alpha: 0.9),
    );
    for (var i = 0; i < 3; i++) {
      final angle = t * math.pi * 2 + i * math.pi * 2 / 3;
      final dot = Offset(
        centre.dx + math.cos(angle) * radius * 0.85,
        centre.dy + math.sin(angle) * radius * 0.85,
      );
      canvas.drawCircle(
        dot,
        radius * 0.2,
        Paint()..color = (i == 0 ? accent : accentEnd).withValues(alpha: 0.9),
      );
      canvas.drawCircle(
        Offset(dot.dx - radius * 0.06, dot.dy - radius * 0.06),
        radius * 0.06,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_LoaderPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.style != style;
}

/// Launch animation overlay — canvas 240dp, play 480ms, fade-out
/// 180ms, process mein ek baar (source). 5 style.
///
/// [suppressLaunch] (v3.7.0): splash route par text intro hi launch
/// animation hai — overlay wahan suppress rahega aur is launch mein
/// baad mein bhi nahi chalega (double intro khatm). Baaki screens
/// par behaviour pehle jaisa.
class LaunchFxOverlay extends StatefulWidget {
  final Widget child;
  final bool suppressLaunch;

  const LaunchFxOverlay({
    super.key,
    required this.child,
    this.suppressLaunch = false,
  });

  @override
  State<LaunchFxOverlay> createState() => _LaunchFxOverlayState();
}

class _LaunchFxOverlayState extends State<LaunchFxOverlay>
    with SingleTickerProviderStateMixin {
  static bool _played = false;
  late final AnimationController _controller;
  bool _done = _played;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 660),
    );
    if (widget.suppressLaunch) {
      _played = true;
      _done = true;
    }
    if (!_played) {
      _played = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Route beech mein /splash ho gaya ho toh overlay ab bhi
        // nahi chalna chahiye (v3.7.1 QA hardening).
        if (!mounted || widget.suppressLaunch || _done) return;
        final fx = KadakEffectsScope.of(context);
        if (fx.launchFxStyle == LaunchFxStyle.off || fxReducedMotion(context)) {
          setState(() => _done = true);
          return;
        }
        _controller.forward().whenComplete(() {
          if (mounted) setState(() => _done = true);
        });
      });
    }
  }

  @override
  void didUpdateWidget(LaunchFxOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.suppressLaunch && !_done) {
      _played = true;
      _done = true;
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done || widget.suppressLaunch) return widget.child;
    final fx = KadakEffectsScope.of(context);
    final tokens = context.tokens;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = _controller.value;
                final play = (t / (480 / 660)).clamp(0.0, 1.0);
                final fade = t < 480 / 660
                    ? 1.0
                    : 1 - (t - 480 / 660) / (180 / 660);
                return Opacity(
                  opacity: fade.clamp(0.0, 1.0),
                  child: Container(
                    color: tokens.bgTop,
                    alignment: Alignment.center,
                    child: SizedBox.square(
                      dimension: 240,
                      child: CustomPaint(
                        painter: _LaunchPainter(
                          style: fx.launchFxStyle,
                          progress: KadakMotionFx.emphasizedDecelerate
                              .transform(play),
                          accent: fx.accentPalette.start,
                          accentEnd: fx.accentPalette.end,
                          ink: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _LaunchPainter extends CustomPainter {
  final LaunchFxStyle style;
  final double progress;
  final Color accent;
  final Color accentEnd;
  final Color ink;

  const _LaunchPainter({
    required this.style,
    required this.progress,
    required this.accent,
    required this.accentEnd,
    required this.ink,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final t = progress;
    switch (style) {
      case LaunchFxStyle.glassTile:
        final tile = RRect.fromRectAndRadius(
          Rect.fromCenter(center: centre, width: 120 * t, height: 120 * t),
          const Radius.circular(32),
        );
        canvas.drawRRect(
          tile,
          Paint()..color = ink.withValues(alpha: 0.08 * t),
        );
        canvas.drawRRect(
          tile,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = Colors.white.withValues(alpha: 0.5 * t),
        );
        _playMark(canvas, centre, 44 * t);
        // Sheen sweep.
        final sheenX = centre.dx - 60 + 120 * t;
        canvas.drawLine(
          Offset(sheenX, centre.dy - 60),
          Offset(sheenX - 30, centre.dy + 60),
          Paint()
            ..strokeWidth = 18
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10)
            ..color = Colors.white.withValues(alpha: 0.18 * t),
        );
      case LaunchFxStyle.glassShadow:
        final offset = Offset(26 * (1 - t), 18 * (1 - t));
        _playMark(
          canvas,
          centre + offset,
          52,
          color: accent.withValues(alpha: 0.35 * t),
        );
        _playMark(canvas, centre, 52);
      case LaunchFxStyle.trace:
        final rect = Rect.fromCenter(center: centre, width: 130, height: 130);
        canvas.drawArc(
          rect,
          -math.pi / 2,
          math.pi * 2 * t,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..shader = SweepGradient(
              colors: [accent, accentEnd],
            ).createShader(rect),
        );
        _playMark(canvas, centre, 44 * t);
      case LaunchFxStyle.pill:
        final width = 44 + 96 * t;
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(center: centre, width: width, height: 52),
          const Radius.circular(999),
        );
        canvas.drawRRect(
          pill,
          Paint()
            ..shader = LinearGradient(
              colors: [accent, accentEnd],
            ).createShader(pill.outerRect),
        );
        _playMark(canvas, centre, 30 * t, color: Colors.black);
      case LaunchFxStyle.ripple:
        for (var i = 0; i < 2; i++) {
          final ringT = ((t - i * 0.18) / 0.82).clamp(0.0, 1.0);
          canvas.drawCircle(
            centre,
            30 + 80 * ringT,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = accent.withValues(alpha: (1 - ringT) * 0.7),
          );
        }
        final pop = KadakMotionFx.popScale(t.clamp(0.0, 1.0));
        _playMark(canvas, centre, 52 * pop);
      case LaunchFxStyle.off:
        break;
    }
  }

  void _playMark(Canvas canvas, Offset centre, double size, {Color? color}) {
    if (size <= 0) return;
    final path = Path()
      ..moveTo(centre.dx - size * 0.32, centre.dy - size * 0.5)
      ..lineTo(centre.dx + size * 0.55, centre.dy)
      ..lineTo(centre.dx - size * 0.32, centre.dy + size * 0.5)
      ..close();
    canvas.drawPath(path, Paint()..color = color ?? accent);
  }

  @override
  bool shouldRepaint(_LaunchPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.style != style;
}
