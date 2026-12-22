import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../animations/kadak_motion_tokens.dart';
import '../services/kadak_power_features.dart';
import '../theme/kadak_theme.dart';

// Video 2: Elastic Spring App Pull-to-Refresh Header Banner
class KadakAnimatedRefreshBanner extends StatefulWidget {
  final bool refreshing;
  final String subtitle;

  const KadakAnimatedRefreshBanner({
    super.key,
    required this.refreshing,
    required this.subtitle,
  });

  @override
  State<KadakAnimatedRefreshBanner> createState() => _KadakAnimatedRefreshBannerState();
}

class _KadakAnimatedRefreshBannerState extends State<KadakAnimatedRefreshBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_ctrl, context, active: widget.refreshing);
  }

  @override
  void didUpdateWidget(covariant KadakAnimatedRefreshBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    KadakMotion.syncRepeat(_ctrl, context, active: widget.refreshing);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AnimatedSize(
      duration: tokens.motionDuration(320),
      curve: Curves.easeOutBack,
      child: widget.refreshing
          ? Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 10),
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, _) {
                  final bounce = (math.sin(_ctrl.value * 2 * math.pi).abs()) * 6;
                  return Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: tokens.primary.withValues(alpha: 0.5), width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: tokens.primary.withValues(alpha: 0.12),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.translate(
                            offset: Offset(0, -bounce),
                            child: Transform.rotate(
                              angle: _ctrl.value * 2 * math.pi,
                              child: Icon(Icons.radar_rounded, size: 20, color: tokens.primary),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.subtitle,
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: tokens.textPrimary),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

// Video 4: Stacked Layered Color Cards (Starter Packs Depth Deck)
class StackedColorDeck extends StatefulWidget {
  final List<StarterPack> packs;
  final ValueChanged<StarterPack> onSelectPack;

  const StackedColorDeck({
    super.key,
    required this.packs,
    required this.onSelectPack,
  });

  @override
  State<StackedColorDeck> createState() => _StackedColorDeckState();
}

class _StackedColorDeckState extends State<StackedColorDeck> {
  int _frontIndex = 0;

  static const _cardColors = [
    Color(0xFFB6FF00),
    Color(0xFFC4B5FD),
    Color(0xFFF699B8),
    Color(0xFFFCE38A),
  ];

  @override
  Widget build(BuildContext context) {
    final packs = widget.packs;
    if (packs.isEmpty) return const SizedBox.shrink();
    final ordered = List.generate(packs.length, (i) => (idx: (i + _frontIndex) % packs.length, pos: i));

    return SizedBox(
      height: 186,
      child: Stack(
        children: ordered.reversed.map((entry) {
          final pack = packs[entry.idx];
          final pos = entry.pos;
          final color = _cardColors[entry.idx % _cardColors.length];
          final topOffset = pos * 24.0;
          final scale = 1.0 - (pos * 0.035);

          return AnimatedPositioned(
            duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutBack,
            top: topOffset,
            left: 16,
            right: 16,
            child: Transform.scale(
              scale: scale,
              child: GestureDetector(
                onTap: () {
                  if (pos == 0) {
                    widget.onSelectPack(pack);
                  } else {
                    setState(() => _frontIndex = entry.idx);
                  }
                },
                child: Container(
                  height: 112,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.black, width: 1.8),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            pack.title,
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 15),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '0${entry.idx + 1}',
                              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        pack.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.w500),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${pack.repoFullNames.length} FOSS Apps Bundle',
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 11),
                          ),
                          const Text(
                            'Tap to install →',
                            style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// Video 4: Volt-Lime Animated Bar Chart Card (Explorer Radar Statistics)
class VoltLimeAnalyticsCard extends StatefulWidget {
  final int totalApps;
  final int freshDaily;
  final int downloads;
  final int favorites;

  const VoltLimeAnalyticsCard({
    super.key,
    required this.totalApps,
    required this.freshDaily,
    required this.downloads,
    required this.favorites,
  });

  @override
  State<VoltLimeAnalyticsCard> createState() => _VoltLimeAnalyticsCardState();
}

class _VoltLimeAnalyticsCardState extends State<VoltLimeAnalyticsCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final values = [0.45, 0.72, 0.58, 0.88, 0.64, 0.94, 0.82];
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC5F82A), Color(0xFF9DF235)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black, width: 1.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Weekly Radar Statistics',
                style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 15),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  '+${widget.freshDaily} today',
                  style: const TextStyle(color: Color(0xFFC5F82A), fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Catalog: ${widget.totalApps} OSS • ${widget.downloads} Downloads • ${widget.favorites} Saved',
            style: const TextStyle(color: Colors.black87, fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 76,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                final t = Curves.easeOutBack.transform(_ctrl.value);
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(values.length, (i) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                          width: 22,
                          height: (46 * values[i] * t).clamp(4.0, 48.0),
                          decoration: BoxDecoration(
                            color: i == 5 ? Colors.black : Colors.black.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          labels[i],
                          style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w800),
                        ),
                      ],
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
