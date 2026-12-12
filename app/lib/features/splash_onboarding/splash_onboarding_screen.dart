// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/glass_surface.dart';
import '../streak/providers/streak_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Future<void> _bootFuture;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2150))..forward();
    _bootFuture = _boot();
    _bootFuture.then((_) => _unawaitedBoot());
  }

  Future<void> _boot() async {
    await ref.read(settingsProvider.notifier).init();
    await Future.wait([
      ref.read(downloadManagerProvider.notifier).init(),
      ref.read(authProvider.notifier).init(),
      ref.read(streakProvider.notifier).init(),
      Future<void>.delayed(const Duration(milliseconds: 2200)),
    ]);
  }

  void _unawaitedBoot() {
    ref.read(catalogProvider.notifier).init();
    if (ref.read(settingsProvider).autoCheckSelfUpdates) {
      ref.read(selfUpdaterProvider.notifier).initAndCheck();
    }
    if (!mounted) return;
    final prefs = ref.read(settingsProvider);
    if (!prefs.onboardingCompleted) {
      context.go('/onboarding');
      return;
    }
    const routes = ['/discover', '/search', '/downloads', '/settings', '/cleaner', '/streak'];
    final target = routes[prefs.theme.startupTabIndex.clamp(0, routes.length - 1)];
    context.go(target);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    const brandName = 'KadakStore';

    return Scaffold(
      backgroundColor: const Color(0xFF0A0D12),
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;
          // Phase 1 (0.00 -> 0.28): Elastic diagonal sweep curtain
          final curtainProgress = Curves.easeInOutCubic.transform((t / 0.28).clamp(0.0, 1.0));
          // Phase 2 (0.20 -> 0.44): Dot drop bounce
          final dotDrop = Curves.bounceOut.transform(((t - 0.18) / 0.24).clamp(0.0, 1.0));
          final dotFade = t < 0.45 ? 1.0 : (1.0 - ((t - 0.45) / 0.10).clamp(0.0, 1.0));
          // Phase 3 (0.34 -> 0.56): Squircle logo pop-in
          final iconScale = Curves.elasticOut.transform(((t - 0.34) / 0.28).clamp(0.0, 1.0));
          // Phase 4 (0.56 -> 0.78): Slide left + kinetic wordmark reveal
          final slideProgress = Curves.easeOutCubic.transform(((t - 0.56) / 0.22).clamp(0.0, 1.0));
          final textProgress = Curves.easeOutCubic.transform(((t - 0.62) / 0.26).clamp(0.0, 1.0));
          final visibleLetters = (textProgress * brandName.length).ceil().clamp(0, brandName.length);
          final taglineFade = Curves.easeOut.transform(((t - 0.80) / 0.18).clamp(0.0, 1.0));

          final sweepColor = tokens.primary.computeLuminance() > 0.25
              ? const Color(0xFF0E141B)
              : tokens.primary;

          return Stack(
            children: [
              // Elastic sweep backdrop
              Positioned.fill(
                child: CustomPaint(
                  painter: _ElasticSweepPainter(
                    progress: curtainProgress,
                    baseColor: const Color(0xFF0A0D12),
                    sweepColor: sweepColor,
                    accentColor: const Color(0xFFC8F904),
                  ),
                ),
              ),
              // Center kinetic logo lockup
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Bouncing white dot above icon during morph
                    if (dotFade > 0.02)
                      Opacity(
                        opacity: dotFade,
                        child: Transform.translate(
                          offset: Offset(0, -48 + (dotDrop * 34)),
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: const BoxDecoration(
                              color: Color(0xFFC8F904),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Transform.translate(
                          offset: Offset((1 - slideProgress) * 12, 0),
                          child: Transform.scale(
                            scale: iconScale.clamp(0.0, 1.15),
                            child: Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                color: const Color(0xFF11161E),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: const Color(0xFFC8F904), width: 2.2),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFC8F904).withValues(alpha: 0.30),
                                    blurRadius: 24,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset(
                                'assets/images/kadakstore_logo.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.bolt_rounded,
                                  color: Color(0xFFC8F904),
                                  size: 42,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (slideProgress > 0.05) ...[
                          SizedBox(width: 14 * slideProgress),
                          Opacity(
                            opacity: slideProgress,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  brandName.substring(0, visibleLetters),
                                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.5,
                                      ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFC8F904),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Text(
                                    'OSS STORE',
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 22),
                    Opacity(
                      opacity: taglineFade,
                      child: const Text(
                        'Open-Source Android Universe • Powered by GitHub',
                        style: TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ElasticSweepPainter extends CustomPainter {
  final double progress;
  final Color baseColor;
  final Color sweepColor;
  final Color accentColor;

  _ElasticSweepPainter({
    required this.progress,
    required this.baseColor,
    required this.sweepColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = baseColor);

    if (progress <= 0) return;

    final sweepWidth = size.width * progress;
    final curveBulge = (1 - (progress - 0.5).abs() * 2).clamp(0.0, 1.0) * 64;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width - sweepWidth, 0)
      ..quadraticBezierTo(
        size.width - sweepWidth - curveBulge,
        size.height * 0.5,
        size.width - sweepWidth,
        size.height,
      )
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = sweepColor);

    if (progress < 0.98) {
      final accentLine = Path()
        ..moveTo(size.width - sweepWidth, 0)
        ..quadraticBezierTo(
          size.width - sweepWidth - curveBulge,
          size.height * 0.5,
          size.width - sweepWidth,
          size.height,
        );
      canvas.drawPath(
        accentLine,
        Paint()
          ..color = accentColor.withValues(alpha: 0.75)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ElasticSweepPainter oldDelegate) => oldDelegate.progress != progress;
}

class _OnboardingFeaturePoint {
  final String text;
  final bool included;
  const _OnboardingFeaturePoint(this.text, {this.included = true});
}

class _OnboardingSlide {
  final String number;
  final String badge;
  final IconData icon;
  final String title;
  final String subtitle;
  final List<_OnboardingFeaturePoint> points;

  const _OnboardingSlide({
    required this.number,
    required this.badge,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.points,
  });
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;

  static const _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      number: '01',
      badge: 'DAILY OPEN-SOURCE RADAR',
      icon: Icons.radar_rounded,
      title: 'Fresh GitHub & Play-Listed FOSS Apps Daily',
      subtitle: 'Discover verified open-source Android apps with zero middlemen — updated every day with new releases.',
      points: [
        _OnboardingFeaturePoint('15 fresh GitHub OSS Android app updates synced daily'),
        _OnboardingFeaturePoint('Play Store FOSS classics & GitHub-exclusive releases in one catalog'),
        _OnboardingFeaturePoint('Full changelogs, licenses, stars, screenshots & ABI APK picker'),
      ],
    ),
    _OnboardingSlide(
      number: '02',
      badge: 'SECURITY & APK INTEGRITY',
      icon: Icons.verified_user_rounded,
      title: 'SHA-256 & Signing Audit Before Every Install',
      subtitle: 'Every APK is inspected locally on your device before the Android installer ever opens.',
      points: [
        _OnboardingFeaturePoint('Automatic SHA-256 checksum comparison against upstream digests'),
        _OnboardingFeaturePoint('Signing key conflict detection + full Android permissions preview'),
        _OnboardingFeaturePoint('Multi-threaded resumable Download Manager with background queue'),
      ],
    ),
    _OnboardingSlide(
      number: '03',
      badge: '16-THEME STUDIO & MOTION UI',
      icon: Icons.palette_rounded,
      title: 'Transform the Entire Store Look in One Tap',
      subtitle: 'Switch between Neo-Brutalist Pop, StudyBloom Pastel, Liquid Glass, AMOLED, Cyberpunk & Cinema 3D motion.',
      points: [
        _OnboardingFeaturePoint('16 handcrafted themes with custom borders, shadows, docks & icon shapes'),
        _OnboardingFeaturePoint('Cinema 3D perspective carousel & Editorial stacked motion deck'),
        _OnboardingFeaturePoint('Custom color swatches, typography & 120Hz animation controls'),
      ],
    ),
    _OnboardingSlide(
      number: '04',
      badge: 'DAILY STREAK, LEARNING & REWARDS',
      icon: Icons.local_fire_department_rounded,
      title: 'Learn Tech Daily, Earn Streaks & Unlock Chests',
      subtitle: 'Meet your organic 3D Tech Kadak companion — complete 2-minute lessons, quizzes & app guides daily.',
      points: [
        _OnboardingFeaturePoint('Daily Android tips, open-source app guides & cybersecurity in English/Hinglish'),
        _OnboardingFeaturePoint('Animated 3D mascot variants, permanent ranks & interactive Treasure Chests'),
        _OnboardingFeaturePoint('Firebase Streak Freeze protection & timezone-safe daily progress sync'),
      ],
    ),
    _OnboardingSlide(
      number: '05',
      badge: 'WHAT WE HAVE VS WHAT WE NEVER DO',
      icon: Icons.shield_outlined,
      title: 'Honest, Transparent & Built for Privacy',
      subtitle: 'Clear breakdown of what KadakStore OSS delivers and what you will never deal with here.',
      points: [
        _OnboardingFeaturePoint('100% Free open-source catalog & direct GitHub APK downloads'),
        _OnboardingFeaturePoint('Optional Firebase Cloud Sync for Favorites, Streaks & Reviews'),
        _OnboardingFeaturePoint('NO ads, NO hidden analytics trackers, NO paid subscriptions', included: false),
        _OnboardingFeaturePoint('NO forced login required — full Guest browsing works anytime', included: false),
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish({bool goToAuth = false}) async {
    await ref.read(settingsProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go(goToAuth ? '/auth' : '/discover');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return KadakGradientScaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/images/kadakstore_logo.png',
                          width: 32,
                          height: 32,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(Icons.bolt_rounded, color: tokens.primary),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'KadakStore OSS',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Skip Tour'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, index) {
                  final s = _slides[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: KadakSurface(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: tokens.primary.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: tokens.primary.withValues(alpha: 0.35)),
                                ),
                                child: Text(
                                  s.badge,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    color: tokens.neoBrutalist ? tokens.textPrimary : tokens.primary,
                                  ),
                                ),
                              ),
                              Text(
                                s.number,
                                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: tokens.primary.withValues(alpha: 0.45),
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: AnimatedContainer(
                              duration: tokens.motionDuration(320),
                              width: 82,
                              height: 82,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    tokens.primary.withValues(alpha: 0.26),
                                    tokens.secondary.withValues(alpha: 0.22),
                                  ],
                                ),
                                border: Border.all(color: tokens.primary.withValues(alpha: 0.55), width: 1.5),
                              ),
                              child: Icon(s.icon, size: 40, color: tokens.primary),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            s.title,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  height: 1.2,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.subtitle,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: tokens.textSecondary,
                                  height: 1.45,
                                ),
                          ),
                          const SizedBox(height: 16),
                          ...s.points.map(
                            (pt) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Container(
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: tokens.surfaceAlt,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: pt.included
                                        ? tokens.success.withValues(alpha: 0.35)
                                        : tokens.danger.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      pt.included ? Icons.check_circle_rounded : Icons.block_rounded,
                                      size: 18,
                                      color: pt.included ? tokens.success : tokens.danger,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        pt.text,
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: tokens.textPrimary,
                                              fontWeight: FontWeight.w500,
                                              height: 1.35,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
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
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                (i) => AnimatedContainer(
                  duration: tokens.motionDuration(220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _page == i ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _page == i ? tokens.primary : tokens.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Row(
                children: [
                  if (_page == _slides.length - 1) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _finish(goToAuth: true),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        child: const Text('Sign In'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () {
                        if (_page < _slides.length - 1) {
                          _pageController.nextPage(
                            duration: tokens.motionDuration(300),
                            curve: Curves.easeOutCubic,
                          );
                        } else {
                          _finish();
                        }
                      },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                      child: Text(_page < _slides.length - 1 ? 'Next Feature →' : 'Start Exploring'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
