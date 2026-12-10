import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';

class KadakGradientScaffold extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Scaffold(
      extendBody: extendBody,
      appBar: appBar,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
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
                child: CustomPaint(
                  painter: _DotMatrixPainter(
                    color: tokens.textSecondary.withValues(alpha: 0.14),
                  ),
                ),
              ),
            ),
          if (tokens.canvasEffect == CanvasEffectStyle.auroraMesh)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(-0.75, -0.55),
                      radius: 0.95,
                      colors: [
                        tokens.primary.withValues(alpha: 0.22),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (tokens.canvasEffect != CanvasEffectStyle.cleanMatte &&
              (tokens.useGlow || tokens.canvasEffect == CanvasEffectStyle.glowOrbs || tokens.canvasEffect == CanvasEffectStyle.auroraMesh)) ...[
            Positioned(
              top: -90,
              right: -70,
              child: IgnorePointer(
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
            ),
            Positioned(
              bottom: -110,
              left: -80,
              child: IgnorePointer(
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
            ),
          ],
          Positioned.fill(child: body),
        ],
      ),
    );
  }
}

class KadakSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final VoidCallback? onTap;
  final Color? borderColor;

  const KadakSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.onTap,
    this.borderColor,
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
          color: tokens.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? tokens.border, width: 1),
          boxShadow: tokens.useGlow
              ? [
                  BoxShadow(
                    color: tokens.primary.withValues(alpha: 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        );
        break;
      case CardAppearance.elevated:
        decoration = BoxDecoration(
          color: tokens.surfaceAlt,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        );
        break;
      case CardAppearance.outlined:
        decoration = BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? tokens.border, width: 1.2),
        );
        break;
      case CardAppearance.minimal:
        decoration = BoxDecoration(
          color: tokens.surfaceAlt.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(radius),
        );
        break;
      case CardAppearance.brutalist:
        decoration = BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? tokens.border, width: 2.0),
          boxShadow: [
            BoxShadow(
              color: borderColor ?? tokens.border,
              blurRadius: 0,
              offset: const Offset(4, 4),
            ),
          ],
        );
        break;
    }

    Widget content = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );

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

    if (tokens.cardAppearance == CardAppearance.glass) {
      content = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: content,
        ),
      );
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
