import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/streak/services/streak_sound_manager.dart';
import '../theme/design_tokens.dart';
import 'new_year_countdown.dart';
import 'new_year_sound.dart';

/// Full-screen New Year celebration (v3.14.0, Rohit: cracker sound
/// aur celebration kaisa hoga).
///
/// Rang-birange patakhe (fireworks), girti confetti, bada
/// "Happy New Year 2027" aur cracker sound. Mute + close button
/// hamesha dikhte hain. Sound Settings ke master gate ka samman
/// karta hai: master OFF hai toh screen chup khulegi aur unmute
/// button se user khud awaaz chalu kar sakta hai (explicit tap).
///
/// [preview] true ho toh countdown ke dauraan banner tap par khulta
/// hai — upar "PREVIEW" pill aur bacha hua samay dikhta hai, asal
/// jashn 1 Jan raat 12 baje hoga.
class NewYearCelebrationScreen extends ConsumerStatefulWidget {
  const NewYearCelebrationScreen({
    super.key,
    this.preview = false,
    this.autoClose = true,
  });

  final bool preview;

  /// ~10 second baad khud band (tests mein band kar sakte hain).
  final bool autoClose;

  static Future<void> show(BuildContext context, {bool preview = false}) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 350),
      transitionBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      pageBuilder: (_, _, _) => NewYearCelebrationScreen(preview: preview),
    );
  }

  @override
  ConsumerState<NewYearCelebrationScreen> createState() =>
      _NewYearCelebrationScreenState();
}

class _NewYearCelebrationScreenState
    extends ConsumerState<NewYearCelebrationScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _muted = true;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    if (!mounted) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      _controller.value = 0.35; // Static khoobsurat frame.
    } else {
      _controller.forward();
    }
    // Sound gate: master ON hai tabhi khud bajega (Rohit ka rule:
    // sound default OFF, Settings se ON). OFF hai toh mute button
    // se user khud chalu karega.
    try {
      await ref.read(streakSoundProvider.notifier).init();
    } catch (_) {}
    if (!mounted) return;
    final sound = ref.read(streakSoundProvider);
    if (sound.masterEnabled &&
        sound.celebrationSoundsEnabled &&
        sound.masterVolume > 0.001) {
      setState(() => _muted = false);
      unawaited(
        NewYearSound.playCrackers(
          volume: sound.masterVolume,
          respectSilentMode: sound.respectSilentMode,
        ),
      );
    }
    if (widget.autoClose) {
      _controller.addStatusListener((status) {
        if (status == AnimationStatus.completed) _close();
      });
    }
  }

  void _toggleMute() {
    if (_muted) {
      final sound = ref.read(streakSoundProvider);
      setState(() => _muted = false);
      unawaited(
        NewYearSound.playCrackers(
          volume: sound.masterVolume > 0.001 ? sound.masterVolume : 0.85,
          respectSilentMode: sound.respectSilentMode,
        ),
      );
    } else {
      setState(() => _muted = true);
      unawaited(NewYearSound.stop());
    }
  }

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    unawaited(NewYearSound.stop());
    Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lime = KadakColors.primaryAccent;
    final remaining = newYearRemaining(newYearNow());
    return Scaffold(
      backgroundColor: const Color(0xFF02040A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Raat ka aasmaan gradient.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF02040A),
                  Color(0xFF071224),
                  Color(0xFF04140B),
                ],
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _controller,
            builder: (_, _) => CustomPaint(
              painter: FireworksPainter(t: _controller.value * 10),
              size: Size.infinite,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      if (widget.preview)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: lime.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: lime.withValues(alpha: 0.6),
                            ),
                          ),
                          child: Text(
                            'PREVIEW • ${remaining.days} din '
                            '${remaining.hours} ghante bache',
                            style: TextStyle(
                              color: lime,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      const Spacer(),
                      _roundButton(
                        icon: _muted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        tooltip: _muted ? 'Awaaz chalu karo' : 'Mute karo',
                        onTap: _toggleMute,
                        lime: lime,
                      ),
                      const SizedBox(width: 10),
                      _roundButton(
                        icon: Icons.close_rounded,
                        tooltip: 'Band karo',
                        onTap: _close,
                        lime: lime,
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (_, child) {
                    final t = _controller.value * 10;
                    final scale = t < 0.9
                        ? Curves.elasticOut.transform((t / 0.9).clamp(0, 1))
                        : 1.0;
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        Text(
                          'HAPPY NEW YEAR',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            shadows: [
                              Shadow(
                                color: lime.withValues(alpha: 0.8),
                                blurRadius: 24,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '2027',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: lime,
                            fontSize: 96,
                            fontWeight: FontWeight.w900,
                            height: 1.05,
                            letterSpacing: 4,
                            shadows: [
                              Shadow(
                                color: lime.withValues(alpha: 0.65),
                                blurRadius: 36,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.preview
                              ? '1 January raat 12 baje aisa hi jashn hoga! 🎆'
                              : 'Tech Kadak ki taraf se dher saari '
                                    'shubhkamnayein! Naya saal, naye free '
                                    'apps, full dhakad saal ho! 🚀',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: FilledButton.icon(
                    onPressed: _close,
                    style: FilledButton.styleFrom(
                      backgroundColor: lime,
                      foregroundColor: KadakColors.onAccent,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const Icon(Icons.celebration_rounded),
                    label: const Text(
                      'Jashn Shuru Karo',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    required Color lime,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.10),
        shape: CircleBorder(
          side: BorderSide(color: lime.withValues(alpha: 0.55)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}

/// Patakhe: rocket upar jaata hai, phoot-ta hai, rang-birange
/// zarre gravity se girte hain, saath mein confetti baarish.
/// Sab deterministic (fixed seed + samay [t] second mein) — koi
/// particle state nahi, frame sirf t se banta hai.
class FireworksPainter extends CustomPainter {
  FireworksPainter({required this.t});

  /// Celebration shuru hue kitne second (0-10).
  final double t;

  static const _colors = [
    Color(0xFFB6FF00),
    Color(0xFFFFD54F),
    Color(0xFF4FC3F7),
    Color(0xFFFF8A80),
    Color(0xFFCE93D8),
    Color(0xFF69F0AE),
    Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    _paintStars(canvas, size);
    _paintConfetti(canvas, size);
    final random = math.Random(20270101);
    // 14 patakhe poore 10 second mein, har ek ka apna samay/jagah.
    for (var burst = 0; burst < 14; burst++) {
      final startAt = burst * 0.68 + random.nextDouble() * 0.3;
      final cx = (0.12 + random.nextDouble() * 0.76) * size.width;
      final cy = (0.14 + random.nextDouble() * 0.42) * size.height;
      final color = _colors[burst % _colors.length];
      final particleCount = 42 + random.nextInt(26);
      final angles = List.generate(
        particleCount,
        (_) => random.nextDouble() * math.pi * 2,
      );
      final speeds = List.generate(
        particleCount,
        (_) => 60 + random.nextDouble() * 150,
      );
      final age = t - startAt;
      if (age < -0.55 || age > 1.9) continue;
      final paint = Paint()..strokeCap = StrokeCap.round;
      if (age < 0) {
        // Rocket upar chadh raha hai, chamakti lakeer ke saath.
        final rise = 1 + age / 0.55; // 0 -> 1
        final y = size.height - rise * (size.height - cy);
        paint
          ..color = color.withValues(alpha: 0.9)
          ..strokeWidth = 2.4;
        canvas.drawLine(Offset(cx, y + 26), Offset(cx, y), paint);
        paint.color = Colors.white;
        canvas.drawCircle(Offset(cx, y), 2.6, paint);
        continue;
      }
      // Dhamaka: zarre bahar, gravity neeche, fade out.
      final fade = (1 - age / 1.9).clamp(0.0, 1.0);
      for (var i = 0; i < particleCount; i++) {
        final vx = math.cos(angles[i]) * speeds[i];
        final vy = math.sin(angles[i]) * speeds[i];
        final drag = 1 - math.exp(-age * 1.6);
        final x = cx + vx * drag / 1.6;
        final y = cy + vy * drag / 1.6 + 55 * age * age;
        final px =
            cx + vx * (1 - math.exp(-(age - 0.07).clamp(0, 9) * 1.6)) / 1.6;
        final py =
            cy +
            vy * (1 - math.exp(-(age - 0.07).clamp(0, 9) * 1.6)) / 1.6 +
            55 * math.pow((age - 0.07).clamp(0, 9), 2);
        paint
          ..color = (i % 6 == 0 ? Colors.white : color).withValues(alpha: fade)
          ..strokeWidth = 2.2;
        canvas.drawLine(Offset(px, py), Offset(x, y), paint);
      }
      // Beech ki chamak.
      if (age < 0.25) {
        paint.color = Colors.white.withValues(alpha: (1 - age / 0.25) * 0.85);
        canvas.drawCircle(Offset(cx, cy), 10 + age * 60, paint);
      }
    }
  }

  void _paintStars(Canvas canvas, Size size) {
    final random = math.Random(42);
    final paint = Paint();
    for (var i = 0; i < 70; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * 0.7;
      final twinkle = 0.35 + 0.3 * math.sin(t * 3 + i * 1.7);
      paint.color = Colors.white.withValues(alpha: twinkle.clamp(0.05, 0.7));
      canvas.drawCircle(Offset(x, y), 1.1, paint);
    }
  }

  void _paintConfetti(Canvas canvas, Size size) {
    final random = math.Random(2027);
    final paint = Paint();
    for (var i = 0; i < 80; i++) {
      final seedX = random.nextDouble();
      final seedY = random.nextDouble();
      final speed = 0.05 + random.nextDouble() * 0.09;
      final fall = (seedY + t * speed) % 1.0;
      final x = seedX * size.width + math.sin(t * 2 + i) * 14;
      final y = fall * size.height;
      paint.color = _colors[i % _colors.length].withValues(alpha: 0.8);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 2.4 + i);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 7, height: 3.4),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(FireworksPainter old) => old.t != t;
}
