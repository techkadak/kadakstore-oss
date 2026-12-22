// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/animations/kadak_animations.dart';
import '../../../core/theme/kadak_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/kadak_responsive_grid.dart';
import '../models/streak_models.dart';
import '../models/streak_sound_models.dart';
import '../providers/streak_provider.dart';
import '../services/streak_sound_manager.dart';
import '../widgets/kadak_mascot_widget.dart';
import '../widgets/streak_fire_and_rings.dart';
import 'streak_chest_opening_screen.dart';

// ---------------------------------------------------------------------------
// Screen 5: Achievement Collection (16 Real Progress-Tracked Achievements)
// ---------------------------------------------------------------------------
class StreakAchievementsScreen extends ConsumerStatefulWidget {
  const StreakAchievementsScreen({super.key});

  @override
  ConsumerState<StreakAchievementsScreen> createState() => _StreakAchievementsScreenState();
}

class _StreakAchievementsScreenState extends ConsumerState<StreakAchievementsScreen> {
  late final StreakSoundManager _sound;

  @override
  void initState() {
    super.initState();
    _sound = ref.read(streakSoundProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sound.startBgm(StreakSoundId.bgmAchievementScreen);
    });
  }

  @override
  void dispose() {
    _sound.stopBgm();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final p = st.profile;

    return KadakGradientScaffold(
      appBar: AppBar(title: Text('Achievements (${p.unlockedAchievementCount}/${StreakAchievementDef.all.length})')),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
        itemCount: StreakAchievementDef.all.length,
        itemBuilder: (context, idx) {
          final def = StreakAchievementDef.all[idx];
          final prog = p.achievements[def.id] ?? StreakAchievementProgress(id: def.id);
          final ratio = (prog.progress / def.maxProgress).clamp(0.0, 1.0);

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: KadakScrollReveal(
              index: idx,
              child: KadakBadgeShowcaseCard(
                unlocked: prog.unlocked,
                isLegendary: def.rarity.name == 'legendary',
                glowColor: def.rarity.color,
                child: KadakSurface(
                  padding: const EdgeInsets.all(14),
                  borderColor: prog.unlocked ? def.rarity.color.withValues(alpha: 0.55) : null,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (prog.unlocked ? def.rarity.color : context.tokens.textSecondary).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          def.icon,
                          color: prog.unlocked ? def.rarity.color : context.tokens.textSecondary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(def.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: def.rarity.color.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    def.rarity.label,
                                    style: TextStyle(color: def.rarity.color, fontSize: 10.5, fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(def.description, style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 8),
                            KadakAnimatedProgressBar(
                              value: ratio,
                              height: 6,
                              color: def.rarity.color,
                              secondaryColor: def.rarity.color.withValues(alpha: 0.7),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              prog.unlocked
                                  ? 'Unlocked!'
                                  : '${prog.progress} / ${def.maxProgress} (${def.categoryLabel})',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 6: Badge Collection (Pin Selected Badge to Profile)
// ---------------------------------------------------------------------------
class StreakBadgesScreen extends ConsumerStatefulWidget {
  const StreakBadgesScreen({super.key});

  @override
  ConsumerState<StreakBadgesScreen> createState() => _StreakBadgesScreenState();
}

class _StreakBadgesScreenState extends ConsumerState<StreakBadgesScreen> {
  late final StreakSoundManager _sound;

  @override
  void initState() {
    super.initState();
    _sound = ref.read(streakSoundProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sound.startBgm(StreakSoundId.bgmAchievementScreen);
    });
  }

  @override
  void dispose() {
    _sound.stopBgm();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final ctrl = ref.read(streakProvider.notifier);
    final p = st.profile;

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Badge Collection')),
      body: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        itemCount: StreakAchievementDef.all.length,
        gridDelegate: kadakResponsiveGridDelegate(
          maxCrossAxisExtent: 220,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.92,
          textScale: MediaQuery.textScalerOf(context).scale(1),
        ),
        itemBuilder: (context, idx) {
          final b = StreakAchievementDef.all[idx];
          final unlocked = p.achievements[b.id]?.unlocked == true;
          final selected = p.selectedBadge == b.id;

          return KadakScrollReveal(
            key: ValueKey('badge-${b.id}'),
            index: idx,
            child: KadakBadgeShowcaseCard(
              unlocked: unlocked,
              isLegendary: b.rarity.name == 'legendary',
              glowColor: b.rarity.color,
              child: KadakSurface(
                padding: const EdgeInsets.all(14),
                borderColor: selected ? b.rarity.color.withValues(alpha: 0.6) : null,
                onTap: !unlocked
                    ? null
                    : () {
                        _sound.play(StreakSoundId.rewardCollected, bypassCooldown: true);
                        ctrl.updateSettings(p.copyWith(selectedBadge: b.id));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Pinned "${b.title}" badge to your Profile!')),
                        );
                      },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: unlocked
                            ? LinearGradient(colors: [b.rarity.color, b.rarity.color.withValues(alpha: 0.6)])
                            : null,
                        color: unlocked ? null : context.tokens.surfaceAlt,
                      ),
                      child: Icon(b.icon, color: unlocked ? Colors.white : context.tokens.textSecondary, size: 30),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      b.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      unlocked ? (selected ? 'Pinned on Profile ✓' : 'Tap to Pin') : b.rarity.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: selected ? b.rarity.color : (unlocked ? context.tokens.success : context.tokens.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 7: Permanent Streak Milestone Titles & Ranks (1 Day -> 365 Days)
// ---------------------------------------------------------------------------
class StreakTitlesScreen extends ConsumerStatefulWidget {
  const StreakTitlesScreen({super.key});

  @override
  ConsumerState<StreakTitlesScreen> createState() => _StreakTitlesScreenState();
}

class _StreakTitlesScreenState extends ConsumerState<StreakTitlesScreen> {
  late final StreakSoundManager _sound;

  @override
  void initState() {
    super.initState();
    _sound = ref.read(streakSoundProvider.notifier);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sound.startBgm(StreakSoundId.bgmAchievementScreen);
    });
  }

  @override
  void dispose() {
    _sound.stopBgm();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final p = st.profile;

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Streak Titles & Ranks')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.verified_rounded, color: Color(0xFFF59E0B)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Permanent Unlock Guarantee: Earned titles stay unlocked on your profile forever even if your active daily streak resets later.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final m in StreakMilestone.all)
            Builder(builder: (_) {
              final unlocked = p.unlockedTitles.contains(m.title) || p.longestStreak >= m.days;
              final unlockMs = p.titleUnlockDatesMs[m.title];
              final unlockStr = unlockMs != null
                  ? DateTime.fromMillisecondsSinceEpoch(unlockMs).toString().split(' ').first
                  : null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: KadakSurface(
                  padding: const EdgeInsets.all(14),
                  borderColor: unlocked ? m.accentColor.withValues(alpha: 0.55) : null,
                  child: Row(
                    children: [
                      KadakMascotWidget(
                        variant: m.mascotVariant,
                        animState: unlocked ? KadakMascotAnimState.victory : KadakMascotAnimState.sleeping,
                        size: 62,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${m.days} ${m.days == 1 ? 'Day' : 'Days'} • ${m.title}',
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                                color: unlocked ? m.accentColor : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(m.description, style: Theme.of(context).textTheme.bodySmall),
                            if (unlockStr != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Unlocked: $unlockStr',
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.tokens.success),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Icon(
                        unlocked ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                        color: unlocked ? context.tokens.success : context.tokens.textSecondary,
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 8: Treasure Chest Rewards Vault (Tap to Open Video-2 Animation)
// ---------------------------------------------------------------------------
class StreakChestsScreen extends ConsumerWidget {
  const StreakChestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(streakProvider);
    final p = st.profile;

    return KadakGradientScaffold(
      appBar: AppBar(title: Text('Treasure Chests (${p.rewards.length})')),
      body: p.rewards.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    StreakTreasureChestVisual(accentColor: const Color(0xFFFF6D00), size: 150),
                    const SizedBox(height: 12),
                    const Text(
                      'No Milestone Chests Yet',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Reach streak milestones (Day 1, 3, 7, 14, 21, 30, 50, 75, 100...) or finish every 5 unique lessons to earn interactive Treasure Chests!',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              itemCount: p.rewards.length,
              itemBuilder: (context, idx) {
                final chest = p.rewards[idx];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: KadakSurface(
                    padding: const EdgeInsets.all(14),
                    borderColor: !chest.claimed ? chest.rarity.color.withValues(alpha: 0.55) : null,
                    child: Row(
                      children: [
                        StreakTreasureChestVisual(
                          accentColor: chest.rarity.color,
                          openFraction: chest.claimed ? 1.0 : 0.0,
                          size: 68,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${chest.rarity.label} • ${chest.title}',
                                style: TextStyle(fontWeight: FontWeight.w900, color: chest.rarity.color),
                              ),
                              Text(chest.reason, style: Theme.of(context).textTheme.bodySmall),
                              const SizedBox(height: 4),
                              Text(
                                'Rewards: +${chest.bonusXp} XP${chest.grants2xBoost ? ' • 2x Boost' : ''}${chest.grantsFreezes > 0 ? ' • +${chest.grantsFreezes} Freeze' : ''}${chest.unlockedCosmeticLabel != null ? ' • ${chest.unlockedCosmeticLabel}' : ''}',
                                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (!chest.claimed)
                          FilledButton(
                            onPressed: () {
                              ref.read(streakSoundProvider.notifier).play(StreakSoundId.uiTap);
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => StreakChestOpeningScreen(chest: chest)),
                              );
                            },
                            child: const Text('Open'),
                          )
                        else
                          const Chip(label: Text('Opened')),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
