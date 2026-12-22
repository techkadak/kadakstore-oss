// Credit: MeeTube (yashoncode/meetube, GPLv3) ke UI effects ko
// Dart/Flutter mein port kiya gaya hai — Java code seedha copy-paste
// nahi chalta kyunki KadakStore Flutter hai, isliye wahi technique,
// spring numbers aur timing Dart mein utaare gaye hain. Lens
// refraction ka andaaz Kyant ke backdrop project (Apache-2.0) se
// prerit hai. KadakStore bhi open-source hai, licence ke saath.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import 'effects_config.dart';
import 'kadak_motion_fx.dart';
import 'liquid_glass.dart';

/// Nav lens — tab badalne par pill phool kar bada lens banta hai,
/// spring (stiffness 1000, damping 0.82) se dusre tab tak glide
/// karta hai, speed par 26% tak stretch (teesra hissa flatter),
/// landing par halka overshoot. Grow 90ms, settle 140ms, lens tab
/// se 12dp chauda aur 6dp uncha (source ke number).
class NavLensPill extends StatefulWidget {
  final int index;
  final double slotWidth;
  final double barHeight;
  final double topRoom;

  const NavLensPill({
    super.key,
    required this.index,
    required this.slotWidth,
    required this.barHeight,
    this.topRoom = 0,
  });

  @override
  State<NavLensPill> createState() => _NavLensPillState();
}

class _NavLensPillState extends State<NavLensPill>
    with TickerProviderStateMixin {
  late final SpringValue _centre;
  late final AnimationController _grow;
  late final AnimationController _delay;

  double get _targetCentre =>
      widget.slotWidth * widget.index + widget.slotWidth / 2;

  @override
  void initState() {
    super.initState();
    _centre = SpringValue(this, _targetCentre);
    _grow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 140),
    );
    _delay = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16),
    );
  }

  @override
  void didUpdateWidget(NavLensPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index ||
        oldWidget.slotWidth != widget.slotWidth) {
      if (fxReducedMotion(context)) {
        _centre.jumpTo(_targetCentre);
        return;
      }
      // Lens pehle 16ms jagah par phoole, phir glide kare.
      _grow.forward(from: 0);
      _delay.forward(from: 0).whenComplete(() {
        if (!mounted) return;
        _centre.animateTo(_targetCentre, SpringSpec.navGlide);
        _grow.reverse();
      });
    }
  }

  @override
  void dispose() {
    _centre.dispose();
    _grow.dispose();
    _delay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fx = KadakEffectsScope.of(context);
    final dropletWidth = math.min(widget.slotWidth - 8, 84.0);
    return AnimatedBuilder(
      animation: Listenable.merge([_centre.animation, _grow]),
      builder: (context, _) {
        // Speed se stretch: 26% tak chauda, teesra hissa flatter.
        final speed = _centre.velocity.abs();
        final stretch = fx.navLens
            ? 0.26 * (speed / (speed + 900)).clamp(0.0, 1.0)
            : 0.0;
        final grow = _grow.value;
        final width = (dropletWidth + 12 * grow) * (1 + stretch);
        final height = (widget.barHeight - 12 + 6 * grow) * (1 - stretch / 3);
        return Positioned(
          left: _centre.value - width / 2,
          top: widget.topRoom + (widget.barHeight - height) / 2,
          width: width,
          height: height,
          child: LiquidGlass(
            borderRadius: 999,
            blurSigma: 12,
            tint: tokens.primary.withValues(alpha: 0.16),
            showDispersion: grow > 0.2 || stretch > 0.05,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: fx.accentPalette.start.withValues(alpha: 0.45),
                  width: 1.1,
                ),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        );
      },
    );
  }
}

/// Nav bar jiggle: tab badalne par poora bar halka lean + wobble
/// (700ms, lean 6dp; jelly stretch 3%, squash 2%, lean 4dp, 550ms).
class NavJiggle extends StatefulWidget {
  final int trigger;
  final Widget child;

  const NavJiggle({super.key, required this.trigger, required this.child});

  @override
  State<NavJiggle> createState() => _NavJiggleState();
}

class _NavJiggleState extends State<NavJiggle>
    with SingleTickerProviderStateMixin {
  late final SpringValue _wobble;

  @override
  void initState() {
    super.initState();
    _wobble = SpringValue(this, 0);
  }

  @override
  void didUpdateWidget(NavJiggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger && !fxReducedMotion(context)) {
      _wobble.jumpTo(widget.trigger > oldWidget.trigger ? 1 : -1);
      _wobble.animateTo(0, SpringSpec.stretch);
    }
  }

  @override
  void dispose() {
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _wobble.animation,
      builder: (context, child) {
        final w = _wobble.value.clamp(-1.2, 1.2);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translateByDouble(w * 4, 0, 0, 1)
            ..scaleByDouble(1 + w.abs() * 0.03, 1 - w.abs() * 0.02, 1, 1),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
