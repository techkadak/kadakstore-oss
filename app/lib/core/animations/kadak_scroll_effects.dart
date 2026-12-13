// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/kadak_theme.dart';
import 'kadak_motion_tokens.dart';

/// Staggered entrance reveal for cards & sections.
class KadakScrollReveal extends StatefulWidget {
  final Widget child;
  final int index;
  final double slideOffsetY;
  final double beginScale;

  const KadakScrollReveal({
    super.key,
    required this.child,
    this.index = 0,
    this.slideOffsetY = 18.0,
    this.beginScale = 0.96,
  });

  @override
  State<KadakScrollReveal> createState() => _KadakScrollRevealState();
}

class _KadakScrollRevealState extends State<KadakScrollReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _curved;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _curved = CurvedAnimation(parent: _ctrl, curve: KadakMotion.springSnappy);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (KadakMotion.isReducedMotion(context)) {
      _ctrl.value = 1.0;
      return;
    }
    final delayMs = (widget.index.clamp(0, 8)) * 38;
    if (delayMs == 0) {
      _ctrl.forward();
    } else {
      Future.delayed(Duration(milliseconds: delayMs), () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (KadakMotion.isReducedMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, child) {
        final t = _curved.value;
        final scale = widget.beginScale + (1.0 - widget.beginScale) * t;
        final dy = (1.0 - t) * widget.slideOffsetY;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// 3D Perspective Cylindrical Scroll Item inspired by Video 3 (MOVO).
/// Tilts cards entering/leaving the top and bottom of the viewport with
/// subtle 3D rotateX perspective while keeping the focused item upright.
class KadakPerspectiveRollItem extends StatefulWidget {
  final Widget child;
  final double maxTiltRadians;
  final double minScale;

  const KadakPerspectiveRollItem({
    super.key,
    required this.child,
    this.maxTiltRadians = 0.22,
    this.minScale = 0.93,
  });

  @override
  State<KadakPerspectiveRollItem> createState() =>
      _KadakPerspectiveRollItemState();
}

class _KadakPerspectiveRollItemState extends State<KadakPerspectiveRollItem> {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
  }

  @override
  Widget build(BuildContext context) {
    final pos = _position;
    if (pos == null || KadakMotion.isReducedMotion(context)) {
      return widget.child;
    }
    final intensity = context.tokens.animationIntensity.scale;

    return AnimatedBuilder(
      animation: pos,
      builder: (context, child) {
        final renderObj = context.findRenderObject();
        if (renderObj is! RenderBox || !renderObj.hasSize || !renderObj.attached) {
          return child!;
        }
        final vpHeight = pos.viewportDimension;
        if (vpHeight <= 0) return child!;

        final topLeft = renderObj.localToGlobal(Offset.zero);
        final itemCenterY = topLeft.dy + renderObj.size.height * 0.5;
        final vpCenterY = vpHeight * 0.55;
        final norm = ((itemCenterY - vpCenterY) / (vpHeight * 0.65)).clamp(-1.0, 1.0);
        final absNorm = norm.abs();

        // Only apply subtle 3D tilt near viewport edges
        final tilt = norm * widget.maxTiltRadians * intensity;
        final scale = 1.0 - (absNorm * (1.0 - widget.minScale) * intensity);
        final opacity = (1.0 - absNorm * 0.18 * intensity).clamp(0.75, 1.0);

        return Opacity(
          opacity: opacity,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, KadakMotion.perspectiveDepth)
              ..rotateX(tilt)
              ..scaleByDouble(scale, scale, 1.0, 1.0),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Layered tilted deck scroll item inspired by Video 5 (Pitch Deck Template).
/// Adds subtle alternating tilt & scale depth as items glide through scroll.
class KadakDeckOverlapItem extends StatefulWidget {
  final Widget child;
  final int index;

  const KadakDeckOverlapItem({
    super.key,
    required this.child,
    required this.index,
  });

  @override
  State<KadakDeckOverlapItem> createState() => _KadakDeckOverlapItemState();
}

class _KadakDeckOverlapItemState extends State<KadakDeckOverlapItem> {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
  }

  @override
  Widget build(BuildContext context) {
    final pos = _position;
    if (pos == null || KadakMotion.isReducedMotion(context)) {
      return widget.child;
    }
    final intensity = context.tokens.animationIntensity.scale;
    final dir = widget.index.isEven ? 1.0 : -1.0;

    return AnimatedBuilder(
      animation: pos,
      builder: (context, child) {
        final renderObj = context.findRenderObject();
        if (renderObj is! RenderBox || !renderObj.hasSize || !renderObj.attached) {
          return child!;
        }
        final vpHeight = pos.viewportDimension;
        if (vpHeight <= 0) return child!;
        final topLeft = renderObj.localToGlobal(Offset.zero);
        final centerY = topLeft.dy + renderObj.size.height * 0.5;
        final norm = ((centerY - vpHeight * 0.52) / (vpHeight * 0.7)).clamp(-1.0, 1.0);
        final absNorm = norm.abs();

        final angleZ = norm * 0.032 * dir * intensity;
        final scale = 1.0 - (absNorm * 0.055 * intensity);

        return Transform.rotate(
          angle: angleZ,
          child: Transform.scale(
            scale: scale,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Horizontal 3D Stamp Carousel inspired by Video 4 (Pinterest Stamp Cards)
/// & Image 1 (Discover Carousel). Active center card stands upright & prominent,
/// while adjacent cards tilt outward and scale down smoothly.
class KadakCarousel3D extends StatefulWidget {
  final int itemCount;
  final Widget Function(BuildContext context, int index, bool isFocused) itemBuilder;
  final double height;
  final double viewportFraction;
  final ValueChanged<int>? onPageChanged;

  const KadakCarousel3D({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.height = 230,
    this.viewportFraction = 0.78,
    this.onPageChanged,
  });

  @override
  State<KadakCarousel3D> createState() => _KadakCarousel3DState();
}

class _KadakCarousel3DState extends State<KadakCarousel3D> {
  late final PageController _ctrl;
  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = PageController(viewportFraction: widget.viewportFraction);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = KadakMotion.isReducedMotion(context);
    final intensity = context.tokens.animationIntensity.scale;

    return SizedBox(
      height: widget.height,
      child: PageView.builder(
        controller: _ctrl,
        physics: const BouncingScrollPhysics(),
        itemCount: widget.itemCount,
        onPageChanged: (idx) {
          setState(() => _focusedIndex = idx);
          widget.onPageChanged?.call(idx);
        },
        itemBuilder: (context, index) {
          if (reduced) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: widget.itemBuilder(context, index, index == _focusedIndex),
            );
          }

          return AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final page = _ctrl.hasClients && _ctrl.position.haveDimensions
                  ? (_ctrl.page ?? _focusedIndex.toDouble())
                  : _focusedIndex.toDouble();
              final delta = (index - page).clamp(-1.5, 1.5);
              final absDelta = delta.abs();

              final scale = (1.0 - absDelta * 0.10 * intensity).clamp(0.84, 1.0);
              final tiltZ = delta * 0.055 * intensity;
              final rotateY = delta * 0.16 * intensity;
              final dy = absDelta * 8.0 * intensity;
              final opacity = (1.0 - absDelta * 0.22 * intensity).clamp(0.65, 1.0);

              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.translate(
                      offset: Offset(0, dy),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, KadakMotion.perspectiveDepth)
                          ..rotateY(rotateY)
                          ..rotateZ(tiltZ)
                          ..scaleByDouble(scale, scale, 1.0, 1.0),
                        child: widget.itemBuilder(
                          context,
                          index,
                          absDelta < 0.35,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// Floating Smart Grid vs List toggle pill inspired by Video 2 (Lamlam Smart Grid).
class KadakSmartGridToggle extends StatelessWidget {
  final bool isGrid;
  final ValueChanged<bool> onChanged;

  const KadakSmartGridToggle({
    super.key,
    required this.isGrid,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.border, width: tokens.borderThickness),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PillBtn(
            icon: Icons.view_agenda_rounded,
            selected: !isGrid,
            tooltip: 'Deck List View',
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(false);
            },
          ),
          _PillBtn(
            icon: Icons.grid_view_rounded,
            selected: isGrid,
            tooltip: 'Smart Grid View',
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(true);
            },
          ),
        ],
      ),
    );
  }
}

class _PillBtn extends StatelessWidget {
  final IconData icon;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;

  const _PillBtn({
    required this.icon,
    required this.selected,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: KadakMotion.duration(context, KadakMotion.msFast),
          curve: KadakMotion.springOut,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? tokens.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(
            icon,
            size: 16,
            color: selected
                ? (tokens.primary.computeLuminance() > 0.55
                    ? Colors.black
                    : Colors.white)
                : tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}


