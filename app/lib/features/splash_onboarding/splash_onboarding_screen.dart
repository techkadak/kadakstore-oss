import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/glass_surface.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
    _boot();
  }

  Future<void> _boot() async {
    await ref.read(settingsProvider.notifier).init();
    await Future.wait([
      ref.read(downloadManagerProvider.notifier).init(),
      ref.read(authProvider.notifier).init(),
      Future<void>.delayed(const Duration(milliseconds: 1100)),
    ]);
    unawaitedBoot();
  }

  void unawaitedBoot() {
    ref.read(catalogProvider.notifier).init();
    if (ref.read(settingsProvider).autoCheckSelfUpdates) {
      ref.read(selfUpdaterProvider.notifier).initAndCheck();
    }
    if (!mounted) return;
    final done = ref.read(settingsProvider).onboardingCompleted;
    context.go(done ? '/discover' : '/onboarding');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return KadakGradientScaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) {
                final angle = tokens.animationIntensity.scale == 0 ? 0.0 : _ctrl.value * 2 * math.pi;
                return SizedBox(
                  width: 132,
                  height: 132,
                  child: CustomPaint(
                    painter: _OrbitalEmblemPainter(
                      angle: angle,
                      primary: tokens.primary,
                      secondary: tokens.secondary,
                      accent: tokens.accent,
                    ),
                    child: Center(
                      child: Icon(
                        Icons.bolt_rounded,
                        size: 48,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              'KADAKSTORE OSS',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.2,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Open-Source Android Universe • Powered by GitHub',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrbitalEmblemPainter extends CustomPainter {
  final double angle;
  final Color primary;
  final Color secondary;
  final Color accent;

  _OrbitalEmblemPainter({
    required this.angle,
    required this.primary,
    required this.secondary,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * 0.42;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..color = primary.withValues(alpha: 0.22);
    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: angle,
        endAngle: angle + math.pi * 1.4,
        colors: [primary, secondary, accent],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      angle,
      math.pi * 1.25,
      false,
      arcPaint,
    );

    final dotOffset = Offset(
      center.dx + radius * math.cos(angle),
      center.dy + radius * math.sin(angle),
    );
    canvas.drawCircle(dotOffset, 5.5, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _OrbitalEmblemPainter oldDelegate) => oldDelegate.angle != angle;
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;

  static const _slides = [
    (
      icon: Icons.radar_rounded,
      title: 'Daily GitHub Radar',
      subtitle: 'Discover 10–15 fresh, trending, and recently updated open-source Android apps straight from real GitHub repositories every day.',
    ),
    (
      icon: Icons.verified_user_rounded,
      title: 'SHA-256 Verified & Safe',
      subtitle: 'Every APK download inspects signing certificates, declared Android permissions, and upstream SHA-256 checksums before installation.',
    ),
    (
      icon: Icons.palette_rounded,
      title: '12-Theme Studio',
      subtitle: 'Switch seamlessly between Liquid Glass, AMOLED, Nothing OS, Cyberpunk, Material You, and customize radii, icons, motion & fonts.',
    ),
    (
      icon: Icons.cloud_sync_rounded,
      title: 'Browse Free or Cloud Sync',
      subtitle: 'No forced login. Browse & download freely as a guest, or sign in via Email / GitHub OAuth to sync favorites, collections & reviews.',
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'KadakStore OSS',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  TextButton(
                    onPressed: _finish,
                    child: const Text('Skip'),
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
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: KadakSurface(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: tokens.motionDuration(320),
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [
                                  tokens.primary.withValues(alpha: 0.28),
                                  tokens.secondary.withValues(alpha: 0.24),
                                ],
                              ),
                              border: Border.all(color: tokens.primary.withValues(alpha: 0.5)),
                            ),
                            child: Icon(s.icon, size: 52, color: tokens.primary),
                          ),
                          const SizedBox(height: 32),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            s.subtitle,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: tokens.textSecondary,
                                  height: 1.5,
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
              padding: const EdgeInsets.all(24),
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
                      child: Text(_page < _slides.length - 1 ? 'Continue' : 'Explore Apps'),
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
