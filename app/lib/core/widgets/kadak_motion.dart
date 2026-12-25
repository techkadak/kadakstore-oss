import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../animations/kadak_motion_tokens.dart';

/// Spring-physics press feedback: scale down on press, bounce back on release.
class SpringPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  const SpringPress({super.key, required this.child, this.onTap, this.pressedScale = 0.96});

  @override
  State<SpringPress> createState() => _SpringPressState();
}

class _SpringPressState extends State<SpringPress> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    final reduced = KadakMotion.isReducedMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down && !reduced ? widget.pressedScale : 1.0,
        duration: Duration(milliseconds: reduced ? 0 : (_down ? 110 : 420)),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

/// Kinetic text: letters slide/fade in one by one.
class KineticText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  const KineticText(this.text, {super.key, this.style, this.textAlign = TextAlign.start});

  @override
  State<KineticText> createState() => _KineticTextState();
}

class _KineticTextState extends State<KineticText> with SingleTickerProviderStateMixin {
  AnimationController? _cInstance;
  AnimationController get _c => _cInstance ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();

  @override
  void dispose() {
    _cInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (KadakMotion.isReducedMotion(context)) {
      return Text(widget.text, style: widget.style, textAlign: widget.textAlign);
    }
    final chars = widget.text.characters.toList();
    return Semantics(
      label: widget.text,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Wrap(
          alignment: widget.textAlign == TextAlign.center ? WrapAlignment.center : WrapAlignment.start,
          children: [
            for (var i = 0; i < chars.length; i++)
              Builder(builder: (context) {
                final start = chars.length <= 1 ? 0.0 : i / chars.length * 0.6;
                final t = Curves.easeOutBack.transform(
                    ((_c.value - start) / 0.4).clamp(0.0, 1.0));
                return Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, (1 - t) * 18),
                    child: Text(chars[i] == ' ' ? ' ' : chars[i], style: widget.style),
                  ),
                );
              }),
          ],
        );
      },
        ),
      ),
    );
  }
}

/// Swipeable card deck: top card drags away, cards behind scale up.
/// Auto-advances on a timer when [autoAdvance] is set; pauses while the
/// user touches/drags and resumes after [resumeDelay]. Reduced-motion
/// disables auto-advance and drag animation smoothing.
class KadakCardDeck extends StatefulWidget {
  final int itemCount;
  final double height;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final void Function(int index)? onTapIndex;
  final void Function(int index)? onIndexChanged;
  final Duration? autoAdvance;
  final Duration resumeDelay;
  const KadakCardDeck({
    super.key,
    required this.itemCount,
    required this.height,
    required this.itemBuilder,
    this.onTapIndex,
    this.onIndexChanged,
    this.autoAdvance = const Duration(seconds: 4),
    this.resumeDelay = const Duration(seconds: 6),
  });

  @override
  State<KadakCardDeck> createState() => _KadakCardDeckState();
}

class _KadakCardDeckState extends State<KadakCardDeck> with SingleTickerProviderStateMixin {
  int _index = 0;
  double _drag = 0;
  bool _touching = false;
  Timer? _timer;
  Timer? _resumeTimer;
  AnimationController? _flyInstance;
  AnimationController get _fly => _flyInstance ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  double _flyFrom = 0;
  int _flyDir = 1;

  @override
  void initState() {
    super.initState();
    _scheduleAuto();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _resumeTimer?.cancel();
    _flyInstance?.dispose();
    super.dispose();
  }

  bool get _reduced => KadakMotion.isReducedMotion(context);

  void _scheduleAuto() {
    _timer?.cancel();
    final interval = widget.autoAdvance;
    if (interval == null || widget.itemCount < 2) return;
    _timer = Timer.periodic(interval, (_) {
      if (!mounted || _touching || _fly.isAnimating) return;
      if (_reduced) return;
      if (!TickerMode.valuesOf(context).enabled) return;
      _advance(1);
    });
  }

  void _pauseAuto() {
    _touching = true;
    _resumeTimer?.cancel();
  }

  void _resumeAutoLater() {
    _touching = false;
    _resumeTimer?.cancel();
    _resumeTimer = Timer(widget.resumeDelay, () {
      if (mounted) _scheduleAuto();
    });
    _timer?.cancel();
  }

  void _advance(int dir) {
    if (widget.itemCount < 2) return;
    _flyDir = dir;
    _flyFrom = _drag;
    if (_reduced) {
      setState(() {
        _index = (_index + dir) % widget.itemCount;
        if (_index < 0) _index += widget.itemCount;
        _drag = 0;
      });
      widget.onIndexChanged?.call(_index);
      return;
    }
    _fly.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() {
        _index = (_index + dir) % widget.itemCount;
        if (_index < 0) _index += widget.itemCount;
        _drag = 0;
      });
      _fly.reset();
      widget.onIndexChanged?.call(_index);
      HapticFeedback.selectionClick();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.itemCount == 0) return const SizedBox.shrink();
    final width = MediaQuery.sizeOf(context).width;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: widget.height,
          child: AnimatedBuilder(
            animation: _fly,
            builder: (context, _) {
              final flyT = Curves.easeInCubic.transform(_fly.value);
              final topOffset = _fly.isAnimating
                  ? _flyFrom + _flyDir * flyT * width * 1.1
                  : _drag;
              final progress = (topOffset.abs() / (width * 0.6)).clamp(0.0, 1.0);
              final cards = <Widget>[];
              // Behind cards (max 2), scale up as top card leaves.
              for (var depth = 2; depth >= 1; depth--) {
                if (widget.itemCount <= depth) continue;
                final idx = (_index + depth) % widget.itemCount;
                final baseScale = 1.0 - depth * 0.06;
                final scale = baseScale + progress * 0.06;
                cards.add(Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(0, depth * 12 * (1 - progress)),
                    child: Transform.scale(
                      scale: scale,
                      child: IgnorePointer(child: widget.itemBuilder(context, idx)),
                    ),
                  ),
                ));
              }
              cards.add(Positioned.fill(
                child: Transform.translate(
                  offset: Offset(topOffset, 0),
                  child: Transform.rotate(
                    angle: (topOffset / width) * 0.12,
                    child: GestureDetector(
                      onTap: () => widget.onTapIndex?.call(_index),
                      onHorizontalDragStart: (_) => _pauseAuto(),
                      onHorizontalDragUpdate: (d) =>
                          setState(() => _drag += d.delta.dx),
                      onHorizontalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (_drag.abs() > 90 || v.abs() > 700) {
                          _advance(_drag != 0 ? _drag.sign.toInt() : v.sign.toInt());
                        } else {
                          setState(() => _drag = 0);
                        }
                        _resumeAutoLater();
                      },
                      onHorizontalDragCancel: () {
                        setState(() => _drag = 0);
                        _resumeAutoLater();
                      },
                      child: widget.itemBuilder(context, _index),
                    ),
                  ),
                ),
              ));
              return Stack(clipBehavior: Clip.none, children: cards);
            },
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous card',
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () {
                _pauseAuto();
                _advance(-1);
                _resumeAutoLater();
              },
            ),
            for (var i = 0; i < math.min(widget.itemCount, 10); i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: i == _index ? 1 : 0.3),
                ),
              ),
            IconButton(
              tooltip: 'Next card',
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: () {
                _pauseAuto();
                _advance(1);
                _resumeAutoLater();
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Stacked cards that expand on tap (notifications/downloads style).
class KadakStackedCards extends StatefulWidget {
  final List<Widget> children;
  final double collapsedPeek;
  const KadakStackedCards({super.key, required this.children, this.collapsedPeek = 14});

  @override
  State<KadakStackedCards> createState() => _KadakStackedCardsState();
}

class _KadakStackedCardsState extends State<KadakStackedCards> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    if (widget.children.isEmpty) return const SizedBox.shrink();
    if (widget.children.length == 1) return widget.children.first;
    final reduced = KadakMotion.isReducedMotion(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          AnimatedContainer(
            duration: Duration(milliseconds: reduced ? 0 : 380),
            curve: Curves.easeOutBack,
            margin: EdgeInsets.only(
              top: i == 0 ? 0 : (_expanded ? 10 : 0),
              left: _expanded ? 0 : i * 6.0,
              right: _expanded ? 0 : i * 6.0,
            ),
            transform: Matrix4.translationValues(
                0, _expanded ? 0 : -i * (widget.collapsedPeek * 0.0), 0),
            child: i == 0 && !_expanded
                ? GestureDetector(
                    onTap: () => setState(() => _expanded = true),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: -widget.collapsedPeek,
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                        widget.children.first,
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text('+${widget.children.length - 1} aur'),
                          ),
                        ),
                      ],
                    ),
                  )
                : widget.children[i],
          ),
        if (_expanded)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => _expanded = false),
              icon: const Icon(Icons.unfold_less_rounded),
              label: const Text('Stack karo'),
            ),
          ),
      ],
    );
  }
}

/// Swipe-to-dismiss wrapper with spring return when not dismissed.
class KadakSwipeDismiss extends StatelessWidget {
  final Key dismissKey;
  final Widget child;
  final VoidCallback onDismissed;
  final String label;
  const KadakSwipeDismiss({
    super.key,
    required this.dismissKey,
    required this.child,
    required this.onDismissed,
    this.label = 'Hataya gaya',
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: dismissKey,
      direction: DismissDirection.horizontal,
      resizeDuration: const Duration(milliseconds: 320),
      movementDuration: const Duration(milliseconds: 260),
      background: _bg(context, Alignment.centerLeft),
      secondaryBackground: _bg(context, Alignment.centerRight),
      onDismissed: (_) {
        HapticFeedback.mediumImpact();
        onDismissed();
      },
      child: child,
    );
  }

  Widget _bg(BuildContext context, Alignment alignment) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.delete_sweep_rounded),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
