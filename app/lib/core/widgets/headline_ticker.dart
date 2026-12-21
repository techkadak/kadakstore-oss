// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';

/// Top-bar headline ticker — non-stop loop, 6 designs (Settings se badle).
///
/// Text hamesha asal hoga (caller asal catalog ginti/section se banayega);
/// yahan koi nakli number ya daava nahi banta. Animation zabardast hai
/// par ticker sirf dikh rahi screen par chalta hai (TickerMode), aur
/// system reduce-motion par static ho jaata hai.
class HeadlineTicker extends StatefulWidget {
  final List<String> headlines;
  final HeadlineDesign design;
  final double height;

  const HeadlineTicker({
    super.key,
    required this.headlines,
    required this.design,
    this.height = 46,
  });

  @override
  State<HeadlineTicker> createState() => _HeadlineTickerState();
}

class _HeadlineTickerState extends State<HeadlineTicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final headlines = widget.headlines
        .where((h) => h.trim().isNotEmpty)
        .toList();
    if (headlines.isEmpty) return const SizedBox.shrink();
    // Phase 8: Maximum Performance par ticker static, controller ruka.
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        !KadakPerformance.of(context).allowDecorativeAnimation;
    if (reduceMotion && _controller.isAnimating) {
      _controller.stop();
    } else if (!reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }

    final content = switch (widget.design) {
      HeadlineDesign.classicMarquee => _MarqueeText(
        headlines: headlines,
        controller: _controller,
      ),
      HeadlineDesign.typewriterReveal => _TypewriterText(
        headlines: headlines,
        controller: _controller,
      ),
      HeadlineDesign.slideCardNews => _SlideCards(
        headlines: headlines,
        controller: _controller,
      ),
      HeadlineDesign.waveGlowMarquee => _WaveMarquee(
        headlines: headlines,
        controller: _controller,
      ),
      HeadlineDesign.boldBannerRotation => _BoldBanner(
        headlines: headlines,
        controller: _controller,
      ),
      HeadlineDesign.neonChipMarquee => _ChipMarquee(
        headlines: headlines,
        controller: _controller,
      ),
    };

    return Semantics(
      label: headlines.join('. '),
      child: Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: tokens.surface.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: tokens.primary.withValues(alpha: 0.55)),
          boxShadow: tokens.useGlow
              ? [
                  BoxShadow(
                    color: tokens.primary.withValues(alpha: 0.35),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(Icons.campaign_rounded, size: 20, color: tokens.primary),
            const SizedBox(width: 8),
            Expanded(
              child: reduceMotion
                  ? Center(
                      child: Text(
                        headlines.first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: tokens.textPrimary),
                      ),
                    )
                  : content,
            ),
          ],
        ),
      ),
    );
  }
}

TextStyle _style(BuildContext context, {bool bold = false, double size = 13}) {
  final tokens = context.tokens;
  return TextStyle(
    color: tokens.textPrimary,
    fontSize: size,
    fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
  );
}

class _MarqueeText extends StatelessWidget {
  final List<String> headlines;
  final AnimationController controller;
  const _MarqueeText({required this.headlines, required this.controller});

  @override
  Widget build(BuildContext context) {
    final joined = headlines.join('   •   ');
    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final dx = -controller.value * constraints.maxWidth;
            return Stack(
              children: [
                Positioned(
                  left: dx,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Text(joined, maxLines: 1, style: _style(context)),
                  ),
                ),
                Positioned(
                  left: dx + constraints.maxWidth,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Text(joined, maxLines: 1, style: _style(context)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _TypewriterText extends StatelessWidget {
  final List<String> headlines;
  final AnimationController controller;
  const _TypewriterText({required this.headlines, required this.controller});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final perHeadline = 1.0 / headlines.length;
        final index =
            (controller.value / perHeadline).floor() % headlines.length;
        final local = (controller.value % perHeadline) / perHeadline;
        final text = headlines[index];
        final shown = local < 0.7
            ? (text.length * (local / 0.7)).floor()
            : text.length;
        final cursorOn = (controller.value * 28).floor().isEven;
        return Center(
          child: RichText(
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            text: TextSpan(
              style: _style(context),
              children: [
                TextSpan(
                  text: '> ',
                  style: TextStyle(
                    color: tokens.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                TextSpan(text: text.substring(0, shown.clamp(0, text.length))),
                TextSpan(
                  text: cursorOn ? '▌' : ' ',
                  style: TextStyle(color: tokens.primary),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SlideCards extends StatelessWidget {
  final List<String> headlines;
  final AnimationController controller;
  const _SlideCards({required this.headlines, required this.controller});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final per = 1.0 / headlines.length;
        final index = (controller.value / per).floor() % headlines.length;
        return Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            transitionBuilder: (child, animation) => SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0.25, 0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutBack,
                    ),
                  ),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: Container(
              key: ValueKey(index),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: tokens.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: tokens.primary),
              ),
              child: Text(
                headlines[index],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(context, bold: true),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveMarquee extends StatelessWidget {
  final List<String> headlines;
  final AnimationController controller;
  const _WaveMarquee({required this.headlines, required this.controller});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _WavePainter(
                phase: controller.value,
                colorA: tokens.secondary,
                colorB: tokens.primary,
              ),
            ),
            Center(
              child: Text(
                headlines.join('  ✦  '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _style(context, bold: true),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _WavePainter extends CustomPainter {
  final double phase;
  final Color colorA;
  final Color colorB;
  const _WavePainter({
    required this.phase,
    required this.colorA,
    required this.colorB,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          colorA.withValues(alpha: 0.55),
          colorB.withValues(alpha: 0.35),
          colorA.withValues(alpha: 0.55),
        ],
      ).createShader(Offset.zero & size);
    final path = Path()..moveTo(0, size.height);
    for (var x = 0.0; x <= size.width; x += 8) {
      final t = (x / size.width + phase) * 6.28318 * 2;
      final y = size.height * 0.55 + (size.height * 0.32) * _sin(t);
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  double _sin(double x) {
    // Chhota sin approximation taaki dart:math import na lage har jagah.
    var y = x % 6.28318;
    if (y > 3.14159) y -= 6.28318;
    return y - (y * y * y) / 6 + (y * y * y * y * y) / 120;
  }

  @override
  bool shouldRepaint(_WavePainter old) =>
      old.phase != phase || old.colorA != colorA || old.colorB != colorB;
}

class _BoldBanner extends StatelessWidget {
  final List<String> headlines;
  final AnimationController controller;
  const _BoldBanner({required this.headlines, required this.controller});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final per = 1.0 / headlines.length;
        final index = (controller.value / per).floor() % headlines.length;
        return Row(
          children: [
            Container(
              width: 34,
              alignment: Alignment.center,
              color: tokens.primary,
              child: Icon(
                Icons.keyboard_double_arrow_left_rounded,
                color: tokens.bgTop,
                size: 20,
              ),
            ),
            Expanded(
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: Text(
                    headlines[index].toUpperCase(),
                    key: ValueKey(index),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _style(context, bold: true, size: 15),
                  ),
                ),
              ),
            ),
            Container(
              width: 34,
              alignment: Alignment.center,
              color: tokens.primary,
              child: Icon(
                Icons.keyboard_double_arrow_right_rounded,
                color: tokens.bgTop,
                size: 20,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ChipMarquee extends StatelessWidget {
  final List<String> headlines;
  final AnimationController controller;
  const _ChipMarquee({required this.headlines, required this.controller});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final dx = -controller.value * constraints.maxWidth;
            Widget row() => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final h in headlines)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: tokens.primary),
                      color: tokens.surfaceAlt.withValues(alpha: 0.8),
                    ),
                    child: Text(
                      h,
                      maxLines: 1,
                      style: _style(context, bold: true),
                    ),
                  ),
              ],
            );
            return Stack(
              children: [
                Positioned(
                  left: dx,
                  top: 0,
                  bottom: 0,
                  child: Center(child: row()),
                ),
                Positioned(
                  left: dx + constraints.maxWidth,
                  top: 0,
                  bottom: 0,
                  child: Center(child: row()),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
