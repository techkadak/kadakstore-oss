import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../animations/kadak_motion_tokens.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';

class KadakGradientScaffold extends StatefulWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool extendBody;

  const KadakGradientScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.extendBody = true,
  });

  @override
  State<KadakGradientScaffold> createState() => _KadakGradientScaffoldState();
}

class _KadakGradientScaffoldState extends State<KadakGradientScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tokens = context.tokens;
    final performance = KadakPerformance.of(context);
    final shouldAnimate = performance.animateAmbient &&
        !KadakMotion.isReducedMotion(context) &&
        tokens.canvasEffect != CanvasEffectStyle.cleanMatte &&
        (tokens.useGlow ||
            tokens.canvasEffect == CanvasEffectStyle.glowOrbs ||
            tokens.canvasEffect == CanvasEffectStyle.auroraMesh);
    if (shouldAnimate) {
      if (!_ambientCtrl.isAnimating) {
        _ambientCtrl.repeat(reverse: true);
      }
    } else {
      if (_ambientCtrl.isAnimating) {
        _ambientCtrl.stop();
      }
      // Park at a pleasant static position when the layer is shown
      // without animation (Balanced performance mode / reduced motion).
      if (_ambientCtrl.value == 0) {
        _ambientCtrl.value = 0.35;
      }
    }
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final showAmbient = KadakPerformance.of(context).showAmbientLayer &&
        tokens.canvasEffect != CanvasEffectStyle.cleanMatte &&
        (tokens.useGlow ||
            tokens.canvasEffect == CanvasEffectStyle.glowOrbs ||
            tokens.canvasEffect == CanvasEffectStyle.auroraMesh);

    return Scaffold(
      extendBody: widget.extendBody,
      appBar: widget.appBar,
      bottomNavigationBar: widget.bottomNavigationBar,
      floatingActionButton: widget.floatingActionButton,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: tokens.motionDuration(380),
              decoration: BoxDecoration(gradient: tokens.backgroundGradient),
            ),
          ),
          if (tokens.dotMatrix || tokens.canvasEffect == CanvasEffectStyle.cyberGrid)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _DotMatrixPainter(
                      color: tokens.textSecondary.withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
            ),
          if (showAmbient)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _ambientCtrl,
                    builder: (context, _) {
                      final t = _ambientCtrl.value;
                      final dx = math.sin(t * math.pi * 2) * 24;
                      final dy = math.cos(t * math.pi * 2) * 18;
                      return Stack(
                        children: [
                          if (tokens.canvasEffect == CanvasEffectStyle.auroraMesh)
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: Alignment(
                                      -0.75 + t * 0.25,
                                      -0.55 + math.sin(t * math.pi) * 0.15,
                                    ),
                                    radius: 0.98,
                                    colors: [
                                      tokens.primary.withValues(alpha: 0.22),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: -90 + dy,
                            right: -70 + dx,
                            child: Container(
                              width: 260,
                              height: 260,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    tokens.primary.withValues(alpha: 0.22),
                                    tokens.primary.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -110 - dy,
                            left: -80 - dx,
                            child: Container(
                              width: 280,
                              height: 280,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    tokens.secondary.withValues(alpha: 0.18),
                                    tokens.secondary.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          Positioned.fill(child: widget.body),
        ],
      ),
    );
  }
}

/// Themed surface/card.
///
/// Phase A performance change: repeated cards no longer pay for a
/// per-card BackdropFilter (97 usages were the top lag source). The
/// glass appearance is now a translucent gradient + border + shadow,
/// which reads the same over the app gradient. Genuine backdrop blur is
/// opt-in via [blur] for important floating surfaces (nav, sheets,
/// dialogs) and is still gated by the user's performance mode.
class KadakSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final VoidCallback? onTap;
  final Color? borderColor;

  /// Opt into a real BackdropFilter blur behind this surface.
  /// Only for important floating surfaces — never for list cards.
  /// Ignored when the performance mode disallows blur.
  final bool blur;

  /// Requested blur sigma when [blur] is true (defaults to the theme's
  /// glassBlurSigma, capped by the performance profile).
  final double? blurSigma;

  const KadakSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.onTap,
    this.borderColor,
    this.blur = false,
    this.blurSigma,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = borderRadius ?? tokens.cardRadius;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

    BoxDecoration decoration;
    switch (tokens.cardAppearance) {
      case CardAppearance.glass:
        decoration = BoxDecoration(
          gradient: tokens.neoBrutalist
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  // Preserve the theme's own translucency (glass presets
                  // ship alpha surfaces), nudged slightly more opaque
                  // since there is no backdrop blur behind cards now.
                  colors: [
                    tokens.surface.withValues(
                      alpha: (tokens.surface.a + 0.06).clamp(0.0, 1.0),
                    ),
                    tokens.surfaceAlt.withValues(
                      alpha: (tokens.surfaceAlt.a + 0.02).clamp(0.0, 1.0),
                    ),
                  ],
                ),
          color: tokens.neoBrutalist ? tokens.surface : null,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? tokens.border, width: tokens.borderThickness),
          boxShadow: tokens.useGlow && tokens.shadowDepth > 0
              ? [
                  BoxShadow(
                    color: tokens.primary.withValues(alpha: 0.08 * tokens.shadowDepth.clamp(0.0, 1.5)),
                    blurRadius: 18 * tokens.shadowDepth,
                    offset: Offset(0, 6 * tokens.shadowDepth),
                  ),
                ]
              : null,
        );
        break;
      case CardAppearance.elevated:
        decoration = BoxDecoration(
          color: tokens.surfaceAlt,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: tokens.shadowDepth > 0
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 16 * tokens.shadowDepth,
                    offset: Offset(0, 6 * tokens.shadowDepth),
                  ),
                ]
              : null,
        );
        break;
      case CardAppearance.outlined:
        decoration = BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? tokens.border, width: tokens.borderThickness),
        );
        break;
      case CardAppearance.minimal:
        decoration = BoxDecoration(
          color: tokens.surfaceAlt.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(radius),
        );
        break;
      case CardAppearance.brutalist:
        final stroke = tokens.borderThickness < 1.8 ? 2.0 : tokens.borderThickness;
        final off = 4.0 * tokens.shadowDepth;
        decoration = BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? tokens.border, width: stroke),
          boxShadow: tokens.shadowDepth > 0
              ? [
                  BoxShadow(
                    color: borderColor ?? tokens.border,
                    blurRadius: 0,
                    offset: Offset(off, off),
                  ),
                ]
              : null,
        );
        break;
    }

    Widget content = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );

    // Liquid-glass finish: specular top sheen + refractive edge glow
    // painted as a cheap overlay (no per-card BackdropFilter, so the
    // v2.5 performance win stays). Skipped in Maximum Performance.
    final liquidGlass = tokens.cardAppearance == CardAppearance.glass &&
        !tokens.neoBrutalist &&
        KadakPerformance.of(context).resolvedMode !=
            KadakPerformanceMode.maximumPerformance;
    if (liquidGlass) {
      content = Stack(
        children: [
          content,
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _LiquidGlassPainter(
                    radius: radius,
                    primary: tokens.primary,
                    secondary: tokens.secondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (tokens.folderTabs && tokens.cardAppearance == CardAppearance.brutalist) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 14),
            width: 56,
            height: 9,
            decoration: BoxDecoration(
              color: tokens.primary,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              border: Border(
                top: BorderSide(color: borderColor ?? tokens.border, width: 2),
                left: BorderSide(color: borderColor ?? tokens.border, width: 2),
                right: BorderSide(color: borderColor ?? tokens.border, width: 2),
              ),
            ),
          ),
          content,
        ],
      );
    }

    if (blur) {
      final sigma = KadakPerformance.of(context)
          .blurSigmaFor(blurSigma ?? tokens.glassBlurSigma);
      if (sigma > 0.5) {
        content = ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: content,
          ),
        );
      }
    }

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: content,
        ),
      );
    }

    return Container(margin: margin, child: content);
  }
}

class _DotMatrixPainter extends CustomPainter {
  final Color color;
  const _DotMatrixPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 22.0;
    for (double y = 12; y < size.height; y += step) {
      for (double x = 12; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.25, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter oldDelegate) => oldDelegate.color != color;
}


/// Paints the liquid-glass optical finish: a soft specular highlight
/// along the top edge, a faint chromatic rim (primary on one side,
/// secondary on the other) and a gentle inner glow at the bottom.
/// Pure gradient strokes — no blur passes.
class _LiquidGlassPainter extends CustomPainter {
  final double radius;
  final Color primary;
  final Color secondary;

  const _LiquidGlassPainter({
    required this.radius,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.save();
    canvas.clipRRect(rrect);

    // Specular sheen sweeping from the top-left.
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.center,
        colors: [
          Colors.white.withValues(alpha: 0.20),
          Colors.white.withValues(alpha: 0.05),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, sheen);

    // Bottom inner glow tinted by the theme.
    final glow = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.center,
        colors: [
          primary.withValues(alpha: 0.10),
          Colors.transparent,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, glow);
    canvas.restore();

    // Chromatic rim: primary light on the top-left edge, secondary
    // refraction on the bottom-right edge.
    final rimTop = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.55),
          primary.withValues(alpha: 0.35),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.7],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.6), rimTop);
    final rimBottom = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.bottomRight,
        end: Alignment.topLeft,
        colors: [
          secondary.withValues(alpha: 0.40),
          Colors.transparent,
        ],
        stops: const [0.0, 0.55],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.6), rimBottom);
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}
