import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/streak/services/streak_sound_manager.dart';
import '../theme/design_tokens.dart';
import '../theme/kadak_theme.dart';
import 'new_year_celebration.dart';
import 'new_year_sound.dart';

/// New Year 2027 countdown (Rohit, 2026-12-28: "New year ka
/// countdown lgaye app me").
///
/// Home par app khulte hi dikhta hai: 1 Jan 2027 00:00 IST tak live
/// countdown (din/ghante/minute/second, har second tick), phir
/// "Happy New Year 2027" celebration sirf 1 January ko, 2 January
/// aate hi sab khud hide —
/// koi manual setting nahi, auto-expire.
///
/// Rang hamesha dark black + neon-lime liquid glass (winter theme ke
/// saath match), chahe user ka theme koi bhi ho — ye ek seasonal
/// banner hai, theme surface nahi.

/// 1 Jan 2027, raat 12 baje IST = 31 Dec 2026 18:30 UTC.
final DateTime newYear2027TargetUtc = DateTime.utc(2026, 12, 31, 18, 30);

/// Celebration sirf 1 January 2027 ke din (Rohit: "2 January aa
/// jaye to hat jana chahiye") — 2 Jan 00:00 IST se sab hidden.
const Duration newYearCelebrationWindow = Duration(days: 1);

enum NewYearPhase { countdown, celebration, hidden }

/// [now] kisi bhi timezone mein ho sakta hai; tulna UTC mein hoti
/// hai taaki phone ka timezone kuch bhi ho, IST wala pal sahi rahe.
NewYearPhase newYearPhaseFor(DateTime now) {
  final utc = now.toUtc();
  if (utc.isBefore(newYear2027TargetUtc)) return NewYearPhase.countdown;
  if (utc.isBefore(newYear2027TargetUtc.add(newYearCelebrationWindow))) {
    return NewYearPhase.celebration;
  }
  return NewYearPhase.hidden;
}

/// Bacha hua samay din/ghante/minute/second mein. Target nikal
/// chuka ho toh sab zero (negative kabhi nahi).
({int days, int hours, int minutes, int seconds}) newYearRemaining(
  DateTime now,
) {
  final diff = newYear2027TargetUtc.difference(now.toUtc());
  if (diff.isNegative) return (days: 0, hours: 0, minutes: 0, seconds: 0);
  return (
    days: diff.inDays,
    hours: diff.inHours % 24,
    minutes: diff.inMinutes % 60,
    seconds: diff.inSeconds % 60,
  );
}

/// Sirf tests ke liye: golden screenshot date par nirbhar na ho,
/// isliye test fixed samay pin kar sakta hai. Production mein
/// hamesha null rehta hai.
@visibleForTesting
DateTime? debugNewYearNowOverride;

/// Banner dikhana hai ya nahi, ye faisla bhi isi ghadi se ho taaki
/// test override poori tarah kaam kare.
DateTime newYearNow() => debugNewYearNowOverride ?? DateTime.now();

class NewYearCountdownCard extends ConsumerStatefulWidget {
  const NewYearCountdownCard({super.key, this.nowProvider});

  /// Test injection; null ho toh asal ghadi (ya test override).
  final DateTime Function()? nowProvider;

  @override
  ConsumerState<NewYearCountdownCard> createState() =>
      _NewYearCountdownCardState();
}

class _NewYearCountdownCardState extends ConsumerState<NewYearCountdownCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _shownSecond = -1;
  NewYearPhase? _lastPhase;
  bool _autoCelebrationChecked = false;

  /// Celebration auto sirf pehli baar (asal app mein, test injection
  /// par nahi). Baad mein banner tap par dobara chalega.
  static const _seenKey = 'new_year_2027_celebration_seen';

  DateTime get _now =>
      widget.nowProvider?.call() ?? debugNewYearNowOverride ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    // Timer.periodic ki jagah AnimationController: widget test mein
    // pending-timer fail nahi aata (snowfall bhi yahi karta hai), aur
    // confetti/barf ki animation bhi isi se chalti hai. Rebuild sirf
    // tab hota hai jab dikhne wala second badle.
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addListener(_onTick);
  }

  void _onTick() {
    final now = _now;
    final second = now.millisecondsSinceEpoch ~/ 1000;
    if (second == _shownSecond) return;
    _shownSecond = second;
    if (!mounted) return;
    setState(() {});
    final phase = newYearPhaseFor(now);
    // App khula hai aur raat 12 baj gaye: countdown se celebration
    // mein jaate hi full-screen jashn khud khulega.
    if (_lastPhase == NewYearPhase.countdown &&
        phase == NewYearPhase.celebration) {
      _maybeAutoCelebrate();
    }
    _lastPhase = phase;
    // Aakhri 10 second: har second tick awaaz (sound master ON ho
    // tabhi — Rohit ka rule, default OFF).
    if (phase == NewYearPhase.countdown) {
      final left = newYear2027TargetUtc.difference(now.toUtc());
      if (left.inSeconds <= 10 && left.inSeconds > 0) {
        final sound = ref.read(streakSoundProvider);
        if (sound.masterEnabled && sound.masterVolume > 0.001) {
          unawaited(
            NewYearSound.playTick(
              volume: sound.masterVolume,
              respectSilentMode: sound.respectSilentMode,
            ),
          );
        }
      }
    }
  }

  Future<void> _maybeAutoCelebrate() async {
    if (widget.nowProvider != null || _autoCelebrationChecked) return;
    _autoCelebrationChecked = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_seenKey) == true) return;
      await prefs.setBool(_seenKey, true);
    } catch (_) {
      // Prefs fail ho toh bhi jashn ek baar dikha do.
    }
    if (!mounted) return;
    unawaited(NewYearCelebrationScreen.show(context));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final phase = newYearPhaseFor(_now);
    _lastPhase ??= phase;
    if (phase == NewYearPhase.celebration) {
      // 1 Jan ke baad pehli baar app khula: jashn khud chalega.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _maybeAutoCelebrate(),
      );
    }
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (phase != NewYearPhase.hidden && !reduceMotion) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final phase = newYearPhaseFor(now);
    if (phase == NewYearPhase.hidden) return const SizedBox.shrink();

    final tokens = context.tokens;
    final lime = KadakColors.primaryAccent;
    final remaining = newYearRemaining(now);

    final lastTenSeconds =
        phase == NewYearPhase.countdown &&
        newYear2027TargetUtc.difference(now.toUtc()).inSeconds <= 10;
    return Semantics(
      button: true,
      label: phase == NewYearPhase.countdown
          ? '2027 aane mein ${remaining.days} din, ${remaining.hours} '
                'ghante, ${remaining.minutes} minute, '
                '${remaining.seconds} second bache hain'
          : 'Happy New Year 2027',
      child: GestureDetector(
        onTap: () => NewYearCelebrationScreen.show(
          context,
          preview: phase == NewYearPhase.countdown,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF05070C), Color(0xFF0B1626), Color(0xFF07130A)],
            ),
            border: Border.all(color: lime.withValues(alpha: 0.55), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: lime.withValues(alpha: 0.16),
                blurRadius: 22,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // Sheeshe wali upar ki chamak (liquid glass highlight).
              Positioned(
                top: 0,
                left: 24,
                right: 24,
                child: Container(
                  height: 1.4,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0),
                        Colors.white.withValues(alpha: 0.55),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              // Winter barf (countdown) / confetti (celebration).
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) => CustomPaint(
                    painter: _NewYearParticlesPainter(
                      progress: _controller.value,
                      celebration: phase == NewYearPhase.celebration,
                      lime: lime,
                    ),
                  ),
                ),
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  // Auto-adjust: chhoti screen par compact, badi par bada.
                  final compact = constraints.maxWidth < 340;
                  final pad = compact ? 12.0 : 16.0;
                  return Padding(
                    padding: EdgeInsets.all(pad),
                    child: phase == NewYearPhase.countdown
                        ? _countdownBody(
                            remaining,
                            compact,
                            lime,
                            tokens,
                            lastTenSeconds,
                          )
                        : _celebrationBody(compact, lime),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _countdownBody(
    ({int days, int hours, int minutes, int seconds}) r,
    bool compact,
    Color lime,
    KadakDesignTokens tokens,
    bool lastTenSeconds,
  ) {
    // Reference jaisa: baayein glowing hourglass, daayein title +
    // 4 bade neon-lime boxes (Days/Hours/Minutes/Seconds), LIVE tick.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: compact ? 42 : 50,
          height: compact ? 64 : 82,
          decoration: BoxDecoration(
            color: lime.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: lime.withValues(alpha: 0.4)),
            boxShadow: [
              BoxShadow(color: lime.withValues(alpha: 0.25), blurRadius: 18),
            ],
          ),
          child: Icon(
            Icons.hourglass_top_rounded,
            color: lime,
            size: compact ? 30 : 40,
            shadows: [
              Shadow(color: lime.withValues(alpha: 0.7), blurRadius: 14),
            ],
          ),
        ),
        SizedBox(width: compact ? 10 : 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    color: lime,
                    size: compact ? 15 : 17,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'New Year 2027 Countdown',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 13.5 : 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF2D55),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: compact ? 8 : 11),
              Row(
                children: [
                  _unitBox(r.days, 'Days', compact, lime),
                  const SizedBox(width: 7),
                  _unitBox(r.hours, 'Hours', compact, lime),
                  const SizedBox(width: 7),
                  _unitBox(r.minutes, 'Minutes', compact, lime),
                  const SizedBox(width: 7),
                  _unitBox(
                    r.seconds,
                    'Seconds',
                    compact,
                    lime,
                    pulse: lastTenSeconds,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _celebrationBody(bool compact, Color lime) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: compact ? 30 : 34,
              height: compact ? 30 : 34,
              decoration: BoxDecoration(color: lime, shape: BoxShape.circle),
              child: const Icon(
                Icons.celebration_rounded,
                color: KadakColors.onAccent,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'HAPPY NEW YEAR 2027 🎉',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 17 : 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Tech Kadak ki taraf se dher saari shubhkamnayein! '
          'Naya saal, naye free apps, full dhakad saal ho! 🚀',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: compact ? 12 : 13,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _unitBox(
    int value,
    String label,
    bool compact,
    Color lime, {
    bool pulse = false,
  }) {
    final text = value.toString().padLeft(2, '0');
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: compact ? 7 : 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: lime.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, animation) => SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, 0.45),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutBack,
                      ),
                    ),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Transform.scale(
                key: ValueKey(text),
                // Aakhri 10 second mein number bada hokar dhadakta hai.
                scale: pulse ? 1.35 : 1.0,
                child: Text(
                  text,
                  style: TextStyle(
                    color: lime,
                    fontSize: compact ? 21 : 27,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.05,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: compact ? 9 : 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Countdown mein halki barf, celebration mein rang-biranga confetti.
/// Fixed seed — har frame wahi particles, sirf jagah badalti hai.
class _NewYearParticlesPainter extends CustomPainter {
  _NewYearParticlesPainter({
    required this.progress,
    required this.celebration,
    required this.lime,
  });

  final double progress;
  final bool celebration;
  final Color lime;

  static const _confettiColors = [
    Color(0xFFB6FF00),
    Color(0xFFFFD54F),
    Color(0xFF4FC3F7),
    Color(0xFFFF8A80),
    Color(0xFFCE93D8),
    Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(2027);
    final count = celebration ? 70 : 34;
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final seedX = random.nextDouble();
      final seedY = random.nextDouble();
      final speed = 0.35 + random.nextDouble() * 0.8;
      final drift = (random.nextDouble() - 0.5) * 26;
      final radius = celebration
          ? 1.8 + random.nextDouble() * 2.6
          : 1.1 + random.nextDouble() * 1.9;
      final fall = (seedY + progress * speed) % 1.0;
      final x = seedX * size.width + math.sin((fall * 6.28) + i) * drift * 0.3;
      final y = fall * size.height;
      paint.color = celebration
          ? _confettiColors[i % _confettiColors.length].withValues(alpha: 0.85)
          : (i % 5 == 0 ? lime : Colors.white).withValues(
              alpha: 0.28 + (i % 4) * 0.1,
            );
      if (celebration && i % 3 == 0) {
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(progress * 6.28 + i);
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: radius * 2.4,
            height: radius,
          ),
          paint,
        );
        canvas.restore();
      } else {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_NewYearParticlesPainter old) =>
      old.progress != progress || old.celebration != celebration;
}
