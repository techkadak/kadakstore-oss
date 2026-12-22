import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';

/// Crown system (v2.6 Phase B): apps added today wear a gold crown +
/// "NEW TODAY" badge. Material has no crown glyph, so the crown is a
/// small custom-painted shape — no emoji, no image asset needed.

const Color kCrownGold = Color(0xFFFFC400);

/// Static crown icon, drawn with [CustomPaint].
class CrownIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CrownIcon({super.key, this.size = 16, this.color = kCrownGold});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _CrownPainter(color)),
    );
  }
}

class _CrownPainter extends CustomPainter {
  final Color color;
  const _CrownPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = color;
    // Three-point crown silhouette.
    final path = Path()
      ..moveTo(w * 0.04, h * 0.82)
      ..lineTo(w * 0.02, h * 0.30)
      ..lineTo(w * 0.30, h * 0.52)
      ..lineTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.70, h * 0.52)
      ..lineTo(w * 0.98, h * 0.30)
      ..lineTo(w * 0.96, h * 0.82)
      ..close();
    canvas.drawPath(path, paint);
    // Base band.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.84, w * 0.88, h * 0.12),
        Radius.circular(h * 0.05),
      ),
      paint,
    );
    // Jewels on the three tips.
    final jewel = Paint()..color = color;
    canvas.drawCircle(Offset(w * 0.04, h * 0.24), w * 0.055, jewel);
    canvas.drawCircle(Offset(w * 0.50, h * 0.09), w * 0.06, jewel);
    canvas.drawCircle(Offset(w * 0.96, h * 0.24), w * 0.055, jewel);
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => oldDelegate.color != color;
}

/// Crown + "NEW TODAY" pill shown on app cards for apps added today.
/// Static — per-card animation would tax
/// long lists; the hero crown carries the motion.
class NewTodayBadge extends StatelessWidget {
  final bool compact;

  const NewTodayBadge({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8, vertical: 2),
      decoration: BoxDecoration(
        color: kCrownGold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: kCrownGold.withValues(alpha: 0.55),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CrownIcon(size: compact ? 11 : 13),
          const SizedBox(width: 4),
          Text(
            'NEW TODAY',
            style: TextStyle(
              fontSize: compact ? 8.5 : 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
              color: isDark ? kCrownGold : const Color(0xFF8A6D00),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated crown for the Daily New Apps hero: gentle bob + tilt with a
/// soft gold glow. Honours the theme's animation intensity and the
/// platform disable-animations setting (renders static then). TickerMode
/// (tab switches) pauses it automatically via the vsync ticker.
class AnimatedCrown extends StatefulWidget {
  final double size;

  const AnimatedCrown({super.key, this.size = 34});

  @override
  State<AnimatedCrown> createState() => _AnimatedCrownState();
}

class _AnimatedCrownState extends State<AnimatedCrown>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate =
        context.tokens.animationIntensity.scale > 0 &&
        !MediaQuery.disableAnimationsOf(context);
    if (animate && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!animate && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_ctrl.value);
        return Transform.translate(
          offset: Offset(0, -3.5 * t),
          child: Transform.rotate(
            angle: math.sin(t * math.pi) * 0.06 - 0.03,
            child: child,
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.all(widget.size * 0.28),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: kCrownGold.withValues(alpha: 0.16),
          border: Border.all(color: kCrownGold.withValues(alpha: 0.5)),
          boxShadow: [
            BoxShadow(
              color: kCrownGold.withValues(alpha: 0.18),
              blurRadius: 18,
              spreadRadius: 1,
            ),
          ],
        ),
        child: CrownIcon(size: widget.size),
      ),
    );
  }
}
