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
        color: tokens.neoBrutalist
            ? tokens.surface
            : tokens.surface.withValues(alpha: isFlat ? 0.96 : 0.84),
        borderRadius: BorderRadius.circular(radius),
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
      ),
      child: _buildExpandingPillRow(context, tokens),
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
                  if (enableHaptics) {
                    HapticFeedback.mediumImpact();
                  }
                  if (tokens.enableSoundFx) {
                    SystemSound.play(SystemSoundType.click);
                  }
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
                            : (tokens.neoBrutalist
                                  ? tokens.surface
                                  : tokens.surface.withValues(alpha: 0.88)),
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
                        turns: menuOpen
                            ? 0.125
                            : 0.0, // '+' rotates 45deg cleanly into '×'
                        duration: tokens.motionDuration(260),
                        curve: Curves.easeOutBack,
                        child: Icon(
                          Icons.add_rounded,
                          size: 28,
                          color: menuOpen
                              ? (tokens.primary.computeLuminance() > 0.5
                                    ? Colors.black
                                    : Colors.white)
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
  Widget _buildExpandingPillRow(
    BuildContext context,
    KadakDesignTokens tokens,
  ) {
    final dur = tokens.motionDuration(380);
    // With 7 tabs (Browser added) shrink the icon chips so the expanding
    // pill still fits small phones without overflow.
    final compact = destinations.length > 6;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(destinations.length, (i) {
        final dest = destinations[i];
        final active = i == currentIndex;
        final activeTextColor = tokens.primary.computeLuminance() > 0.62
            ? Colors.black
            : tokens.textPrimary;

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
                    horizontal: active ? (compact ? 7 : 10) : 0,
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
                        width: compact ? 29 : 34,
                        height: compact ? 29 : 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: active
                              ? LinearGradient(
                                  colors: [tokens.primary, tokens.secondary],
                                )
                              : null,
                          color: active ? null : Colors.transparent,
                        ),
                        child: AnimatedSlide(
                          duration: dur,
                          curve: Curves.easeOutBack,
                          offset: Offset(0, active ? -0.06 : 0),
                          child: Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                active ? dest.activeIcon : dest.icon,
                                size: compact ? 16 : 19,
                                color: active
                                    ? Colors.white
                                    : tokens.textSecondary,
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
                      ),
                      if (active) ...[
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            dest.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 11 : 12,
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
