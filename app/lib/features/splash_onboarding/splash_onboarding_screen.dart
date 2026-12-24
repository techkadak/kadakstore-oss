import 'dart:async';
import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_links/app_links.dart';
import 'package:go_router/go_router.dart';
import '../../core/i18n/kadak_language.dart';
import '../../core/logic/nav_logic.dart';
import '../../core/providers/app_providers.dart';
import '../streak/providers/streak_provider.dart';
import '../streak/services/streak_sound_manager.dart';
import 'intro_sound.dart';

/// Cinematic intro (v3.3.0, exact 3000ms): black + laal/lime glow,
/// particles, logo reveal, Rauba Bhai entry, energy ring, metallic
/// title sweep, loading particles, fade out. Uske baad social popup
/// pehle jaisa hi aata hai. Tap to skip.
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
  String? _shortcutRoute;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..forward();
    unawaited(_boot());
    unawaited(_readShortcut());
  }

  Future<void> _readShortcut() async {
    try {
      final uri = await AppLinks().getInitialLink();
      if (uri != null && uri.scheme == 'kadakstore' && uri.host == 'open') {
        const routes = {
          'search': '/search',
          'downloads': '/downloads',
          'settings': '/settings',
          'discover': '/discover',
        };
        _shortcutRoute = routes[uri.pathSegments.firstOrNull];
      }
    } catch (_) {}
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
    // v3.4.0: character theme selection ek baar (skip = Default).
    if (!prefs.theme.characterThemeChosen && _shortcutRoute == null) {
      context.go('/character-themes');
      return;
    }
    // Purani saved startupTabIndex (0-6) wahi screen kholti hai jo
    // pehle kholti thi; 7 = Categories. Kharab value safe Apps par.
    context.go(
      _shortcutRoute ?? kadakStartupRouteForIndex(prefs.theme.startupTabIndex),
    );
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
    final language = ref.watch(
      settingsProvider.select((p) => p.theme.language),
    );
    double seg(double t, double a, double b) =>
        Curves.easeOutCubic.transform(((t - a) / (b - a)).clamp(0.0, 1.0));
    return Scaffold(
      backgroundColor: const Color(0xFF050507),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) {
            final t = showIntro ? _ctrl.value : 1.0;
            final glow = seg(t, 0, 0.10);
            final particles = seg(t, 0.10, 0.22);
            final logo = seg(t, 0.22, 0.37);
            final mascot = seg(t, 0.37, 0.52);
            final ring = seg(t, 0.52, 0.65);
            final title = seg(t, 0.65, 0.78);
            final loading = seg(t, 0.78, 0.90);
            final out = seg(t, 0.90, 1.0);
            return Opacity(
              opacity: 1 - out * 0.25,
              child: Transform.scale(
                scale: 1 + out * 0.04,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.25),
                          radius: 1.1,
                          colors: [
                            const Color(
                              0xFFA7F000,
                            ).withValues(alpha: 0.16 * glow),
                            const Color(
                              0xFFFF243D,
                            ).withValues(alpha: 0.10 * glow),
                            const Color(0xFF050507),
                          ],
                        ),
                      ),
                    ),
                    CustomPaint(painter: _SplashParticles(particles, t)),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Transform.rotate(
                                  angle: ring * math.pi * 2,
                                  child: Opacity(
                                    opacity: ring,
                                    child: Container(
                                      width: 196,
                                      height: 196,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFA7F000),
                                          width: 3,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFFFF243D,
                                            ).withValues(alpha: 0.45),
                                            blurRadius: 28,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Opacity(
                                  opacity: logo,
                                  child: Transform.scale(
                                    scale: 0.5 + 0.5 * logo,
                                    child: Image.asset(
                                      'assets/images/kadakstore_logo.webp',
                                      width: 132,
                                      height: 132,
                                      errorBuilder: (_, _, _) => const Text(
                                        'K',
                                        style: TextStyle(
                                          color: Color(0xFFA7F000),
                                          fontSize: 96,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Opacity(
                                    opacity: mascot,
                                    child: Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.identity()
                                        ..setEntry(3, 2, 0.0012)
                                        ..scaleByDouble(
                                          0.7 + 0.3 * mascot,
                                          0.7 + 0.3 * mascot,
                                          1,
                                          1,
                                        )
                                        ..rotateY((1 - mascot) * 0.9),
                                      child: Image.asset(
                                        'assets/images/characters/character_mon_neon.webp',
                                        width: 84,
                                        height: 84,
                                        errorBuilder: (_, _, _) =>
                                            const SizedBox.shrink(),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 22),
                            Opacity(
                              opacity: title,
                              child: ShaderMask(
                                shaderCallback: (rect) => LinearGradient(
                                  begin: Alignment(-1 + title * 2, 0),
                                  end: Alignment(title * 2, 0),
                                  colors: const [
                                    Colors.white,
                                    Color(0xFFA7F000),
                                    Colors.white,
                                  ],
                                ).createShader(rect),
                                child: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    'KADAK STORE',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 42,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Opacity(
                              opacity: title,
                              child: Text(
                                KadakStrings(language).splashTagline,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFFA7B0C2),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Opacity(
                              opacity: loading,
                              child: SizedBox(
                                width: 210,
                                child: LinearProgressIndicator(
                                  value: loading,
                                  minHeight: 5,
                                  borderRadius: BorderRadius.circular(999),
                                  backgroundColor: Colors.white12,
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        Color(0xFFA7F000),
                                      ),
                                ),
                              ),
                            ),
                          ],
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

class _SplashParticles extends CustomPainter {
  final double amount;
  final double t;
  const _SplashParticles(this.amount, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (amount <= 0) return;
    final paint = Paint();
    for (var i = 0; i < 42; i++) {
      final seed = i * 37.7;
      final x = (seed * 13 % size.width);
      final y =
          ((seed * 29 % size.height) + t * 60 * (1 + i % 3)) % size.height;
      paint.color =
          (i.isEven ? const Color(0xFFA7F000) : const Color(0xFFFF243D))
              .withValues(alpha: 0.55 * amount);
      canvas.drawCircle(Offset(x, y), 1.4 + (i % 3), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SplashParticles old) =>
      old.amount != amount || old.t != t;
}
