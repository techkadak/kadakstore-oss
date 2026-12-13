// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/kadak_theme.dart';
import 'kadak_motion_tokens.dart';

class KadakWalletCardItem {
  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback? onTap;

  const KadakWalletCardItem({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.gradient,
    this.onTap,
  });
}

/// Interactive layered pocket card stack inspired by Video 6 ("Wallet Animation").
/// Colored cards sit tucked inside a frosted/dark front pocket; tapping fans them
/// upward with staggered spring physics so the user can inspect and tap each item.
class KadakWalletStack extends StatefulWidget {
  final String pocketTitle;
  final String pocketValue;
  final String pocketSubtitle;
  final List<KadakWalletCardItem> cards;

  const KadakWalletStack({
    super.key,
    required this.pocketTitle,
    required this.pocketValue,
    required this.pocketSubtitle,
    required this.cards,
  });

  @override
  State<KadakWalletStack> createState() => _KadakWalletStackState();
}

class _KadakWalletStackState extends State<KadakWalletStack> {
  bool _expanded = false;

  void _toggle() {
    HapticFeedback.selectionClick();
    setState(() => _expanded = !_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final cards = widget.cards;
    final dur = KadakMotion.duration(context, KadakMotion.msSlow);
    final curve = KadakMotion.springOut;

    final collapsedHeight = 148.0;
    final expandedHeight = 148.0 + (cards.length * 42.0).clamp(42.0, 180.0);

    return GestureDetector(
      onTap: _toggle,
      child: AnimatedContainer(
        duration: dur,
        curve: curve,
        height: _expanded ? expandedHeight : collapsedHeight,
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(
            color: _expanded
                ? tokens.primary.withValues(alpha: 0.6)
                : tokens.border,
            width: tokens.borderThickness,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(14),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Header row
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Row(
                children: [
                  Text(
                    widget.pocketTitle,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: tokens.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _expanded ? 'Tuck In' : 'Fan Out',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: tokens.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: _expanded ? 0.5 : 0.0,
                          duration: dur,
                          child: Icon(
                            Icons.keyboard_arrow_up_rounded,
                            size: 16,
                            color: tokens.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Stacked colored cards tucked behind the front pocket
            for (int i = 0; i < cards.length; i++)
              AnimatedPositioned(
                duration: dur,
                curve: curve,
                left: (cards.length - 1 - i) * (_expanded ? 2.0 : 5.0),
                right: (cards.length - 1 - i) * (_expanded ? 2.0 : 5.0),
                bottom: _expanded
                    ? 56.0 + ((cards.length - 1 - i) * 44.0)
                    : 32.0 + ((cards.length - 1 - i) * 10.0),
                height: 62,
                child: GestureDetector(
                  onTap: () {
                    if (!_expanded) {
                      _toggle();
                    } else {
                      HapticFeedback.lightImpact();
                      cards[i].onTap?.call();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: cards[i].gradient),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: cards[i].gradient.first.withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, -2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Icon(cards[i].icon, color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                cards[i].title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                cards[i].subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.86),
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            cards[i].badge,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            // Front Sleek Wallet Pocket
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 62,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF1E293B),
                      const Color(0xFF0F172A),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.pocketValue,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            widget.pocketSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.account_balance_wallet_rounded,
                      color: tokens.primary,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
