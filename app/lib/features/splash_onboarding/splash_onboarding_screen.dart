import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:app_links/app_links.dart';
import 'package:go_router/go_router.dart';
import '../../core/effects/kadak_motion_fx.dart';
import '../../core/i18n/kadak_language.dart';
import '../../core/logic/nav_logic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/responsive/kadak_performance_mode.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/winter/winter_snow.dart';
import '../../core/winter/winter_variant.dart';
import '../streak/providers/streak_provider.dart';
import '../streak/services/streak_sound_manager.dart';
import 'intro_sound.dart';
import 'winter_opening.dart';

/// Intro: winter theme active ho toh Frost Fern Reveal opening
/// (v3.15.0, 3600ms — pehle barf/fern, phir app icon proper
/// reveal + hold, phir home; icon gayab nahi hota), baaki
/// themes par purana text-only intro (v3.7.0, 1200ms letter-stagger
/// + gradient sweep, theme ke rang mein).
///
/// Stuck-fix ka asal niyam: splash se nikalna sirf (settings ready,
/// 800ms timeout) AND (animation khatm/skip) par nirbhar hai, aur
/// 2500ms ka hard cap har haal mein home khol deta hai. Auth/cloud
/// sync, downloads, streak, sound — sab background mein chalte hain,
/// splash unka intezaar kabhi nahi karta. Tap-skip hamesha jawab
/// deta hai.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Intro animation ki kul lambai (reduced-motion par static).
  static const introDuration = Duration(milliseconds: 1200);

  /// Settings isse zyada atke toh defaults ke saath aage badho.
  static const settingsTimeout = Duration(milliseconds: 800);

  /// Shortcut/deep-link read ka budget.
  static const shortcutTimeout = Duration(milliseconds: 300);

  /// Kuch bhi ho jaye, itne mein splash se nikalna hi hai.
  static const hardCap = Duration(milliseconds: 2500);

  /// Winter opening ki kul lambai (v3.15.0: 3.6s — barf, phir
  /// icon reveal 1.5-2.2s, phir icon hold; exit fade aakhri
  /// 200ms mein overlap).
  static const winterIntroDuration = Duration(milliseconds: 3600);

  /// Winter hard cap — sirf winter path par, non-winter 2500 hi.
  /// Kuch bhi atke, 4s mein home pakka (app trap kabhi nahi).
  static const winterHardCap = Duration(milliseconds: 4000);

  /// Sound prefs animation start ke itne ms ke andar ready na hon
  /// toh is launch par chup (out-of-sync chime nahi bajegi).
  static const soundSyncWindow = Duration(milliseconds: 400);

  /// Static (reduced-motion / intro-off) frame ka minimum display.
  static const staticMinDisplay = Duration(milliseconds: 250);

  /// Settings itne mein bhi load na ho toh auth/cloud-sync phir bhi
  /// background mein shuru kar do (v3.7.1 QA fix) — warna settings
  /// hang = poori launch guest mode, sync band. Normal case mein
  /// auth settings ke turant baad shuru hota hai (reconcile ko
  /// local pasand pehle chahiye), ye sirf hang-rescue hai.
  static const authGrace = Duration(seconds: 3);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final AnimationController _exitCtrl;

  bool _ready = false; // settings + shortcut gate paar
  bool _animDone = false; // animation khatm / skip / static
  bool _static = false; // reduced-motion ya intro-off
  bool _staticMinElapsed = false;
  bool _skipped = false;
  bool _exiting = false;
  bool _navigated = false;
  bool _soundHandled = false;
  bool _authStarted = false;
  // v3.12.0 winter opening: animation start par lock hota hai (settings
  // load ya 150ms fallback — beech mein theme snap nahi hoga).
  bool? _winterLocked;
  WinterVariant _winterVariant = WinterVariant.heavyFrost;
  bool _hardCapExtended = false;
  bool _winterSoundPlayed = false;
  int? _animStartElapsedMs;
  KadakPerformanceProfile _perfProfile = KadakPerformanceProfile.fallback;
  // Timer-based elapsed (Stopwatch nahi): hard-cap rearm asal
  // samay se race na kare — dheere device/CI par bhi cap sahi
  // samay par lage, icon hold beech mein na kate.
  int _elapsedMs = 0;
  Timer? _elapsedTimer;
  bool _depsChecked = false;
  String? _shortcutRoute;

  Timer? _hardCapTimer;
  Timer? _animStartTimer;
  Timer? _staticMinTimer;
  // Dispose par cancel NAHI hota: splash ja chuka ho tab bhi auth
  // shuru hona chahiye. Auth shuru hote hi khud cancel ho jata hai.
  Timer? _authGraceTimer;

  bool get _reducedMotion => WidgetsBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .disableAnimations;

  @override
  void initState() {
    super.initState();
    _elapsedTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      _elapsedMs += 50;
    });
    _ctrl =
        AnimationController(vsync: this, duration: SplashScreen.introDuration)
          ..addListener(_onAnimTick)
          ..addStatusListener((status) {
            // Static mode mein exit static-min timer se hoga, controller
            // ko 1 par jump karne se nahi.
            if (status == AnimationStatus.completed && !_static) {
              _animDone = true;
              _maybeExit();
            }
          });
    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    if (_reducedMotion) _static = true;
    _staticMinTimer = Timer(SplashScreen.staticMinDisplay, () {
      _staticMinElapsed = true;
      if (_static && !_animDone) {
        _animDone = true;
        _maybeExit();
      }
    });
    // Hard cap: koi init hang/throw kare, tab bhi home khulega.
    // Shuru se winter cap (4000ms) — winter default hai aur icon
    // hold beech mein katna nahi chahiye; non-winter lock hote hi
    // cap 2500ms par aa jata hai. (Pehle cap baad mein badhta tha,
    // Stopwatch ke asal samay se race karke icon hold kaat sakta
    // tha — v3.15.0 fix.)
    _armHardCap(SplashScreen.winterHardCap);

    _boot();
  }

  void _armHardCap(Duration cap) {
    _hardCapTimer?.cancel();
    final remaining = cap.inMilliseconds - _elapsedMs;
    _hardCapTimer = Timer(
      Duration(milliseconds: remaining < 0 ? 0 : remaining),
      () {
        debugPrint('KadakStore: splash hard cap — seedha home');
        _finish();
      },
    );
  }

  /// Winter path pakka: cap pehle se 4000ms hai, kuch nahi karna.
  /// Non-winter lock par cap 2500ms (ek hi baar).
  void _extendHardCapForWinter() {
    if (_hardCapExtended || _navigated) return;
    _hardCapExtended = true;
  }

  void _shrinkHardCapForNonWinter() {
    if (_hardCapExtended || _navigated) return;
    _hardCapExtended = true;
    _armHardCap(SplashScreen.hardCap);
  }

  /// Winter exit fade aakhri 200ms (3400-3600) mein overlap kare —
  /// icon hold pura milta hai, kul mehsoos samay 3600ms. Ready na
  /// ho toh animation 3600 par icon dikhata hold karegi, exit
  /// ready hote hi.
  void _onAnimTick() {
    if (_winterLocked != true || _static || _skipped || _exiting) return;
    if (!_ready || _animDone) return;
    if (_ctrl.value * SplashScreen.winterIntroDuration.inMilliseconds >= 3400) {
      _animDone = true;
      _maybeExit();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _perfProfile = KadakPerformance.of(context);
    if (!_depsChecked) {
      _depsChecked = true;
      if (fxReducedMotion(context)) _setStatic();
    }
    // Maximum Performance: decorative animation band — static final
    // frame, intro ON ho tab bhi (REQUIREMENTS §6.5).
    if (!_perfProfile.allowDecorativeAnimation) _setStatic();
  }

  void _setStatic() {
    if (_static) return;
    _static = true;
    _ctrl.value = 1;
    if (_staticMinElapsed && !_animDone) {
      _animDone = true;
      _maybeExit();
    }
    if (mounted) setState(() {});
  }

  void _boot() {
    // Background inits — splash inka intezaar nahi karta, aur inki
    // galti splash ko kabhi nahi rok sakti.
    _background(
      'downloads',
      () => ref.read(downloadManagerProvider.notifier).init(),
    );
    _background('streak', () => ref.read(streakProvider.notifier).init());

    // Settings: asal completion par auth/cloud-sync shuru hoga
    // (reconcile ko local pasand pehle chahiye — v3.6.1 persist
    // logic waise ka waisa), lekin splash gate sirf 800ms rukega.
    final settingsFuture = _guarded(
      'settings',
      () => ref.read(settingsProvider.notifier).init(),
    );
    // Notifier abhi pakad lo: settings splash-exit ke baad complete
    // ho toh disposed widget ke ref par nirbhar nahi rehna padega.
    final auth = ref.read(authProvider.notifier);
    unawaited(
      settingsFuture.then((_) {
        _onSettingsLoaded();
        _startAuth(auth);
      }),
    );
    // Settings hang ho jaye toh bhi auth/cloud-sync poori launch
    // band na rahe — grace ke baad background mein shuru.
    _authGraceTimer = Timer(SplashScreen.authGrace, () => _startAuth(auth));

    // Animation settings ke rang ke saath shuru ho — settings jaldi
    // aaye toh turant, warna 150ms par defaults ke saath (beech
    // sweep mein rang snap nahi hoga).
    unawaited(settingsFuture.then((_) => _maybeStartAnimation()));
    _animStartTimer = Timer(
      const Duration(milliseconds: 150),
      _maybeStartAnimation,
    );

    final shortcutFuture = _readShortcut();
    unawaited(() async {
      await Future.wait([
        settingsFuture.timeout(
          SplashScreen.settingsTimeout,
          onTimeout: () {
            debugPrint('KadakStore: settings slow — defaults ke saath aage');
          },
        ),
        shortcutFuture.timeout(SplashScreen.shortcutTimeout, onTimeout: () {}),
      ]);
      if (!mounted || _navigated) return;
      _ready = true;
      // Intro band hai toh static frame, animation ka intezaar nahi.
      if (!ref.read(settingsProvider).showIntroAnimation) _setStatic();
      if (mounted) setState(() {});
      _maybeExit();
    }());
  }

  /// Settings asal mein load ho gayi (timeout ke baad bhi aa sakti
  /// hai): intro sound ka gate yahin se, background mein.
  void _onSettingsLoaded() {
    if (!mounted || _navigated || _soundHandled) return;
    _soundHandled = true;
    final prefs = ref.read(settingsProvider);
    // Lock ho chuka path hi asal opening hai: settings 150ms fallback
    // ke baad aayi hon toh text intro chal raha hoga — us par winter
    // sound aur 4000ms cap nahi lagna chahiye (CODEX QA v3.12.0).
    // Lock abhi na hua ho toh _maybeStartAnimation turant baad wahi
    // prefs padh kar lock + cap extension kar dega.
    final winter = _winterLocked ?? isWinterConfig(prefs.theme);
    if (winter) {
      _winterVariant = prefs.theme.winterVariant;
      if (_winterLocked == true) _extendHardCapForWinter();
    }
    final showIntro =
        prefs.showIntroAnimation &&
        !_reducedMotion &&
        _perfProfile.allowDecorativeAnimation;
    if (!showIntro) {
      _setStatic();
      return;
    }
    // Sound prefs load hone tak intro nahi rukega; agar tab tak
    // home khul gaya ho, ya animation start se 400ms se zyada der
    // ho gayi ho (sync window), toh is launch par chup rahenge.
    unawaited(() async {
      try {
        await ref.read(streakSoundProvider.notifier).init();
        if (!mounted || _navigated || _skipped || _static) return;
        // Sync window animation samay se naapo (controller value) —
        // file ke andar crackle/chime beats bake hain, der se shuru
        // karne par logo reveal se sync bigad jayega.
        if (_animStartElapsedMs != null) {
          final durationMs = winter
              ? SplashScreen.winterIntroDuration.inMilliseconds
              : SplashScreen.introDuration.inMilliseconds;
          if (_ctrl.value * durationMs >
              SplashScreen.soundSyncWindow.inMilliseconds) {
            return;
          }
        }
        final sound = ref.read(streakSoundProvider);
        if (sound.introSoundAllowed) {
          if (winter) _winterSoundPlayed = true;
          await IntroSound.play(
            volume: sound.masterVolume,
            respectSilentMode: sound.respectSilentMode,
            winter: winter,
          );
        }
      } catch (e) {
        debugPrint('KadakStore: intro sound fail (chup): $e');
      }
    }());
  }

  void _maybeStartAnimation() {
    if (!mounted || _navigated || _static || _skipped) return;
    if (_ctrl.status != AnimationStatus.dismissed) return;
    // Winter ya text intro — yahin lock. Settings load hui ho toh
    // asal pasand, warna 150ms fallback par defaults (non-winter).
    final theme = ref.read(settingsProvider).theme;
    _winterLocked = isWinterConfig(theme);
    if (_winterLocked!) {
      _winterVariant = theme.winterVariant;
      _ctrl.duration = SplashScreen.winterIntroDuration;
      _extendHardCapForWinter();
    } else {
      _shrinkHardCapForNonWinter();
    }
    _animStartElapsedMs = _elapsedMs;
    if (mounted) setState(() {});
    _ctrl.forward();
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

  /// Galti ko nigal kar debugPrint karne wala wrapper — koi init
  /// throw kare toh bhi splash aage badhe.
  Future<void> _guarded(String name, Future<void> Function() run) async {
    try {
      await run();
    } catch (e) {
      debugPrint('KadakStore: $name init fail (background): $e');
    }
  }

  void _background(String name, Future<void> Function() run) {
    unawaited(_guarded(name, run));
  }

  /// Auth sirf ek baar shuru ho — settings-complete aur grace
  /// timer, jo pehle aaye wahi jeete.
  void _startAuth(AuthController auth) {
    if (_authStarted) return;
    _authStarted = true;
    _authGraceTimer?.cancel();
    _background('auth', auth.init);
  }

  void _skip() {
    if (_navigated || _exiting) return;
    // Tap hamesha dikhne wala jawab de: animation final frame par,
    // aur ready hote hi exit. Ready na ho toh final frame + patli
    // loading bar dikhegi, frozen screen nahi.
    _skipped = true;
    // Skip ki gayi ceremony home ke upar na baje.
    unawaited(IntroSound.stop());
    _ctrl.value = 1;
    _animDone = true;
    if (mounted) setState(() {});
    _maybeExit();
  }

  void _maybeExit() {
    if (_navigated || _exiting || !_ready || !_animDone) return;
    _exiting = true;
    if (_static || _skipped) {
      _finish();
      return;
    }
    // Halka sa fade-out home mein ghulne ke liye.
    unawaited(_exitCtrl.forward().whenComplete(_finish));
  }

  void _finish() {
    if (_navigated || !mounted) return;
    _navigated = true;
    if (_winterSoundPlayed) unawaited(IntroSound.stop());
    _hardCapTimer?.cancel();
    _background('catalog', () => ref.read(catalogProvider.notifier).init());
    if (ref.read(settingsProvider).autoCheckSelfUpdates) {
      _background(
        'self-update',
        () => ref.read(selfUpdaterProvider.notifier).initAndCheck(),
      );
    }
    final prefs = ref.read(settingsProvider);
    if (!prefs.onboardingCompleted) {
      // Note: sirf hard-cap path par settings abhi tak na aayi ho
      // toh defaults onboarding dikha sakte hain — 800ms budget ke
      // kaaran ye vanishingly rare hai, aur settings baad mein
      // aane par user ko zabardasti wapas nahi kheenchna.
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
    _elapsedTimer?.cancel();
    _hardCapTimer?.cancel();
    _animStartTimer?.cancel();
    _staticMinTimer?.cancel();
    _ctrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final language = ref.watch(
      settingsProvider.select((p) => p.theme.language),
    );
    final showIntro = ref.watch(
      settingsProvider.select((p) => p.showIntroAnimation),
    );
    final themeCfg = ref.watch(settingsProvider.select((p) => p.theme));
    final perf = KadakPerformance.of(context);
    _perfProfile = perf;
    final staticFrame =
        _static ||
        !showIntro ||
        fxReducedMotion(context) ||
        !perf.allowDecorativeAnimation;
    // Lock ho chuka ho toh wahi path; lock se pehle asal config dikhao
    // (winter preset par pehla frame hi navy void, text flash nahi).
    final showWinter = _winterLocked ?? isWinterConfig(themeCfg);
    final winterVariant = _winterLocked != null
        ? _winterVariant
        : themeCfg.winterVariant;
    return Scaffold(
      backgroundColor: showWinter ? winterVariant.spec.bgTop : tokens.bgTop,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: AnimatedBuilder(
          animation: Listenable.merge([_ctrl, _exitCtrl]),
          builder: (context, _) {
            final waitingWinter = _animDone && !_ready && !_exiting;
            if (showWinter) {
              final tMs = staticFrame || _skipped
                  ? SplashScreen.winterIntroDuration.inMilliseconds.toDouble()
                  : _ctrl.value *
                        SplashScreen.winterIntroDuration.inMilliseconds;
              return Opacity(
                opacity: 1 - _exitCtrl.value,
                child: Transform.scale(
                  scale: 1 + _exitCtrl.value * 0.02,
                  child: WinterOpeningView(
                    tMs: tMs,
                    variant: winterVariant,
                    balanced:
                        perf.resolvedMode == KadakPerformanceMode.balanced,
                    staticFrame: staticFrame,
                    tagline: KadakStrings(language).splashTagline,
                    waiting: waitingWinter,
                  ),
                ),
              );
            }
            final t = staticFrame || _skipped ? 1.0 : _ctrl.value;
            final tMs = t * SplashScreen.introDuration.inMilliseconds;
            double seg(double fromMs, double toMs) => Curves.easeOutCubic
                .transform(((tMs - fromMs) / (toMs - fromMs)).clamp(0.0, 1.0));
            final sweep = seg(500, 1100);
            final settle = seg(850, 1200);
            final tagline = seg(700, 1150);
            final bar = seg(600, 1100);
            final waiting = _animDone && !_ready && !_exiting;
            return Opacity(
              opacity: 1 - _exitCtrl.value,
              child: Transform.scale(
                scale: 1 + _exitCtrl.value * 0.02,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [tokens.bgTop, tokens.bgBottom],
                    ),
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            label: 'Kadak Store',
                            child: ExcludeSemantics(
                              child: RepaintBoundary(
                                child: ShaderMask(
                                  shaderCallback: (rect) {
                                    final start = Color.lerp(
                                      tokens.gradientStart,
                                      tokens.textPrimary,
                                      settle,
                                    )!;
                                    final end = Color.lerp(
                                      tokens.gradientEnd,
                                      tokens.textPrimary,
                                      settle,
                                    )!;
                                    final center = -0.25 + sweep * 1.5;
                                    return LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        tokens.textPrimary,
                                        start,
                                        end,
                                        tokens.textPrimary,
                                      ],
                                      stops: [
                                        (center - 0.45).clamp(0.0, 1.0),
                                        (center - 0.12).clamp(0.0, 1.0),
                                        (center + 0.12).clamp(0.0, 1.0),
                                        (center + 0.45).clamp(0.0, 1.0),
                                      ],
                                    ).createShader(rect);
                                  },
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (
                                          var i = 0;
                                          i < 'KADAK STORE'.length;
                                          i++
                                        )
                                          _letter(
                                            'KADAK STORE'[i],
                                            seg(i * 40.0, i * 40.0 + 300),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Transform.scale(
                            scaleX: bar,
                            child: Container(
                              width: 72,
                              height: 3,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: LinearGradient(
                                  colors: [
                                    tokens.gradientStart,
                                    tokens.gradientEnd,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Opacity(
                            opacity: tagline,
                            child: Transform.translate(
                              offset: Offset(0, (1 - tagline) * 8),
                              child: Text(
                                KadakStrings(language).splashTagline,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          // Animation khatm, boot abhi baaki: patli
                          // indeterminate bar — frozen full bar kabhi
                          // nahi.
                          SizedBox(
                            width: 120,
                            height: 2,
                            child: waiting
                                ? LinearProgressIndicator(
                                    minHeight: 2,
                                    backgroundColor: tokens.textSecondary
                                        .withValues(alpha: 0.2),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      tokens.gradientStart,
                                    ),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _letter(String char, double progress) {
    return Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, (1 - progress) * 12),
        child: Transform.scale(
          scale: 0.92 + 0.08 * progress,
          child: Text(
            char,
            style: const TextStyle(
              color: Colors.white,
              fontFamily: 'KadakOrbitron',
              fontSize: 40,
              fontWeight: FontWeight.w800,
              letterSpacing: 3,
            ),
          ),
        ),
      ),
    );
  }
}
