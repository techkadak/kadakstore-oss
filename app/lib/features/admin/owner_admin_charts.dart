import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'owner_admin_models.dart';

/// Asal daily counts ka simple bar chart (custom painter, koi fake data
/// nahi — jo series aayi wahi banti hai, khaali ho toh khaali bars).
class AdminDailyBarChart extends StatelessWidget {
  final List<AdminDayPoint> points;
  final Color barColor;
  final Color labelColor;

  const AdminDailyBarChart({
    super.key,
    required this.points,
    required this.barColor,
    required this.labelColor,
  });

  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 120,
          width: double.infinity,
          child: CustomPaint(
            painter: _BarPainter(points: points, color: barColor),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final p in points)
              Expanded(
                child: Text(
                  '${_dayNames[p.day.weekday - 1]}\n${p.count}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: labelColor),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _BarPainter extends CustomPainter {
  final List<AdminDayPoint> points;
  final Color color;
  const _BarPainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final maxCount = points.map((p) => p.count).fold(0, math.max);
    final slot = size.width / points.length;
    final barWidth = math.min(34.0, slot * 0.55);
    final baseline = size.height - 2;

    final gridPaint = Paint()
      ..color = color.withValues(alpha: 0.18)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = baseline - (baseline * i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    for (var i = 0; i < points.length; i++) {
      final ratio = maxCount == 0 ? 0.0 : points[i].count / maxCount;
      // Zero wala din bhi dikhe — patli si baseline tick, jhoothi height nahi.
      final h = math.max(3.0, baseline * ratio);
      final x = slot * i + (slot - barWidth) / 2;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(x, baseline - h, barWidth, h),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [color.withValues(alpha: 0.55), color],
        ).createShader(rect.outerRect);
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.points != points || old.color != color;
}
