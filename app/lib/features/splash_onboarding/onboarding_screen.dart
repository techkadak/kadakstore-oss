// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/character/character_engine.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import '../../core/widgets/anime_character_hero.dart';
import '../../core/widgets/glass_surface.dart';

/// Phase 6 onboarding — 6 screen premium andaaz (ui-ref-18), par har
/// shabd sach: asal catalog ginti, asal theme/nav ginti, koi
/// "Huge/Top Rated/Boost %" daava nahi. Rang hamesha theme tokens
/// se, isliye har theme mein alag andaaz. Sirf pehli baar dikhta hai
/// (splash onboardingCompleted dekhta hai); App Tour se dobara
/// khul sakta hai. Skip tour chhodta hai, phir permission setup
/// (agar bacha ho) aata hai — wahan Maybe Later hai.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;
  bool _finishing = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    await ref.read(settingsProvider.notifier).completeOnboarding();
    if (!mounted) return;
    final prefs = ref.read(settingsProvider);
    context.go(
      prefs.permissionSetupCompleted ? '/discover' : '/permission-setup',
    );
  }

  void _next(int total) {
    if (_page < total - 1) {
      _pageController.nextPage(
        duration: context.tokens.motionDuration(320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final catalogCount = ref.watch(
      catalogProvider.select((c) => c.catalogApps.length),
    );
    final directCount = ref.watch(
      catalogProvider.select(
        (c) => c.catalogApps.where((a) => a.downloadAvailable).length,
      ),
    );
    final slides = buildOnboardingSlides(
      catalogAppCount: catalogCount,
      directDownloadCount: directCount,
      colorThemeCount:
          PremiumColorTheme.values.where((t) => !t.isAnime).length,
      animeThemeCount:
          PremiumColorTheme.values.where((t) => t.isAnime).length,
      navDesignCount: NavDesign.values.length,
    );
    final isLast = _page == slides.length - 1;

    return KadakGradientScaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/kadakstore_logo.webp',
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Icon(Icons.bolt_rounded, color: tokens.primary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kadak Store',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: tokens.textPrimary,
                                height: 1.1,
                              ),
                        ),
                        Text(
                          'by Tech Kadak',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast)
                    OutlinedButton(
                      onPressed: _finish,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        side: BorderSide(color: tokens.border),
                        foregroundColor: tokens.textPrimary,
                      ),
                      child: const Text('Skip'),
                    ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, index) =>
                    _SlidePage(slide: slides[index]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Row(
                children: [
                  // Dots asal slide ginti ke — 6 screen, 6 dot.
                  Row(
                    children: List.generate(
                      slides.length,
                      (i) => AnimatedContainer(
                        duration: tokens.motionDuration(220),
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        width: _page == i ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _page == i ? tokens.primary : tokens.border,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: _page == i && tokens.useGlow
                              ? [
                                  BoxShadow(
                                    color: tokens.primary.withValues(
                                      alpha: 0.30,
                                    ),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: tokens.primary,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: tokens.useGlow
                                ? [
                                    BoxShadow(
                                      color: tokens.primary.withValues(
                                        alpha: 0.28,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => _next(slides.length),
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isLast ? 34 : 28,
                                  vertical: 14,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      isLast ? 'Get Started' : 'Next',
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      color: Colors.black,
                                      size: 19,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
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

class _SlidePage extends ConsumerWidget {
  final OnboardingSlideData slide;
  const _SlidePage({required this.slide});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight - 16,
              maxWidth: 560,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SlideVisual(visual: slide.visual),
                const SizedBox(height: 26),
                Text(
                  slide.titleLead,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                    height: 1.12,
                  ),
                ),
                Text(
                  slide.titleAccent,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: tokens.primary,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  slide.subtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final chip in slide.chips)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: tokens.border),
                        ),
                        child: Text(
                          chip,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Har slide ka visual — theme tokens se bana, nakli screenshot/
/// number nahi. Character wali slide par asal character art hai.
class _SlideVisual extends ConsumerWidget {
  final OnboardingVisual visual;
  const _SlideVisual({required this.visual});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    switch (visual) {
      case OnboardingVisual.welcome:
        final variant = ref.watch(characterProvider).currentVariant();
        return AnimeCharacterHero(variant: variant, size: 232);
      case OnboardingVisual.allSet:
        final variant = ref.watch(characterProvider).currentVariant();
        return Stack(
          clipBehavior: Clip.none,
          children: [
            AnimeCharacterHero(variant: variant, size: 212),
            Positioned(
              left: -6,
              bottom: 18,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.success,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: tokens.useGlow
                      ? [
                          BoxShadow(
                            color: tokens.success.withValues(alpha: 0.30),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ]
                      : null,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
          ],
        );
      case OnboardingVisual.appLibrary:
        return SizedBox(
          width: 320,
          height: 218,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 6,
                child: Transform.rotate(
                  angle: -0.10,
                  child: _appTile(
                    context,
                    Icons.sports_esports_rounded,
                    tokens.secondary,
                    104,
                  ),
                ),
              ),
              Positioned(
                right: 6,
                child: Transform.rotate(
                  angle: 0.10,
                  child: _appTile(
                    context,
                    Icons.play_arrow_rounded,
                    tokens.secondary,
                    104,
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    color: tokens.warning,
                    size: 34,
                  ),
                  const SizedBox(height: 4),
                  _appTile(context, Icons.android_rounded, tokens.primary, 132),
                ],
              ),
            ],
          ),
        );
      case OnboardingVisual.downloadInstall:
        return Container(
          width: 252,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: tokens.surface.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: tokens.primary.withValues(alpha: 0.40),
              width: 1.2,
            ),
            boxShadow: tokens.useGlow
                ? [
                    BoxShadow(
                      color: tokens.primary.withValues(alpha: 0.18),
                      blurRadius: 28,
                      offset: const Offset(0, 12),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _appTile(context, Icons.android_rounded, tokens.primary, 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Tumhari pasand ka app',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _stepRow(
                context,
                Icons.download_rounded,
                'Download',
                tokens.primary,
                filled: true,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Icon(
                  Icons.keyboard_double_arrow_down_rounded,
                  color: tokens.textSecondary,
                  size: 20,
                ),
              ),
              _stepRow(
                context,
                Icons.verified_user_rounded,
                'Verify',
                tokens.secondary,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Icon(
                  Icons.keyboard_double_arrow_down_rounded,
                  color: tokens.textSecondary,
                  size: 20,
                ),
              ),
              _stepRow(
                context,
                Icons.install_mobile_rounded,
                'Install',
                tokens.success,
                trailingCheck: true,
              ),
            ],
          ),
        );
      case OnboardingVisual.browserCleaner:
        // Phase 9 QA: 320dp par fixed 148+148 card overflow karte the.
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: _toolCard(
                context,
                icon: Icons.language_rounded,
                title: 'Miku Browser',
                lines: 'Tabs • Bookmarks\nPrivate tab',
                color: tokens.secondary,
              ),
            ),
            const SizedBox(width: 14),
            Flexible(
              child: _toolCard(
                context,
                icon: Icons.cleaning_services_rounded,
                title: 'Phone Cleaner',
                lines: 'Junk • Duplicate\nDelete preview',
                color: tokens.primary,
              ),
            ),
          ],
        );
      case OnboardingVisual.themes:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _phoneMock(context, tokens.secondary, 128, tilt: -0.06),
                const SizedBox(width: 10),
                _phoneMock(context, tokens.primary, 168),
                const SizedBox(width: 10),
                _phoneMock(context, tokens.secondary, 128, tilt: 0.06),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.surface.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: tokens.border),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.palette_rounded,
                      size: 18,
                      color: tokens.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    // First-launch theme picker: rang dabao, theme
                    // turant laagu (naye install par hi onboarding
                    // aata hai, purane users par zabardasti nahi).
                    for (final theme in PremiumColorTheme.values)
                      Semantics(
                        button: true,
                        label: '${theme.label} theme chuno',
                        child: GestureDetector(
                          onTap: () => ref
                              .read(settingsProvider.notifier)
                              .updateThemeTransform(
                                (c) => c.applyUiTheme(theme),
                              ),
                          child: Container(
                            width: 26,
                            height: 26,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: paletteForPremiumTheme(theme).primary,
                              border: Border.all(
                                color:
                                    tokens.premiumColorTheme == theme
                                        ? tokens.textPrimary
                                        : tokens.border,
                                width: tokens.premiumColorTheme == theme
                                    ? 2.6
                                    : 1.2,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
    }
  }

  Widget _appTile(
    BuildContext context,
    IconData icon,
    Color color,
    double size,
  ) {
    final tokens = context.tokens;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.30),
            tokens.surface.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1.2),
        boxShadow: tokens.useGlow
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.20),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Icon(icon, size: size * 0.52, color: color),
    );
  }

  Widget _stepRow(
    BuildContext context,
    IconData icon,
    String label,
    Color color, {
    bool filled = false,
    bool trailingCheck = false,
  }) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: filled
            ? tokens.primary
            : tokens.surfaceAlt.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: filled ? Colors.transparent : tokens.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: filled ? Colors.black : color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: filled ? Colors.black : tokens.textPrimary,
              ),
            ),
          ),
          if (trailingCheck)
            Icon(Icons.check_circle_rounded, size: 20, color: tokens.success),
        ],
      ),
    );
  }

  Widget _toolCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String lines,
    required Color color,
  }) {
    final tokens = context.tokens;
    return Container(
      constraints: const BoxConstraints(maxWidth: 148),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.26),
            tokens.surface.withValues(alpha: 0.90),
          ],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: color.withValues(alpha: 0.40), width: 1.2),
        boxShadow: tokens.useGlow
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: color),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            lines,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _phoneMock(
    BuildContext context,
    Color color,
    double height, {
    double tilt = 0,
  }) {
    final tokens = context.tokens;
    return Transform.rotate(
      angle: tilt,
      child: Container(
        width: height * 0.52,
        height: height,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: tokens.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: color.withValues(alpha: 0.45), width: 1.2),
          boxShadow: tokens.useGlow
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.18),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 16,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < 3; i++) ...[
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 7),
            ],
          ],
        ),
      ),
    );
  }
}
