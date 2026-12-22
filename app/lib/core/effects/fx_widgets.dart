// Credit: MeeTube (yashoncode/meetube, GPLv3) ke UI effects ko
// Dart/Flutter mein port kiya gaya hai — Java code seedha copy-paste
// nahi chalta kyunki KadakStore Flutter hai, isliye wahi technique,
// spring numbers aur timing Dart mein utaare gaye hain. Lens
// refraction ka andaaz Kyant ke backdrop project (Apache-2.0) se
// prerit hai. KadakStore bhi open-source hai, licence ke saath.
import 'dart:math' as math;
import 'dart:ui';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import 'effects_config.dart';
import 'kadak_motion_fx.dart';

/// Like pop + burst: scale 78% -> 112% -> settle, 260ms; saath
/// mein ring + 12 confetti dots, 620ms (source ke number).
class PopBurst extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  /// Badle toh pop+burst phir chalega (jaise favourite on hua).
  final Object? trigger;
  final Color burstColor;

  const PopBurst({
    super.key,
    required this.child,
    this.onTap,
    this.trigger,
    this.burstColor = const Color(0xFFB6FF00),
  });

  @override
  State<PopBurst> createState() => _PopBurstState();
}

class _PopBurstState extends State<PopBurst> with TickerProviderStateMixin {
  late final AnimationController _pop;
  late final AnimationController _burst;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(vsync: this, duration: KadakMotionFx.pop);
    _burst = AnimationController(vsync: this, duration: KadakMotionFx.burst);
  }

  @override
  void didUpdateWidget(PopBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger) _play();
  }

  void _play() {
    if (fxReducedMotion(context)) return;
    _pop.forward(from: 0);
    _burst.forward(from: 0);
  }

  @override
  void dispose() {
    _pop.dispose();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap == null
          ? null
          : () {
              _play();
              widget.onTap!();
            },
      child: AnimatedBuilder(
        animation: Listenable.merge([_pop, _burst]),
        builder: (context, child) {
          final scale = _pop.isAnimating || _pop.value > 0
              ? KadakMotionFx.popScale(
                  KadakMotionFx.standard.transform(_pop.value),
                )
              : 1.0;
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (_burst.isAnimating)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _BurstPainter(
                        progress: _burst.value,
                        color: widget.burstColor,
                      ),
                    ),
                  ),
                ),
              Transform.scale(scale: scale, child: child),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _BurstPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final base = size.shortestSide / 2;
    final eased = Curves.easeOutCubic.transform(progress);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * (1 - progress) + 0.5
      ..color = color.withValues(alpha: (1 - progress) * 0.9);
    canvas.drawCircle(centre, base * (0.4 + eased * 1.1), ringPaint);
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6;
      final distance = base * (0.5 + eased * 1.5);
      final dot = Offset(
        centre.dx + math.cos(angle) * distance,
        centre.dy + math.sin(angle) * distance,
      );
      canvas.drawCircle(
        dot,
        2.6 * (1 - progress) + 0.6,
        Paint()..color = color.withValues(alpha: 1 - progress),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Siri glow: kinare par rangon wala sweep gradient 360° ghoomta
/// hai, 1400ms ek baar, stroke 3dp + halo 14dp blur 12 (source).
class SiriGlowBorder extends StatefulWidget {
  final Widget child;
  final double borderRadius;

  /// Badle toh glow phir chalega (search khulne par).
  final Object? trigger;

  static const List<Color> siriColors = [
    Color(0xFFFF6A88),
    Color(0xFFFFB86B),
    Color(0xFFB45CFF),
    Color(0xFF5E9BFF),
    Color(0xFF4FD8FF),
    Color(0xFFFF6A88),
  ];

  const SiriGlowBorder({
    super.key,
    required this.child,
    this.borderRadius = 28,
    this.trigger,
  });

  @override
  State<SiriGlowBorder> createState() => _SiriGlowBorderState();
}

class _SiriGlowBorderState extends State<SiriGlowBorder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: KadakMotionFx.siriGlow,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _play());
  }

  @override
  void didUpdateWidget(SiriGlowBorder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger) _play();
  }

  void _play() {
    final fx = KadakEffectsScope.of(context);
    if (!fx.searchGlow || fxReducedMotion(context)) return;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          foregroundPainter: _controller.isAnimating
              ? _SiriGlowPainter(
                  progress: _controller.value,
                  borderRadius: widget.borderRadius,
                )
              : null,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SiriGlowPainter extends CustomPainter {
  final double progress;
  final double borderRadius;

  const _SiriGlowPainter({required this.progress, required this.borderRadius});

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = progress < 0.15
        ? progress / 0.15
        : progress < 0.55
        ? 1.0
        : 1 - (progress - 0.55) / 0.45;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(1.5),
      Radius.circular(borderRadius),
    );
    final gradient = SweepGradient(
      colors: SiriGlowBorder.siriColors,
      transform: GradientRotation(progress * math.pi * 2),
    );
    final halo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12)
      ..shader = gradient.createShader(rect)
      ..color = Colors.white.withValues(alpha: alpha * 170 / 255);
    canvas.drawRRect(rrect, halo);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..shader = gradient.createShader(rect)
      ..color = Colors.white.withValues(alpha: alpha);
    canvas.drawRRect(rrect, line);
  }

  @override
  bool shouldRepaint(_SiriGlowPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Frost-in: nayi screen frosted glass se saaf hoti hui aati hai —
/// blur 14 -> 0, 320ms, emphasized-decelerate (source).
class FrostIn extends StatefulWidget {
  final Widget child;

  const FrostIn({super.key, required this.child});

  @override
  State<FrostIn> createState() => _FrostInState();
}

class _FrostInState extends State<FrostIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: KadakMotionFx.frost,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!fxReducedMotion(context)) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (fxReducedMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = KadakMotionFx.emphasizedDecelerate.transform(
          _controller.value,
        );
        final sigma = KadakMotionFx.frostBlur * (1 - t);
        Widget result = Opacity(opacity: t.clamp(0.0, 1.0), child: child);
        if (sigma > 0.5) {
          result = ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: result,
          );
        }
        return result;
      },
      child: widget.child,
    );
  }
}

/// Bounce overscroll physics — source: pull 0.5 (ungli ka aadha),
/// max share 0.2, stretch 6%, wapas spring 380/0.55.
/// Flutter mein BouncingScrollPhysics wahi andaaz deta hai;
/// ye usi par halka resistance jodta hai.
class KadakBouncePhysics extends BouncingScrollPhysics {
  const KadakBouncePhysics({super.parent});

  @override
  KadakBouncePhysics applyTo(ScrollPhysics? ancestor) {
    return KadakBouncePhysics(parent: buildParent(ancestor));
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    // Kinare se aage kheenchne par aadha follow (PULL 0.5).
    final beyond =
        (position.pixels < position.minScrollExtent && offset > 0) ||
        (position.pixels > position.maxScrollExtent && offset < 0);
    return beyond ? offset * 0.5 : offset;
  }
}

/// Cover/icon glow: peeche usi rang ki soft roshni, blur 14,
/// alpha rangdar par 0x8C, halke par 0x5C (source).
class CoverGlow extends StatelessWidget {
  final Widget child;
  final Color color;
  final double borderRadius;

  const CoverGlow({
    super.key,
    required this.child,
    required this.color,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final luminance = color.computeLuminance();
    final alpha = luminance > 0.6 ? 0x5C / 255 : 0x8C / 255;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(borderRadius),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: alpha * 0.55),
                    blurRadius: 14,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Ambient glow dabba: diye rang ki roshni peeche phailti hai,
/// rang badalne par 1200ms cross-fade (source normal speed).
class AmbientGlowBox extends StatelessWidget {
  final Widget child;
  final Color color;

  const AmbientGlowBox({super.key, required this.child, required this.color});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -30,
          right: -30,
          top: -20,
          height: 420,
          child: IgnorePointer(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 1200),
              curve: KadakMotionFx.standard,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 1.1,
                  colors: [
                    color.withValues(alpha: 210 / 255 * 0.45),
                    color.withValues(alpha: 0.12),
                    color.withValues(alpha: 0),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Flip card: rotationY 0->90 (170ms), beech mein face badal,
/// 90->0 (320ms), camera perspective ke saath (source lyrics flip).
class FlipCard extends StatefulWidget {
  final Widget front;
  final Widget back;
  final bool showBack;

  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    required this.showBack,
  });

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late bool _showingBack;

  @override
  void initState() {
    super.initState();
    _showingBack = widget.showBack;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 490),
    );
  }

  @override
  void didUpdateWidget(FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showBack != widget.showBack) {
      if (fxReducedMotion(context)) {
        setState(() => _showingBack = widget.showBack);
        return;
      }
      _controller.forward(from: 0).whenComplete(() {
        if (mounted) _controller.value = 0;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        // 170ms pehla aadha, 320ms dusra aadha.
        final firstHalf = t < 170 / 490;
        final angle = firstHalf
            ? (t / (170 / 490)) * math.pi / 2
            : math.pi / 2 - ((t - 170 / 490) / (320 / 490)) * math.pi / 2;
        final showBackFace = firstHalf ? _showingBack : widget.showBack;
        if (!firstHalf && _showingBack != widget.showBack) {
          _showingBack = widget.showBack;
        }
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: showBackFace ? widget.back : widget.front,
        );
      },
    );
  }
}

/// Card FX decoration — 8 style, corner 26, hairline 1dp (source).
BoxDecoration cardFxDecoration(
  BuildContext context, {
  CardFxStyle? style,
  double borderRadius = 26,
}) {
  final tokens = context.tokens;
  final fx = KadakEffectsScope.of(context);
  final effective = style ?? fx.cardFxStyle;
  final isLight = tokens.premiumColorTheme.isLight;
  final ink = isLight ? Colors.black : Colors.white;
  final accent = fx.accentPalette.start;
  final accentEnd = fx.accentPalette.end;
  // Glass tint asal surface ke upar blend — padhna saaf rahe,
  // peeche ka rang halka jhalke.
  Color over(Color tint) => Color.alphaBlend(tint, tokens.surface);
  final radius = BorderRadius.circular(borderRadius);

  switch (effective) {
    case CardFxStyle.minimal:
      return BoxDecoration(
        borderRadius: radius,
        color: over(ink.withValues(alpha: 0x0C / 255)),
        border: Border.all(color: ink.withValues(alpha: 0x1F / 255)),
      );
    case CardFxStyle.cornerEmber:
      return BoxDecoration(
        borderRadius: radius,
        gradient: RadialGradient(
          center: Alignment.bottomRight,
          radius: 1.2,
          colors: [
            over(accent.withValues(alpha: 0x38 / 255)),
            over(accent.withValues(alpha: 0x14 / 255)),
            tokens.surface,
          ],
          stops: const [0.0, 0.45, 1.0],
        ),
        border: Border.all(color: accent.withValues(alpha: 0x40 / 255)),
      );
    case CardFxStyle.frostedGlass:
      return BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            over(accent.withValues(alpha: 0x47 / 255)),
            over(accentEnd.withValues(alpha: 0x24 / 255)),
            over(ink.withValues(alpha: 0x0F / 255)),
          ],
          stops: const [0.0, 0.4, 1.0],
        ),
        border: Border.all(color: ink.withValues(alpha: 0x1F / 255)),
      );
    case CardFxStyle.accentMist:
      return BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            over(accent.withValues(alpha: 0x1C / 255)),
            over(accent.withValues(alpha: 0x08 / 255)),
            over(ink.withValues(alpha: 0x06 / 255)),
          ],
        ),
        border: Border.all(color: ink.withValues(alpha: 0x12 / 255)),
      );
    case CardFxStyle.litRim:
      return BoxDecoration(
        borderRadius: radius,
        color: over(ink.withValues(alpha: 0x05 / 255)),
        border: Border(
          top: BorderSide(color: accent.withValues(alpha: 0xE6 / 255)),
          left: BorderSide(color: ink.withValues(alpha: 0x12 / 255)),
          right: BorderSide(color: ink.withValues(alpha: 0x12 / 255)),
          bottom: BorderSide(color: ink.withValues(alpha: 0x12 / 255)),
        ),
      );
    case CardFxStyle.dualLight:
      return BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [
            over(accentEnd.withValues(alpha: 0x38 / 255)),
            over(accent.withValues(alpha: 0x1C / 255)),
            over(ink.withValues(alpha: 0x09 / 255)),
            over(ink.withValues(alpha: 0x0F / 255)),
          ],
          stops: const [0.0, 0.35, 0.7, 1.0],
        ),
        border: Border.all(color: ink.withValues(alpha: 0x17 / 255)),
      );
    case CardFxStyle.plain:
      return BoxDecoration(
        borderRadius: radius,
        color: tokens.surface,
        border: Border.all(color: tokens.border),
      );
    case CardFxStyle.youGlass:
      return BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            over(accent.withValues(alpha: 0x0C / 255)),
            over(accentEnd.withValues(alpha: 0x03 / 255)),
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: 0x30 / 255)),
      );
  }
}
