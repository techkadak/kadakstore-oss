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

  const KadakBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.destinations,
    this.enableHaptics = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final style = tokens.navBarStyle;
    final isFlat = style == NavBarStyle.minimalFlat;
    final radius = switch (style) {
      NavBarStyle.floatingGlass => 28.0,
      NavBarStyle.capsuleDock => 999.0,
      NavBarStyle.neonRail => 22.0,
      NavBarStyle.minimalFlat => 0.0,
    };

    final barContent = Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: tokens.neoBrutalist ? tokens.surface : tokens.surface.withValues(alpha: isFlat ? 0.96 : 0.86),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: style == NavBarStyle.neonRail ? tokens.primary.withValues(alpha: 0.6) : tokens.border,
          width: tokens.neoBrutalist ? 2.0 : (style == NavBarStyle.neonRail ? 1.4 : 1.0),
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
                          .withValues(alpha: style == NavBarStyle.neonRail ? 0.25 : 0.28),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(destinations.length, (i) {
          final dest = destinations[i];
          final active = i == currentIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (enableHaptics) HapticFeedback.selectionClick();
                onSelect(i);
              },
              child: AnimatedContainer(
                duration: tokens.motionDuration(240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: active
                      ? (tokens.neoBrutalist ? tokens.primary : tokens.primary.withValues(alpha: 0.16))
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(style == NavBarStyle.capsuleDock ? 999 : 18),
                  border: active && tokens.neoBrutalist
                      ? Border.all(color: tokens.border, width: 1.6)
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          dest.label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 10.5,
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
    );

    if (isFlat) {
      return SafeArea(top: false, child: barContent);
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: barContent,
          ),
        ),
      ),
    );
  }
}
