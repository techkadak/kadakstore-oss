// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/animations/kadak_motion_tokens.dart';
import '../models/streak_models.dart';
import '../models/streak_sound_models.dart';
import '../providers/streak_provider.dart';
import '../services/streak_date_engine.dart';
import '../services/streak_sound_manager.dart';
import '../widgets/kadak_mascot_widget.dart';
import '../widgets/streak_fire_and_rings.dart';
import 'streak_chest_opening_screen.dart';

class StreakCelebrationScreen extends ConsumerStatefulWidget {
  final StreakCompletionOutcome outcome;

  const StreakCelebrationScreen({
    super.key,
    required this.outcome,
  });

  @override
  ConsumerState<StreakCelebrationScreen> createState() => _StreakCelebrationScreenState();
}

class _StreakCelebrationScreenState extends ConsumerState<StreakCelebrationScreen>
    with TickerProviderStateMixin {
  late final AnimationController _stageCtrl;
  late final AnimationController _particleCtrl;
  late final StreakSoundManager _sound;

  @override
  void initState() {
    super.initState();
    _sound = ref.read(streakSoundProvider.notifier);
    _stageCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = ref.read(streakProvider).profile;
      final todayYmd = StreakDateEngine.ymdInTimezone(p.timezone);
      _sound.playCelebrationTimeline(
        screenToken: this,
        outcome: widget.outcome,
        dateYmd: todayYmd,
        currentLevel: widget.outcome.newLevel,
        previousLevel: widget.outcome.previousLevel,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_particleCtrl, context);
    if (KadakMotion.isReducedMotion(context)) {
      if (!_stageCtrl.isCompleted) _stageCtrl.value = 1.0;
    } else if (!_stageCtrl.isAnimating && !_stageCtrl.isCompleted) {
      _stageCtrl.forward();
    }
  }

  @override
  void dispose() {
    _sound.cancelScreenSequences(this, stopBgmToo: true, stopSfxToo: true);
    _stageCtrl.dispose();
    _particleCtrl.dispose();
    super.dispose();
  }

  String _motivationalCopy(int streak) {
    if (streak >= 100) return 'Unstoppable! $streak consecutive days of sharpening your tech edge!';
    if (streak >= 30) return 'True Tech Warrior! A full 30+ days of consistent mastery!';
    if (streak >= 7) return 'One whole week locked in — momentum is on your side!';
    if (streak >= 3) return 'Awesome focus! 3+ days turns curiosity into a superpower!';
    return 'Great start! One short lesson every day builds lasting mastery.';
  }

  @override
  Widget build(BuildContext context) {
    final st = ref.watch(streakProvider);
    final p = st.profile;
    final todayYmd = StreakDateEngine.ymdInTimezone(p.timezone);
    final weekYmds = StreakDateEngine.currentWeekYmdsSundayStart(todayYmd);
    const dayNames = ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'];
    final o = widget.outcome;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_stageCtrl, _particleCtrl]),
        builder: (context, _) {
          final t = _stageCtrl.value;
          final flood = Curves.easeInOutCubic.transform(((t - 0.15) / 0.25).clamp(0.0, 1.0));
          final digitFlip = Curves.easeOutBack.transform(((t - 0.45) / 0.30).clamp(0.0, 1.0));
          final uiFade = Curves.easeOut.transform(((t - 0.65) / 0.30).clamp(0.0, 1.0));

          final bgColor = Color.lerp(Colors.white, const Color(0xFFFF7A00), flood)!;
          final fgColor = Color.lerp(const Color(0xFF1F2937), Colors.white, flood)!;
          final showFireForm = flood > 0.45;
          final shownCount = digitFlip < 0.5 ? o.previousStreak : o.newStreak;

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  bgColor,
                  Color.lerp(Colors.white, const Color(0xFFE65100), flood)!,
                ],
              ),
            ),
            child: Stack(
              children: [
                if (showFireForm)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: StreakConfettiPainter(
                          progress: _particleCtrl.value,
                          palette: const [
                            Color(0xFFFFF59D),
                            Color(0xFFFFE082),
                            Colors.white,
                            Color(0xFF8EF5AE),
                          ],
                        ),
                      ),
                    ),
                  ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 42).clamp(0.0, double.infinity),
                        ),
                        child: IntrinsicHeight(
                          child: Column(
                            children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (o.awardedXp > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '+${o.awardedXp} XP${o.xpBoostActive ? ' (2x!)' : ''}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        Transform.scale(
                          scale: showFireForm ? (0.92 + 0.08 * digitFlip) : 0.86,
                          child: KadakMascotWidget(
                            variant: showFireForm ? KadakMascotVariant.orangeFireStreak : p.mascotVariant,
                            animState: showFireForm
                                ? KadakMascotAnimState.fireTransformation
                                : KadakMascotAnimState.happyBouncing,
                            skinId: showFireForm ? 'skin_visor' : p.activeSkin,
                            size: 176,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Transform.scale(
                          scale: 0.85 + 0.15 * digitFlip,
                          child: Text(
                            '$shownCount',
                            style: TextStyle(
                              fontSize: 78,
                              height: 0.95,
                              fontWeight: FontWeight.w900,
                              color: fgColor,
                              shadows: flood > 0.5
                                  ? [
                                      const Shadow(
                                        color: Color(0x55000000),
                                        blurRadius: 18,
                                        offset: Offset(0, 6),
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                        Text(
                          o.streakIncremented ? 'Day Streak!' : 'Daily Goal Complete!',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: fgColor,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Opacity(
                          opacity: uiFade,
                          child: Text(
                            _motivationalCopy(o.newStreak),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.92),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (o.unlockedMilestone != null) ...[
                          const SizedBox(height: 14),
                          Opacity(
                            opacity: uiFade,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.24),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.military_tech_rounded, color: Color(0xFFFFD54F), size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Title Unlocked: ${o.unlockedMilestone!.title}!',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        // Weekly strip (Su Mo Tu We Th Fr Sa) matching Streak video reference!
                        Opacity(
                          opacity: uiFade,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: List.generate(7, (i) {
                                final ymd = weekYmds[i];
                                final rec = st.historyByDate[ymd];
                                final isDone = rec?.completed == true;
                                final isFrozen = rec?.frozen == true;
                                final isToday = ymd == todayYmd;
                                return Column(
                                  children: [
                                    Text(
                                      dayNames[i],
                                      style: TextStyle(
                                        color: isToday ? Colors.white : Colors.white70,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    AnimatedScale(
                                      duration: Duration(milliseconds: 280 + i * 50),
                                      scale: uiFade > 0.2 ? 1.0 : 0.6,
                                      child: Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isFrozen
                                              ? const Color(0xFF38BDF8)
                                              : isDone
                                                  ? Colors.white
                                                  : Colors.black.withValues(alpha: 0.22),
                                          border: isToday
                                              ? Border.all(color: Colors.white, width: 2)
                                              : null,
                                        ),
                                        child: isFrozen
                                            ? const Icon(Icons.ac_unit_rounded, color: Colors.white, size: 17)
                                            : isDone
                                                ? const Icon(Icons.check_rounded, color: Color(0xFFFF7A00), size: 20)
                                                : null,
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ),
                          ),
                        ),
                        const Spacer(),
                        Opacity(
                          opacity: uiFade,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (o.unlockedChest != null) ...[
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF1E293B),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                                  ),
                                  onPressed: () {
                                    _sound.play(StreakSoundId.uiTap);
                                    _sound.cancelScreenSequences(this, stopBgmToo: true, stopSfxToo: true);
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(
                                        builder: (_) => StreakChestOpeningScreen(chest: o.unlockedChest!),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.card_giftcard_rounded, color: Color(0xFFFFD54F)),
                                  label: Text(
                                    'OPEN ${o.unlockedChest!.rarity.label} TREASURE CHEST',
                                    style: const TextStyle(fontWeight: FontWeight.w900),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white60, width: 1.5),
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                                ),
                                onPressed: () {
                                  _sound.play(StreakSoundId.uiTap);
                                  Share.share(
                                    'Just hit a ${o.newStreak}-Day Tech Learning Streak (${p.currentTitle}) on Tech Kadak / KadakStore OSS!',
                                  );
                                },
                                icon: const Icon(Icons.share_rounded, size: 18),
                                label: const Text(
                                  'SHARE MILESTONE',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: () {
                                  _sound.play(StreakSoundId.uiPopupClose);
                                  Navigator.of(context).pop();
                                },
                                child: const Text(
                                  'CONTINUE',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
