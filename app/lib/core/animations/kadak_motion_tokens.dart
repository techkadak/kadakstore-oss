// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/kadak_theme.dart';

/// Centralized motion tokens, curves, and accessibility-aware helpers
/// for the Tech Kadak global animation engine.
class KadakMotion {
  KadakMotion._();

  static const double perspectiveDepth = 0.0014;

  static const Curve springOut = Curves.easeOutBack;
  static const Curve springSnappy = Curves.easeOutCubic;

  /// v3.8.0 liquid-glass motion: ek hi spring parivar — nav lens,
  /// button dabna, sheet/card tap sab yahi physics use karein.
  /// Interruptible: AnimationController.animateWith(spring) beech
  /// mein ulta karne par wahi position/velocity se palat-ta hai.
  static const SpringDescription glassSpring = SpringDescription(
    mass: 1,
    stiffness: 380,
    damping: 30,
  );
  static const SpringDescription glassSpringSoft = SpringDescription(
    mass: 1,
    stiffness: 220,
    damping: 26,
  );

  /// Glass reveal curve: scale+blur+opacity ke liye naram overshoot.
  static const Curve glassReveal = Curves.easeOutBack;
  static const Curve smooth = Curves.easeInOutCubic;
  static const Curve decelerate = Curves.decelerate;

  static const int msMicro = 120;
  static const int msFast = 220;
  static const int msMedium = 340;
  static const int msSlow = 520;
  static const int msDramatic = 780;

  /// Returns true when animations should be minimized (either via system
  /// Accessibility reduced-motion or Theme Studio AnimationIntensity.off).
  static bool isReducedMotion(BuildContext context) {
    final media = MediaQuery.maybeOf(context);
    if (media != null && media.disableAnimations) return true;
    return context.tokens.animationIntensity.scale <= 0.0;
  }

  /// Computes effective duration scaled by Theme Studio intensity and
  /// clamped to zero when reduced-motion is active.
  static Duration duration(BuildContext context, int baseMs) {
    if (isReducedMotion(context)) return Duration.zero;
    return context.tokens.motionDuration(baseMs);
  }

  /// Starts/stops a repeating [controller] honouring reduced-motion
  /// (system `disableAnimations` or Theme Studio intensity off), the
  /// shell's [TickerMode] gating for hidden tabs, and an [active] flag
  /// for state-driven loops (downloading, refreshing, ...).
  ///
  /// Call from `didChangeDependencies` (and `didUpdateWidget` when
  /// [active] can change) instead of `..repeat()` in `initState`, where
  /// MediaQuery/TickerMode are not yet available.
  static void syncRepeat(
    AnimationController controller,
    BuildContext context, {
    bool active = true,
    bool reverse = false,
  }) {
    final shouldRun =
        active &&
        !isReducedMotion(context) &&
        TickerMode.valuesOf(context).enabled;
    if (shouldRun && !controller.isAnimating) {
      controller.repeat(reverse: reverse);
    } else if (!shouldRun && controller.isAnimating) {
      controller.stop();
    }
  }
}

/// Tactile press-and-release button wrapper inspired by Neo-Tactile UI kits.
class KadakSpringButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final bool enableHaptics;

  const KadakSpringButton({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.enableHaptics = true,
  });

  @override
  State<KadakSpringButton> createState() => _KadakSpringButtonState();
}

class _KadakSpringButtonState extends State<KadakSpringButton> {
  bool _pressed = false;

  void _setPressed(bool val) {
    if (_pressed == val || !mounted) return;
    setState(() => _pressed = val);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = KadakMotion.isReducedMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              _setPressed(false);
              if (widget.enableHaptics) HapticFeedback.selectionClick();
              widget.onTap?.call();
            },
      onLongPress: widget.onLongPress == null
          ? null
          : () {
              _setPressed(false);
              if (widget.enableHaptics) HapticFeedback.mediumImpact();
              widget.onLongPress?.call();
            },
      child: AnimatedScale(
        scale: _pressed && !reduced ? widget.pressedScale : 1.0,
        duration: KadakMotion.duration(context, KadakMotion.msMicro),
        curve: KadakMotion.springSnappy,
        child: widget.child,
      ),
    );
  }
}

/// Smoothly animated progress bar with glowing tip and optional shimmer.
class KadakAnimatedProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color? color;
  final Color? secondaryColor;
  final Color? trackColor;
  final BorderRadius? borderRadius;

  const KadakAnimatedProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.color,
    this.secondaryColor,
    this.trackColor,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final clamped = value.clamp(0.0, 1.0);
    final radius = borderRadius ?? BorderRadius.circular(999);
    final c1 = color ?? tokens.primary;
    final c2 = secondaryColor ?? tokens.secondary;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: trackColor ?? tokens.border.withValues(alpha: 0.28),
        borderRadius: radius,
      ),
      clipBehavior: Clip.antiAlias,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: clamped),
        duration: KadakMotion.duration(context, KadakMotion.msSlow),
        curve: KadakMotion.smooth,
        builder: (context, animVal, _) {
          return FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: animVal,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(colors: [c1, c2]),
                boxShadow: tokens.useGlow && animVal > 0.02
                    ? [
                        BoxShadow(
                          color: c1.withValues(alpha: 0.25),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }
}
