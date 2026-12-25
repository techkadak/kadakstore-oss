import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../animations/kadak_motion_tokens.dart';
import '../theme/kadak_theme.dart';

/// Futuristic pull-to-refresh: kheenchne par theme-colour glowing ring
/// banta hai, beech mein power symbol, aas-paas particles — default
/// spinner nahi. Threshold cross karke chhodo toh refresh trigger.
/// Ek hi painter + RepaintBoundary, lag-free. Reduced-motion mein
/// simple static ring.
class KadakPullRefresh extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  const KadakPullRefresh({super.key, required this.child, required this.onRefresh});

  @override
  State<KadakPullRefresh> createState() => _KadakPullRefreshState();
}

class _KadakPullRefreshState extends State<KadakPullRefresh>
    with SingleTickerProviderStateMixin {
  double _pull = 0;
  bool _refreshing = false;
  bool _armed = false;
  AnimationController? _spinInstance;
  AnimationController get _spin => _spinInstance ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  static const _threshold = 84.0;

  @override
  void dispose() {
    _spinInstance?.dispose();
    super.dispose();
  }

  bool _onNotification(ScrollNotification n) {
    if (_refreshing) return false;
    if (n is ScrollUpdateNotification && n.metrics.axis == Axis.vertical) {
      final over = -n.metrics.pixels;
      if (over > 0) {
        final next = over.clamp(0.0, 150.0);
        if ((next - _pull).abs() > 0.5) {
          setState(() => _pull = next);
          if (next >= _threshold && !_armed) {
            _armed = true;
            HapticFeedback.selectionClick();
          } else if (next < _threshold) {
            _armed = false;
          }
        }
      } else if (_pull != 0 && n.dragDetails == null) {
        // Released without crossing / scrolling back.
        if (_armed) {
          _trigger();
        } else {
          setState(() => _pull = 0);
        }
      }
    }
    if (n is ScrollEndNotification && _pull > 0 && !_refreshing) {
      if (_armed) {
        _trigger();
      } else {
        setState(() => _pull = 0);
      }
    }
    return false;
  }

  Future<void> _trigger() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _pull = _threshold;
    });
    HapticFeedback.mediumImpact();
    if (!KadakMotion.isReducedMotion(context)) _spin.repeat();
    try {
      await widget.onRefresh();
    } finally {
      _spin.stop();
      _spin.reset();
      if (mounted) {
        setState(() {
          _refreshing = false;
          _armed = false;
          _pull = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final progress = (_pull / _threshold).clamp(0.0, 1.0);
    final show = _pull > 4 || _refreshing;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onNotification,
          child: widget.child,
        ),
        if (show)
          Positioned(
            top: 6 + _pull * 0.45,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _spin,
                    builder: (context, _) => CustomPaint(
                      size: const Size(64, 64),
                      painter: _FuturisticRingPainter(
                        progress: _refreshing ? 1 : progress,
                        spin: _spin.value,
                        refreshing: _refreshing,
                        primary: tokens.primary,
                        secondary: tokens.secondary,
                        accent: tokens.secondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FuturisticRingPainter extends CustomPainter {
  final double progress;
  final double spin;
  final bool refreshing;
  final Color primary;
  final Color secondary;
  final Color accent;

  const _FuturisticRingPainter({
    required this.progress,
    required this.spin,
    required this.refreshing,
    required this.primary,
    required this.secondary,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = 24.0 * (0.55 + 0.45 * progress);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Glow halo
    canvas.drawCircle(
      center,
      radius + 8,
      Paint()
        ..color = primary.withValues(alpha: 0.14 * progress)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    // Segmented futuristic ring (arcs with gaps), rotating while refreshing
    final colors = [primary, accent, secondary];
    final baseAngle = -math.pi / 2 + (refreshing ? spin * math.pi * 2 : progress * 0.6);
    for (var i = 0; i < 3; i++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..color = colors[i].withValues(alpha: 0.35 + 0.65 * progress);
      final sweep = (math.pi * 2 / 3 - 0.42) * progress;
      canvas.drawArc(rect, baseAngle + i * math.pi * 2 / 3, sweep, false, paint);
    }

    // Particles orbiting the ring
    final dot = Paint();
    for (var i = 0; i < 8; i++) {
      final a = baseAngle * 1.4 + i * math.pi / 4;
      final r = radius + 7 + math.sin(spin * math.pi * 2 + i) * 2;
      dot.color = colors[i % 3].withValues(alpha: 0.75 * progress);
      canvas.drawCircle(
          center + Offset(math.cos(a) * r, math.sin(a) * r), 1.8, dot);
    }

    // Power symbol in the centre, scaling in with pull
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..color = primary.withValues(alpha: progress);
    final pr = 9.0 * progress;
    if (pr > 1) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: pr),
          -math.pi / 2 + 0.7, math.pi * 2 - 1.4, false, p);
      canvas.drawLine(center + Offset(0, -pr - 3), center + Offset(0, -2), p);
    }
  }

  @override
  bool shouldRepaint(covariant _FuturisticRingPainter old) =>
      old.progress != progress ||
      old.spin != spin ||
      old.refreshing != refreshing ||
      old.primary != primary;
}
