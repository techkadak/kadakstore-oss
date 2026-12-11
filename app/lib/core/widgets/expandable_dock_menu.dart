import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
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
class ExpandableDockMenuOverlay extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: tokens.motionDuration(240),
        curve: Curves.easeOutCubic,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: onDismiss,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: visible ? 10 : 0, sigmaY: visible ? 10 : 0),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.28),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 102,
              child: SafeArea(
                top: false,
                child: AnimatedScale(
                  scale: visible ? 1.0 : 0.84,
                  alignment: Alignment.bottomRight,
                  duration: tokens.motionDuration(280),
                  curve: Curves.easeOutBack,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: tokens.neoBrutalist
                              ? tokens.surface
                              : tokens.surface.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: tokens.border,
                            width: tokens.neoBrutalist ? 2.0 : 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.26),
                              blurRadius: tokens.neoBrutalist ? 0 : 28,
                              offset: tokens.neoBrutalist ? const Offset(5, 5) : const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: actions.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.06,
                          ),
                          itemBuilder: (_, idx) {
                            final act = actions[idx];
                            return Material(
                              color: tokens.surfaceAlt.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(18),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () {
                                  onDismiss();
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
                                        color: tokens.neoBrutalist ? tokens.textPrimary : tokens.primary,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        act.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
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
}
