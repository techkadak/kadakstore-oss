// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/kadak_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../models/streak_models.dart';
import '../models/streak_sound_models.dart';
import '../providers/streak_provider.dart';
import '../services/streak_date_engine.dart';
import '../services/streak_sound_manager.dart';
import '../widgets/kadak_mascot_widget.dart';
import '../widgets/streak_fire_and_rings.dart';

// ---------------------------------------------------------------------------
// Screen 4: Interactive Streak Calendar (Completed / Today / Missed / Freeze)
// ---------------------------------------------------------------------------
class StreakCalendarScreen extends ConsumerStatefulWidget {
  const StreakCalendarScreen({super.key});

  @override
  ConsumerState<StreakCalendarScreen> createState() => _StreakCalendarScreenState();
}

class _StreakCalendarScreenState extends ConsumerState<StreakCalendarScreen> {
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final p = st.profile;
    final eval = st.healthEvaluation();
    final tokens = context.tokens;

    final daysInMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0).day;
    final firstWeekdayOffset = _visibleMonth.weekday % 7; // Sunday = 0
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    const weekdays = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];

    var monthCompleted = 0;
    for (var d = 1; d <= daysInMonth; d++) {
      final ymd = StreakDateEngine.formatYmd(_visibleMonth.year, _visibleMonth.month, d);
      if (st.historyByDate[ymd]?.completed == true) monthCompleted++;
    }
    final weekYmds = StreakDateEngine.currentWeekYmdsSundayStart(eval.todayYmd);
    final weekCompleted = weekYmds.where((d) => st.historyByDate[d]?.completed == true).length;

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Streak Calendar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
        children: [
          Row(
            children: [
              Expanded(
                child: KadakSurface(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF7A00), size: 28),
                      const SizedBox(height: 4),
                      Text('${eval.displayStreak} Days', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                      Text('Current Streak', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KadakSurface(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 28),
                      const SizedBox(height: 4),
                      Text('${p.longestStreak} Days', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                      Text('Longest Streak', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1)),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        '${monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1)),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: weekdays
                      .map((w) => SizedBox(
                            width: 38,
                            child: Text(w, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: firstWeekdayOffset + daysInMonth,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemBuilder: (context, idx) {
                    if (idx < firstWeekdayOffset) return const SizedBox.shrink();
                    final day = idx - firstWeekdayOffset + 1;
                    final ymd = StreakDateEngine.formatYmd(_visibleMonth.year, _visibleMonth.month, day);
                    final rec = st.historyByDate[ymd];
                    final isToday = ymd == eval.todayYmd;
                    final isFuture = StreakDateEngine.daysBetweenYmd(eval.todayYmd, ymd) > 0;
                    final isCompleted = rec?.completed == true && rec?.frozen != true;
                    final isFrozen = rec?.frozen == true;

                    Color fill = Colors.transparent;
                    if (isCompleted) {
                      fill = const Color(0xFFFF7A00);
                    } else if (isFrozen) {
                      fill = const Color(0xFF38BDF8);
                    } else if (!isFuture && !isToday) {
                      fill = tokens.border.withValues(alpha: 0.16);
                    }

                    return Container(
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(12),
                        border: isToday ? Border.all(color: tokens.primary, width: 1.8) : null,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: (isCompleted || isFrozen) ? Colors.white : null,
                              ),
                            ),
                            if (isCompleted || isFrozen)
                              Icon(
                                isFrozen ? Icons.ac_unit_rounded : Icons.local_fire_department_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: const [
                    _LegendItem(color: Color(0xFFFF7A00), label: 'Completed Flame'),
                    _LegendItem(color: Color(0xFF38BDF8), label: 'Freeze Protected'),
                    _LegendItem(color: Color(0xFF64748B), label: 'Missed / Past'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Weekly & Monthly Consistency', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 10),
                Text('This Week: $weekCompleted / 7 days', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: (weekCompleted / 7).clamp(0.0, 1.0)),
                const SizedBox(height: 10),
                Text('${monthNames[_visibleMonth.month - 1]}: $monthCompleted / $daysInMonth days', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                const SizedBox(height: 4),
                LinearProgressIndicator(value: (monthCompleted / daysInMonth).clamp(0.0, 1.0)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 11, height: 11, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 9: Streak Freeze & Recovery Management
// ---------------------------------------------------------------------------
class StreakFreezeScreen extends ConsumerWidget {
  const StreakFreezeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(streakProvider);
    final ctrl = ref.read(streakProvider.notifier);
    final p = st.profile;
    final eval = st.healthEvaluation();

    Future<void> confirmFreeze({required bool coverYesterday}) async {
      final sound = ref.read(streakSoundProvider.notifier);
      sound.play(StreakSoundId.uiPopupOpen);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm Streak Freeze Activation'),
          content: Text(
            coverYesterday
                ? 'This will spend 1 Streak Freeze from your inventory (${p.streakFreezes} left) to shield missed day ${eval.yesterdayYmd} and preserve your ${p.currentStreak}-day streak.'
                : 'This will spend 1 Streak Freeze to arm a 48-hour protection shield for ${eval.todayYmd}. Freezes never expire while unused in your inventory, and active shields cover 1 missed calendar day.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                sound.play(StreakSoundId.uiPopupClose);
                Navigator.pop(ctx, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Activate Freeze')),
          ],
        ),
      );
      if (ok == true) {
        final applied = await ctrl.activateStreakFreezeProtection(coverYesterday: coverYesterday);
        sound.play(applied ? StreakSoundId.uiSuccess : StreakSoundId.uiError);
        if (applied) sound.play(StreakSoundId.mascotHappy);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(applied
                  ? 'Streak Freeze activated cleanly!'
                  : 'Could not activate Streak Freeze right now.'),
            ),
          );
        }
      }
    }

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Streak Freeze & Protection')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(16),
            borderColor: const Color(0xFF38BDF8).withValues(alpha: 0.5),
            child: Column(
              children: [
                KadakMascotWidget(
                  variant: KadakMascotVariant.blueLearning,
                  animState: p.streakFreezes > 0 ? KadakMascotAnimState.happyBouncing : KadakMascotAnimState.sad,
                  size: 112,
                ),
                const SizedBox(height: 8),
                Text(
                  '${p.streakFreezes} Streak Freeze${p.streakFreezes == 1 ? '' : 's'} Ready',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  'Streak Freezes protect 1 missed calendar day so your active streak count stays safe during travel or busy days. Tech Kadak never silently consumes your Freeze without your confirmation.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                if (eval.canUseFreezeToRecover)
                  FilledButton.icon(
                    onPressed: () => confirmFreeze(coverYesterday: true),
                    icon: const Icon(Icons.restore_rounded),
                    label: Text('Recover Yesterday (${eval.yesterdayYmd}) with 1 Freeze'),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: p.streakFreezes > 0 ? () => confirmFreeze(coverYesterday: false) : null,
                    icon: const Icon(Icons.ac_unit_rounded, color: Color(0xFF38BDF8)),
                    label: const Text('Equip 48h Preventive Freeze Today'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('Freeze Rules & How to Earn More', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                SizedBox(height: 8),
                Text('1. Every new Tech Kadak learner starts with 1 complimentary Streak Freeze.'),
                SizedBox(height: 4),
                Text('2. Legendary (75d / 100d) & Mega (180d / 365d) Milestone Chests grant bonus Streak Freezes (up to 30 cap).'),
                SizedBox(height: 4),
                Text('3. Active preventive shields expire automatically after 48 hours or upon protecting a missed day.'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('Protection History (${st.freezeHistory.length})',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (st.freezeHistory.isEmpty)
            const KadakSurface(
              padding: EdgeInsets.all(14),
              child: Text('No Streak Freezes activated yet — your natural consistency is spotless!'),
            )
          else
            for (final h in st.freezeHistory)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KadakSurface(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.ac_unit_rounded, color: Color(0xFF38BDF8)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h.action.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                            Text(h.note, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 11: XP & Level Progress (Level 1 Beginner -> Level 100 Legend)
// ---------------------------------------------------------------------------
class StreakXpLevelScreen extends ConsumerWidget {
  const StreakXpLevelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(streakProvider);
    final p = st.profile;
    final tokens = context.tokens;
    final lvl = p.currentLevel;
    final curFloor = XpLevelSystem.totalXpForLevel(lvl);
    final nextGoal = lvl >= 100 ? curFloor : XpLevelSystem.totalXpForLevel(lvl + 1);
    final progress = XpLevelSystem.progressWithinLevel(p.totalXP);

    const sampleTiers = [
      (1, 'Beginner'),
      (5, 'Explorer'),
      (10, 'Learner'),
      (20, 'Tech Enthusiast'),
      (30, 'Tech Expert'),
      (50, 'Master'),
      (100, 'Legend'),
    ];

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('XP & Level Progress')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                StreakProgressRing(
                  progress: progress,
                  color: tokens.primary,
                  size: 118,
                  strokeWidth: 10,
                  center: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('LVL $lvl', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                      Text(XpLevelSystem.rankLabelForLevel(lvl), style: const TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text('${p.totalXP} Total XP', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                if (lvl < 100)
                  Text('${nextGoal - p.totalXP} XP needed for Level ${lvl + 1}', style: Theme.of(context).textTheme.bodySmall),
                if (p.hasActive2xBoost) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: tokens.secondary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '2x XP Boost Active!',
                      style: TextStyle(color: tokens.secondary, fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text('XP Rank Roadmap', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final t in sampleTiers)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: KadakSurface(
                padding: const EdgeInsets.all(14),
                borderColor: lvl >= t.$1 ? tokens.primary.withValues(alpha: 0.45) : null,
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: lvl >= t.$1 ? tokens.primary : tokens.border.withValues(alpha: 0.28),
                      child: Text('${t.$1}', style: TextStyle(color: lvl >= t.$1 ? Colors.black : null, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Level ${t.$1}: ${t.$2}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text('Requires ${XpLevelSystem.totalXpForLevel(t.$1)} XP total', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    Icon(
                      lvl >= t.$1 ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
                      color: lvl >= t.$1 ? tokens.success : tokens.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
