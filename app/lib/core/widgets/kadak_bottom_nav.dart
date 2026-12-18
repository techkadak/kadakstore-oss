import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../responsive/kadak_breakpoints.dart';
import '../responsive/kadak_performance_mode.dart';
import '../responsive/kadak_responsive_tokens.dart';
import '../theme/kadak_theme.dart';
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

/// Floating pill bottom navigation (portrait phones).
///
/// Phase A: fits 7 tabs + menu button on a 320dp phone (compact metrics,
/// exact slot-width math instead of flex ratios that truncated the active
/// label), honors the theme's showNavLabels / navBadgeStyle settings, and
/// only pays for backdrop blur when the performance mode allows it.
/// Landscape/expanded windows use [KadakNavigationRail] instead — the
/// shell picks via `KadakBreakpoints.navTypeForSize`.
class KadakBottomNav extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<KadakNavDestination> destinations;
  final bool enableHaptics;
  final bool menuOpen;
  final VoidCallback? onMenuToggle;

  const KadakBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.destinations,
    this.enableHaptics = true,
    this.menuOpen = false,
    this.onMenuToggle,
  });

  @override
  State<KadakBottomNav> createState() => _KadakBottomNavState();
}

class _KadakBottomNavState extends State<KadakBottomNav> {
  /// Finger x (in tab-row coordinates) while hold-dragging, null idle.
  double? _dragX;
  int? _previewIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final enableHaptics = widget.enableHaptics;
    final menuOpen = widget.menuOpen;
    final onMenuToggle = widget.onMenuToggle;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final compact = width < KadakNavMetrics.compactNavMaxWidth;
        final isFlat = tokens.navBarStyle == NavBarStyle.minimalFlat;
        final height = KadakNavMetrics.bottomNavHeightFor(width);
        final sidePadding = KadakNavMetrics.bottomNavSidePaddingFor(width);
        final menuSize = KadakNavMetrics.menuButtonSizeFor(width);
        final menuGap = KadakNavMetrics.menuButtonGapFor(width);
        final pillWidth =
            width -
            sidePadding * 2 -
            (onMenuToggle != null ? menuSize + menuGap : 0);
        // Subtract container padding (6*2) and border (both sides) so
        // tab slots sum exactly to the available inner width.
        final borderWidth = tokens.neoBrutalist
            ? 2.0
            : (tokens.navBarStyle == NavBarStyle.neonRail
                ? 1.4
                : tokens.borderThickness);
        final innerWidth =
            math.max(0.0, pillWidth - 12 - borderWidth * 2);

        final dockBar = Container(
          height: height,
          padding: const EdgeInsets.all(6),
          decoration: _navDecoration(context, tokens),
          child: _buildTabRow(context, tokens, innerWidth, compact),
        );

        final radius = _navRadius(tokens);
        final blurSigma = isFlat || tokens.neoBrutalist
            ? 0.0
            : KadakPerformance.of(context).blurSigmaFor(18);
        Widget pill = dockBar;
        if (blurSigma > 0.5) {
          pill = ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: dockBar,
            ),
          );
        }

        if (isFlat && onMenuToggle == null) {
          return SafeArea(top: false, child: pill);
        }

        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              sidePadding,
              0,
              sidePadding,
              KadakNavMetrics.bottomNavMarginFor(width),
            ),
            child: Row(
              children: [
                Expanded(child: pill),
                if (onMenuToggle != null) ...[
                  SizedBox(width: menuGap),
                  _MenuButton(
                    size: menuSize,
                    menuOpen: menuOpen,
                    enableHaptics: enableHaptics,
                    onTap: onMenuToggle,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// Exact slot widths so the active label always fits: inactive tabs get
  /// a fixed icon-only slot, the active tab expands to icon + label
  /// (auto-adjust pill). Wide windows keep the same behaviour and centre
  /// the slots instead of showing every label.
  Widget _buildTabRow(
    BuildContext context,
    KadakDesignTokens tokens,
    double innerWidth,
    bool compact,
  ) {
    final count = widget.destinations.length;
    final showLabels = tokens.showNavLabels;
    final double inactiveWidth;
    final double activeWidth;
    if (count <= 1) {
      inactiveWidth = innerWidth;
      activeWidth = innerWidth;
    } else {
      final desiredActive = showLabels ? 124.0 : 52.0;
      inactiveWidth = ((innerWidth - desiredActive) / (count - 1)).clamp(
        23.0,
        38.0,
      );
      // Cap must leave room for chip + gap + the longest label
      // ('Downloads'/'Discover') + dot inside the slot padding,
      // otherwise the active Row overflows on wide windows.
      activeWidth = math.min(
        innerWidth - inactiveWidth * (count - 1),
        showLabels ? 168.0 : 64.0,
      );
    }

    final widths = List.generate(
      count,
      (i) => i == widget.currentIndex ? activeWidth : inactiveWidth,
    );
    final totalWidth = widths.fold<double>(0, (sum, w) => sum + w);
    final startOffset = math.max(0.0, (innerWidth - totalWidth) / 2);
    final centers = <double>[];
    var acc = startOffset;
    for (final w in widths) {
      centers.add(acc + w / 2);
      acc += w;
    }
    int nearest(double x) {
      var best = 0;
      var bestDist = double.infinity;
      for (var i = 0; i < centers.length; i++) {
        final d = (centers[i] - x).abs();
        if (d < bestDist) {
          bestDist = d;
          best = i;
        }
      }
      return best;
    }

    final dragging = _dragX != null;
    final preview = _previewIndex ?? widget.currentIndex;
    final dropletCenter = dragging
        ? _dragX!.clamp(centers.first, centers.last)
        : centers[widget.currentIndex];
    final dropletWidth = dragging ? 56.0 : widths[widget.currentIndex];

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (details) {
        setState(() {
          _dragX = details.localPosition.dx;
          _previewIndex = nearest(details.localPosition.dx);
        });
        if (widget.enableHaptics) HapticFeedback.selectionClick();
      },
      onHorizontalDragUpdate: (details) {
        final idx = nearest(details.localPosition.dx);
        if (idx != _previewIndex && widget.enableHaptics) {
          HapticFeedback.selectionClick();
        }
        setState(() {
          _dragX = details.localPosition.dx;
          _previewIndex = idx;
        });
      },
      onHorizontalDragEnd: (_) {
        final target = _previewIndex;
        setState(() {
          _dragX = null;
          _previewIndex = null;
        });
        if (target != null && target != widget.currentIndex) {
          widget.onSelect(target);
        }
      },
      onHorizontalDragCancel: () {
        setState(() {
          _dragX = null;
          _previewIndex = null;
        });
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Liquid droplet indicator: follows the finger while
          // hold-dragging (magnified), settles on the active tab.
          AnimatedPositioned(
            duration: dragging
                ? const Duration(milliseconds: 60)
                : tokens.motionDuration(320),
            curve: Curves.easeOutCubic,
            left: dropletCenter - dropletWidth / 2,
            top: dragging ? -4 : 0,
            bottom: dragging ? -4 : 0,
            width: dropletWidth,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.primary.withValues(alpha: dragging ? 0.34 : 0.20),
                      tokens.secondary.withValues(alpha: dragging ? 0.22 : 0.10),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: dragging ? 0.55 : 0.28),
                    width: 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.primary.withValues(alpha: dragging ? 0.38 : 0.18),
                      blurRadius: dragging ? 20 : 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: startOffset,
            top: 0,
            bottom: 0,
            width: totalWidth,
            child: Row(
              children: List.generate(count, (i) {
                final dest = widget.destinations[i];
                final active =
                    dragging ? i == preview : i == widget.currentIndex;
                return Transform.scale(
                  scale: dragging && i == preview ? 1.14 : 1.0,
                  child: _NavTab(
                    destination: dest,
                    active: active,
                    width: widths[i],
                    compact: compact,
                    showLabel: active && showLabels,
                    labelBelowIcon: false,
                    enableHaptics: widget.enableHaptics,
                    onTap: () => widget.onSelect(i),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

/// Side navigation rail for landscape / expanded / large windows.
///
/// Same destinations, badge styles and menu button as [KadakBottomNav],
/// laid out vertically so short landscape windows (and the Browser
/// branch) keep their full height for content.
class KadakNavigationRail extends StatefulWidget {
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
  State<KadakNavigationRail> createState() => _KadakNavigationRailState();
}

class _KadakNavigationRailState extends State<KadakNavigationRail> {
  double? _dragY;
  int? _previewIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final currentIndex = widget.currentIndex;
    final onSelect = widget.onSelect;
    final destinations = widget.destinations;
    final enableHaptics = widget.enableHaptics;
    final menuOpen = widget.menuOpen;
    final onMenuToggle = widget.onMenuToggle;
    final windowClass = KadakBreakpoints.windowClassForWidth(
      MediaQuery.sizeOf(context).width,
    );
    final railWidth = KadakNavMetrics.railWidthFor(windowClass);
    final blurSigma = tokens.neoBrutalist
        ? 0.0
        : KadakPerformance.of(context).blurSigmaFor(18);

    Widget rail = Container(
      width: railWidth,
      margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: _navDecoration(context, tokens, radiusOverride: 28),
      child: Column(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragStart: (d) => setState(() {
                _dragY = d.localPosition.dy;
                _previewIndex = (d.localPosition.dy / 64)
                    .floor()
                    .clamp(0, destinations.length - 1);
              }),
              onVerticalDragUpdate: (d) {
                final idx = (d.localPosition.dy / 64)
                    .floor()
                    .clamp(0, destinations.length - 1);
                if (idx != _previewIndex && enableHaptics) {
                  HapticFeedback.selectionClick();
                }
                setState(() {
                  _dragY = d.localPosition.dy;
                  _previewIndex = idx;
                });
              },
              onVerticalDragEnd: (_) {
                final target = _previewIndex;
                setState(() {
                  _dragY = null;
                  _previewIndex = null;
                });
                if (target != null && target != currentIndex) {
                  onSelect(target);
                }
              },
              onVerticalDragCancel: () => setState(() {
                _dragY = null;
                _previewIndex = null;
              }),
              child: SingleChildScrollView(
                physics: _dragY != null
                    ? const NeverScrollableScrollPhysics()
                    : null,
                child: Column(
                children: List.generate(destinations.length, (i) {
                  final dest = destinations[i];
                  final active = _dragY != null
                      ? i == _previewIndex
                      : i == currentIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Transform.scale(
                      scale: _dragY != null && i == _previewIndex ? 1.10 : 1.0,
                      child: _NavTab(
                      destination: dest,
                      active: active,
                      width: railWidth - 12,
                      compact: false,
                      showLabel: tokens.showNavLabels,
                      labelBelowIcon: true,
                      enableHaptics: enableHaptics,
                      onTap: () => onSelect(i),
                      ),
                    ),
                  );
                }),
                ),
              ),
            ),
          ),
          if (onMenuToggle != null) ...[
            const SizedBox(height: 8),
            _MenuButton(
              size: 52,
              menuOpen: menuOpen,
              enableHaptics: enableHaptics,
              onTap: onMenuToggle,
            ),
          ],
        ],
      ),
    );
    if (blurSigma > 0.5) {
      rail = ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: rail,
        ),
      );
    }
    return SafeArea(right: false, child: rail);
  }
}

double _navRadius(KadakDesignTokens tokens) {
  return switch (tokens.navBarStyle) {
    NavBarStyle.floatingGlass => 32.0,
    NavBarStyle.soRoyaPill => 999.0,
    NavBarStyle.capsuleDock => 999.0,
    NavBarStyle.neonRail => 22.0,
    NavBarStyle.minimalFlat => 0.0,
  };
}

BoxDecoration _navDecoration(
  BuildContext context,
  KadakDesignTokens tokens, {
  double? radiusOverride,
}) {
  final style = tokens.navBarStyle;
  final isFlat = style == NavBarStyle.minimalFlat;
  final blurAllowed =
      KadakPerformance.of(context).allowBackdropBlur && !tokens.neoBrutalist;
  return BoxDecoration(
    color: tokens.neoBrutalist
        ? tokens.surface
        : tokens.surface.withValues(
            alpha: (isFlat || !blurAllowed) ? 0.97 : 0.84,
          ),
    borderRadius: BorderRadius.circular(radiusOverride ?? _navRadius(tokens)),
    border: Border.all(
      color: style == NavBarStyle.neonRail
          ? tokens.primary.withValues(alpha: 0.6)
          : tokens.border,
      width: tokens.neoBrutalist
          ? 2.0
          : (style == NavBarStyle.neonRail ? 1.4 : tokens.borderThickness),
    ),
    boxShadow: isFlat
        ? null
        : tokens.neoBrutalist
        ? [
            BoxShadow(
              color: tokens.border,
              blurRadius: 0,
              offset: const Offset(4, 4),
            ),
          ]
        : [
            BoxShadow(
              color:
                  (style == NavBarStyle.neonRail
                          ? tokens.primary
                          : Colors.black)
                      .withValues(
                        alpha: style == NavBarStyle.neonRail ? 0.25 : 0.26,
                      ),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
  );
}

/// One navigation tab (shared by pill bar and rail).
class _NavTab extends StatelessWidget {
  final KadakNavDestination destination;
  final bool active;
  final double width;
  final bool compact;
  final bool showLabel;
  final bool labelBelowIcon;
  final bool enableHaptics;
  final VoidCallback onTap;

  const _NavTab({
    required this.destination,
    required this.active,
    required this.width,
    required this.compact,
    required this.showLabel,
    required this.labelBelowIcon,
    required this.enableHaptics,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dur = tokens.motionDuration(320);
    final activeTextColor = tokens.primary.computeLuminance() > 0.62
        ? Colors.black
        : tokens.textPrimary;
    // Chip must fit inside the slot (inactive slots are 23dp on a
    // 320dp phone), so it scales with the slot width.
    final chipSize =
        labelBelowIcon ? 34.0 : (math.min(width, 34.0) - 3).clamp(20.0, 29.0);

    // Plain Container (not AnimatedContainer): the chip size follows the
    // actual slot width every frame during the expand/collapse animation,
    // so a size tween lagging behind could overflow narrow mid-animation
    // slots. The slot's own width animation provides the motion.
    Widget buildIconChip(double size) {
      final effectiveIconSize =
          labelBelowIcon ? 19.0 : math.max(0.0, size * 0.64);
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: active
              ? LinearGradient(colors: [tokens.primary, tokens.secondary])
              : null,
          color: active ? null : tokens.surfaceAlt.withValues(alpha: 0.45),
          border: active
              ? null
              : Border.all(
                  color: tokens.border.withValues(alpha: 0.32),
                  width: 1.0,
                ),
        ),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Icon(
              active ? destination.activeIcon : destination.icon,
              size: effectiveIconSize,
              color: active ? Colors.white : tokens.textSecondary,
            ),
            if (destination.badgeCount > 0)
              Positioned(
                right: -5,
                top: -5,
                child: _NavBadge(
                  count: destination.badgeCount,
                  style: tokens.navBadgeStyle,
                ),
              ),
          ],
        ),
      );
    }

    final label = Text(
      destination.label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: labelBelowIcon ? 10 : (compact ? 10.5 : 11.5),
        fontWeight: FontWeight.w800,
        color: active ? activeTextColor : tokens.textSecondary,
      ),
    );

    // Content is built from the *actual* (possibly mid-animation) slot
    // width via LayoutBuilder below, so fixed children (chip, gap, dot)
    // can never exceed the slot while it animates between inactive and
    // active sizes. The label is a plain Flexible + ellipsis Text: it
    // shrinks to whatever space remains and can never overflow.
    Widget buildContent(double actualWidth) {
      final effectiveChipSize = math.min(chipSize, math.max(0.0, actualWidth));
      if (labelBelowIcon) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            buildIconChip(effectiveChipSize),
            if (showLabel) ...[
              const SizedBox(height: 3),
              Flexible(child: label),
            ],
          ],
        );
      }
      final gap = compact ? 5.0 : 7.0;
      // Only show the label once the slot is wide enough for chip + gap
      // + a readable label; during the expand animation it fades in by
      // appearing once there is room instead of overflowing.
      final labelFits =
          showLabel && actualWidth >= effectiveChipSize + gap + 24;
      final dotFits = active && labelFits && actualWidth >= 150;
      return Row(
        mainAxisSize: labelFits ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          buildIconChip(effectiveChipSize),
          if (labelFits) ...[
            SizedBox(width: gap),
            Flexible(child: label),
            if (dotFits) ...[
              const SizedBox(width: 5),
              Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ],
      );
    }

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
          if (enableHaptics) {
            HapticFeedback.selectionClick();
          }
          if (tokens.enableSoundFx) {
            SystemSound.play(SystemSoundType.click);
          }
          onTap();
        },
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          width: width,
          height: labelBelowIcon ? (showLabel ? 58 : 44) : double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: showLabel && !labelBelowIcon ? (compact ? 5 : 7) : 0,
            vertical: 4,
          ),
          decoration: BoxDecoration(
            color: active
                ? tokens.primary.withValues(alpha: 0.18)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            // No border on inactive tabs: even a transparent border
            // eats slot width and overflows narrow (23dp) slots.
            border: active
                ? Border.all(
                    color: tokens.primary.withValues(alpha: 0.52),
                    width: 1.3,
                  )
                : null,
            boxShadow: active && tokens.useGlow
                ? [
                    BoxShadow(
                      color: tokens.primary.withValues(alpha: 0.28),
                      blurRadius: 14,
                    ),
                  ]
                : null,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => Center(
              child: buildContent(
                constraints.hasBoundedWidth
                    ? constraints.maxWidth
                    : width,
              ),
            ),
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
    final textColor = tokens.accent.computeLuminance() > 0.55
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
          color: tokens.accent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: tokens.surface, width: 1.2),
        ),
        child: text,
      ),
      NavBadgeStyle.glowDot => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: tokens.accent,
          shape: BoxShape.circle,
          border: Border.all(color: tokens.surface, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: tokens.accent.withValues(alpha: 0.85),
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
            color: tokens.accent,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: tokens.border, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: tokens.border,
                blurRadius: 0,
                offset: const Offset(1.5, 1.5),
              ),
            ],
          ),
          child: text,
        ),
      ),
    };
  }
}

/// Morphing circular '+' -> '×' expandable-menu trigger.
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
    final blurSigma = tokens.neoBrutalist
        ? 0.0
        : KadakPerformance.of(context).blurSigmaFor(16);
    Widget button = AnimatedContainer(
      duration: tokens.motionDuration(260),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: menuOpen
            ? tokens.primary
            : (tokens.neoBrutalist
                  ? tokens.surface
                  : tokens.surface.withValues(
                      alpha: blurSigma > 0.5 ? 0.88 : 0.97,
                    )),
        border: Border.all(
          color: tokens.neoBrutalist
              ? tokens.border
              : (menuOpen ? tokens.primary : tokens.border),
          width: tokens.neoBrutalist ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: tokens.neoBrutalist ? 0 : 18,
            offset: tokens.neoBrutalist
                ? const Offset(3, 3)
                : const Offset(0, 6),
          ),
        ],
      ),
      child: AnimatedRotation(
        turns: menuOpen ? 0.125 : 0.0, // '+' rotates 45deg into '×'
        duration: tokens.motionDuration(260),
        curve: Curves.easeOutBack,
        child: Icon(
          Icons.add_rounded,
          size: size * 0.46,
          color: menuOpen
              ? (tokens.primary.computeLuminance() > 0.5
                    ? Colors.black
                    : Colors.white)
              : tokens.textPrimary,
        ),
      ),
    );
    if (blurSigma > 0.5) {
      button = ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: button,
        ),
      );
    }
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: menuOpen ? 'Close quick menu' : 'Open quick menu',
      child: GestureDetector(
        onTap: () {
          if (enableHaptics) {
            HapticFeedback.mediumImpact();
          }
          if (tokens.enableSoundFx) {
            SystemSound.play(SystemSoundType.click);
          }
          onTap();
        },
        child: button,
      ),
    );
  }
}
