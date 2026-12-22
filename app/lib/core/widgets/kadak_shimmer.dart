// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../animations/kadak_motion_tokens.dart';
import '../theme/kadak_theme.dart';

class KadakShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double? borderRadius;

  const KadakShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  @override
  State<KadakShimmerBox> createState() => _KadakShimmerBoxState();
}

class _KadakShimmerBoxState extends State<KadakShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_controller, context);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = widget.borderRadius ?? tokens.cardRadius;
    if (KadakMotion.isReducedMotion(context)) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: tokens.surfaceAlt,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        final v = _controller.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(-1.0 + v * 2.4, -0.2),
              end: Alignment(0.2 + v * 2.4, 0.2),
              colors: [
                tokens.surfaceAlt.withValues(alpha: 0.45),
                tokens.textSecondary.withValues(alpha: 0.16),
                tokens.surfaceAlt.withValues(alpha: 0.45),
              ],
            ),
          ),
        );
      },
    );
  }
}

class KadakSkeletonList extends StatelessWidget {
  final int count;
  const KadakSkeletonList({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        count,
        (i) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              const KadakShimmerBox(width: 58, height: 58, borderRadius: 16),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    KadakShimmerBox(width: 170, height: 16, borderRadius: 6),
                    SizedBox(height: 8),
                    KadakShimmerBox(width: 240, height: 12, borderRadius: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
