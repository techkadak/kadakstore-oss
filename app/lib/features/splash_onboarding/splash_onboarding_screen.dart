import 'dart:async';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/logic/nav_logic.dart';
import '../../core/providers/app_providers.dart';
import '../streak/providers/streak_provider.dart';
import '../streak/services/streak_sound_manager.dart';
import 'intro_sound.dart';

/// K Morph intro (selected Option 3 + Sound C): a big lime "K" spins in,
/// settles, "ADAKSTORE" unfolds letter by letter, lime underline sweeps.
/// Tap to skip. Can be turned off in Settings > Intro Animation.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _bootDone = false;
  bool _navigated = false;
  bool _soundPlayed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..forward();
    unawaited(_boot());
  }

  Future<void> _boot() async {
    await ref.read(settingsProvider.notifier).init();
    // System reduced-motion: static final frame + short boot, no spin.
    final reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    final showIntro =
        ref.read(settingsProvider).showIntroAnimation && !reduceMotion;
    if (!showIntro) _ctrl.value = 1;
    if (showIntro && !_soundPlayed) {
      _soundPlayed = true;
      // Phase 7 bug fix: intro sound master/intro toggle/volume
      // gate se guzrega — sound default OFF hai, band ho toh bilkul
      // chup. Saved pasand pehle load karni padti hai, warna pehle
      // frame par default (OFF) dikhega aur ON wale ko bhi nahi
      // bajega.
      final soundManager = ref.read(streakSoundProvider.notifier);
      await soundManager.init();
      final sound = ref.read(streakSoundProvider);
      if (sound.introSoundAllowed) {
        unawaited(
          IntroSound.play(
            volume: sound.masterVolume,
            respectSilentMode: sound.respectSilentMode,
          ),
        );
      }
    }
    await Future.wait([
      ref.read(downloadManagerProvider.notifier).init(),
      ref.read(authProvider.notifier).init(),
      ref.read(streakProvider.notifier).init(),
      Future<void>.delayed(Duration(milliseconds: showIntro ? 3000 : 700)),
    ]);
    _bootDone = true;
    _finish();
  }

  void _skip() {
    if (_ctrl.value < 1) _ctrl.value = 1;
    if (_bootDone) _finish();
  }

  void _finish() {
    if (_navigated || !mounted) return;
    _navigated = true;
    ref.read(catalogProvider.notifier).init();
    if (ref.read(settingsProvider).autoCheckSelfUpdates) {
      ref.read(selfUpdaterProvider.notifier).initAndCheck();
    }
    final prefs = ref.read(settingsProvider);
    if (!prefs.onboardingCompleted) {
      context.go('/onboarding');
      return;
    }
    // Purani saved startupTabIndex (0-6) wahi screen kholti hai jo
    // pehle kholti thi; 7 = Categories. Kharab value safe Apps par.
    context.go(kadakStartupRouteForIndex(prefs.theme.startupTabIndex));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showIntro = ref.watch(
      settingsProvider.select((p) => p.showIntroAnimation),
    );
    return Scaffold(
      backgroundColor: const Color(0xFF05070A),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final t = showIntro ? _ctrl.value : 1.0;
            // K spin-in (0 -> 0.48), settle shrink (0.48 -> 0.62)
            final spin = Curves.easeOutCubic.transform(
              (t / 0.48).clamp(0.0, 1.0),
            );
            final settle = Curves.easeOutBack.transform(
              ((t - 0.48) / 0.14).clamp(0.0, 1.0),
            );
            final kScale = (2.6 - 1.6 * spin) * (1 - 0.45 * settle);
            final kTurns = (1 - spin) * 1.0;
            // Letters unfold (0.55 -> 0.85)
            const rest = 'ADAKSTORE';
            final letterP = ((t - 0.55) / 0.30).clamp(0.0, 1.0);
            // Underline sweep (0.80 -> 0.95)
            final underline = Curves.easeOutCubic.transform(
              ((t - 0.80) / 0.15).clamp(0.0, 1.0),
            );
            final tagFade = Curves.easeOut.transform(
              ((t - 0.88) / 0.12).clamp(0.0, 1.0),
            );

            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Scale the wordmark down on narrow screens
                    // instead of overflowing.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Transform.rotate(
                            angle: kTurns * 2 * math.pi,
                            child: Transform.scale(
                              scale: kScale.clamp(0.01, 3.0),
                              child: const Text(
                                'K',
                                style: TextStyle(
                                  color: Color(0xFFB6FF00),
                                  fontSize: 64,
                                  fontWeight: FontWeight.w900,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                          ...List.generate(rest.length, (i) {
                            final lp = ((letterP * rest.length) - i).clamp(
                              0.0,
                              1.0,
                            );
                            final e = Curves.easeOutBack.transform(lp);
                            return Opacity(
                              opacity: lp,
                              child: Transform.translate(
                                offset: Offset((1 - e) * 18, 0),
                                child: Text(
                                  rest[i],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 40,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1,
                                    height: 1,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: 240 * underline,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB6FF00),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFFB6FF00,
                            ).withValues(alpha: 0.35),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Opacity(
                      opacity: tagFade,
                      child: const Text(
                        'Tech dekho nahi, tech ko kadak banao!',
                        style: TextStyle(
                          color: Color(0xFFA7B0C2),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
