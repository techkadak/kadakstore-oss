import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/animations/kadak_motion_tokens.dart';
import '../../../core/theme/kadak_theme.dart';

export '../../../core/theme/kadak_theme.dart'
    show KadakDesignTokens, KadakThemeContext;
import '../models/cleaner_models.dart';

/// Cleaner accent palette derived from the active premium theme tokens,
/// so every colour theme restyles the cleaner (Phase 5). The old fixed
/// cyan/blue/purple constants made the cleaner look identical in all
/// themes. Names keep the old roles so call sites read the same.
class CleanerPalette {
  final KadakDesignTokens tokens;
  const CleanerPalette(this.tokens);

  Color get cyan => tokens.primary;
  Color get electricBlue => tokens.secondary;
  Color get indigo => const Color(0xFF6366F1);
  Color get purple => tokens.secondary;
  Color get mint => tokens.success;
  Color get coral => tokens.danger;
  Color get amber => tokens.warning;

  // Solid rang (gradient API call sites ke liye rakha hai): main action
  // lime, success action success — teen-rang gradient nahi.
  LinearGradient get heroGradient =>
      LinearGradient(colors: [tokens.primary, tokens.primary]);

  LinearGradient get mintHeroGradient =>
      LinearGradient(colors: [tokens.success, tokens.success]);

  LinearGradient get ctaGradient =>
      LinearGradient(colors: [tokens.primary, tokens.primary]);
}

extension CleanerPaletteX on BuildContext {
  CleanerPalette get cleanerPalette => CleanerPalette(tokens);
}

class CleanerGlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final List<Color>? tintColors;
  final Color? glowColor;

  const CleanerGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 24,
    this.onTap,
    this.tintColors,
    this.glowColor,
  });

  @override
  State<CleanerGlassCard> createState() => _CleanerGlassCardState();
}

class _CleanerGlassCardState extends State<CleanerGlassCard> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColors =
        widget.tintColors ??
        [
          tokens.surface.withValues(alpha: isDark ? 0.88 : 0.94),
          tokens.surfaceAlt.withValues(alpha: isDark ? 0.80 : 0.90),
        ];

    final glow = widget.glowColor ?? tokens.secondary;

    return GestureDetector(
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapCancel: widget.onTap == null
          ? null
          : () => setState(() => _down = false),
      onTapUp: widget.onTap == null
          ? null
          : (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap?.call();
            },
      child: AnimatedScale(
        scale: _down ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
            child: Container(
              padding: widget.padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: baseColors,
                ),
                border: Border.all(
                  color: tokens.neoBrutalist
                      ? tokens.border
                      : glow.withValues(alpha: 0.16),
                  width: tokens.neoBrutalist ? 1.8 : 1.1,
                ),
                // Neutral shadow; rang wala glow har card par nahi.
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.10),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class CleanerGradientButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final LinearGradient? gradient;
  final bool compact;

  const CleanerGradientButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.gradient,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final gradient = this.gradient ?? context.cleanerPalette.ctaGradient;
    final disabled = onPressed == null;
    // Lime/success par kaala text, gehre rang par safed.
    final onColor = gradient.colors.first.computeLuminance() > 0.30
        ? context.tokens.bgTop
        : Colors.white;
    return Opacity(
      opacity: disabled ? 0.55 : 1.0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            if (!disabled)
              BoxShadow(
                color: gradient.colors.first.withValues(alpha: 0.20),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 14 : 20,
                vertical: compact ? 8 : 13,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: onColor, size: compact ? 16 : 20),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      color: onColor,
                      fontSize: compact ? 12 : 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Inspired by Ref Image 1 (84% gradient ring) & Ref Image 3 (3.59GB scanner orb ring).
class CleanerProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Widget centerChild;
  final List<Color>? colors;
  final Color? trackColor;

  const CleanerProgressRing({
    super.key,
    required this.progress,
    required this.centerChild,
    this.size = 138,
    this.strokeWidth = 12,
    this.colors,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final ringColors =
        colors ?? [tokens.primary, tokens.secondary, tokens.primary];
    final ringTrack = trackColor ?? tokens.border.withValues(alpha: 0.55);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, animVal, child) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size.square(size),
                painter: _GlowRingPainter(
                  progress: animVal,
                  strokeWidth: strokeWidth,
                  colors: ringColors,
                  trackColor: ringTrack,
                ),
              ),
              child!,
            ],
          ),
        );
      },
      child: centerChild,
    );
  }
}

class _GlowRingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final List<Color> colors;
  final Color trackColor;

  const _GlowRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.colors,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress <= 0.005) return;
    final sweep = math.pi * 2 * progress;
    const startAngle = -math.pi / 2;

    final glowPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: colors,
        transform: const GradientRotation(startAngle),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth + 3
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    canvas.drawArc(rect, startAngle, sweep, false, glowPaint);

    final arcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: colors,
        transform: const GradientRotation(startAngle),
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(rect, startAngle, sweep, false, arcPaint);

    // Specular tip dot
    final tipAngle = startAngle + sweep;
    final tipPos = Offset(
      center.dx + math.cos(tipAngle) * radius,
      center.dy + math.sin(tipAngle) * radius,
    );
    canvas.drawCircle(tipPos, strokeWidth * 0.34, Paint()..color = colors.last);
  }

  @override
  bool shouldRepaint(covariant _GlowRingPainter old) =>
      old.progress != progress || old.trackColor != trackColor;
}

/// Inspired by Reference Image 1's floating liquid wave container behind the 3D character.
class CleanerLiquidWaveBox extends StatefulWidget {
  final double fillLevel;
  final double height;
  final Widget child;

  const CleanerLiquidWaveBox({
    super.key,
    required this.fillLevel,
    required this.height,
    required this.child,
  });

  @override
  State<CleanerLiquidWaveBox> createState() => _CleanerLiquidWaveBoxState();
}

class _CleanerLiquidWaveBoxState extends State<CleanerLiquidWaveBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_waveCtrl, context);
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [context.tokens.bgTop, context.tokens.bgBottom],
                ),
              ),
              child: const SizedBox.expand(),
            ),
            AnimatedBuilder(
              animation: _waveCtrl,
              builder: (_, _) => CustomPaint(
                painter: _LiquidWavePainter(
                  phase: _waveCtrl.value * math.pi * 2,
                  // Real used-storage ratio; no decorative minimum that
                  // would pretend storage is fuller than it is.
                  level: widget.fillLevel.clamp(0.0, 1.0),
                  colorA: context.tokens.primary,
                  colorB: context.tokens.secondary,
                ),
              ),
            ),
            widget.child,
          ],
        ),
      ),
    );
  }
}

class _LiquidWavePainter extends CustomPainter {
  final double phase;
  final double level;
  final Color colorA;
  final Color colorB;

  const _LiquidWavePainter({
    required this.phase,
    required this.level,
    required this.colorA,
    required this.colorB,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final baseY = size.height * (1.0 - level * 0.56);

    void drawWaveLayer(
      double amp,
      double freq,
      double speedShift,
      Color c1,
      Color c2,
      bool strokeTop,
    ) {
      final path = Path()..moveTo(0, size.height);
      for (double x = 0; x <= size.width; x += 6) {
        final y =
            baseY +
            math.sin((x / size.width) * math.pi * freq + phase + speedShift) *
                amp;
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.close();

      canvas.drawPath(
        path,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c1, c2],
              ).createShader(
                Rect.fromLTWH(
                  0,
                  baseY - amp,
                  size.width,
                  size.height - baseY + amp,
                ),
              ),
      );

      if (strokeTop) {
        final line = Path();
        for (double x = 0; x <= size.width; x += 6) {
          final y =
              baseY +
              math.sin((x / size.width) * math.pi * freq + phase + speedShift) *
                  amp;
          if (x == 0) {
            line.moveTo(x, y);
          } else {
            line.lineTo(x, y);
          }
        }
        canvas.drawPath(
          line,
          Paint()
            ..color = colorA.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }
    }

    drawWaveLayer(
      10,
      2.2,
      1.4,
      colorA.withValues(alpha: 0.12),
      colorB.withValues(alpha: 0.22),
      false,
    );
    drawWaveLayer(
      8,
      2.6,
      0,
      colorB.withValues(alpha: 0.16),
      colorA.withValues(alpha: 0.28),
      true,
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter old) =>
      old.phase != phase ||
      old.level != level ||
      old.colorA != colorA ||
      old.colorB != colorB;
}

/// Smooth curved storage history chart inspired by Ref Image 2 ("Overview").
class CleanerStorageWaveChart extends StatelessWidget {
  final List<StorageHistoryPoint> points;
  final StorageOverview fallbackOverview;

  const CleanerStorageWaveChart({
    super.key,
    required this.points,
    required this.fallbackOverview,
  });

  @override
  Widget build(BuildContext context) {
    final samples = points.isNotEmpty
        ? points.map((p) => p.usedGb).toList()
        : [
            (fallbackOverview.usedBytes / (1024 * 1024 * 1024)),
            (fallbackOverview.usedBytes / (1024 * 1024 * 1024)),
          ];

    return SizedBox(
      height: 150,
      child: CustomPaint(
        size: const Size(double.infinity, 150),
        painter: _BezierWaveChartPainter(
          values: samples,
          isDark: Theme.of(context).brightness == Brightness.dark,
          primary: context.tokens.primary,
          secondary: context.tokens.secondary,
        ),
      ),
    );
  }
}

class _BezierWaveChartPainter extends CustomPainter {
  final List<double> values;
  final bool isDark;
  final Color primary;
  final Color secondary;

  const _BezierWaveChartPainter({
    required this.values,
    required this.isDark,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final pts = values.length == 1 ? [values.first, values.first] : values;
    final minV = pts.reduce(math.min);
    final maxV = pts.reduce(math.max);
    final span = math.max(0.5, maxV - minV);
    final padY = 26.0;
    final chartH = size.height - padY * 2;
    final stepX = size.width / math.max(1, pts.length - 1);

    final coords = List<Offset>.generate(pts.length, (i) {
      final norm = (pts[i] - minV) / span;
      final y = size.height - padY - (norm * chartH * 0.72 + chartH * 0.14);
      return Offset(i * stepX, y);
    });

    final strokePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (int i = 0; i < coords.length - 1; i++) {
      final p0 = coords[i];
      final p1 = coords[i + 1];
      final cx = (p0.dx + p1.dx) / 2;
      strokePath.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }

    final fillPath = Path.from(strokePath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            secondary.withValues(alpha: 0.16),
            primary.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      strokePath,
      Paint()
        ..shader = LinearGradient(
          colors: [primary, secondary],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.6,
    );

    // Highlight latest point with floating tooltip badge (like Ref Image 2's '22h')
    final last = coords.last;
    canvas.drawCircle(
      last,
      7,
      Paint()..color = secondary.withValues(alpha: 0.28),
    );
    canvas.drawCircle(last, 4.5, Paint()..color = primary);
    canvas.drawCircle(last, 2.2, Paint()..color = Colors.white);

    final labelText = '${pts.last.toStringAsFixed(1)} GB';
    final tp = TextPainter(
      text: TextSpan(
        text: labelText,
        style: const TextStyle(
          color: Colors.black,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final bx = (last.dx - tp.width / 2 - 8).clamp(
      4.0,
      size.width - tp.width - 20,
    );
    final by = (last.dy - 30).clamp(2.0, size.height - 26);
    final badgeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(bx, by, tp.width + 16, 22),
      const Radius.circular(999),
    );
    canvas.drawRRect(badgeRect, Paint()..color = primary);
    tp.paint(canvas, Offset(bx + 8, by + 4));
  }

  @override
  bool shouldRepaint(covariant _BezierWaveChartPainter old) =>
      old.values != values ||
      old.isDark != isDark ||
      old.primary != primary ||
      old.secondary != secondary;
}

class StorageSegmentSlice {
  final String label;
  final int bytes;
  final Color color;
  const StorageSegmentSlice({
    required this.label,
    required this.bytes,
    required this.color,
  });
}

class CleanerCategoryDonut extends StatelessWidget {
  final List<StorageSegmentSlice> slices;
  final int totalBytes;
  final double size;

  const CleanerCategoryDonut({
    super.key,
    required this.slices,
    required this.totalBytes,
    this.size = 156,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DonutPainter(
          slices: slices,
          totalBytes: math.max(1, totalBytes),
          trackColor: context.tokens.border,
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'USED',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
              Text(
                formatCleanerBytes(slices.fold<int>(0, (s, e) => s + e.bytes)),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<StorageSegmentSlice> slices;
  final int totalBytes;
  final Color trackColor;

  const _DonutPainter({
    required this.slices,
    required this.totalBytes,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 16.0;
    final radius = (size.width - stroke) / 2 - 4;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = trackColor.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    double start = -math.pi / 2;
    for (final s in slices) {
      if (s.bytes <= 0) continue;
      final sweep = (s.bytes / totalBytes) * math.pi * 2;
      canvas.drawArc(
        rect,
        start + 0.03,
        math.max(0.05, sweep - 0.06),
        false,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.totalBytes != totalBytes ||
      old.slices != slices ||
      old.trackColor != trackColor;
}

/// What the user picked in the mandatory pre-delete confirmation.
enum CleanConfirmChoice { cancel, trash, deletePermanently }

/// Mandatory preview + confirmation before deleting any user files.
/// Shows every selected item (scrollable), the real total, and — when
/// MediaStore items are included — a system-trash option (recoverable
/// ~30 days, space frees only when the trash empties) alongside
/// permanent deletion. Nothing is deleted without this confirmation,
/// and Android shows its own system prompt after it for media files.
Future<CleanConfirmChoice> showConfirmCleanModal(
  BuildContext context, {
  required List<CleanerFileItem> items,
  required String actionTitle,
}) async {
  if (items.isEmpty) return CleanConfirmChoice.cancel;
  // The same file can be selected from two modules; preview/count once.
  final seen = <String>{};
  final uniqueItems = [
    for (final item in items)
      if (seen.add(item.id)) item,
  ];
  final totalBytes = uniqueItems.fold<int>(0, (sum, e) => sum + e.sizeBytes);
  final trashable = uniqueItems.where((i) => i.isTrashable).toList();
  final notTrashable = uniqueItems.length - trashable.length;
  final hasMedia = uniqueItems.any((i) => i.source == 'media');

  final choice = await showModalBottomSheet<CleanConfirmChoice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) {
      final tokens = ctx.tokens;
      return SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.delete_sweep_rounded,
                        color: tokens.danger,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Confirm $actionTitle',
                            style: Theme.of(ctx).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${uniqueItems.length} item${uniqueItems.length == 1 ? '' : 's'} • ${formatCleanerBytes(totalBytes)}',
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  [
                    if (trashable.isNotEmpty)
                      'Trash: ${trashable.length} item Android system trash '
                          'mein jayenge — lagbhag 30 din tak wapas mil sakte '
                          'hain, jagah trash khaali hone par hi free hogi.'
                          '${notTrashable > 0 ? ' Baaki $notTrashable item trash mein nahi ja sakte, woh chhuye nahi jayenge.' : ''}',
                    if (hasMedia)
                      'Android ek final system prompt bhi dikhayega.',
                    'Permanent delete wapas nahi aata.',
                  ].join(' '),
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: uniqueItems.length,
                    separatorBuilder: (_, _) => const Divider(height: 8),
                    itemBuilder: (_, idx) {
                      final f = uniqueItems[idx];
                      return Row(
                        children: [
                          Icon(
                            f.isFolder
                                ? Icons.folder_outlined
                                : Icons.insert_drive_file_outlined,
                            size: 16,
                            color: tokens.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              f.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            f.isFolder
                                ? 'Empty'
                                : formatCleanerBytes(f.sizeBytes),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                if (trashable.isNotEmpty) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () =>
                          Navigator.pop(ctx, CleanConfirmChoice.trash),
                      icon: const Icon(Icons.restore_from_trash_rounded),
                      label: Text('Trash mein bhejo (${trashable.length})'),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            Navigator.pop(ctx, CleanConfirmChoice.cancel),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.danger,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(
                          ctx,
                          CleanConfirmChoice.deletePermanently,
                        ),
                        icon: const Icon(Icons.delete_forever_rounded),
                        label: Text('Delete ${formatCleanerBytes(totalBytes)}'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return choice ?? CleanConfirmChoice.cancel;
}
