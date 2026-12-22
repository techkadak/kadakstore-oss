// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/animations/kadak_animations.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/kadak_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../../../core/widgets/kadak_responsive_grid.dart';
import '../data/streak_curriculum.dart';
import '../models/streak_models.dart';
import '../models/streak_sound_models.dart';
import '../providers/streak_provider.dart';
import '../services/streak_date_engine.dart';
import '../services/streak_sound_manager.dart';
import '../widgets/kadak_mascot_widget.dart';
import '../widgets/streak_fire_and_rings.dart';
import 'streak_chest_opening_screen.dart';

class StreakDashboardScreen extends ConsumerWidget {
  const StreakDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(streakProvider);
    final ctrl = ref.read(streakProvider.notifier);
    final sound = ref.read(streakSoundProvider.notifier);
    final soundSettings = ref.watch(streakSoundProvider);
    final prefs = ref.watch(settingsProvider);
    final tokens = context.tokens;
    final p = st.profile;

    final eval = st.healthEvaluation();
    final todayLesson = StreakCurriculum.dailySpotlightForDate(eval.todayYmd);
    final isHi = p.languageMode == StreakLanguageMode.hinglish;
    final todayDone = eval.status == StreakHealthStatus.completedToday;
    final weekYmds = StreakDateEngine.currentWeekYmdsSundayStart(eval.todayYmd);
    const dayNames = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
    final currentMilestone = StreakMilestone.currentMilestoneForTitles(p.unlockedTitles, eval.displayStreak);
    final nextChest = p.rewards.where((r) => !r.claimed).firstOrNull;
    final xpProgress = XpLevelSystem.progressWithinLevel(p.totalXP);

    final heroAnim = st.mascotTriggerTick > 0
        ? st.mascotOverrideAnim
        : todayDone
            ? KadakMascotAnimState.happyBouncing
            : eval.status == StreakHealthStatus.missedOneDayRecoverable
                ? KadakMascotAnimState.surprised
                : KadakMascotAnimState.idleBreathing;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 118),
        children: [
          // Top Header Bar
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tech Kadak Streak',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text(
                      '${p.currentTitle} • Lvl ${p.currentLevel} (${XpLevelSystem.rankLabelForLevel(p.currentLevel)})',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: tokens.primary, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
              // Hinglish / English quick pill toggle
              ActionChip(
                avatar: Icon(Icons.translate_rounded, size: 15, color: tokens.primary),
                label: Text(p.languageMode.label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                onPressed: () {
                  final next = isHi ? StreakLanguageMode.english : StreakLanguageMode.hinglish;
                  sound.play(isHi ? StreakSoundId.uiToggleOff : StreakSoundId.uiToggleOn);
                  ctrl.updateSettings(p.copyWith(languageMode: next));
                },
              ),
              IconButton(
                tooltip: 'Sound & Audio Settings',
                onPressed: () {
                  sound.play(StreakSoundId.uiTap);
                  context.push('/streak/sound');
                },
                icon: Icon(
                  soundSettings.masterEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Streak Settings',
                onPressed: () {
                  sound.play(StreakSoundId.uiTap);
                  context.push('/streak/settings');
                },
                icon: const Icon(Icons.tune_rounded),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Original Green 3D Mascot Hero Stage (Inspired by reference image)
          KadakMascotHeroStage(
            variant: p.mascotVariant,
            animState: heroAnim,
            skinId: p.activeSkin,
            frameId: p.activeFrame,
            topLeftTag: isHi ? 'Daily Learn' : 'Think Clearer',
            topRightTag: isHi ? 'Better Habits' : 'Level ${p.currentLevel}',
            bottomCaption: todayDone
                ? (isHi
                    ? 'Aaj ka learning goal complete! Streak ${eval.displayStreak} din par safe hai.'
                    : 'Today\'s learning goal is complete! ${eval.displayStreak}-day streak locked in.')
                : (isHi
                    ? 'Aaj 1 short lesson ya quiz complete karein apni streak chalane ke liye!'
                    : 'Complete 1 qualifying lesson or quiz today to extend your streak!'),
            currentStreak: eval.displayStreak,
            onTapMascot: () {
              final states = [
                KadakMascotAnimState.happyBouncing,
                KadakMascotAnimState.excitedJumping,
                KadakMascotAnimState.dancing,
                KadakMascotAnimState.curious,
                KadakMascotAnimState.celebrating,
              ];
              final pick = states[DateTime.now().millisecond % states.length];
              ctrl.triggerMascotAnimation(pick);
            },
          ),

          const SizedBox(height: 12),

          // Streak Freeze Recovery Warning (Shown explicitly when 1 day missed and Freeze is available)
          if (eval.canUseFreezeToRecover) ...[
            KadakSurface(
              padding: const EdgeInsets.all(14),
              borderColor: const Color(0xFF38BDF8).withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.ac_unit_rounded, color: Color(0xFF38BDF8)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Save Your ${p.currentStreak}-Day Streak!',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'You missed yesterday (${eval.yesterdayYmd}). Use 1 Streak Freeze from your inventory (${p.streakFreezes} available) to protect it before today\'s lesson?',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () async {
                      final ok = await ctrl.activateStreakFreezeProtection(coverYesterday: true);
                      sound.play(ok ? StreakSoundId.uiSuccess : StreakSoundId.uiError);
                      if (ok && context.mounted) {
                        sound.play(StreakSoundId.mascotHappy);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Streak Freeze activated for yesterday! Complete today\'s lesson next.')),
                        );
                      }
                    },
                    icon: const Icon(Icons.shield_rounded, size: 17),
                    label: const Text('Use 1 Streak Freeze Now'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Unclaimed Treasure Chest Banner (if any milestone/explorer chest waits)
          if (nextChest != null) ...[
            KadakSurface(
              padding: const EdgeInsets.all(14),
              borderColor: nextChest.rarity.color.withValues(alpha: 0.55),
              onTap: () {
                sound.play(StreakSoundId.uiCardSelect);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => StreakChestOpeningScreen(chest: nextChest)),
                );
              },
              child: Row(
                children: [
                  StreakTreasureChestVisual(accentColor: nextChest.rarity.color, size: 54),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${nextChest.rarity.label} Chest Ready!',
                          style: TextStyle(fontWeight: FontWeight.w900, color: nextChest.rarity.color),
                        ),
                        Text(nextChest.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        Text('Tap to open animated rewards (${p.unclaimedChestCount} waiting)',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Today's Qualifying Activity Spotlight Card (Video 1 Rotating Neon Border when pending)
          KadakNeonBorderCard(
            active: !todayDone,
            borderRadius: tokens.cardRadius,
            borderWidth: 1.8,
            child: KadakSurface(
              padding: const EdgeInsets.all(16),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: todayLesson.category.color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(todayLesson.category.icon, size: 13, color: todayLesson.category.color),
                          const SizedBox(width: 5),
                          Text(
                            todayLesson.category.label,
                            style: TextStyle(
                              color: todayLesson.category.color,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: (todayDone ? tokens.success : tokens.primary).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        todayDone ? 'Today Done ✓' : '+${todayLesson.activityType.baseXp} XP Goal',
                        style: TextStyle(
                          color: todayDone ? tokens.success : tokens.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  isHi ? todayLesson.titleHi : todayLesson.titleEn,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  isHi ? todayLesson.summaryHi : todayLesson.summaryEn,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () {
                        sound.play(StreakSoundId.uiTap);
                        context.push('/streak/learn', extra: todayLesson);
                      },
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: Text(todayDone ? 'Read Lesson Again' : 'Start Daily Lesson (${todayLesson.readMinutes}m)'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        sound.play(StreakSoundId.uiTap);
                        context.push('/streak/quiz');
                      },
                      icon: const Icon(Icons.quiz_rounded, size: 18),
                      label: const Text('Take Daily Quiz'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          ),

          const SizedBox(height: 12),

          // Compact Weekly Streak Strip + XP Progress Ring Row
          KadakSurface(
            padding: const EdgeInsets.all(14),
            onTap: () => context.push('/streak/calendar'),
            child: Column(
              children: [
                Row(
                  children: [
                    StreakProgressRing(
                      progress: xpProgress,
                      color: tokens.primary,
                      size: 62,
                      strokeWidth: 6,
                      center: Text(
                        'L${p.currentLevel}',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${p.totalXP} XP • Longest: ${p.longestStreak}d • Freezes: ${p.streakFreezes}',
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Next title after ${currentMilestone.title}: ${p.unlockedTitles.length}/${StreakMilestone.all.length} ranks unlocked',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.calendar_month_rounded),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (i) {
                    final ymd = weekYmds[i];
                    final rec = st.historyByDate[ymd];
                    final done = rec?.completed == true;
                    final frozen = rec?.frozen == true;
                    final isToday = ymd == eval.todayYmd;
                    return Column(
                      children: [
                        Text(
                          dayNames[i],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
                            color: isToday ? tokens.primary : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: frozen
                                ? const Color(0xFF38BDF8).withValues(alpha: 0.22)
                                : done
                                    ? const Color(0xFFFF7A00)
                                    : tokens.border.withValues(alpha: 0.24),
                            border: isToday ? Border.all(color: tokens.primary, width: 2) : null,
                          ),
                          child: Icon(
                            frozen
                                ? Icons.ac_unit_rounded
                                : done
                                    ? Icons.local_fire_department_rounded
                                    : Icons.circle_outlined,
                            size: done || frozen ? 16 : 12,
                            color: frozen
                                ? const Color(0xFF38BDF8)
                                : done
                                    ? Colors.white
                                    : tokens.textSecondary,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Video 6: Interactive Layered Wallet Stack for Streak Vault & Tokens
          KadakWalletStack(
            pocketTitle: 'Streak Rewards & Protection Vault',
            pocketValue: '${p.totalXP} XP • Level ${p.currentLevel}',
            pocketSubtitle: '${p.unclaimedChestCount} Chest(s) • ${p.streakFreezes} Freeze(s) • Tap to fan cards',
            cards: [
              KadakWalletCardItem(
                title: 'Treasure Chests',
                subtitle: p.unclaimedChestCount > 0 ? '${p.unclaimedChestCount} ready to open!' : 'Milestone & Explorer Vault',
                badge: '${p.rewards.length} Total',
                icon: Icons.card_giftcard_rounded,
                gradient: const [Color(0xFFF59E0B), Color(0xFFEF4444)],
                onTap: () => context.push('/streak/chests'),
              ),
              KadakWalletCardItem(
                title: 'Streak Freeze Shield',
                subtitle: 'Protects your streak if you miss 1 day',
                badge: '${p.streakFreezes} Left',
                icon: Icons.ac_unit_rounded,
                gradient: const [Color(0xFF0EA5E9), Color(0xFF6366F1)],
                onTap: () => context.push('/streak/freeze'),
              ),
              KadakWalletCardItem(
                title: 'Badges & Titles',
                subtitle: '${p.unlockedAchievementCount}/${StreakAchievementDef.all.length} Achievements',
                badge: p.currentTitle,
                icon: Icons.emoji_events_rounded,
                gradient: const [Color(0xFF10B981), Color(0xFF0D9488)],
                onTap: () => context.push('/streak/achievements'),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // All Streak Hub Navigation Grid (covers ALL 14 screens cleanly!)
          Text(
            'Learning & Rewards Hub',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: kadakResponsiveGridDelegate(
              maxCrossAxisExtent: 140,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.12,
              textScale: MediaQuery.textScalerOf(context).scale(1),
            ),
            children: [
              _HubTile(
                icon: Icons.menu_book_rounded,
                label: 'Daily Learn',
                color: const Color(0xFF2CC56F),
                onTap: () => context.push('/streak/learn'),
              ),
              _HubTile(
                icon: Icons.quiz_rounded,
                label: 'Daily Quiz',
                color: const Color(0xFF3B82F6),
                onTap: () => context.push('/streak/quiz'),
              ),
              _HubTile(
                icon: Icons.calendar_month_rounded,
                label: 'Calendar',
                color: const Color(0xFFFF7A00),
                onTap: () => context.push('/streak/calendar'),
              ),
              _HubTile(
                icon: Icons.emoji_events_rounded,
                label: 'Achievements',
                subtitle: '${p.unlockedAchievementCount}/${StreakAchievementDef.all.length}',
                color: const Color(0xFFA855F7),
                onTap: () => context.push('/streak/achievements'),
              ),
              _HubTile(
                icon: Icons.verified_rounded,
                label: 'Badges',
                color: const Color(0xFFEC4899),
                onTap: () => context.push('/streak/badges'),
              ),
              _HubTile(
                icon: Icons.military_tech_rounded,
                label: 'Titles & Ranks',
                color: const Color(0xFFF59E0B),
                onTap: () => context.push('/streak/titles'),
              ),
              _HubTile(
                icon: Icons.card_giftcard_rounded,
                label: 'Treasure Vault',
                subtitle: p.unclaimedChestCount > 0 ? '${p.unclaimedChestCount} Open!' : '${p.rewards.length}',
                color: const Color(0xFFFF6D00),
                onTap: () => context.push('/streak/chests'),
              ),
              _HubTile(
                icon: Icons.ac_unit_rounded,
                label: 'Streak Freeze',
                subtitle: '${p.streakFreezes} Left',
                color: const Color(0xFF38BDF8),
                onTap: () => context.push('/streak/freeze'),
              ),
              _HubTile(
                icon: Icons.auto_graph_rounded,
                label: 'XP & Levels',
                subtitle: 'Lvl ${p.currentLevel}',
                color: const Color(0xFF10B981),
                onTap: () => context.push('/streak/xp'),
              ),
              _HubTile(
                icon: Icons.history_rounded,
                label: 'Learn History',
                subtitle: '${st.learningLogs.length}',
                color: const Color(0xFF6366F1),
                onTap: () => context.push('/streak/history'),
              ),
              _HubTile(
                icon: Icons.person_pin_rounded,
                label: 'Streak Profile',
                color: const Color(0xFF14B8A6),
                onTap: () => context.push('/streak/profile'),
              ),
              _HubTile(
                icon: Icons.notifications_active_rounded,
                label: 'Reminders',
                subtitle: p.dailyReminderEnabled ? 'Active' : 'Off',
                color: const Color(0xFFE11D48),
                onTap: () => context.push('/streak/notifications'),
              ),
            ],
          ),

          if (!prefs.autoCheckSelfUpdates) const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color color;
  final VoidCallback onTap;

  const _HubTile({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => KadakSurface(
        padding: const EdgeInsets.all(10),
        borderRadius: 20,
        onTap: () {
          ref.read(streakSoundProvider.notifier).play(StreakSoundId.uiCardSelect);
          onTap();
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 1),
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: context.tokens.textSecondary, fontWeight: FontWeight.w700),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
