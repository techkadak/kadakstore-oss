// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../responsive/kadak_performance_mode.dart';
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
    // Phase 8: Maximum Performance par reveal bhi seedha static.
    if (KadakMotion.isReducedMotion(context) ||
        !KadakPerformance.of(context).allowDecorativeAnimation) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, child) {
        final t = _curved.value;
        // Settled: hand back the bare child so no Opacity/Transform
        // layers stay alive for every card while scrolling.
        if (t >= 1.0) return child!;
        final scale = widget.beginScale + (1.0 - widget.beginScale) * t;
        final dy = (1.0 - t) * widget.slideOffsetY;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..translateByDouble(0.0, dy, 0.0, 1.0)
              ..scaleByDouble(scale, scale, 1.0, 1.0),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Caches an item's offset inside the scroll content so scroll-driven
/// effects do not call `localToGlobal` (a full ancestor-matrix walk) for
/// every item on every scroll frame. The cache is measured once, then
/// per-frame position is pure arithmetic: `contentTop - pixels`.
/// Invalidated when dependencies change (rotation/theme), when the item
/// height or viewport size changes, and when scrolling goes idle (so
/// content shifting above the item is re-measured on the next scroll).
mixin _CachedScrollGeometry<T extends StatefulWidget> on State<T> {
  double? _contentTop;
  double _cachedHeight = -1;
  double _cachedViewport = -1;
  ScrollPosition? _listenedPosition;

  void _invalidateGeometry() => _contentTop = null;

  void _watchScrollIdle(ScrollPosition? pos) {
    if (identical(pos, _listenedPosition)) return;
    _listenedPosition?.isScrollingNotifier.removeListener(_onScrollIdleChanged);
    _listenedPosition = pos;
    pos?.isScrollingNotifier.addListener(_onScrollIdleChanged);
    _invalidateGeometry();
  }

  void _onScrollIdleChanged() {
    if (_listenedPosition?.isScrollingNotifier.value == false) {
      _invalidateGeometry();
    }
  }

  @override
  void dispose() {
    _listenedPosition?.isScrollingNotifier.removeListener(_onScrollIdleChanged);
    super.dispose();
  }

  /// Normalized -1..1 position of the item centre in the viewport, or
  /// null when geometry is not measurable yet (pre-layout / detached).
  double? scrollNorm(
    ScrollPosition pos, {
    required double centerFactor,
    required double rangeFactor,
  }) {
    final vpHeight = pos.viewportDimension;
    if (vpHeight <= 0) return null;
    final renderObj = context.findRenderObject();
    if (renderObj is! RenderBox || !renderObj.hasSize || !renderObj.attached) {
      return null;
    }
    if (_contentTop == null ||
        _cachedHeight != renderObj.size.height ||
        _cachedViewport != vpHeight) {
      // One matrix walk per (re)measure, not per frame. Measure the
      // item top relative to the viewport's render object, then store
      // its offset inside the scroll content (relativeTop + pixels).
      final viewportObj = pos.context.storageContext.findRenderObject();
      if (viewportObj is! RenderBox || !viewportObj.attached) return null;
      final relativeTop = renderObj
          .localToGlobal(Offset.zero, ancestor: viewportObj)
          .dy;
      _contentTop = relativeTop + pos.pixels;
      _cachedHeight = renderObj.size.height;
      _cachedViewport = vpHeight;
    }
    final itemTopInViewport = _contentTop! - pos.pixels;
    final itemCenterY = itemTopInViewport + _cachedHeight * 0.5;
    return ((itemCenterY - vpHeight * centerFactor) / (vpHeight * rangeFactor))
        .clamp(-1.0, 1.0);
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

class _KadakPerspectiveRollItemState extends State<KadakPerspectiveRollItem>
    with _CachedScrollGeometry {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
    _watchScrollIdle(_position);
  }

  @override
  Widget build(BuildContext context) {
    final pos = _position;
    if (pos == null ||
        KadakMotion.isReducedMotion(context) ||
        !KadakPerformance.of(context).allowDecorativeAnimation) {
      return widget.child;
    }
    final intensity = context.tokens.animationIntensity.scale;

    return AnimatedBuilder(
      animation: pos,
      builder: (context, child) {
        final norm = scrollNorm(pos, centerFactor: 0.55, rangeFactor: 0.65);
        if (norm == null) return child!;
        final absNorm = norm.abs();
        // Near the viewport centre the tilt is invisible; skip the
        // Transform layer entirely for focused items. No Opacity layer:
        // scale+tilt carry the depth cue without a saveLayer per card.
        if (absNorm < 0.04) return child!;
        final tilt = norm * widget.maxTiltRadians * intensity;
        final scale = 1.0 - (absNorm * (1.0 - widget.minScale) * intensity);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, KadakMotion.perspectiveDepth)
            ..rotateX(tilt)
            ..scaleByDouble(scale, scale, 1.0, 1.0),
          child: child,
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

class _KadakDeckOverlapItemState extends State<KadakDeckOverlapItem>
    with _CachedScrollGeometry {
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position = Scrollable.maybeOf(context)?.position;
    _watchScrollIdle(_position);
  }

  @override
  Widget build(BuildContext context) {
    final pos = _position;
    if (pos == null ||
        KadakMotion.isReducedMotion(context) ||
        !KadakPerformance.of(context).allowDecorativeAnimation) {
      return widget.child;
    }
    final intensity = context.tokens.animationIntensity.scale;
    final dir = widget.index.isEven ? 1.0 : -1.0;

    return AnimatedBuilder(
      animation: pos,
      builder: (context, child) {
        final norm = scrollNorm(pos, centerFactor: 0.52, rangeFactor: 0.7);
        if (norm == null || norm.abs() < 0.04) return child!;
        final angleZ = norm * 0.032 * dir * intensity;
        final scale = 1.0 - (norm.abs() * 0.055 * intensity);
        // Single merged transform instead of nested rotate+scale layers.
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..rotateZ(angleZ)
            ..scaleByDouble(scale, scale, 1.0, 1.0),
          child: child,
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
  final Widget Function(BuildContext context, int index, bool isFocused)
  itemBuilder;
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

          // Child is built once per PageView item, outside the
          // AnimatedBuilder: page ticks only recompute the transform,
          // never the card content (images, text) inside.
          return AnimatedBuilder(
            animation: _ctrl,
            builder: (context, child) {
              final page = _ctrl.hasClients && _ctrl.position.haveDimensions
                  ? (_ctrl.page ?? _focusedIndex.toDouble())
                  : _focusedIndex.toDouble();
              final delta = (index - page).clamp(-1.5, 1.5);
              final absDelta = delta.abs();

              final scale = (1.0 - absDelta * 0.10 * intensity).clamp(
                0.84,
                1.0,
              );
              final tiltZ = delta * 0.055 * intensity;
              final rotateY = delta * 0.16 * intensity;
              final dy = absDelta * 8.0 * intensity;

              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, KadakMotion.perspectiveDepth)
                      ..translateByDouble(0.0, dy, 0.0, 1.0)
                      ..rotateY(rotateY)
                      ..rotateZ(tiltZ)
                      ..scaleByDouble(scale, scale, 1.0, 1.0),
                    child: child,
                  ),
                ),
              );
            },
            child: widget.itemBuilder(context, index, index == _focusedIndex),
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
