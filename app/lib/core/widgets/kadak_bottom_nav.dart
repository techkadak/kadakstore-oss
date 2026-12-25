import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../effects/liquid_glass.dart';
import '../effects/nav_lens.dart';
import '../responsive/kadak_breakpoints.dart';
import '../responsive/kadak_performance_mode.dart';
import '../responsive/kadak_responsive_tokens.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';
import '../theme/theme_models.dart';
import 'kadak_animation_styles.dart';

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

/// Phase 4 bottom navigation: 5 tab (Apps, Categories, Browser beech
/// ubhra, Cleaner, More) aur 6 selectable design — Liquid Glass, Neon
/// Dock, Anime Card, Minimal Line, Floating Pill (default), Rounded
/// Icon. Design Settings se badalta hai ([KadakDesignTokens.navDesign])
/// aur turant laagu hota hai; rang hamesha premium theme tokens se aate
/// hain, isliye har theme mein nav ka andaaz alag dikhta hai.
///
/// Generic rakha hai: 5 se zyada destinations par sirf active label
/// dikhta hai (purane responsive tests / rail ke liye), 5 ya kam par
/// saare label. Beech wala tab sirf 5-tab layout mein ubhra hota hai.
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
  int get _raisedIndex => _count == 5 ? 2 : -1;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final design = widget.designOverride ?? tokens.navDesign;
    final current = _count == 0 ? 0 : widget.currentIndex.clamp(0, _count - 1);
    final preview = _dragPreview ?? current;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final compact = width < KadakNavMetrics.compactNavMaxWidth;
        final sidePadding = switch (design) {
          NavDesign.minimalLine => 0.0,
          NavDesign.roundedIcon => 10.0,
          _ => KadakNavMetrics.bottomNavSidePaddingFor(width),
        };
        final bottomMargin = switch (design) {
          NavDesign.minimalLine => 0.0,
          _ => KadakNavMetrics.bottomNavMarginFor(width),
        };
        final menuSize = KadakNavMetrics.menuButtonSizeFor(width);
        final menuGap = KadakNavMetrics.menuButtonGapFor(width);
        final barWidth =
            width -
            sidePadding * 2 -
            (widget.onMenuToggle != null ? menuSize + menuGap : 0);
        final barHeight = design == NavDesign.roundedIcon
            ? 86.0
            : KadakNavMetrics.bottomNavHeightFor(width);
        // Ubhre beech wale tab ke liye upar jagah, taaki woh bar se
        // bahar nikle par screen se kate nahi.
        final topRoom =
            _raisedIndex >= 0 &&
                design != NavDesign.minimalLine &&
                design != NavDesign.roundedIcon
            ? 16.0
            : 0.0;

        Widget bar = SizedBox(
          height: barHeight + topRoom,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: topRoom,
                height: barHeight,
                child: _barBackground(context, tokens, design),
              ),
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.only(top: topRoom),
                  child: _tabRow(
                    context,
                    tokens,
                    design,
                    barWidth: barWidth,
                    barHeight: barHeight,
                    compact: compact,
                    current: current,
                    preview: preview,
                    topRoom: topRoom,
                  ),
                ),
              ),
            ],
          ),
        );

        // Liquid glass: blur 8dp + saturation 1.5 (source number).
        final blurSigma = switch (design) {
          NavDesign.liquidGlass ||
          NavDesign.iosDock ||
          NavDesign.glassmorphism ||
          NavDesign.floatingPill ||
          NavDesign.animeCard => KadakPerformance.of(context).blurSigmaFor(8),
          _ => 0.0,
        };
        if (blurSigma > 0.5) {
          bar = ClipRRect(
            borderRadius: BorderRadius.circular(_radiusFor(design)),
            child: BackdropFilter(
              filter: ImageFilter.compose(
                outer: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                inner: LiquidGlass.saturationFilter(1.5),
              ),
              child: bar,
            ),
          );
        }

        bar = NavJiggle(trigger: current, child: bar);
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
              crossAxisAlignment: CrossAxisAlignment.end,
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

  double _radiusFor(NavDesign design) => switch (design) {
    NavDesign.liquidGlass => 999,
    NavDesign.neonDock => 18,
    NavDesign.animeCard => 30,
    NavDesign.minimalLine => 0,
    NavDesign.floatingPill => 999,
    NavDesign.roundedIcon => 24,
    NavDesign.glassmorphism => 999,
    NavDesign.iosDock => 999,
    NavDesign.expandingLabel => 999,
    NavDesign.pillHighlight => 999,
    NavDesign.tabIndicator => 0,
    NavDesign.centerAction => 28,
    NavDesign.minimalClean => 0,
    NavDesign.morphingPill => 999,
    NavDesign.liquidNotch => 32,
  };

  Widget _barBackground(
    BuildContext context,
    KadakDesignTokens tokens,
    NavDesign design,
  ) {
    final isLight = tokens.premiumColorTheme.isLight;
    switch (design) {
      case NavDesign.liquidGlass:
      case NavDesign.iosDock:
        // iOS liquid glass capsule: translucent gradient, upar
        // specular rim highlight, peeche ka content blur se dikhta hai.
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.surface.withValues(alpha: isLight ? 0.82 : 0.55),
                tokens.surfaceAlt.withValues(alpha: 0.55),
                tokens.surface.withValues(alpha: isLight ? 0.88 : 0.62),
              ],
            ),
            border: Border.all(
              color: isLight
                  ? Colors.white.withValues(alpha: 0.85)
                  : Colors.white.withValues(alpha: 0.28),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.28),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
              // Specular kinara: upar halki safed chamak.
              BoxShadow(
                color: Colors.white.withValues(alpha: isLight ? 0.35 : 0.10),
                blurRadius: 6,
                offset: const Offset(0, -2),
              ),
            ],
          ),
        );
      case NavDesign.neonDock:
        return DecoratedBox(
          decoration: ShapeDecoration(
            color: tokens.surface.withValues(alpha: 0.96),
            shape: BeveledRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: tokens.primary.withValues(alpha: 0.55),
                width: 1.5,
              ),
            ),
            shadows: tokens.useGlow
                ? [
                    BoxShadow(
                      color: tokens.primary.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
        );
      case NavDesign.animeCard:
        // Leher-daar upar kinara, theme gradient card.
        return CustomPaint(
          painter: _AnimeWavePainter(
            fill: tokens.surface.withValues(alpha: 0.94),
            gradientColors: [
              tokens.secondary.withValues(alpha: 0.20),
              tokens.surface.withValues(alpha: 0.94),
              tokens.primary.withValues(alpha: 0.08),
            ],
            border: tokens.border,
          ),
        );
      case NavDesign.minimalLine:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.surface.withValues(alpha: 0.98),
            border: Border(top: BorderSide(color: tokens.border, width: 1)),
          ),
        );
      case NavDesign.floatingPill:
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: tokens.surface.withValues(alpha: isLight ? 0.96 : 0.88),
            border: Border.all(color: tokens.border, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.32),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
        );
      case NavDesign.roundedIcon:
        // Har tab ka apna box hai; bar khud transparent.
        return const SizedBox.expand();
      case NavDesign.glassmorphism:
      case NavDesign.expandingLabel:
      case NavDesign.pillHighlight:
      case NavDesign.morphingPill:
      case NavDesign.liquidNotch:
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_radiusFor(design)),
            color: tokens.surface.withValues(alpha: isLight ? 0.9 : 0.72),
            border: Border.all(
              color: tokens.primary.withValues(alpha: 0.35),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
        );
      case NavDesign.tabIndicator:
      case NavDesign.minimalClean:
        return DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.surface.withValues(alpha: 0.98),
            border: Border(top: BorderSide(color: tokens.border, width: 1)),
          ),
        );
      case NavDesign.centerAction:
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            color: tokens.surface.withValues(alpha: 0.96),
            border: Border.all(
              color: tokens.primary.withValues(alpha: 0.5),
              width: 1.3,
            ),
          ),
        );
    }
  }

  Widget _tabRow(
    BuildContext context,
    KadakDesignTokens tokens,
    NavDesign design, {
    required double barWidth,
    required double barHeight,
    required bool compact,
    required int current,
    required int preview,
    double topRoom = 0,
  }) {
    final slotWidth = _count == 0 ? barWidth : barWidth / _count;
    final showAllLabels = tokens.showNavLabels && _count <= 5;
    final indicatorIndex = preview;

    Widget indicator() {
      final dur = tokens.motionDuration(340);
      switch (design) {
        case NavDesign.minimalLine:
          return AnimatedPositioned(
            duration: dur,
            curve: Curves.easeOutCubic,
            left: slotWidth * indicatorIndex + slotWidth * 0.28,
            width: slotWidth * 0.44,
            bottom: 4,
            height: 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.primary,
                borderRadius: BorderRadius.circular(999),
                boxShadow: tokens.useGlow
                    ? [
                        BoxShadow(
                          color: tokens.primary.withValues(alpha: 0.35),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          );
        case NavDesign.roundedIcon:
          return const SizedBox.shrink();
        case NavDesign.neonDock:
          return AnimatedPositioned(
            duration: dur,
            curve: Curves.easeOutCubic,
            left: slotWidth * indicatorIndex + 5,
            width: math.max(0, slotWidth - 10),
            top: 6,
            bottom: 6,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: tokens.primary.withValues(alpha: 0.18),
                shape: BeveledRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: tokens.primary.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                ),
              ),
            ),
          );
        case NavDesign.liquidGlass:
        case NavDesign.animeCard:
        case NavDesign.floatingPill:
        case NavDesign.glassmorphism:
        case NavDesign.iosDock:
        case NavDesign.expandingLabel:
        case NavDesign.pillHighlight:
        case NavDesign.tabIndicator:
        case NavDesign.centerAction:
        case NavDesign.minimalClean:
        case NavDesign.morphingPill:
        case NavDesign.liquidNotch:
          // Nav lens: pill phool kar lens banta hai, spring glide
          // (1000/0.82), speed par 26% stretch — MeeTube andaaz.
          if (KadakEffectsScope.of(context).navLens) {
            return NavLensPill(
              index: indicatorIndex,
              slotWidth: slotWidth,
              barHeight: barHeight,
              topRoom: topRoom,
            );
          }
          final dropletWidth = math.min(slotWidth - 8, 84.0);
          return AnimatedPositioned(
            duration: dur,
            curve: Curves.easeOutCubic,
            left: slotWidth * indicatorIndex + (slotWidth - dropletWidth) / 2,
            width: dropletWidth,
            top: 6,
            bottom: 6,
            child: LiquidMorph(
              trigger: indicatorIndex,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.primary.withValues(alpha: 0.20),
                      tokens.primary.withValues(alpha: 0.12),
                    ],
                  ),
                  border: Border.all(
                    color: tokens.primary.withValues(alpha: 0.40),
                    width: 1.1,
                  ),
                ),
              ),
            ),
          );
      }
    }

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
        clipBehavior: Clip.none,
        children: [
          indicator(),
          Row(
            children: List.generate(_count, (i) {
              final dest = widget.destinations[i];
              final active = i == preview;
              return Expanded(
                child: _NavTab(
                  destination: dest,
                  active: active,
                  raised: i == _raisedIndex,
                  design: design,
                  compact: compact,
                  showLabel: showAllLabels || (tokens.showNavLabels && active),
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

class _AnimeWavePainter extends CustomPainter {
  final Color fill;
  final List<Color> gradientColors;
  final Color border;

  const _AnimeWavePainter({
    required this.fill,
    required this.gradientColors,
    required this.border,
  });

  Path _path(Size size) {
    final wave = math.min(16.0, size.height * 0.24);
    return Path()
      ..moveTo(0, wave + 10)
      ..quadraticBezierTo(size.width * 0.22, 0, size.width * 0.42, wave)
      ..quadraticBezierTo(size.width * 0.5, wave + 8, size.width * 0.58, wave)
      ..quadraticBezierTo(size.width * 0.78, 0, size.width, wave + 10)
      ..lineTo(size.width, size.height - 24)
      ..quadraticBezierTo(size.width, size.height, size.width - 24, size.height)
      ..lineTo(24, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - 24)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _path(size);
    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(_AnimeWavePainter old) =>
      old.fill != fill || old.border != border;
}

/// Side navigation rail for landscape / expanded / large windows.
/// Wahi 5 destinations, design ke rang/kinare ke saath.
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
    final design = tokens.navDesign;
    final windowClass = KadakBreakpoints.windowClassForWidth(
      MediaQuery.sizeOf(context).width,
    );
    final railWidth = KadakNavMetrics.railWidthFor(windowClass);
    final radius = switch (design) {
      NavDesign.neonDock => 18.0,
      NavDesign.minimalLine => 0.0,
      NavDesign.roundedIcon => 24.0,
      _ => 28.0,
    };
    final blurSigma =
        design == NavDesign.liquidGlass ||
            design == NavDesign.iosDock ||
            design == NavDesign.floatingPill
        ? KadakPerformance.of(context).blurSigmaFor(16)
        : 0.0;

    Widget rail = Container(
      width: railWidth,
      margin: design == NavDesign.minimalLine
          ? EdgeInsets.zero
          : const EdgeInsets.fromLTRB(10, 10, 0, 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: design == NavDesign.neonDock
              ? tokens.primary.withValues(alpha: 0.55)
              : tokens.border,
          width: design == NavDesign.neonDock ? 1.5 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: List.generate(destinations.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SizedBox(
                      height: 62,
                      child: LiquidMorph(
                        trigger: i == currentIndex,
                        child: _NavTab(
                          destination: destinations[i],
                          active: i == currentIndex,
                          raised: false,
                          design: design,
                          compact: false,
                          showLabel: tokens.showNavLabels,
                          labelBelowIcon: true,
                          enableHaptics: enableHaptics,
                          onTap: () => onSelect(i),
                        ),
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
    if (blurSigma > 0.5) {
      rail = ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: rail,
        ),
      );
    }
    return SafeArea(right: false, child: rail);
  }
}

/// Ek navigation tab (bar aur rail dono mein).
class _NavTab extends StatelessWidget {
  final KadakNavDestination destination;
  final bool active;
  final bool raised;
  final NavDesign design;
  final bool compact;
  final bool showLabel;
  final bool labelBelowIcon;
  final bool enableHaptics;
  final VoidCallback onTap;

  const _NavTab({
    required this.destination,
    required this.active,
    required this.raised,
    required this.design,
    required this.compact,
    required this.showLabel,
    this.labelBelowIcon = false,
    required this.enableHaptics,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final onPrimary = tokens.primary.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;
    final activeColor = design == NavDesign.roundedIcon && active
        ? onPrimary
        : tokens.primary;
    final iconColor = active ? activeColor : tokens.textSecondary;
    final labelColor = active
        ? (design == NavDesign.roundedIcon
              ? tokens.primary
              : tokens.textPrimary)
        : tokens.textSecondary;

    Widget iconWithBadge(double iconSize) {
      return Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Icon(
            active ? destination.activeIcon : destination.icon,
            size: iconSize,
            color: iconColor,
          ),
          if (destination.badgeCount > 0)
            Positioned(
              right: -10,
              top: -7,
              child: _NavBadge(
                count: destination.badgeCount,
                style: tokens.navBadgeStyle,
              ),
            ),
        ],
      );
    }

    Widget iconPart;
    if (raised) {
      // Beech wala Browser tab: ubhra gol ghara, gradient + glow ring.
      final size = compact ? 52.0 : 58.0;
      iconPart = Transform.translate(
        offset: const Offset(0, -13),
        child: AnimatedContainer(
          duration: tokens.motionDuration(320),
          curve: Curves.easeOutBack,
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? tokens.primary : tokens.surfaceAlt,
            border: Border.all(
              color: active ? tokens.surface : tokens.border,
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: active
                    ? tokens.primary.withValues(alpha: 0.30)
                    : Colors.black.withValues(alpha: 0.28),
                blurRadius: active ? 16 : 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Icon(
                  active ? destination.activeIcon : destination.icon,
                  size: compact ? 25 : 28,
                  color: active ? onPrimary : tokens.textSecondary,
                ),
                if (destination.badgeCount > 0)
                  Positioned(
                    right: -12,
                    top: -9,
                    child: _NavBadge(
                      count: destination.badgeCount,
                      style: tokens.navBadgeStyle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    } else if (design == NavDesign.roundedIcon && !labelBelowIcon) {
      iconPart = AnimatedContainer(
        duration: tokens.motionDuration(300),
        curve: Curves.easeOutCubic,
        width: compact ? 48 : 54,
        height: compact ? 48 : 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: active
              ? tokens.primary
              : tokens.surface.withValues(alpha: 0.92),
          border: Border.all(
            color: active
                ? tokens.primary
                : tokens.border.withValues(alpha: 0.8),
            width: 1.1,
          ),
          boxShadow: active && tokens.useGlow
              ? [
                  BoxShadow(
                    color: tokens.primary.withValues(alpha: 0.20),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ]
              : null,
        ),
        child: Center(child: iconWithBadge(compact ? 23 : 25)),
      );
    } else {
      // Chune tab par icon halka bounce/scale — zabardast par chhota.
      iconPart = TweenAnimationBuilder<double>(
        key: ValueKey(active),
        tween: Tween(begin: active ? 0.82 : 1.0, end: 1.0),
        duration: tokens.motionDuration(360),
        curve: Curves.elasticOut,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: iconWithBadge(compact ? 23 : 25),
      );
    }

    final label = showLabel
        ? FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              destination.label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: compact ? 10 : 10.5,
                fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                color: labelColor,
                height: 1.1,
              ),
            ),
          )
        : null;

    return Semantics(
      button: true,
      selected: active,
      excludeSemantics: true,
      label: destination.badgeCount > 0
          ? '${destination.label}, ${destination.badgeCount} active'
          : destination.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (enableHaptics) HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 2,
            vertical: raised ? 0 : 5,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              iconPart,
              if (label != null) ...[
                SizedBox(height: raised ? 0 : 3),
                // Ubhre tab ka label ghare ke neeche chipka rahe.
                Transform.translate(
                  offset: Offset(0, raised ? -9 : 0),
                  child: label,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Badge rendered per the theme's NavBadgeStyle setting.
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

/// Drawer/menu trigger button (rail mein; bar mein sirf jab caller de).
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
            color: menuOpen ? tokens.primary : tokens.surface,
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
