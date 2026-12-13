import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import 'kadak_motion_tokens.dart';

/// Rotating multi-color neon gradient border card inspired by Video 1
/// ("Animated SaaS UI Card Reveal with Rotating Gradient Neon Border").
/// Uses GPU-friendly SweepGradient rotation inside a RepaintBoundary.
class KadakNeonBorderCard extends StatefulWidget {
  final Widget child;
  final bool active;
  final double borderRadius;
  final double borderWidth;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final List<Color>? colors;
  final Duration cycleDuration;

  const KadakNeonBorderCard({
    super.key,
    required this.child,
    this.active = true,
    this.borderRadius = 22,
    this.borderWidth = 2.0,
    this.padding,
    this.backgroundColor,
    this.colors,
    this.cycleDuration = const Duration(milliseconds: 3600),
  });

  @override
  State<KadakNeonBorderCard> createState() => _KadakNeonBorderCardState();
}

class _KadakNeonBorderCardState extends State<KadakNeonBorderCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.cycleDuration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant KadakNeonBorderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final reduced = KadakMotion.isReducedMotion(context);
    if (widget.active && !reduced) {
      if (!_ctrl.isAnimating) _ctrl.repeat();
    } else {
      if (_ctrl.isAnimating) _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final reduced = KadakMotion.isReducedMotion(context);
    final radius = widget.borderRadius;
    final palette = widget.colors ??
        [
          tokens.primary,
          tokens.accent,
          tokens.secondary,
          tokens.primary,
        ];

    if (!widget.active || reduced) {
      return Container(
        padding: widget.padding,
        decoration: BoxDecoration(
          color: widget.backgroundColor ?? tokens.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: widget.active
                ? tokens.primary.withValues(alpha: 0.7)
                : tokens.border,
            width: widget.active ? widget.borderWidth : tokens.borderThickness,
          ),
        ),
        child: widget.child,
      );
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final angle = _ctrl.value * 2 * math.pi;
          return Container(
            padding: EdgeInsets.all(widget.borderWidth),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: SweepGradient(
                colors: palette,
                transform: GradientRotation(angle),
              ),
              boxShadow: tokens.useGlow
                  ? [
                      BoxShadow(
                        color: tokens.primary.withValues(alpha: 0.26),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                      BoxShadow(
                        color: tokens.accent.withValues(alpha: 0.16),
                        blurRadius: 24,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Container(
              padding: widget.padding,
              decoration: BoxDecoration(
                color: widget.backgroundColor ?? tokens.surface,
                borderRadius: BorderRadius.circular(
                  (radius - widget.borderWidth).clamp(4.0, radius),
                ),
              ),
              child: child,
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}
