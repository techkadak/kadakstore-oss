import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../responsive/kadak_adaptive_grid.dart';
import '../responsive/kadak_performance_mode.dart';
import '../responsive/kadak_responsive_tokens.dart';
import '../theme/kadak_theme.dart';

class ExpandableMenuAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const ExpandableMenuAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

// Video 1: Blurred 3x3 Popover Menu anchored above Expandable Tab Bar '+'
//
// Phase A: when closed, the overlay (including its full-screen
// BackdropFilter) is removed from the tree entirely after the exit
// animation — previously it stayed mounted forever, recomputing a
// full-screen blur every frame and sitting in the hit-test path.
class ExpandableDockMenuOverlay extends StatefulWidget {
  final bool visible;
  final VoidCallback onDismiss;
  final List<ExpandableMenuAction> actions;

  const ExpandableDockMenuOverlay({
    super.key,
    required this.visible,
    required this.onDismiss,
    required this.actions,
  });

  @override
  State<ExpandableDockMenuOverlay> createState() =>
      _ExpandableDockMenuOverlayState();
}

class _ExpandableDockMenuOverlayState extends State<ExpandableDockMenuOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;

  /// Whether the overlay subtree exists at all. True while visible or
  /// while the exit animation is still running.
  bool _inTree = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed && !widget.visible && _inTree) {
        setState(() => _inTree = false);
      }
    });
    if (widget.visible) {
      _inTree = true;
      _controller.value = 1;
    }
  }

  @override
  void didUpdateWidget(ExpandableDockMenuOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) {
      return;
    }
    final duration = context.tokens.motionDuration(260);
    _controller.duration = duration;
    _controller.reverseDuration = duration;
    if (widget.visible) {
      setState(() => _inTree = true);
      _controller.forward();
    } else if (duration == Duration.zero) {
      // Reduced motion: no exit animation, leave the tree immediately.
      _controller.value = 0;
      setState(() => _inTree = false);
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_inTree) {
      return const SizedBox.shrink();
    }
    final tokens = context.tokens;
    final performance = KadakPerformance.of(context);
    final blurSigma = performance.blurSigmaFor(18);
    final media = MediaQuery.of(context);

    return IgnorePointer(
      // Never intercept touches while closing/closed.
      ignoring: !widget.visible,
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) {
          return Opacity(opacity: _curve.value, child: child);
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: widget.onDismiss,
                child: blurSigma > 0.5
                    ? BackdropFilter(
                        filter: ImageFilter.blur(
                          sigmaX: blurSigma,
                          sigmaY: blurSigma,
                        ),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.28),
                        ),
                      )
                    : Container(color: Colors.black.withValues(alpha: 0.42)),
              ),
            ),
            Positioned.fill(
              child: SafeArea(
                top: false,
                // Bottom inset is already inside floatingBottomOffset.
                bottom: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      KadakInsets.floatingBottomOffset(context, gap: 10),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 480,
                        // Short landscape windows: cap height and scroll
                        // instead of overflowing.
                        maxHeight: media.size.height * 0.72,
                      ),
                      child: AnimatedBuilder(
                        animation: _curve,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: 0.84 + 0.16 * _curve.value,
                            alignment: Alignment.bottomRight,
                            child: child,
                          );
                        },
                        child: _buildMenuCard(context, tokens, blurSigma),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(
    BuildContext context,
    KadakDesignTokens tokens,
    double blurSigma,
  ) {
    final card = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.neoBrutalist
            ? tokens.surface
            : tokens.surface.withValues(alpha: blurSigma > 0.5 ? 0.92 : 0.98),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: tokens.border,
          width: tokens.neoBrutalist ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.26),
            blurRadius: tokens.neoBrutalist ? 0 : 28,
            offset: tokens.neoBrutalist
                ? const Offset(5, 5)
                : const Offset(0, 10),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: KadakAdaptiveGrid(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.actions.length,
          minItemWidth: 96,
          maxColumns: 3,
          spacing: 10,
          childAspectRatio: 1.06,
          itemBuilder: (_, idx) {
            final act = widget.actions[idx];
            return Material(
              color: tokens.surfaceAlt.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  widget.onDismiss();
                  act.onTap();
                },
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        act.icon,
                        size: 24,
                        color: tokens.neoBrutalist
                            ? tokens.textPrimary
                            : tokens.primary,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        act.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    if (blurSigma <= 0.5 || tokens.neoBrutalist) {
      return card;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: card,
      ),
    );
  }
}
