import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

class KadakBottomNav extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final style = tokens.navBarStyle;
    final isFlat = style == NavBarStyle.minimalFlat;
    final radius = switch (style) {
      NavBarStyle.floatingGlass => 32.0,
      NavBarStyle.soRoyaPill => 999.0,
      NavBarStyle.capsuleDock => 999.0,
      NavBarStyle.neonRail => 22.0,
      NavBarStyle.minimalFlat => 0.0,
    };

    final dockBar = Container(
      height: 66,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: tokens.neoBrutalist ? tokens.surface : tokens.surface.withValues(alpha: isFlat ? 0.96 : 0.84),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: style == NavBarStyle.neonRail ? tokens.primary.withValues(alpha: 0.6) : tokens.border,
          width: tokens.neoBrutalist ? 2.0 : (style == NavBarStyle.neonRail ? 1.4 : tokens.borderThickness),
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
                      color: (style == NavBarStyle.neonRail ? tokens.primary : Colors.black)
                          .withValues(alpha: style == NavBarStyle.neonRail ? 0.25 : 0.26),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
      ),
      child: style == NavBarStyle.soRoyaPill
          ? _buildSoRoyaCompactRow(context, tokens)
          : LayoutBuilder(
        builder: (context, constraints) {
          final count = destinations.isEmpty ? 1 : destinations.length;
          final itemW = constraints.maxWidth / count;
          final safeIndex = currentIndex.clamp(0, count - 1);

          return Stack(
            children: [
              // Video 1: Sliding Frosted Active Bubble Pill
              AnimatedPositioned(
                duration: tokens.motionDuration(340),
                curve: Curves.easeOutBack,
                left: safeIndex * itemW + 2,
                top: 1,
                bottom: 1,
                width: (itemW - 4).clamp(24.0, double.infinity),
                child: AnimatedContainer(
                  duration: tokens.motionDuration(240),
                  decoration: BoxDecoration(
                    color: tokens.neoBrutalist
                        ? tokens.primary
                        : tokens.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(
                      style == NavBarStyle.capsuleDock || style == NavBarStyle.floatingGlass ? 999 : 16,
                    ),
                    border: tokens.neoBrutalist
                        ? Border.all(color: tokens.border, width: 1.6)
                        : Border.all(color: tokens.primary.withValues(alpha: 0.34), width: 1),
                    boxShadow: !tokens.neoBrutalist && tokens.useGlow
                        ? [
                            BoxShadow(
                              color: tokens.primary.withValues(alpha: 0.22),
                              blurRadius: 12,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
              Row(
                children: List.generate(destinations.length, (i) {
                  final dest = destinations[i];
                  final active = i == currentIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (enableHaptics) HapticFeedback.selectionClick();
                        if (tokens.enableSoundFx) SystemSound.play(SystemSoundType.click);
                        onSelect(i);
                      },
                      child: AnimatedScale(
                        scale: active && tokens.animationIntensity.scale > 0 ? 1.04 : 0.96,
                        duration: tokens.motionDuration(220),
                        curve: Curves.easeOutBack,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                AnimatedSwitcher(
                                  duration: tokens.motionDuration(180),
                                  child: Icon(
                                    active ? dest.activeIcon : dest.icon,
                                    key: ValueKey('${dest.label}-$active'),
                                    size: 22,
                                    color: active
                                        ? (tokens.neoBrutalist ? tokens.border : tokens.primary)
                                        : tokens.textSecondary,
                                  ),
                                ),
                                if (dest.badgeCount > 0)
                                  Positioned(
                                    right: tokens.navBadgeStyle == NavBadgeStyle.glowDot ? -4 : -8,
                                    top: tokens.navBadgeStyle == NavBadgeStyle.glowDot ? -2 : -5,
                                    child: tokens.navBadgeStyle == NavBadgeStyle.glowDot
                                        ? Container(
                                            width: 10,
                                            height: 10,
                                            decoration: BoxDecoration(
                                              color: tokens.accent,
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(color: tokens.accent.withValues(alpha: 0.7), blurRadius: 8),
                                              ],
                                            ),
                                          )
                                        : Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: tokens.accent,
                                              borderRadius: BorderRadius.circular(
                                                tokens.navBadgeStyle == NavBadgeStyle.brutalistStamp ? 3 : 999,
                                              ),
                                              border: tokens.navBadgeStyle == NavBadgeStyle.brutalistStamp
                                                  ? Border.all(color: Colors.black, width: 1.4)
                                                  : null,
                                            ),
                                            child: Text(
                                              '${dest.badgeCount}',
                                              style: const TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.black,
                                              ),
                                            ),
                                          ),
                                  ),
                              ],
                            ),
                            if (tokens.showNavLabels) ...[
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  dest.label,
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                    color: active
                                        ? (tokens.neoBrutalist ? tokens.border : tokens.primary)
                                        : tokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );

    if (isFlat && onMenuToggle == null) {
      return SafeArea(top: false, child: dockBar);
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 0, 14, isFlat ? 6 : 12),
        child: Row(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: isFlat
                    ? dockBar
                    : BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                        child: dockBar,
                      ),
              ),
            ),
            if (onMenuToggle != null) ...[
              const SizedBox(width: 10),
              // Video 1: Morphing Circular '+' -> '×' Expandable Tab Bar Menu Trigger
              GestureDetector(
                onTap: () {
                  if (enableHaptics) HapticFeedback.mediumImpact();
                  if (tokens.enableSoundFx) SystemSound.play(SystemSoundType.click);
                  onMenuToggle?.call();
                },
                child: ClipOval(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: AnimatedContainer(
                      duration: tokens.motionDuration(260),
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: menuOpen
                            ? tokens.primary
                            : (tokens.neoBrutalist ? tokens.surface : tokens.surface.withValues(alpha: 0.88)),
                        border: Border.all(
                          color: tokens.neoBrutalist ? tokens.border : (menuOpen ? tokens.primary : tokens.border),
                          width: tokens.neoBrutalist ? 2.0 : 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.24),
                            blurRadius: tokens.neoBrutalist ? 0 : 18,
                            offset: tokens.neoBrutalist ? const Offset(3, 3) : const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: AnimatedRotation(
                        turns: menuOpen ? 0.125 : 0.0, // '+' rotates 45deg cleanly into '×'
                        duration: tokens.motionDuration(260),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          Icons.add_rounded,
                          size: 28,
                          color: menuOpen
                              ? (tokens.primary.computeLuminance() > 0.5 ? Colors.black : Colors.white)
                              : tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Image 7 (SoRoya) Auto-Compacting Text-Aware Liquid Glass Pill Bar:
  /// Inactive tabs compact into frosted circular icon pills, while the active
  /// tab expands dynamically to fit its icon + label + active dot.
  Widget _buildSoRoyaCompactRow(BuildContext context, KadakDesignTokens tokens) {
    final dur = tokens.motionDuration(300);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(destinations.length, (i) {
        final dest = destinations[i];
        final active = i == currentIndex;
        final activeTextColor =
            tokens.primary.computeLuminance() > 0.62 ? Colors.black : tokens.textPrimary;

        return Flexible(
          flex: active ? 3 : 1,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (enableHaptics) HapticFeedback.selectionClick();
              if (tokens.enableSoundFx) SystemSound.play(SystemSoundType.click);
              onSelect(i);
            },
            child: Center(
              child: AnimatedSize(
                duration: dur,
                curve: Curves.easeOutBack,
                child: AnimatedContainer(
                  duration: dur,
                  curve: Curves.easeOutCubic,
                  height: 50,
                  padding: EdgeInsets.symmetric(
                    horizontal: active ? 10 : 0,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: active
                        ? tokens.primary.withValues(alpha: 0.18)
                        : tokens.surfaceAlt.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: active
                          ? tokens.primary.withValues(alpha: 0.52)
                          : tokens.border.withValues(alpha: 0.32),
                      width: active ? 1.3 : 1.0,
                    ),
                    boxShadow: active && tokens.useGlow
                        ? [
                            BoxShadow(
                              color: tokens.primary.withValues(alpha: 0.28),
                              blurRadius: 14,
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: dur,
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: active
                              ? LinearGradient(
                                  colors: [tokens.primary, tokens.secondary],
                                )
                              : null,
                          color: active ? null : Colors.transparent,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              active ? dest.activeIcon : dest.icon,
                              size: 19,
                              color: active ? Colors.white : tokens.textSecondary,
                            ),
                            if (dest.badgeCount > 0)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: tokens.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (active) ...[
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            dest.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: activeTextColor,
                            ),
                          ),
                        ),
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
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
