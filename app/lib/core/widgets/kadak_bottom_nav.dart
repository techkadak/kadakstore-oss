import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../effects/liquid_glass.dart';
import '../responsive/kadak_breakpoints.dart';
import '../responsive/kadak_performance_mode.dart';
import '../responsive/kadak_responsive_tokens.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';
import '../theme/theme_models.dart';

class KadakNavDestination {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const KadakNavDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });
}

/// v3.9.0 bottom navigation — Rohit ke reference (2026-12-25):
/// sirf 8 naye liquid-glass bouncing design, purane 15 hata diye.
///
/// Har design ke pakke niyam:
/// - Saare icon bar ke ANDAR — koi ubhra/raised tab nahi, kuch
///   bahar nahi nikalta (bar ClipRRect se band hai).
/// - Indicator spring bounce (easeOutBack) se slide karta hai,
///   chuna icon elastic bounce karta hai.
/// - Text sirf Expanding Pill mein, woh bhi pill ke andar;
///   baaki design icon-only (semantics label hamesha rehta hai).
/// - Tap target poora slot (>=44dp), badge bhi bar ke andar.
class KadakBottomNav extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<KadakNavDestination> destinations;
  final bool enableHaptics;
  final bool menuOpen;
  final VoidCallback? onMenuToggle;

  /// Settings preview / tests ke liye design override; null = tokens.
  final NavDesign? designOverride;

  const KadakBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.destinations,
    this.enableHaptics = true,
    this.menuOpen = false,
    this.onMenuToggle,
    this.designOverride,
  });

  @override
  State<KadakBottomNav> createState() => _KadakBottomNavState();
}

class _KadakBottomNavState extends State<KadakBottomNav> {
  int? _dragPreview;

  int get _count => widget.destinations.length;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final design = widget.designOverride ?? tokens.navDesign;
    final current = _count == 0 ? 0 : widget.currentIndex.clamp(0, _count - 1);
    final preview = _dragPreview ?? current;
    final spec = _NavSpec.of(design, tokens);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final sidePadding = KadakNavMetrics.bottomNavSidePaddingFor(width);
        final bottomMargin = KadakNavMetrics.bottomNavMarginFor(width);
        final menuSize = KadakNavMetrics.menuButtonSizeFor(width);
        final menuGap = KadakNavMetrics.menuButtonGapFor(width);
        final barHeight = width < KadakNavMetrics.compactNavMaxWidth
            ? 66.0
            : 72.0;
        final barWidth =
            width -
            sidePadding * 2 -
            (widget.onMenuToggle != null ? menuSize + menuGap : 0);

        Widget bar = SizedBox(
          height: barHeight,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(child: DecoratedBox(decoration: spec.bar)),
              if (spec.topSheen)
                Positioned(
                  left: 18,
                  right: 18,
                  top: 1,
                  height: 14,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.16),
                          Colors.white.withValues(alpha: 0),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: _tabRow(
                  context,
                  tokens,
                  design,
                  spec,
                  barWidth: barWidth,
                  barHeight: barHeight,
                  current: current,
                  preview: preview,
                ),
              ),
            ],
          ),
        );

        // Liquid glass blur — performance mode mein halka/band.
        final blurSigma = KadakPerformance.of(context).blurSigmaFor(10);
        bar = ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: blurSigma > 0.5 && spec.blur
              ? BackdropFilter(
                  filter: ImageFilter.compose(
                    outer: ImageFilter.blur(
                      sigmaX: blurSigma,
                      sigmaY: blurSigma,
                    ),
                    inner: LiquidGlass.saturationFilter(1.5),
                  ),
                  child: bar,
                )
              : bar,
        );
        // Bahari parchaai clip ke bahar, taaki bar tairta lage.
        bar = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.30),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              if (spec.glowColor != null)
                BoxShadow(
                  color: spec.glowColor!.withValues(alpha: 0.28),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: bar,
        );

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              sidePadding,
              0,
              sidePadding,
              bottomMargin,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: bar),
                if (widget.onMenuToggle != null) ...[
                  SizedBox(width: menuGap),
                  _MenuButton(
                    size: menuSize,
                    menuOpen: widget.menuOpen,
                    enableHaptics: widget.enableHaptics,
                    onTap: widget.onMenuToggle!,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tabRow(
    BuildContext context,
    KadakDesignTokens tokens,
    NavDesign design,
    _NavSpec spec, {
    required double barWidth,
    required double barHeight,
    required int current,
    required int preview,
  }) {
    final slotWidth = _count == 0 ? barWidth : barWidth / _count;
    // Indicator hamesha bar ke andar: kinare se 6dp andar band.
    final indW = math.min(spec.indicatorWidth(slotWidth), slotWidth - 8);
    final indH = spec.indicatorHeight(barHeight);
    final double indLeft = math.min(
      math.max(6.0, slotWidth * preview + (slotWidth - indW) / 2),
      math.max(6.0, barWidth - indW - 6),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (d) => _dragTo(d.localPosition.dx, slotWidth),
      onHorizontalDragUpdate: (d) => _dragTo(d.localPosition.dx, slotWidth),
      onHorizontalDragEnd: (_) {
        final target = _dragPreview;
        setState(() => _dragPreview = null);
        if (target != null && target != current) widget.onSelect(target);
      },
      onHorizontalDragCancel: () => setState(() => _dragPreview = null),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Bouncing indicator — easeOutBack overshoot, clip ke andar.
          AnimatedPositioned(
            duration: tokens.motionDuration(480),
            curve: Curves.easeOutBack,
            left: indLeft,
            top: (barHeight - indH) / 2,
            width: indW,
            height: indH,
            child: DecoratedBox(decoration: spec.indicator),
          ),
          if (design == NavDesign.glassDot)
            AnimatedPositioned(
              duration: tokens.motionDuration(480),
              curve: Curves.easeOutBack,
              left: slotWidth * preview + slotWidth / 2 - 3,
              bottom: 7,
              width: 6,
              height: 6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.primary,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.primary.withValues(alpha: 0.55),
                      blurRadius: 7,
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: List.generate(_count, (i) {
              final dest = widget.destinations[i];
              return Expanded(
                child: _NavTab(
                  destination: dest,
                  active: i == preview,
                  design: design,
                  spec: spec,
                  slotWidth: slotWidth,
                  enableHaptics: widget.enableHaptics,
                  onTap: () => widget.onSelect(i),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _dragTo(double x, double slotWidth) {
    if (slotWidth <= 0 || _count == 0) return;
    final idx = (x / slotWidth).floor().clamp(0, _count - 1);
    if (idx != _dragPreview) {
      if (widget.enableHaptics) HapticFeedback.selectionClick();
      setState(() => _dragPreview = idx);
    }
  }
}

/// Ek design ka poora rang-roop — bar, indicator, icon rang.
class _NavSpec {
  final BoxDecoration bar;
  final BoxDecoration indicator;
  final Color activeIcon;
  final Color inactiveIcon;
  final bool blur;
  final bool topSheen;
  final Color? glowColor;
  final double Function(double slotWidth) indicatorWidth;
  final double Function(double barHeight) indicatorHeight;

  const _NavSpec({
    required this.bar,
    required this.indicator,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.indicatorWidth,
    required this.indicatorHeight,
    this.blur = true,
    this.topSheen = true,
    this.glowColor,
  });

  static Color _on(Color c) =>
      c.computeLuminance() > 0.5 ? Colors.black : Colors.white;

  factory _NavSpec.of(NavDesign design, KadakDesignTokens t) {
    final isLight = t.premiumColorTheme.isLight;
    final darkBar = isLight
        ? const Color(0xFF14161C)
        : Color.lerp(t.surface, Colors.black, 0.45)!;
    switch (design) {
      case NavDesign.homebarCircle:
        // Reference 1: kaali pill, safed gola chune tab par.
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: darkBar.withValues(alpha: 0.96),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10),
              width: 1,
            ),
          ),
          indicator: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
          activeIcon: Colors.black,
          inactiveIcon: Colors.white.withValues(alpha: 0.85),
          indicatorWidth: (_) => 52,
          indicatorHeight: (h) => h - 14,
          blur: false,
          topSheen: false,
        );
      case NavDesign.expandingPill:
        // Reference 2: gehri navy pill, safed phaili pill + naam andar.
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: const Color(0xFF10101E).withValues(alpha: 0.97),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: Colors.white,
          ),
          activeIcon: Colors.black,
          inactiveIcon: Colors.white.withValues(alpha: 0.55),
          indicatorWidth: (slot) => slot - 6,
          indicatorHeight: (h) => h - 16,
          blur: false,
          topSheen: false,
        );
      case NavDesign.blueGlassGlow:
        // Reference 3: neela sheesha, chamakta gol-chaukor indicator.
        const blue = Color(0xFF2E7CF6);
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                blue.withValues(alpha: 0.28),
                const Color(0xFF0A1E46).withValues(alpha: 0.55),
                blue.withValues(alpha: 0.18),
              ],
            ),
            border: Border.all(color: blue.withValues(alpha: 0.65), width: 1.2),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: blue.withValues(alpha: 0.38),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: blue.withValues(alpha: 0.65),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          activeIcon: Colors.white,
          inactiveIcon: const Color(0xFFB9D2F5).withValues(alpha: 0.75),
          indicatorWidth: (_) => 54,
          indicatorHeight: (h) => h - 14,
          glowColor: blue,
        );
      case NavDesign.liquidCapsule:
        // iOS liquid glass capsule + lens indicator.
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                t.surface.withValues(alpha: isLight ? 0.80 : 0.50),
                t.surfaceAlt.withValues(alpha: 0.45),
                t.surface.withValues(alpha: isLight ? 0.86 : 0.58),
              ],
            ),
            border: Border.all(
              color: isLight
                  ? Colors.white.withValues(alpha: 0.85)
                  : Colors.white.withValues(alpha: 0.30),
              width: 1.1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                t.primary.withValues(alpha: 0.32),
                t.primary.withValues(alpha: 0.16),
              ],
            ),
            border: Border.all(
              color: t.primary.withValues(alpha: 0.55),
              width: 1.1,
            ),
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          indicatorWidth: (slot) => math.min(slot - 10, 64),
          indicatorHeight: (h) => h - 14,
        );
      case NavDesign.neonBubble:
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: darkBar.withValues(alpha: 0.92),
            border: Border.all(
              color: t.primary.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          indicator: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [t.primary, t.secondary],
            ),
            boxShadow: [
              BoxShadow(
                color: t.primary.withValues(alpha: 0.55),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          activeIcon: _on(t.primary),
          inactiveIcon: Colors.white.withValues(alpha: 0.70),
          indicatorWidth: (_) => 52,
          indicatorHeight: (h) => h - 14,
          glowColor: t.primary,
        );
      case NavDesign.frostedDock:
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: t.surface.withValues(alpha: isLight ? 0.78 : 0.55),
            border: Border.all(
              color: Colors.white.withValues(alpha: isLight ? 0.70 : 0.22),
              width: 1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: t.surfaceAlt.withValues(alpha: 0.95),
            border: Border.all(color: t.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          indicatorWidth: (_) => 54,
          indicatorHeight: (h) => h - 14,
        );
      case NavDesign.auroraPill:
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              colors: [
                t.primary.withValues(alpha: 0.22),
                darkBar.withValues(alpha: 0.88),
                t.secondary.withValues(alpha: 0.22),
              ],
            ),
            border: Border.all(
              color: t.secondary.withValues(alpha: 0.45),
              width: 1.1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(colors: [t.primary, t.secondary]),
            boxShadow: [
              BoxShadow(
                color: t.secondary.withValues(alpha: 0.45),
                blurRadius: 14,
              ),
            ],
          ),
          activeIcon: _on(t.primary),
          inactiveIcon: Colors.white.withValues(alpha: 0.72),
          indicatorWidth: (slot) => math.min(slot - 8, 68),
          indicatorHeight: (h) => h - 16,
          glowColor: t.secondary,
        );
      case NavDesign.glassDot:
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: t.surface.withValues(alpha: isLight ? 0.82 : 0.52),
            border: Border.all(
              color: Colors.white.withValues(alpha: isLight ? 0.65 : 0.20),
              width: 1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: t.primary.withValues(alpha: 0.14),
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          indicatorWidth: (_) => 50,
          indicatorHeight: (h) => h - 18,
        );
    }
  }
}

/// Side navigation rail (landscape / badi window) — wahi 8 design.
class KadakNavigationRail extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<KadakNavDestination> destinations;
  final bool enableHaptics;
  final bool menuOpen;
  final VoidCallback? onMenuToggle;

  const KadakNavigationRail({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.destinations,
    this.enableHaptics = true,
    this.menuOpen = false,
    this.onMenuToggle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final spec = _NavSpec.of(tokens.navDesign, tokens);
    final windowClass = KadakBreakpoints.windowClassForWidth(
      MediaQuery.sizeOf(context).width,
    );
    final railWidth = KadakNavMetrics.railWidthFor(windowClass);

    Widget rail = Container(
      width: railWidth,
      margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: spec.bar.copyWith(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: List.generate(destinations.length, (i) {
                  final active = i == currentIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SizedBox(
                      height: 62,
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          if (active)
                            Positioned.fill(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 5,
                                ),
                                child: DecoratedBox(decoration: spec.indicator),
                              ),
                            ),
                          Positioned.fill(
                            child: _NavTab(
                              destination: destinations[i],
                              active: active,
                              design: tokens.navDesign,
                              spec: spec,
                              slotWidth: railWidth - 12,
                              enableHaptics: enableHaptics,
                              onTap: () => onSelect(i),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          if (onMenuToggle != null) ...[
            const SizedBox(height: 8),
            _MenuButton(
              size: 52,
              menuOpen: menuOpen,
              enableHaptics: enableHaptics,
              onTap: onMenuToggle!,
            ),
          ],
        ],
      ),
    );
    final blurSigma = KadakPerformance.of(context).blurSigmaFor(12);
    if (blurSigma > 0.5 && spec.blur) {
      rail = ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: rail,
        ),
      );
    }
    return SafeArea(right: false, child: rail);
  }
}

/// Ek tab — elastic bounce icon, badge bar ke andar.
class _NavTab extends StatefulWidget {
  final KadakNavDestination destination;
  final bool active;
  final NavDesign design;
  final _NavSpec spec;
  final double slotWidth;
  final bool enableHaptics;
  final VoidCallback onTap;

  const _NavTab({
    required this.destination,
    required this.active,
    required this.design,
    required this.spec,
    required this.slotWidth,
    required this.enableHaptics,
    required this.onTap,
  });

  @override
  State<_NavTab> createState() => _NavTabState();
}

class _NavTabState extends State<_NavTab> with SingleTickerProviderStateMixin {
  late final AnimationController _bounce;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(_NavTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduce) _bounce.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dest = widget.destination;
    final color = widget.active
        ? widget.spec.activeIcon
        : widget.spec.inactiveIcon;
    final showLabel = widget.design == NavDesign.expandingPill && widget.active;

    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Icon(
              widget.active ? dest.activeIcon : dest.icon,
              size: 25,
              color: color,
            ),
            if (dest.badgeCount > 0)
              Positioned(
                right: -9,
                top: -6,
                child: _NavBadge(
                  count: dest.badgeCount,
                  style: tokens.navBadgeStyle,
                ),
              ),
          ],
        ),
        if (showLabel) ...[
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              dest.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: color,
                height: 1,
              ),
            ),
          ),
        ],
      ],
    );
    // Label slot se bahar na jaaye — andar hi scale-down.
    content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FittedBox(fit: BoxFit.scaleDown, child: content),
    );

    return Semantics(
      button: true,
      selected: widget.active,
      excludeSemantics: true,
      label: dest.badgeCount > 0
          ? '${dest.label}, ${dest.badgeCount} active'
          : dest.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (widget.enableHaptics) HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedBuilder(
          animation: _bounce,
          builder: (_, child) {
            final v = Curves.elasticOut.transform(_bounce.value);
            final scale = 0.72 + 0.28 * v;
            final dy = -6 * math.sin(math.pi * _bounce.value.clamp(0, 1));
            return Transform.translate(
              offset: Offset(0, widget.active ? dy : 0),
              child: Transform.scale(scale: scale, child: child),
            );
          },
          child: Center(child: content),
        ),
      ),
    );
  }
}

class _NavBadge extends StatelessWidget {
  final int count;
  final NavBadgeStyle style;

  const _NavBadge({required this.count, required this.style});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textColor = tokens.primary.computeLuminance() > 0.55
        ? Colors.black
        : Colors.white;
    final text = Text(
      count > 99 ? '99+' : '$count',
      style: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w900,
        color: textColor,
        height: 1,
      ),
    );
    return switch (style) {
      NavBadgeStyle.counterPill => Container(
        constraints: const BoxConstraints(minWidth: 17, minHeight: 15),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: tokens.primary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: tokens.surface, width: 1.2),
        ),
        child: text,
      ),
      NavBadgeStyle.glowDot => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: tokens.primary,
          shape: BoxShape.circle,
          border: Border.all(color: tokens.surface, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: tokens.primary.withValues(alpha: 0.40),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
      NavBadgeStyle.brutalistStamp => Transform.rotate(
        angle: -0.08,
        child: Container(
          constraints: const BoxConstraints(minWidth: 17, minHeight: 15),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          decoration: BoxDecoration(
            color: tokens.primary,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: tokens.border, width: 1.5),
          ),
          child: text,
        ),
      ),
    };
  }
}

class _MenuButton extends StatelessWidget {
  final double size;
  final bool menuOpen;
  final bool enableHaptics;
  final VoidCallback onTap;

  const _MenuButton({
    required this.size,
    required this.menuOpen,
    required this.enableHaptics,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final onPrimary = tokens.primary.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: menuOpen ? 'Close menu' : 'Open menu',
      child: GestureDetector(
        onTap: () {
          if (enableHaptics) HapticFeedback.mediumImpact();
          onTap();
        },
        child: AnimatedContainer(
          duration: tokens.motionDuration(260),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: menuOpen
                ? tokens.primary
                : tokens.surface.withValues(alpha: 0.92),
            border: Border.all(
              color: menuOpen ? tokens.primary : tokens.border,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.24),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            menuOpen ? Icons.close_rounded : Icons.menu_rounded,
            size: size * 0.46,
            color: menuOpen ? onPrimary : tokens.textPrimary,
          ),
        ),
      ),
    );
  }
}
