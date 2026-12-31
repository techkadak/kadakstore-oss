import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../animations/kadak_motion_tokens.dart';
import '../effects/fx_widgets.dart';
import '../effects/particle_field.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';
import '../theme/theme_models.dart';
import '../ui_themes/anime_video_background.dart';
import '../ui_themes/theme_components.dart';
import '../winter/frozen_surface.dart';
import 'kadak_animation_styles.dart';

class KadakGradientScaffold extends StatefulWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool extendBody;

  /// Phase 4 side drawer (sirf main shell deta hai).
  final Widget? drawer;

  /// Andar wale Scaffold ki key (drawer kholne ke liye).
  final GlobalKey<ScaffoldState>? scaffoldKey;

  /// Phase 7 Aurora Flow: ye screen home surface hai ya nahi —
  /// effect-area Home+Nav ho toh leher sirf home par dikhegi.
  final bool auroraHomeSurface;

  const KadakGradientScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.extendBody = true,
    this.drawer,
    this.scaffoldKey,
    this.auroraHomeSurface = false,
  });

  @override
  State<KadakGradientScaffold> createState() => _KadakGradientScaffoldState();
}

class _KadakGradientScaffoldState extends State<KadakGradientScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientCtrl;

  @override
  void initState() {
    super.initState();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tokens = context.tokens;
    final performance = KadakPerformance.of(context);
    final shouldAnimate =
        performance.animateAmbient &&
        !KadakMotion.isReducedMotion(context) &&
        tokens.canvasEffect != CanvasEffectStyle.cleanMatte;
    if (shouldAnimate) {
      if (!_ambientCtrl.isAnimating) {
        _ambientCtrl.repeat(reverse: true);
      }
    } else {
      if (_ambientCtrl.isAnimating) {
        _ambientCtrl.stop();
      }
      // Park at a pleasant static position when the layer is shown
      // without animation (Balanced performance mode / reduced motion).
      if (_ambientCtrl.value == 0) {
        _ambientCtrl.value = 0.35;
      }
    }
  }

  @override
  void dispose() {
    _ambientCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final perfMode = KadakPerformance.of(context).resolvedMode;
    final winterScene =
        tokens.isWinter && perfMode != KadakPerformanceMode.maximumPerformance;
    // Winter mein scene hi background hai — ambient orbs/aurora band
    // (double effect nahi), ParticleField bhi band (do snowfall kabhi
    // ek saath nahi; asal snowfall WinterOverlay chalata hai).
    // v3.18.0: sajawati layer (particles/aurora/orbs) sirf un
    // themes par jinki pehchan hai — Paper/Clay/Cupertino/Play/
    // Soft Cloud saaf rehte hain, warna sab ek jaise lagte the.
    final ambientTheme = switch (tokens.premiumColorTheme) {
      PremiumColorTheme.liquidGlass ||
      PremiumColorTheme.neonArena ||
      PremiumColorTheme.auroraPop => true,
      _ => false,
    };
    final showAmbient =
        ambientTheme &&
        KadakPerformance.of(context).showAmbientLayer &&
        tokens.canvasEffect != CanvasEffectStyle.cleanMatte &&
        !tokens.isWinter;

    return Scaffold(
      key: widget.scaffoldKey,
      extendBody: widget.extendBody,
      appBar: widget.appBar,
      bottomNavigationBar: widget.bottomNavigationBar,
      floatingActionButton: widget.floatingActionButton,
      drawer: widget.drawer,
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedContainer(
              duration: tokens.motionDuration(380),
              decoration: BoxDecoration(
                gradient: switch (tokens.premiumColorTheme) {
                  // Anime video theme: background transparent,
                  // peeche chalti video hi background hai.
                  _ when tokens.premiumColorTheme.isAnime =>
                    const LinearGradient(
                      colors: [Colors.transparent, Colors.transparent],
                    ),
                  // Liquid Glass/Aurora: mesh gradient hi pehchan hai
                  // (v3.17 mein ye background kahin lagta hi nahi tha).
                  PremiumColorTheme.liquidGlass ||
                  PremiumColorTheme.auroraPop => LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.bgTop,
                      tokens.premiumColorTheme.gradientColors[1]
                          .withValues(alpha: 0.55),
                      tokens.bgBottom,
                    ],
                  ),
                  _ => tokens.backgroundGradient,
                },
              ),
            ),
          ),
          if (tokens.premiumColorTheme == PremiumColorTheme.paperCraft)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: PaperTexturePainter(tokens.border),
                ),
              ),
            ),
          if (tokens.premiumColorTheme == PremiumColorTheme.claymorphism)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: ClayBlobPainter(
                    tokens.primary,
                    tokens.secondary,
                    tokens.accent,
                  ),
                ),
              ),
            ),
          if (winterScene) Positioned.fill(child: _WinterSceneLayer(tokens)),
          // Snow/Sakura/Stars particle layer (Settings se).
          if (!tokens.isWinter && ambientTheme)
            Positioned.fill(
              child: ParticleField(
                effect: KadakEffectsScope.of(context).particleEffect,
              ),
            ),
          if (tokens.dotMatrix ||
              tokens.canvasEffect == CanvasEffectStyle.cyberGrid)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _DotMatrixPainter(
                      color: tokens.textSecondary.withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
            ),
          if (showAmbient)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _ambientCtrl,
                    builder: (context, _) {
                      final t = _ambientCtrl.value;
                      final dx = math.sin(t * math.pi * 2) * 24;
                      final dy = math.cos(t * math.pi * 2) * 18;
                      return Stack(
                        children: [
                          // Live wallpaper layer: drifting particles + waves
                          // in theme colours. One RepaintBoundary painter for
                          // the whole screen — cheap, no per-card cost.
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _LiveBackgroundPainter(
                                t: t,
                                primary: tokens.primary,
                                secondary: tokens.secondary,
                                style: tokens.canvasEffect,
                              ),
                            ),
                          ),
                          if (tokens.canvasEffect ==
                              CanvasEffectStyle.auroraMesh)
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: RadialGradient(
                                    center: Alignment(
                                      -0.75 + t * 0.25,
                                      -0.55 + math.sin(t * math.pi) * 0.15,
                                    ),
                                    radius: 0.98,
                                    colors: [
                                      tokens.secondary.withValues(alpha: 0.08),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            top: -90 + dy,
                            right: -70 + dx,
                            child: Container(
                              width: 260,
                              height: 260,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    tokens.primary.withValues(alpha: 0.06),
                                    tokens.primary.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -110 - dy,
                            left: -80 - dx,
                            child: Container(
                              width: 280,
                              height: 280,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    tokens.secondary.withValues(alpha: 0.09),
                                    tokens.secondary.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          // Phase 7 Aurora Flow: background neon leher, sirf is
          // dikhti screen par (ek hi scaffold layer), performance
          // mode + style toggle + effect area ke gate ke saath.
          if (showAmbient)
            Positioned.fill(
              child: AuroraFlow(isHomeSurface: widget.auroraHomeSurface),
            ),
          Positioned.fill(child: widget.body),
        ],
      ),
    );
  }
}

/// Themed surface/card.
///
/// Phase A performance change: repeated cards no longer pay for a
/// per-card BackdropFilter (97 usages were the top lag source). The
/// glass appearance is now a translucent gradient + border + shadow,
/// which reads the same over the app gradient. Genuine backdrop blur is
/// opt-in via [blur] for important floating surfaces (nav, sheets,
/// dialogs) and is still gated by the user's performance mode.
class KadakSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final VoidCallback? onTap;
  final Color? borderColor;

  /// Opt into a real BackdropFilter blur behind this surface.
  /// Only for important floating surfaces — never for list cards.
  /// Ignored when the performance mode disallows blur.
  final bool blur;

  /// Frozen Winter layer (texture+cracks+fern+icicles). Null = auto
  /// (winter theme active + card appearance brutalist na ho + nested
  /// surface na ho). True = zabardasti (preview), false = kabhi nahi.
  final bool? frozen;

  /// Frozen pattern ka seed (app id hash) — har card thoda alag,
  /// scroll par stable.
  final int frozenSeed;

  /// Preview ke liye variant override; null = tokens ka variant.
  final WinterVariant? frozenVariant;

  /// Requested blur sigma when [blur] is true (defaults to the theme's
  /// glassBlurSigma, capped by the performance profile).
  final double? blurSigma;

  const KadakSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius,
    this.onTap,
    this.borderColor,
    this.blur = false,
    this.blurSigma,
    this.frozen,
    this.frozenSeed = 0,
    this.frozenVariant,
  });

  @override
  Widget build(BuildContext context) {
    // Anime theme: card ka transparent tint chalti video ke
    // rang ke saath badalta hai (ambient combination lights).
    if (context.tokens.premiumColorTheme.isAnime) {
      return ValueListenableBuilder<Color>(
        valueListenable: AnimeAmbient.color,
        builder: (context, ambient, _) => _buildSurface(context, ambient),
      );
    }
    return _buildSurface(context, null);
  }

  Widget _buildSurface(BuildContext context, Color? ambient) {
    final tokens = context.tokens;
    final radius = borderRadius ?? tokens.cardRadius;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    BoxDecoration decoration;
    switch (tokens.cardAppearance) {
      case CardAppearance.glass:
        decoration = BoxDecoration(
          gradient: tokens.neoBrutalist
              ? null
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  // Preserve the theme's own translucency (glass presets
                  // ship alpha surfaces), nudged slightly more opaque
                  // since there is no backdrop blur behind cards now.
                  colors: [
                    tokens.surface.withValues(
                      alpha: (tokens.surface.a + 0.06).clamp(0.0, 1.0),
                    ),
                    tokens.surfaceAlt.withValues(
                      alpha: (tokens.surfaceAlt.a + 0.02).clamp(0.0, 1.0),
                    ),
                  ],
                ),
          color: tokens.neoBrutalist ? tokens.surface : null,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: borderColor ?? tokens.border,
            width: tokens.borderThickness,
          ),
          // Neutral soft shadow — rang wala glow har card par nahi,
          // sirf selected/main-action/promo par (spec 2026-12-22).
          boxShadow: tokens.shadowDepth > 0
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: 0.18 * tokens.shadowDepth.clamp(0.0, 1.5),
                    ),
                    blurRadius: 14 * tokens.shadowDepth,
                    offset: Offset(0, 5 * tokens.shadowDepth),
                  ),
                ]
              : null,
        );
        break;
      case CardAppearance.elevated:
        decoration = BoxDecoration(
          color: tokens.surfaceAlt,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: tokens.shadowDepth > 0
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 16 * tokens.shadowDepth,
                    offset: Offset(0, 6 * tokens.shadowDepth),
                  ),
                ]
              : null,
        );
        break;
      case CardAppearance.outlined:
        decoration = BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: borderColor ?? tokens.border,
            width: tokens.borderThickness,
          ),
        );
        break;
      case CardAppearance.minimal:
        decoration = BoxDecoration(
          color: tokens.surfaceAlt.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(radius),
        );
        break;
      case CardAppearance.brutalist:
        final stroke = tokens.borderThickness < 1.8
            ? 2.0
            : tokens.borderThickness;
        final off = 4.0 * tokens.shadowDepth;
        decoration = BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: borderColor ?? tokens.border,
            width: stroke,
          ),
          boxShadow: tokens.shadowDepth > 0
              ? [
                  BoxShadow(
                    color: borderColor ?? tokens.border,
                    blurRadius: 0,
                    offset: Offset(off, off),
                  ),
                ]
              : null,
        );
        break;
    }

    // v3.17.0: 6 UI themes ka surface andaaz. Brutalist pasand
    // user ki apni hai, woh bani rehti hai; baaki par theme jeet-ta hai.
    if (tokens.cardAppearance != CardAppearance.brutalist && !tokens.neoBrutalist) {
      decoration = switch (tokens.premiumColorTheme) {
        PremiumColorTheme.liquidGlass => BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.surface.withValues(alpha: 0.52),
                tokens.surfaceAlt.withValues(alpha: 0.38),
              ],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.35),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
        PremiumColorTheme.cupertinoStore => BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor ?? tokens.border, width: 0.7),
          ),
        PremiumColorTheme.playMaterial => BoxDecoration(
            color: tokens.surfaceAlt,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? tokens.border.withValues(alpha: 0.45),
              width: 0.8,
            ),
          ),
        PremiumColorTheme.neonArena => BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? tokens.primary.withValues(alpha: 0.28),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.primary.withValues(alpha: 0.16),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
        PremiumColorTheme.auroraPop => BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.surface,
                tokens.primary.withValues(alpha: 0.10),
                tokens.secondary.withValues(alpha: 0.10),
              ],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? tokens.primary.withValues(alpha: 0.22),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.primary.withValues(alpha: 0.14),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
        PremiumColorTheme.softCloud => BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.72),
                blurRadius: 14,
                offset: const Offset(-6, -6),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 16,
                offset: const Offset(7, 7),
              ),
            ],
          ),
        // Paper Craft: kagaz ka tukda — cream, halki parchaai;
        // dashed stitch + tape overlay neeche lagta hai.
        PremiumColorTheme.paperCraft => BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? tokens.border,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 6,
                offset: const Offset(2, 3),
              ),
            ],
          ),
        // Claymorphism: puffy — upar roshni wala gradient, safed
        // kinara, neeche naram rang-birangi parchaai.
        PremiumColorTheme.claymorphism => BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(tokens.surface, Colors.white, 0.55)!,
                tokens.surface,
                Color.lerp(tokens.surface, tokens.primary, 0.14)!,
              ],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 1.6,
            ),
            boxShadow: [
              BoxShadow(
                color: tokens.primary.withValues(alpha: 0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.85),
                blurRadius: 10,
                offset: const Offset(-4, -4),
              ),
            ],
          ),
        // Anime video theme: transparent ambient card — peeche
        // chalti video dikhti hai, tint video ke rang se badalta
        // hai, kinare par ambient glow.
        _ => BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                (ambient ?? tokens.primary).withValues(alpha: 0.30),
                tokens.surface.withValues(alpha: 0.55),
                (ambient ?? tokens.secondary).withValues(alpha: 0.18),
              ],
            ),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ??
                  (ambient ?? tokens.primary).withValues(alpha: 0.55),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: (ambient ?? tokens.primary).withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
      };
    }

    // Card FX style (Settings): accent roshni card par, shadow wahi.
    // v3.18.0 BUG FIX: pehle ye har theme ki card decoration ko
    // frosted-glass se badal deta tha (default on) — isliye theme
    // badalne par cards wahi ke wahi lagte the. Ab glass FX sirf
    // Liquid Glass theme par, baaki theme ki apni pehchan jeetti hai.
    final fxConfig = KadakEffectsScope.of(context);
    if (tokens.premiumColorTheme == PremiumColorTheme.liquidGlass &&
        fxConfig.liquidGlass &&
        fxConfig.cardFxStyle != CardFxStyle.plain &&
        tokens.cardAppearance != CardAppearance.brutalist &&
        !tokens.neoBrutalist) {
      decoration = cardFxDecoration(
        context,
        borderRadius: radius,
      ).copyWith(boxShadow: decoration.boxShadow);
    }

    // Frozen Winter (v3.11.0): texture/cracks child ke NEECHE,
    // icicles neeche latakti hain. Maximum Performance par band.
    final perfMode = KadakPerformance.of(context).resolvedMode;
    final frozenVariant = this.frozenVariant ?? tokens.winterVariant;
    final frozenActive =
        (frozen ??
            (tokens.isWinter &&
                tokens.cardAppearance != CardAppearance.brutalist &&
                !tokens.neoBrutalist &&
                FrozenDepth.of(context) == 0)) &&
        perfMode != KadakPerformanceMode.maximumPerformance;
    if (frozenActive && frozenVariant == WinterVariant.iceBlock) {
      // Ice Block ka chamakta kinara: halki ice glow shadow.
      decoration = decoration.copyWith(
        boxShadow: [
          ...?decoration.boxShadow,
          BoxShadow(
            color: const Color(0xFF5ED6FF).withValues(alpha: 0.28),
            blurRadius: 18,
            spreadRadius: -2,
          ),
        ],
      );
    }

    Widget inner = Material(type: MaterialType.transparency, child: child);
    if (frozenActive) {
      // Andar wali surface double-frost na kare.
      inner = FrozenDepth(depth: FrozenDepth.of(context) + 1, child: inner);
    }
    if (padding != null) inner = Padding(padding: padding!, child: inner);
    Widget content = AnimatedContainer(
      duration: ambient != null
          ? const Duration(milliseconds: 1400)
          : Duration.zero,
      curve: Curves.easeInOut,
      decoration: decoration,
      child: frozenActive
          ? Stack(
              children: [
                Positioned.fill(
                  child: FrozenOverlay(
                    variant: frozenVariant,
                    seed: frozenSeed,
                    radius: radius,
                    reducedDetail: perfMode == KadakPerformanceMode.balanced,
                    maskColor: tokens.bgBottom,
                  ),
                ),
                inner,
              ],
            )
          : inner,
    );
    if (frozenActive && frozenVariant.spec.icicleMax > 0) {
      final icicleH = frozenVariant.spec.icicleLenMax;
      content = Stack(
        clipBehavior: Clip.none,
        children: [
          content,
          Positioned(
            left: radius * 0.7,
            right: radius * 0.7,
            bottom: -(icicleH - 2),
            height: icicleH,
            child: IcicleStrip(
              variant: frozenVariant,
              seed: frozenSeed,
              height: icicleH,
            ),
          ),
        ],
      );
    }

    // Liquid-glass finish: specular top sheen + refractive edge glow
    // painted as a cheap overlay (no per-card BackdropFilter, so the
    // v2.5 performance win stays). Skipped in Maximum Performance.
    final liquidGlass =
        tokens.premiumColorTheme == PremiumColorTheme.liquidGlass &&
        tokens.cardAppearance != CardAppearance.brutalist &&
        !tokens.neoBrutalist &&
        KadakPerformance.of(context).resolvedMode !=
            KadakPerformanceMode.maximumPerformance;
    if (liquidGlass) {
      // Clip.none zaroori hai: default hardEdge frozen card ki
      // neeche latakti icicles ko kaat deta tha (CODEX QA v3.11.0).
      // Overlay painter khud rrect clip karta hai, isliye safe hai.
      content = Stack(
        clipBehavior: Clip.none,
        children: [
          content,
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _LiquidGlassPainter(
                    radius: radius,
                    primary: tokens.primary,
                    secondary: tokens.secondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Paper Craft overlay: dashed stitch kinara + upar tape ka
    // tukda — card kagaz par chipka hua lage.
    if (tokens.premiumColorTheme == PremiumColorTheme.paperCraft &&
        tokens.cardAppearance != CardAppearance.brutalist) {
      content = Stack(
        clipBehavior: Clip.none,
        children: [
          content,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: DashedBorderPainter(
                  color: tokens.primary.withValues(alpha: 0.55),
                  radius: radius,
                ),
              ),
            ),
          ),
          Positioned(
            top: -6,
            left: 26,
            child: Transform.rotate(
              angle: -0.05,
              child: Container(
                width: 46,
                height: 13,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8D28A).withValues(alpha: 0.80),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (tokens.folderTabs &&
        tokens.cardAppearance == CardAppearance.brutalist) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(left: 14),
            width: 56,
            height: 9,
            decoration: BoxDecoration(
              color: tokens.primary,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(6),
              ),
              border: Border(
                top: BorderSide(color: borderColor ?? tokens.border, width: 2),
                left: BorderSide(color: borderColor ?? tokens.border, width: 2),
                right: BorderSide(
                  color: borderColor ?? tokens.border,
                  width: 2,
                ),
              ),
            ),
          ),
          content,
        ],
      );
    }

    // Anime ambient card par halka asal blur (performance gate
    // ke andar) — video card ke peeche dhundli dikhti hai.
    if (blur || ambient != null) {
      final sigma = KadakPerformance.of(
        context,
      ).blurSigmaFor(blurSigma ?? (ambient != null ? 6 : tokens.glassBlurSigma));
      if (sigma > 0.5) {
        content = ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: content,
          ),
        );
      }
    }

    if (onTap != null) {
      content = Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(customBorder: shape, onTap: onTap, child: content),
      );
    }

    return Container(margin: margin, child: content);
  }
}

class _DotMatrixPainter extends CustomPainter {
  final Color color;
  const _DotMatrixPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 22.0;
    for (double y = 12; y < size.height; y += step) {
      for (double x = 12; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.25, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Paints the liquid-glass optical finish: a soft specular highlight
/// along the top edge, a faint chromatic rim (primary on one side,
/// secondary on the other) and a gentle inner glow at the bottom.
/// Pure gradient strokes — no blur passes.
class _LiquidGlassPainter extends CustomPainter {
  final double radius;
  final Color primary;
  final Color secondary;

  const _LiquidGlassPainter({
    required this.radius,
    required this.primary,
    required this.secondary,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.save();
    canvas.clipRRect(rrect);

    // Specular sheen sweeping from the top-left.
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.center,
        colors: [
          Colors.white.withValues(alpha: 0.06),
          Colors.white.withValues(alpha: 0.02),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, sheen);

    // Bottom inner glow tinted by the theme.
    final glow = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.center,
        colors: [primary.withValues(alpha: 0.03), Colors.transparent],
      ).createShader(rect);
    canvas.drawRect(rect, glow);
    canvas.restore();

    // Chromatic rim: primary light on the top-left edge, secondary
    // refraction on the bottom-right edge.
    final rimTop = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.16),
          primary.withValues(alpha: 0.10),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.7],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.6), rimTop);
    final rimBottom = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = LinearGradient(
        begin: Alignment.bottomRight,
        end: Alignment.topLeft,
        colors: [secondary.withValues(alpha: 0.12), Colors.transparent],
        stops: const [0.0, 0.55],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.6), rimBottom);

    // (Rainbow sweep rim hata diya — har card par neon border spec ke
    // khilaf tha; border tokens.border se aata hai.)
  }

  @override
  bool shouldRepaint(covariant _LiquidGlassPainter oldDelegate) =>
      oldDelegate.radius != radius ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary;
}

/// Live-wallpaper background: slow drifting glow particles and layered
/// waves in the active theme's colours. Deterministic positions (no
/// per-frame random), single painter, RepaintBoundary-isolated by caller.
/// Static when the ambient controller is parked (Balanced / reduced
/// motion); hidden entirely in Maximum Performance / cleanMatte.
class _LiveBackgroundPainter extends CustomPainter {
  final double t; // 0..1 ambient phase
  final Color primary;
  final Color secondary;
  final CanvasEffectStyle style;

  const _LiveBackgroundPainter({
    required this.t,
    required this.primary,
    required this.secondary,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // Teen-rang particles nahi: secondary mukhya, primary kabhi-kabhi.
    final colors = [secondary, secondary, primary];
    final phase = t * math.pi * 2;

    // Particles: 26 soft dots drifting upward/sideways, twinkling alpha.
    final dot = Paint();
    for (var i = 0; i < 26; i++) {
      final seedX = ((i * 73) % 100) / 100.0;
      final seedY = ((i * 37 + 13) % 100) / 100.0;
      final speed = 0.5 + (i % 5) * 0.22;
      final x = (seedX + math.sin(phase * speed + i) * 0.018) * size.width;
      var y = (seedY - (t * 0.06 * speed)) % 1.0;
      if (y < 0) y += 1.0;
      final twinkle = 0.05 + 0.06 * (0.5 + 0.5 * math.sin(phase * 2 + i * 1.7));
      dot.color = colors[i % 3].withValues(alpha: twinkle);
      final r = 1.4 + (i % 4) * 1.1;
      canvas.drawCircle(Offset(x, y * size.height), r, dot);
      // Halo
      dot.color = colors[i % 3].withValues(alpha: twinkle * 0.35);
      canvas.drawCircle(Offset(x, y * size.height), r * 2.6, dot);
    }

    // Waves: 3 layered sine ribbons near the bottom, theme-tinted.
    for (var layer = 0; layer < 3; layer++) {
      final path = Path();
      final baseY = size.height * (0.82 + layer * 0.055);
      final amp = 16.0 + layer * 9;
      path.moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 14) {
        final y =
            baseY +
            math.sin(
                  (x / size.width) * math.pi * (2 + layer) +
                      phase * (1 + layer * 0.4),
                ) *
                amp;
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.close();
      final paint = Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colors[layer % 3].withValues(alpha: 0.05 - layer * 0.01),
                colors[layer % 3].withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromLTWH(
                0,
                baseY - amp,
                size.width,
                size.height - baseY + amp,
              ),
            );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LiveBackgroundPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.style != style;
}

/// Frozen Winter background scene (v3.11.0): aurora + pine wali
/// generated art gradient ke upar, neeche ki taraf fade taaki
/// content padhne mein dikkat na ho. Asset fail -> sirf gradient.
class _WinterSceneLayer extends StatelessWidget {
  final KadakDesignTokens tokens;
  const _WinterSceneLayer(this.tokens);

  @override
  Widget build(BuildContext context) {
    final spec = tokens.winterVariant.spec;
    // RepaintBoundary: scene static hai, scroll par dobara paint na
    // ho. Alpha Image color se (Opacity = full-screen saveLayer).
    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Scene thoda zoom + upar: aurora header ke peeche dikhe,
            // cardon ke peeche hara bleed kam ho.
            Transform.scale(
              scale: 1.35,
              alignment: Alignment.topCenter,
              child: Image.asset(
                WinterAssets.winterBg,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                cacheWidth: 720,
                filterQuality: FilterQuality.low,
                color: Colors.white.withValues(alpha: spec.bgSceneAlpha),
                colorBlendMode: BlendMode.modulate,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            // Upar halka, neeche gehra fade (readability).
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    tokens.bgTop.withValues(alpha: 0.12),
                    tokens.bgBottom.withValues(alpha: 0.62),
                    tokens.bgBottom.withValues(alpha: 0.90),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
            // Soft Frost / Ice Block: cozy garam cabin glow.
            if (spec.warmGlowAlpha > 0)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.65, 0.55),
                    radius: 0.85,
                    colors: [
                      const Color(
                        0xFFFFB35C,
                      ).withValues(alpha: spec.warmGlowAlpha),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            // Snowstorm: kinaron par frost vignette.
            if (spec.frostVignette)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 1.05,
                    colors: [
                      Colors.transparent,
                      const Color(0xFFDFF6FF).withValues(alpha: 0.13),
                    ],
                    stops: const [0.62, 1.0],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
