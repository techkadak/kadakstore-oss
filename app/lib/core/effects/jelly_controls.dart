// Credit: MeeTube (yashoncode/meetube, GPLv3) ke UI effects ko
// Dart/Flutter mein port kiya gaya hai — Java code seedha copy-paste
// nahi chalta kyunki KadakStore Flutter hai, isliye wahi technique,
// spring numbers aur timing Dart mein utaare gaye hain. Lens
// refraction ka andaaz Kyant ke backdrop project (Apache-2.0) se
// prerit hai. KadakStore bhi open-source hai, licence ke saath.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/kadak_theme.dart';
import 'effects_config.dart';
import 'kadak_motion_fx.dart';
import 'liquid_glass.dart';

/// Jelly switch — source ke numbers: lens height 38, rest scale
/// 0.655, travel 22, jelly stretch max 14% tanh(speed/5), springs
/// snap .36/.72, drag .12/.92, press .26/.78, settle .36/.68,
/// jelly .30/.50. Knob pakadne par phool kar lens banta hai,
/// tez chalane par chauda-patla stretch hota hai.
class JellySwitch extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color? activeColor;

  const JellySwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  @override
  State<JellySwitch> createState() => _JellySwitchState();
}

class _JellySwitchState extends State<JellySwitch>
    with TickerProviderStateMixin {
  static const double _lensH = 38;
  static const double _restScale = 0.655;
  static const double _travel = 22;
  static const double _trackW = 52;
  static const double _trackH = 32;

  late final SpringValue _position;
  late final SpringValue _lift;
  late final SpringValue _color;
  late final SpringValue _stretch;
  bool _dragging = false;
  double _dragStartX = 0;
  double _dragStartValue = 0;

  @override
  void initState() {
    super.initState();
    final v = widget.value ? 1.0 : 0.0;
    _position = SpringValue(this, v);
    _lift = SpringValue(this, 0);
    _color = SpringValue(this, v);
    _stretch = SpringValue(this, 0);
    _position.animation.addListener(_feedJelly);
  }

  void _feedJelly() {
    // Speed track-length/sec mein: position 0..1 hai, travel 22dp.
    final speed = _position.velocity.abs();
    _stretch.animateTo(jellyStretch(speed), SpringSpec.jelly.description);
  }

  @override
  void didUpdateWidget(JellySwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_dragging) {
      final target = widget.value ? 1.0 : 0.0;
      if (fxReducedMotion(context)) {
        _position.jumpTo(target);
        _color.jumpTo(target);
      } else {
        _position.animateTo(target, SpringSpec.snap.description);
        _color.animateTo(target, SpringSpec.fade.description);
      }
    }
  }

  @override
  void dispose() {
    _position.animation.removeListener(_feedJelly);
    _position.dispose();
    _lift.dispose();
    _color.dispose();
    _stretch.dispose();
    super.dispose();
  }

  void _toggle() {
    if (widget.onChanged == null) return;
    HapticFeedback.selectionClick();
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fx = KadakEffectsScope.of(context);
    final active = widget.activeColor ?? fx.accentPalette.start;
    final enabled = widget.onChanged != null;

    if (!fx.jellyControls || fxReducedMotion(context)) {
      return Switch(
        value: widget.value,
        onChanged: widget.onChanged,
        activeThumbColor: active,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? _toggle : null,
      onHorizontalDragStart: enabled
          ? (details) {
              _dragging = true;
              _dragStartX = details.localPosition.dx;
              _dragStartValue = _position.value;
              _lift.animateTo(1, SpringSpec.press.description);
            }
          : null,
      onHorizontalDragUpdate: enabled
          ? (details) {
              final dx = details.localPosition.dx - _dragStartX;
              final next = (_dragStartValue + dx / _travel).clamp(-0.15, 1.15);
              _position.animateTo(next, SpringSpec.drag.description);
              _color.animateTo(
                next.clamp(0.0, 1.0),
                SpringSpec.fade.description,
              );
            }
          : null,
      onHorizontalDragEnd: enabled
          ? (_) {
              _dragging = false;
              _lift.animateTo(0, SpringSpec.settle.description);
              final target = _position.value > 0.5;
              if (target != widget.value) {
                HapticFeedback.selectionClick();
                widget.onChanged!(target);
              } else {
                final rest = widget.value ? 1.0 : 0.0;
                _position.animateTo(rest, SpringSpec.snap.description);
                _color.animateTo(rest, SpringSpec.fade.description);
              }
            }
          : null,
      onTapDown: enabled
          ? (_) => _lift.animateTo(1, SpringSpec.press.description)
          : null,
      onTapUp: enabled
          ? (_) => _lift.animateTo(0, SpringSpec.settle.description)
          : null,
      onTapCancel: enabled
          ? () => _lift.animateTo(0, SpringSpec.settle.description)
          : null,
      child: SizedBox(
        width: _trackW + 16,
        height: 52,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _position.animation,
            _lift.animation,
            _color.animation,
            _stretch.animation,
          ]),
          builder: (context, _) {
            final pos = _position.value.clamp(-0.2, 1.2);
            final lift = _lift.value.clamp(0.0, 1.2);
            final stretch = _stretch.value.clamp(0.0, 0.14);
            final scale = _restScale + (1 - _restScale) * lift;
            final knobW = _lensH * scale * (1 + stretch);
            final knobH = _lensH * scale * (1 - stretch * 0.5);
            final trackColor = Color.lerp(
              tokens.surfaceAlt,
              active,
              _color.value.clamp(0.0, 1.0),
            )!;
            final centreX = 8 + _trackW / 2 + (pos - 0.5) * _travel;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 8,
                  top: (52 - _trackH) / 2,
                  width: _trackW,
                  height: _trackH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: tokens.border, width: 1),
                    ),
                  ),
                ),
                Positioned(
                  left: centreX - knobW / 2,
                  top: 26 - knobH / 2,
                  width: knobW,
                  height: knobH,
                  child: LiquidGlass(
                    borderRadius: 999,
                    blurSigma: 12,
                    tint: Colors.white.withValues(alpha: 0.18 + 0.2 * lift),
                    showDispersion: lift > 0.3,
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Jelly slider — wahi lens knob, drag par stretch, chhodne par
/// settle spring.
class JellySlider extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final ValueChanged<double>? onChanged;
  final int? divisions;

  const JellySlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
  });

  @override
  State<JellySlider> createState() => _JellySliderState();
}

class _JellySliderState extends State<JellySlider>
    with TickerProviderStateMixin {
  late final SpringValue _pos;
  late final SpringValue _lift;
  late final SpringValue _stretch;
  bool _dragging = false;

  double get _fraction =>
      ((widget.value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _pos = SpringValue(this, _fraction);
    _lift = SpringValue(this, 0);
    _stretch = SpringValue(this, 0);
    _pos.animation.addListener(_feedJelly);
  }

  void _feedJelly() {
    _stretch.animateTo(
      jellyStretch(_pos.velocity.abs()),
      SpringSpec.jelly.description,
    );
  }

  @override
  void didUpdateWidget(JellySlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && (oldWidget.value - widget.value).abs() > 0.0001) {
      _pos.animateTo(_fraction, SpringSpec.snap.description);
    }
  }

  @override
  void dispose() {
    _pos.animation.removeListener(_feedJelly);
    _pos.dispose();
    _lift.dispose();
    _stretch.dispose();
    super.dispose();
  }

  void _update(double dx, double width) {
    var fraction = (dx / width).clamp(0.0, 1.0);
    if (widget.divisions != null && widget.divisions! > 0) {
      fraction = (fraction * widget.divisions!).round() / widget.divisions!;
    }
    _pos.animateTo(fraction, SpringSpec.drag.description);
    widget.onChanged?.call(widget.min + fraction * (widget.max - widget.min));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fx = KadakEffectsScope.of(context);
    if (!fx.jellyControls || fxReducedMotion(context)) {
      return Slider(
        value: widget.value.clamp(widget.min, widget.max),
        min: widget.min,
        max: widget.max,
        divisions: widget.divisions,
        onChanged: widget.onChanged,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) {
            _dragging = true;
            _lift.animateTo(1, SpringSpec.press.description);
            _update(d.localPosition.dx, width);
          },
          onHorizontalDragUpdate: (d) => _update(d.localPosition.dx, width),
          onHorizontalDragEnd: (_) {
            _dragging = false;
            _lift.animateTo(0, SpringSpec.settle.description);
            _pos.animateTo(_fraction, SpringSpec.snap.description);
          },
          onTapDown: (d) {
            _lift.animateTo(1, SpringSpec.press.description);
            _update(d.localPosition.dx, width);
          },
          onTapUp: (_) => _lift.animateTo(0, SpringSpec.settle.description),
          child: SizedBox(
            height: 52,
            child: AnimatedBuilder(
              animation: Listenable.merge([
                _pos.animation,
                _lift.animation,
                _stretch.animation,
              ]),
              builder: (context, _) {
                final fraction = _pos.value.clamp(0.0, 1.0);
                final lift = _lift.value.clamp(0.0, 1.2);
                final stretch = _stretch.value.clamp(0.0, 0.14);
                final scale = 0.655 + (1 - 0.655) * lift;
                final knobW = 38 * scale * (1 + stretch);
                final knobH = 38 * scale * (1 - stretch * 0.5);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 23,
                      height: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: tokens.surfaceAlt,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      width: width * fraction,
                      top: 23,
                      height: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              fx.accentPalette.start,
                              fx.accentPalette.end,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    Positioned(
                      left: width * fraction - knobW / 2,
                      top: 26 - knobH / 2,
                      width: knobW,
                      height: knobH,
                      child: LiquidGlass(
                        borderRadius: 999,
                        blurSigma: 12,
                        tint: Colors.white.withValues(alpha: 0.18 + 0.2 * lift),
                        showDispersion: lift > 0.3,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// Jelly chip track — pill ke aage wala kinara tez spring (.11/.55)
/// overshoot karta hai, peeche wala dheere (.22/.68) peeche aata
/// hai; poora track lean + bounce (.42/.42) karta hai.
class JellyChipTrack extends StatefulWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const JellyChipTrack({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  State<JellyChipTrack> createState() => _JellyChipTrackState();
}

class _JellyChipTrackState extends State<JellyChipTrack>
    with TickerProviderStateMixin {
  final List<GlobalKey> _keys = [];
  late final SpringValue _left;
  late final SpringValue _right;
  late final SpringValue _lean;
  bool _placed = false;

  @override
  void initState() {
    super.initState();
    _left = SpringValue(this, 0);
    _right = SpringValue(this, 0);
    _lean = SpringValue(this, 0);
    WidgetsBinding.instance.addPostFrameCallback((_) => _place(jump: true));
  }

  @override
  void didUpdateWidget(JellyChipTrack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.labels.length != widget.labels.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _place());
    }
  }

  void _place({bool jump = false}) {
    if (!mounted || widget.labels.isEmpty) return;
    final index = widget.selectedIndex.clamp(0, widget.labels.length - 1);
    if (index >= _keys.length) return;
    final chipContext = _keys[index].currentContext;
    final trackBox = context.findRenderObject() as RenderBox?;
    final chipBox = chipContext?.findRenderObject() as RenderBox?;
    if (trackBox == null || chipBox == null || !chipBox.hasSize) return;
    final offset = chipBox.localToGlobal(Offset.zero, ancestor: trackBox);
    final left = offset.dx;
    final right = offset.dx + chipBox.size.width;
    if (jump || !_placed || fxReducedMotion(context)) {
      _left.jumpTo(left);
      _right.jumpTo(right);
      _placed = true;
      if (mounted) setState(() {});
      return;
    }
    _placed = true;
    final movingRight = left > _left.value;
    // Aage wala kinara tez, peeche wala dheere — pill kheenchta hai.
    _left.animateTo(
      left,
      (movingRight ? SpringSpec.chipTrail : SpringSpec.chipLead).description,
    );
    _right.animateTo(
      right,
      (movingRight ? SpringSpec.chipLead : SpringSpec.chipTrail).description,
    );
    _lean.jumpTo(movingRight ? 1 : -1);
    _lean.animateTo(0, SpringSpec.chipBounce.description);
  }

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    _lean.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fx = KadakEffectsScope.of(context);
    while (_keys.length < widget.labels.length) {
      _keys.add(GlobalKey());
    }

    if (!fx.jellyControls) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < widget.labels.length; i++)
            ChoiceChip(
              label: Text(widget.labels[i]),
              selected: i == widget.selectedIndex,
              onSelected: (_) => widget.onSelected(i),
            ),
        ],
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _left.animation,
          _right.animation,
          _lean.animation,
        ]),
        builder: (context, _) {
          final lean = _lean.value.clamp(-1.0, 1.0);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(0, 1, lean * 0.03)
              ..scaleByDouble(1 + lean.abs() * 0.01, 1, 1, 1),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (_placed)
                  Positioned(
                    left: math.min(_left.value, _right.value),
                    width: (_right.value - _left.value).abs(),
                    top: 0,
                    bottom: 0,
                    child: LiquidGlass(
                      borderRadius: 999,
                      blurSigma: 12,
                      tint: Colors.white.withValues(alpha: 0.92),
                      showDispersion: false,
                      child: const SizedBox.expand(),
                    ),
                  ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < widget.labels.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          right: i == widget.labels.length - 1 ? 0 : 4,
                        ),
                        child: GestureDetector(
                          key: _keys[i],
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            widget.onSelected(i);
                          },
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            child: Text(
                              widget.labels[i],
                              style: TextStyle(
                                fontWeight: i == widget.selectedIndex
                                    ? FontWeight.w900
                                    : FontWeight.w700,
                                color: i == widget.selectedIndex
                                    ? Colors.black
                                    : tokens.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
