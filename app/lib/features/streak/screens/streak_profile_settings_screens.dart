// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/theme/kadak_theme.dart';
import '../../../core/widgets/glass_surface.dart';
import '../models/streak_models.dart';
import '../models/streak_sound_models.dart';
import '../providers/streak_provider.dart';
import '../services/streak_date_engine.dart';
import '../services/streak_sound_manager.dart';
import '../widgets/kadak_mascot_widget.dart';

// ---------------------------------------------------------------------------
// Screen 12: User Profile Streak Section & Public Community Visibility
// ---------------------------------------------------------------------------
class StreakProfileScreen extends ConsumerStatefulWidget {
  const StreakProfileScreen({super.key});

  @override
  ConsumerState<StreakProfileScreen> createState() => _StreakProfileScreenState();
}

class _StreakProfileScreenState extends ConsumerState<StreakProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(streakProvider.notifier).syncNow();
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final ctrl = ref.read(streakProvider.notifier);
    final auth = ref.watch(authProvider);
    final p = st.profile;
    final eval = st.healthEvaluation();
    final tokens = context.tokens;
    final selectedBadgeDef = StreakAchievementDef.all.where((b) => b.id == p.selectedBadge).firstOrNull ??
        StreakAchievementDef.all.first;
    final joinedDate = p.joinedAtMs > 0
        ? DateTime.fromMillisecondsSinceEpoch(p.joinedAtMs).toString().split(' ').first
        : 'Today';

    return KadakGradientScaffold(
      appBar: AppBar(
        title: const Text('Streak Profile'),
        actions: [
          IconButton(
            onPressed: st.syncing ? null : ctrl.syncNow,
            icon: st.syncing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.sync_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    KadakMascotWidget(
                      variant: p.mascotVariant,
                      animState: KadakMascotAnimState.happyBouncing,
                      skinId: p.activeSkin,
                      frameId: p.activeFrame,
                      size: 86,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auth.isSignedIn ? auth.user!.displayName : 'Local Learner',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                          ),
                          Text(
                            '${p.currentTitle} • Level ${p.currentLevel} (${XpLevelSystem.rankLabelForLevel(p.currentLevel)})',
                            style: TextStyle(color: tokens.primary, fontWeight: FontWeight.w800, fontSize: 12.5),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(selectedBadgeDef.icon, size: 15, color: selectedBadgeDef.rarity.color),
                              const SizedBox(width: 4),
                              Text('Badge: ${selectedBadgeDef.title}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ],
                          ),
                          Text('Joined: $joinedDate', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MiniStat(label: 'Streak', value: '${eval.displayStreak}d'),
                    _MiniStat(label: 'Longest', value: '${p.longestStreak}d'),
                    _MiniStat(label: 'Days Learned', value: '${p.totalLearningDays}'),
                    _MiniStat(label: 'Badges', value: '${p.unlockedAchievementCount}'),
                  ],
                ),
                const SizedBox(height: 12),
                Material(
                  type: MaterialType.transparency,
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Public Streak Profile Visibility'),
                    subtitle: const Text('Show your title, pinned badge & streak on Firebase Community Leaderboard'),
                    value: p.streakPublicVisible,
                    onChanged: (v) => ctrl.updateSettings(p.copyWith(streakPublicVisible: v)),
                  ),
                ),
                if (!auth.isSignedIn)
                  OutlinedButton.icon(
                    onPressed: () => context.push('/auth'),
                    icon: const Icon(Icons.login_rounded, size: 17),
                    label: const Text('Sign In to Sync Streaks Across Devices'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Community Streak Leaders (${st.communityLeaderboard.length})',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (st.communityLeaderboard.isEmpty)
            const KadakSurface(
              padding: EdgeInsets.all(14),
              child: Text('Sign in & keep Public Streak Profile enabled to appear alongside fellow learners!'),
            )
          else
            for (var i = 0; i < st.communityLeaderboard.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KadakSurface(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: tokens.primary.withValues(alpha: 0.16),
                        child: Text('#${i + 1}', style: TextStyle(color: tokens.primary, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              st.communityLeaderboard[i]['displayName']?.toString() ?? 'Kadak Learner',
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              '${st.communityLeaderboard[i]['currentTitle'] ?? 'Beginner'} • Lvl ${st.communityLeaderboard[i]['currentLevel'] ?? 1}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF7A00), size: 18),
                          const SizedBox(width: 4),
                          Text(
                            '${st.communityLeaderboard[i]['currentStreak'] ?? 0}d',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ],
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

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 13: Streak Settings (6 Mascots, 15 Animations Tester, Skins & TZ)
// ---------------------------------------------------------------------------
class StreakSettingsScreen extends ConsumerStatefulWidget {
  const StreakSettingsScreen({super.key});

  @override
  ConsumerState<StreakSettingsScreen> createState() => _StreakSettingsScreenState();
}

class _StreakSettingsScreenState extends ConsumerState<StreakSettingsScreen> {
  KadakMascotAnimState _previewAnim = KadakMascotAnimState.idleBreathing;

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final ctrl = ref.read(streakProvider.notifier);
    final p = st.profile;

    const skins = [
      ('default', 'Classic Clean'),
      ('skin_visor', 'Cool Fire Shades'),
      ('skin_scholar', 'Scholar Glasses'),
      ('skin_aura', 'Cosmic Star Aura'),
      ('skin_crown', 'Champion Crown'),
    ];
    const frames = [
      ('none', 'No Frame'),
      ('frame_mint', 'Mint Ring'),
      ('frame_neon', 'Cyber Neon Ring'),
      ('frame_gold', 'Warrior Gold Ring'),
      ('frame_cosmic', 'Legend Cosmic Ring'),
    ];

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Streak & Mascot Studio')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                KadakMascotWidget(
                  variant: p.mascotVariant,
                  animState: _previewAnim,
                  skinId: p.activeSkin,
                  frameId: p.activeFrame,
                  size: 146,
                ),
                const SizedBox(height: 8),
                Text(
                  '${p.mascotVariant.label} • ${_previewAnim.label}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 86,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: KadakMascotVariant.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final v = KadakMascotVariant.values[idx];
                      final selected = v == p.mascotVariant;
                      return GestureDetector(
                        onTap: () {
                          ref.read(streakSoundProvider.notifier).play(StreakSoundId.mascotHappy);
                          ctrl.updateSettings(p.copyWith(mascotVariant: v));
                        },
                        child: Container(
                          width: 96,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: selected ? v.midColor.withValues(alpha: 0.16) : null,
                            border: Border.all(color: selected ? v.midColor : Colors.grey.withValues(alpha: 0.3), width: selected ? 2 : 1),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: [v.highlightColor, v.midColor]),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(v.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700)),
                              Text(v.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9.5)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Test All 15 Mascot Animations:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: KadakMascotAnimState.values.map((stAnim) {
                    return ChoiceChip(
                      label: Text(stAnim.label, style: const TextStyle(fontSize: 10.5)),
                      selected: _previewAnim == stAnim,
                      onSelected: (_) {
                        ref.read(streakSoundProvider.notifier).playMascotReaction(stAnim);
                        setState(() => _previewAnim = stAnim);
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: skins.any((s) => s.$1 == p.activeSkin) ? p.activeSkin : 'default',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Mascot Skin Accessory', border: OutlineInputBorder()),
                  items: skins.map((s) {
                    final unlocked = s.$1 == 'default' || p.unlockedCosmetics.contains(s.$1);
                    return DropdownMenuItem(
                      value: s.$1,
                      child: Text(
                        unlocked ? s.$2 : '${s.$2} (Unlock via Chest)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    final sound = ref.read(streakSoundProvider.notifier);
                    if (v != null && (v == 'default' || p.unlockedCosmetics.contains(v))) {
                      sound.play(StreakSoundId.uiCardSelect);
                      ctrl.updateSettings(p.copyWith(activeSkin: v));
                    } else if (v != null) {
                      sound.play(StreakSoundId.uiError);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Earn Milestone Treasure Chests to unlock this skin!')),
                      );
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: frames.any((f) => f.$1 == p.activeFrame) ? p.activeFrame : 'none',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Profile Ring Frame', border: OutlineInputBorder()),
                  items: frames.map((f) {
                    final unlocked = f.$1 == 'none' || p.unlockedCosmetics.contains(f.$1);
                    return DropdownMenuItem(
                      value: f.$1,
                      child: Text(
                        unlocked ? f.$2 : '${f.$2} (Unlock via Chest)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (v) {
                    final sound = ref.read(streakSoundProvider.notifier);
                    if (v != null && (v == 'none' || p.unlockedCosmetics.contains(v))) {
                      sound.play(StreakSoundId.uiCardSelect);
                      ctrl.updateSettings(p.copyWith(activeFrame: v));
                    } else if (v != null) {
                      sound.play(StreakSoundId.uiError);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Open Streak Chests to unlock this frame!')),
                      );
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<StreakLanguageMode>(
                  initialValue: p.languageMode,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Default Learning Language', border: OutlineInputBorder()),
                  items: StreakLanguageMode.values
                      .map((l) => DropdownMenuItem(value: l, child: Text(l.label, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) ctrl.updateSettings(p.copyWith(languageMode: v));
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: TimezoneOption.supported.any((t) => t.id == p.timezone) ? p.timezone : 'Asia/Kolkata',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Streak Timezone (DST Aware)', border: OutlineInputBorder()),
                  items: TimezoneOption.supported
                      .map((t) => DropdownMenuItem(value: t.id, child: Text(t.label, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) ctrl.updateSettings(p.copyWith(timezone: v));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          KadakSurface(
            padding: const EdgeInsets.all(6),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                leading: const Icon(Icons.volume_up_rounded),
                title: const Text('Sound & Audio Settings', style: TextStyle(fontWeight: FontWeight.w800)),
                subtitle: const Text('Master sound, mascot voices, BGM & sound library preview'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  ref.read(streakSoundProvider.notifier).play(StreakSoundId.uiTap);
                  context.push('/streak/sound');
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 14: Streak Notification & Reminder Settings
// ---------------------------------------------------------------------------
class StreakNotificationSettingsScreen extends ConsumerWidget {
  const StreakNotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final st = ref.watch(streakProvider);
    final ctrl = ref.read(streakProvider.notifier);
    final p = st.profile;

    final timeStr = '${p.reminderHour.toString().padLeft(2, '0')}:${p.reminderMinute.toString().padLeft(2, '0')}';

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Streak Reminder Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Daily Learning Reminder'),
                    subtitle: Text('Scheduled daily at $timeStr local time'),
                    value: p.dailyReminderEnabled,
                    onChanged: (v) {
                      ref.read(streakSoundProvider.notifier).play(v ? StreakSoundId.uiToggleOn : StreakSoundId.uiToggleOff);
                      ctrl.updateSettings(p.copyWith(dailyReminderEnabled: v));
                    },
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Preferred Reminder Time'),
                    subtitle: Text(timeStr),
                    trailing: const Icon(Icons.access_time_rounded),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(hour: p.reminderHour, minute: p.reminderMinute),
                      );
                      if (picked != null) {
                        await ctrl.updateSettings(p.copyWith(reminderHour: picked.hour, reminderMinute: picked.minute));
                      }
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Streak-At-Risk Alert (Evening)'),
                    subtitle: const Text('Alerts at 9:15 PM only if today\'s goal is still incomplete'),
                    value: p.streakAtRiskReminders,
                    onChanged: (v) => ctrl.updateSettings(p.copyWith(streakAtRiskReminders: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Milestone Unlocked Notifications'),
                    value: p.milestoneNotificationsEnabled,
                    onChanged: (v) => ctrl.updateSettings(p.copyWith(milestoneNotificationsEnabled: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('New Badge Notifications'),
                    value: p.badgeNotificationsEnabled,
                    onChanged: (v) => ctrl.updateSettings(p.copyWith(badgeNotificationsEnabled: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Treasure Chest Available Alerts'),
                    value: p.chestNotificationsEnabled,
                    onChanged: (v) => ctrl.updateSettings(p.copyWith(chestNotificationsEnabled: v)),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final sound = ref.read(streakSoundProvider.notifier);
                        await ref.read(platformServiceProvider).requestNotificationPermission();
                        await ctrl.sendTestNotification();
                        sound.play(StreakSoundId.uiSuccess);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Triggered sample Tech Kadak streak notification!')),
                          );
                        }
                      },
                      icon: const Icon(Icons.notifications_active_rounded),
                      label: const Text('Send Test Streak Notification'),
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
