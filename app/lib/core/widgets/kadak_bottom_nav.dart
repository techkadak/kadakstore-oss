import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:oc_liquid_glass/oc_liquid_glass.dart';
import '../effects/liquid_glass.dart';
import '../responsive/kadak_breakpoints.dart';
import '../responsive/kadak_performance_mode.dart';
import '../responsive/kadak_responsive_tokens.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';
import '../theme/theme_models.dart';
import '../winter/frozen_surface.dart';
import '../winter/winter_snow.dart';

class KadakNavDestination {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const KadakNavDestination({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  });
}

/// Bottom navigation — v3.9.0 ke 8 liquid-glass bouncing design +
/// v3.11.0 ke 3 Frozen Winter design (Frozen Pill / Ice Raised /
/// Soft Dock).
///
/// Pakke niyam:
/// - Liquid-glass design mein saare icon bar ke ANDAR, koi ubhra tab
///   nahi. Ekmatra exception Ice Raised ka beech wala frozen gola
///   hai (Rohit ka reference) — sirf usi design mein.
/// - Indicator spring bounce (easeOutBack) se slide karta hai,
///   chuna icon elastic bounce karta hai.
/// - Text Expanding Pill aur winter design mein (showNavLabels on
///   ho tab); baaki icon-only (semantics label hamesha rehta hai).
/// - Tap target poora slot (>=44dp), badge bar ke andar.
/// - Winter design par tap: bar halka shake, snow-cap se barf poof
///   karke girti hai, icicles wobble, icon neon-lime bounce
///   (Rohit approved preview frame par based).
class KadakBottomNav extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<KadakNavDestination> destinations;
  final bool enableHaptics;
  final bool menuOpen;
  final VoidCallback? onMenuToggle;

  /// Settings preview / tests ke liye design override; null = tokens.
  final NavDesign? designOverride;

  /// 0 = poora khula, 1 = scroll par sikuda hua (sirf iOS 26
  /// Liquid Glass design auto-adjust karta hai; baaki design par
  /// koi asar nahi).
  final double scrollShrink;

  const KadakBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.destinations,
    this.enableHaptics = true,
    this.menuOpen = false,
    this.onMenuToggle,
    this.designOverride,
    this.scrollShrink = 0,
  });

  @override
  State<KadakBottomNav> createState() => _KadakBottomNavState();
}

class _KadakBottomNavState extends State<KadakBottomNav>
    with TickerProviderStateMixin {
  int? _dragPreview;

  // Winter tap animation: shake (450ms) + snow poof (950ms).
  late final AnimationController _shake;
  late final AnimationController _poof;
  double _poofOriginX = 0.5;
  int _poofBurst = 0;

  int get _count => widget.destinations.length;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _poof = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void dispose() {
    _shake.dispose();
    _poof.dispose();
    super.dispose();
  }

  /// Winter design par tap: shake + barf poof. Reduced-motion ya
  /// Maximum Performance par kuch nahi (icon bounce bhi band rehta
  /// hai reduced-motion par, pehle jaisa).
  void _winterTapFx(int index, double barWidth) {
    final tokens = context.tokens;
    final design = widget.designOverride ?? tokens.navDesign;
    if (!design.isWinter || _count == 0) return;
    if (MediaQuery.disableAnimationsOf(context)) return;
    if (KadakPerformance.of(context).resolvedMode ==
        KadakPerformanceMode.maximumPerformance) {
      return;
    }
    setState(() {
      _poofOriginX = (index + 0.5) / _count;
      _poofBurst++;
    });
    _shake.forward(from: 0);
    _poof.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final design = widget.designOverride ?? tokens.navDesign;
    final current = _count == 0 ? 0 : widget.currentIndex.clamp(0, _count - 1);
    final preview = _dragPreview ?? current;
    final spec = _NavSpec.of(design, tokens);
    final winterDesign = design.isWinter;
    final variant = tokens.isWinter
        ? tokens.winterVariant
        : WinterVariant.heavyFrost;
    final perfMode = KadakPerformance.of(context).resolvedMode;
    final maxPerf = perfMode == KadakPerformanceMode.maximumPerformance;
    final showLabels = spec.showLabels && tokens.showNavLabels;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        // iOS 26 Liquid Glass auto-adjust: scroll par bar sikudta
        // hai (kinaron se andar + neeche se upar), rukne par wapas
        // phailta hai — koi manual setting nahi.
        final isIosGlass = design == NavDesign.iosLiquidGlass;
        final shrink = isIosGlass ? widget.scrollShrink.clamp(0.0, 1.0) : 0.0;
        final sidePadding =
            KadakNavMetrics.bottomNavSidePaddingFor(width) + 20 * shrink;
        final bottomMargin =
            KadakNavMetrics.bottomNavMarginFor(width) + 4 * shrink;
        final menuSize = KadakNavMetrics.menuButtonSizeFor(width);
        final menuGap = KadakNavMetrics.menuButtonGapFor(width);
        // Winter design label ke saath thoda uncha (78/72), warna
        // purani unchai hi (72/66) — layout achanak nahi badalta.
        // Snow-cap / raised gola upar overflow karta hai — jagah
        // reserve karo taaki content dhake nahi. Hisaab metrics mein
        // hai taaki KadakInsets content padding se mel khaye.
        final chrome = KadakNavMetrics.bottomNavChromeFor(
          width,
          design: design,
          showLabels: showLabels,
        );
        final barHeight = isIosGlass
            ? (width < 380 ? 66.0 : 72.0) - 12 * shrink
            : chrome.barHeight;
        final topReserve = chrome.topReserve;
        final barWidth =
            width -
            sidePadding * 2 -
            (widget.onMenuToggle != null ? menuSize + menuGap : 0);
        final slotWidth = _count == 0 ? barWidth : barWidth / _count;

        // Bar background (blur + texture sirf yahin clip hota hai;
        // tab/snow/icicle overlay clip ke bahar paint ho sakte hain).
        Widget barBg = Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(decoration: spec.bar),
            if (winterDesign && !maxPerf)
              Image.asset(
                design == NavDesign.iceRaised
                    ? WinterAssets.iceCracks
                    : WinterAssets.frostTexture,
                fit: BoxFit.cover,
                cacheWidth: 512,
                filterQuality: FilterQuality.low,
                // Alpha color se, Opacity saveLayer se nahi.
                color: Colors.white.withValues(
                  alpha: design == NavDesign.iceRaised ? 0.30 : 0.20,
                ),
                colorBlendMode: BlendMode.modulate,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            if (spec.topSheen)
              Positioned(
                left: 18,
                right: 18,
                top: 1,
                height: 14,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withValues(alpha: 0.16),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
        // Liquid glass blur — performance mode mein halka/band.
        final blurSigma = KadakPerformance.of(
          context,
        ).blurSigmaFor(spec.blurSigma);
        barBg = ClipRRect(
          borderRadius: BorderRadius.circular(spec.radius),
          child: blurSigma > 0.5 && spec.blur
              ? BackdropFilter(
                  filter: ImageFilter.compose(
                    outer: ImageFilter.blur(
                      sigmaX: blurSigma,
                      sigmaY: blurSigma,
                    ),
                    inner: LiquidGlass.saturationFilter(1.5),
                  ),
                  child: barBg,
                )
              : barBg,
        );

        Widget bar = SizedBox(
          height: barHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: barBg),
              if (isIosGlass && !maxPerf)
                Positioned.fill(
                  child: _IosGlassLayer(
                    barWidth: barWidth,
                    barHeight: barHeight,
                    slotWidth: slotWidth,
                    preview: preview,
                    shrink: shrink,
                    tokens: tokens,
                  ),
                ),
              Positioned.fill(
                child: _tabRow(
                  context,
                  tokens,
                  design,
                  spec,
                  barWidth: barWidth,
                  barHeight: barHeight,
                  current: current,
                  preview: preview,
                  showLabels: showLabels,
                  labelMode: _labelModeFor(
                    design,
                    slotWidth,
                    shrink,
                    showLabels,
                  ),
                ),
              ),
              if (winterDesign) ...[
                // Snow-cap: tap shake par halki squash hoti hai.
                Positioned(
                  top: -spec.snowCapHeight * 0.55,
                  left: 8,
                  right: 8,
                  height: spec.snowCapHeight,
                  child: AnimatedBuilder(
                    animation: _shake,
                    builder: (context, child) {
                      final p = _shake.value;
                      final squash = 1 - 0.10 * math.sin(math.pi * p);
                      return Transform.scale(
                        scaleY: squash,
                        alignment: Alignment.bottomCenter,
                        child: child,
                      );
                    },
                    child: SnowCap(
                      enabled: true,
                      seed: 7,
                      height: spec.snowCapHeight,
                      icicles: false,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                // Icicles neeche latakti hain, shake par wobble.
                // Overflow bottom margin se zyada nahi — warna bina
                // safe-area wale phone par kinare se kat jaati thi
                // (compact margin 8 < overflow 11, CODEX QA v3.11.0).
                if (!maxPerf)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: -math.min(spec.icicleHeight - 2, bottomMargin),
                    height: spec.icicleHeight,
                    child: AnimatedBuilder(
                      animation: _shake,
                      builder: (context, child) {
                        final p = _shake.value;
                        final angle =
                            math.sin(p * math.pi * 3) * (1 - p) * 0.035;
                        return Transform.rotate(
                          angle: angle,
                          alignment: Alignment.topCenter,
                          child: child,
                        );
                      },
                      child: IgnorePointer(
                        child: Image.asset(
                          WinterAssets.icicleStrip,
                          fit: BoxFit.fill,
                          cacheWidth: 640,
                          filterQuality: FilterQuality.low,
                          color: Colors.white.withValues(alpha: 0.92),
                          colorBlendMode: BlendMode.modulate,
                          errorBuilder: (_, _, _) => IcicleStrip(
                            variant: variant,
                            seed: 7,
                            height: spec.icicleHeight,
                            scale: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Tap par barf poof (cap se girti barf).
                Positioned(
                  left: 0,
                  right: 0,
                  top: -34,
                  bottom: -26,
                  child: IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _poof,
                      builder: (context, _) => CustomPaint(
                        key: const ValueKey('kadak-nav-snow-poof'),
                        painter: SnowPoofPainter(
                          progress: Curves.easeOutCubic.transform(_poof.value),
                          originX: _poofOriginX,
                          burst: _poofBurst,
                          slotWidth: slotWidth,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );

        // Tap shake: poora bar halka hilta hai (menu button nahi).
        if (winterDesign) {
          bar = AnimatedBuilder(
            animation: _shake,
            builder: (context, child) {
              final p = _shake.value;
              if (p == 0 || p >= 1) return child!;
              final dx = math.sin(p * math.pi * 4) * (1 - p) * 2.6;
              final dy = -math.sin(math.pi * p) * 2.0;
              return Transform.translate(offset: Offset(dx, dy), child: child);
            },
            child: bar,
          );
        }
        // Bahari parchaai clip ke bahar, taaki bar tairta lage.
        bar = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(spec.radius),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.30),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
              if (spec.glowColor != null)
                BoxShadow(
                  color: spec.glowColor!.withValues(alpha: 0.28),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: bar,
        );

        return SafeArea(
          top: false,
          child: AnimatedPadding(
            duration: tokens.motionDuration(340),
            curve: Curves.easeOutBack,
            padding: EdgeInsets.fromLTRB(
              sidePadding,
              topReserve,
              sidePadding,
              bottomMargin,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: bar),
                if (widget.onMenuToggle != null) ...[
                  SizedBox(width: menuGap),
                  _MenuButton(
                    size: menuSize,
                    menuOpen: widget.menuOpen,
                    enableHaptics: widget.enableHaptics,
                    winter: winterDesign,
                    onTap: widget.onMenuToggle!,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tabRow(
    BuildContext context,
    KadakDesignTokens tokens,
    NavDesign design,
    _NavSpec spec, {
    required double barWidth,
    required double barHeight,
    required int current,
    required int preview,
    bool showLabels = false,
    int labelMode = 0,
  }) {
    final slotWidth = _count == 0 ? barWidth : barWidth / _count;
    // Indicator bar ke andar (kinare se 6dp); iOS 26 bubble lens
    // bar se bada hota hai, isliye uski chaudai slot se zyada.
    final isIosGlass = design == NavDesign.iosLiquidGlass;
    final indW = isIosGlass
        ? spec.indicatorWidth(slotWidth)
        : math.min(spec.indicatorWidth(slotWidth), slotWidth - 8);
    final indH = spec.indicatorHeight(barHeight);
    final edge = isIosGlass ? 2.0 : 6.0;
    final double indLeft = math.min(
      math.max(edge, slotWidth * preview + (slotWidth - indW) / 2),
      math.max(edge, barWidth - indW - edge),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (d) => _dragTo(d.localPosition.dx, slotWidth),
      onHorizontalDragUpdate: (d) => _dragTo(d.localPosition.dx, slotWidth),
      onHorizontalDragEnd: (_) {
        final target = _dragPreview;
        setState(() => _dragPreview = null);
        if (target != null && target != current) {
          _winterTapFx(target, barWidth);
          widget.onSelect(target);
        }
      },
      onHorizontalDragCancel: () => setState(() => _dragPreview = null),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Bouncing indicator — easeOutBack overshoot, bar ke andar.
          // Ice Raised mein beech wala gola hi indicator hai, isliye
          // pill wahan gayab ho jaati hai.
          AnimatedPositioned(
            duration: tokens.motionDuration(
              design == NavDesign.iosLiquidGlass ? 620 : 480,
            ),
            curve: design == NavDesign.iosLiquidGlass
                ? Curves.elasticOut
                : Curves.easeOutBack,
            left: indLeft,
            top: (barHeight - indH) / 2,
            width: indW,
            height: indH,
            child: AnimatedOpacity(
              duration: tokens.motionDuration(220),
              opacity: spec.raisedCenter && preview == _count ~/ 2 ? 0.0 : 1.0,
              child: DecoratedBox(decoration: spec.indicator),
            ),
          ),
          if (design == NavDesign.glassDot)
            AnimatedPositioned(
              duration: tokens.motionDuration(480),
              curve: Curves.easeOutBack,
              left: slotWidth * preview + slotWidth / 2 - 3,
              bottom: 7,
              width: 6,
              height: 6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.primary,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.primary.withValues(alpha: 0.55),
                      blurRadius: 7,
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: List.generate(_count, (i) {
              final dest = widget.destinations[i];
              return Expanded(
                child: _NavTab(
                  destination: dest,
                  active: i == preview,
                  design: design,
                  spec: spec,
                  slotWidth: slotWidth,
                  enableHaptics: widget.enableHaptics,
                  showLabel: showLabels,
                  labelMode: labelMode,
                  raised: spec.raisedCenter && i == _count ~/ 2,
                  onTap: () {
                    _winterTapFx(i, barWidth);
                    widget.onSelect(i);
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _dragTo(double x, double slotWidth) {
    if (slotWidth <= 0 || _count == 0) return;
    final idx = (x / slotWidth).floor().clamp(0, _count - 1);
    if (idx != _dragPreview) {
      if (widget.enableHaptics) HapticFeedback.selectionClick();
      setState(() => _dragPreview = idx);
    }
  }
}

/// iOS 26 Liquid Glass label auto-adjust: slot chhota toh sirf
/// icon, beech wala toh chune tab ka label slide/fade se, bada
/// toh saare label. Scroll-shrink par icon-only. Baaki design
/// purane showLabels niyam par (2 = saare, 0 = koi nahi).
int _labelModeFor(
  NavDesign design,
  double slotWidth,
  double shrink,
  bool showLabels,
) {
  if (design != NavDesign.iosLiquidGlass) return showLabels ? 2 : 0;
  if (shrink > 0.5) return 0;
  if (slotWidth >= 78) return 2;
  if (slotWidth >= 60) return 1;
  return 0;
}

/// Asli iOS 26 liquid glass shader layer (oc_liquid_glass):
/// poori bar ek sheeshe ki pill + chune tab par doosri glass
/// pill jo elastic bounce se slide karti hai. Neeche translucent
/// fallback bar hamesha rehta hai — Impeller na ho / shader fail
/// ho toh bhi navigation kabhi gayab nahi hota. Settings video
/// wali base values; blur/refraction/tint theme (light/dark) aur
/// scroll-shrink ke hisaab se khud adjust hote hain.
class _IosGlassLayer extends StatelessWidget {
  final double barWidth;
  final double barHeight;
  final double slotWidth;
  final int preview;
  final double shrink;
  final KadakDesignTokens tokens;

  const _IosGlassLayer({
    required this.barWidth,
    required this.barHeight,
    required this.slotWidth,
    required this.preview,
    required this.shrink,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    final isLight = tokens.premiumColorTheme.isLight;
    // Reference video jaisa bubble lens: bar se bada, upar-neeche
    // overflow, icon+label andar magnify hota hai.
    final indW = slotWidth + 6;
    final indH = barHeight + 16;
    final indLeft = math.min(
      math.max(2.0, slotWidth * preview + (slotWidth - indW) / 2),
      math.max(2.0, barWidth - indW - 2),
    );
    final tint = Color.lerp(
      isLight ? Colors.white : Colors.black,
      tokens.primary,
      0.12,
    )!.withValues(alpha: isLight ? 0.20 : 0.16);
    return IgnorePointer(
      child: OCLiquidGlassGroup(
        settings: OCLiquidGlassSettings(
          blendPx: 5,
          refractStrength: -0.2 * (isLight ? 0.8 : 1.0),
          distortFalloffPx: 45,
          distortExponent: 4,
          blurRadiusPx: 25 * (1 - 0.35 * shrink) * (isLight ? 0.75 : 1.0),
          specAngle: 4,
          specStrength: 0.5,
          specPower: 120,
          specWidth: 10,
          lightbandOffsetPx: 10,
          lightbandWidthPx: 30,
          lightbandStrength: 0.9,
          lightbandColor: Colors.white,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: OCLiquidGlass(
                width: barWidth,
                height: barHeight,
                borderRadius: barHeight / 2,
                color: tint,
                child: const SizedBox.expand(),
              ),
            ),
            AnimatedPositioned(
              duration: tokens.motionDuration(620),
              curve: Curves.elasticOut,
              left: indLeft,
              top: (barHeight - indH) / 2,
              width: indW,
              height: indH,
              child: OCLiquidGlass(
                width: indW,
                height: indH,
                borderRadius: indH / 2,
                color: tokens.primary.withValues(alpha: 0.20),
                child: const SizedBox.expand(),
              ),
            ),
            AnimatedPositioned(
              duration: tokens.motionDuration(620),
              curve: Curves.elasticOut,
              left: indLeft,
              top: (barHeight - indH) / 2,
              width: indW,
              height: indH,
              child: CustomPaint(
                painter: _ChromaticRingPainter(primary: tokens.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bubble lens ke kinare par chromatic refraction — rang-birangi
/// edge (reference video jaisi), neon-lime selected tint ke saath.
class _ChromaticRingPainter extends CustomPainter {
  final Color primary;
  const _ChromaticRingPainter({required this.primary});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(1.2),
      Radius.circular(size.height / 2),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..shader = SweepGradient(
        colors: [
          primary,
          const Color(0xFF00E5FF),
          const Color(0xFFFF2FB3),
          const Color(0xFFFFD600),
          primary,
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
    // Upar safed specular highlight arc.
    final highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawArc(
      rect.deflate(3),
      math.pi * 1.08,
      math.pi * 0.55,
      false,
      highlight,
    );
  }

  @override
  bool shouldRepaint(_ChromaticRingPainter old) => old.primary != primary;
}

/// Ek design ka poora rang-roop — bar, indicator, icon rang.
class _NavSpec {
  final BoxDecoration bar;
  final BoxDecoration indicator;
  final Color activeIcon;
  final Color inactiveIcon;
  final bool blur;
  final bool topSheen;
  final Color? glowColor;

  /// Bar ka corner radius (winter design 28-34, baaki pill 999).
  final double radius;

  /// Maanga gaya blur sigma (performance mode cap karega).
  final double blurSigma;

  /// Winter design: label icon ke neeche (showNavLabels se gate).
  final bool showLabels;
  final Color? activeLabel;
  final Color? inactiveLabel;

  /// Ice Raised: beech wala tab ubhra frozen gola.
  final bool raisedCenter;
  final double snowCapHeight;
  final double icicleHeight;
  final double Function(double slotWidth) indicatorWidth;
  final double Function(double barHeight) indicatorHeight;

  const _NavSpec({
    required this.bar,
    required this.indicator,
    required this.activeIcon,
    required this.inactiveIcon,
    required this.indicatorWidth,
    required this.indicatorHeight,
    this.blur = true,
    this.topSheen = true,
    this.glowColor,
    this.radius = 999,
    this.blurSigma = 10,
    this.showLabels = false,
    this.activeLabel,
    this.inactiveLabel,
    this.raisedCenter = false,
    this.snowCapHeight = 0,
    this.icicleHeight = 0,
  });

  static Color _on(Color c) =>
      c.computeLuminance() > 0.5 ? Colors.black : Colors.white;

  factory _NavSpec.of(NavDesign design, KadakDesignTokens t) {
    final isLight = t.premiumColorTheme.isLight;
    final darkBar = isLight
        ? const Color(0xFF14161C)
        : Color.lerp(t.surface, Colors.black, 0.45)!;
    switch (design) {
      case NavDesign.homebarCircle:
        // Reference 1: kaali pill, safed gola chune tab par.
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: darkBar.withValues(alpha: 0.96),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10),
              width: 1,
            ),
          ),
          indicator: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
          activeIcon: Colors.black,
          inactiveIcon: Colors.white.withValues(alpha: 0.85),
          indicatorWidth: (_) => 52,
          indicatorHeight: (h) => h - 14,
          blur: false,
          topSheen: false,
        );
      case NavDesign.expandingPill:
        // Reference 2: gehri navy pill, safed phaili pill + naam andar.
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: const Color(0xFF10101E).withValues(alpha: 0.97),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
              width: 1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: Colors.white,
          ),
          activeIcon: Colors.black,
          inactiveIcon: Colors.white.withValues(alpha: 0.55),
          indicatorWidth: (slot) => slot - 6,
          indicatorHeight: (h) => h - 16,
          blur: false,
          topSheen: false,
        );
      case NavDesign.blueGlassGlow:
        // Reference 3: neela sheesha, chamakta gol-chaukor indicator.
        const blue = Color(0xFF2E7CF6);
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                blue.withValues(alpha: 0.28),
                const Color(0xFF0A1E46).withValues(alpha: 0.55),
                blue.withValues(alpha: 0.18),
              ],
            ),
            border: Border.all(color: blue.withValues(alpha: 0.65), width: 1.2),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: blue.withValues(alpha: 0.38),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.75),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: blue.withValues(alpha: 0.65),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          activeIcon: Colors.white,
          inactiveIcon: const Color(0xFFB9D2F5).withValues(alpha: 0.75),
          indicatorWidth: (_) => 54,
          indicatorHeight: (h) => h - 14,
          glowColor: blue,
        );
      case NavDesign.liquidCapsule:
        // iOS liquid glass capsule + lens indicator.
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                t.surface.withValues(alpha: isLight ? 0.80 : 0.50),
                t.surfaceAlt.withValues(alpha: 0.45),
                t.surface.withValues(alpha: isLight ? 0.86 : 0.58),
              ],
            ),
            border: Border.all(
              color: isLight
                  ? Colors.white.withValues(alpha: 0.85)
                  : Colors.white.withValues(alpha: 0.30),
              width: 1.1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                t.primary.withValues(alpha: 0.32),
                t.primary.withValues(alpha: 0.16),
              ],
            ),
            border: Border.all(
              color: t.primary.withValues(alpha: 0.55),
              width: 1.1,
            ),
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          indicatorWidth: (slot) => math.min(slot - 10, 64),
          indicatorHeight: (h) => h - 14,
        );
      case NavDesign.neonBubble:
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: darkBar.withValues(alpha: 0.92),
            border: Border.all(
              color: t.primary.withValues(alpha: 0.55),
              width: 1.2,
            ),
          ),
          indicator: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [t.primary, t.secondary],
            ),
            boxShadow: [
              BoxShadow(
                color: t.primary.withValues(alpha: 0.55),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          activeIcon: _on(t.primary),
          inactiveIcon: Colors.white.withValues(alpha: 0.70),
          indicatorWidth: (_) => 52,
          indicatorHeight: (h) => h - 14,
          glowColor: t.primary,
        );
      case NavDesign.frostedDock:
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: t.surface.withValues(alpha: isLight ? 0.78 : 0.55),
            border: Border.all(
              color: Colors.white.withValues(alpha: isLight ? 0.70 : 0.22),
              width: 1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: t.surfaceAlt.withValues(alpha: 0.95),
            border: Border.all(color: t.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          indicatorWidth: (_) => 54,
          indicatorHeight: (h) => h - 14,
        );
      case NavDesign.auroraPill:
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              colors: [
                t.primary.withValues(alpha: 0.22),
                darkBar.withValues(alpha: 0.88),
                t.secondary.withValues(alpha: 0.22),
              ],
            ),
            border: Border.all(
              color: t.secondary.withValues(alpha: 0.45),
              width: 1.1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(colors: [t.primary, t.secondary]),
            boxShadow: [
              BoxShadow(
                color: t.secondary.withValues(alpha: 0.45),
                blurRadius: 14,
              ),
            ],
          ),
          activeIcon: _on(t.primary),
          inactiveIcon: Colors.white.withValues(alpha: 0.72),
          indicatorWidth: (slot) => math.min(slot - 8, 68),
          indicatorHeight: (h) => h - 16,
          glowColor: t.secondary,
        );
      case NavDesign.glassDot:
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: t.surface.withValues(alpha: isLight ? 0.82 : 0.52),
            border: Border.all(
              color: Colors.white.withValues(alpha: isLight ? 0.65 : 0.20),
              width: 1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: t.primary.withValues(alpha: 0.14),
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          indicatorWidth: (_) => 50,
          indicatorHeight: (h) => h - 18,
        );
      case NavDesign.frozenPill:
        // Preview frame (Rohit approved): frosted pill, moti snow
        // cap, neeche icicles, active lime glow squircle + lime label.
        final vspec =
            (t.isWinter ? t.winterVariant : WinterVariant.heavyFrost).spec;
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF12365C).withValues(alpha: 0.82),
                const Color(0xFF0B2542).withValues(alpha: 0.78),
                const Color(0xFF16406B).withValues(alpha: 0.82),
              ],
            ),
            border: Border.all(
              color: const Color(0xFF8BE6FF).withValues(alpha: 0.62),
              width: 1.2,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFA7F000).withValues(alpha: 0.40),
                const Color(0xFFA7F000).withValues(alpha: 0.18),
              ],
            ),
            border: Border.all(
              color: const Color(0xFFC6FF4D).withValues(alpha: 0.85),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFA7F000).withValues(alpha: 0.50),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ],
          ),
          activeIcon: const Color(0xFFF2FFC4),
          inactiveIcon: const Color(0xFFF5FBFF).withValues(alpha: 0.88),
          activeLabel: const Color(0xFFC6FF4D),
          inactiveLabel: const Color(0xFFF5FBFF).withValues(alpha: 0.72),
          indicatorWidth: (slot) => math.min(slot - 8, 68),
          indicatorHeight: (h) => h - 14,
          glowColor: const Color(0xFF65D9FF),
          radius: 34,
          blurSigma: vspec.navBlurSigma,
          showLabels: true,
          snowCapHeight: math.max(13, vspec.snowCapHeight),
          icicleHeight: 13,
        );
      case NavDesign.iceRaised:
        // Clear ice block bar + beech mein ubhra frozen gola.
        final vspec =
            (t.isWinter ? t.winterVariant : WinterVariant.heavyFrost).spec;
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.16),
                const Color(0xFF0E2E52).withValues(alpha: 0.55),
                const Color(0xFF65D9FF).withValues(alpha: 0.14),
              ],
            ),
            border: Border.all(
              color: const Color(0xFF5ED6FF).withValues(alpha: 0.72),
              width: 1.3,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFFB6FF2E).withValues(alpha: 0.20),
            border: Border.all(
              color: const Color(0xFFB6FF2E).withValues(alpha: 0.65),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFB6FF2E).withValues(alpha: 0.40),
                blurRadius: 16,
              ),
            ],
          ),
          activeIcon: const Color(0xFFB6FF2E),
          inactiveIcon: const Color(0xFFBDEBFF).withValues(alpha: 0.85),
          activeLabel: const Color(0xFFB6FF2E),
          inactiveLabel: const Color(0xFFBDEBFF).withValues(alpha: 0.72),
          indicatorWidth: (slot) => math.min(slot - 8, 64),
          indicatorHeight: (h) => h - 14,
          glowColor: const Color(0xFF5ED6FF),
          radius: 28,
          blurSigma: math.min(vspec.navBlurSigma, 10),
          showLabels: true,
          raisedCenter: true,
          snowCapHeight: 12,
          icicleHeight: 11,
        );
      case NavDesign.softDock:
        // Naram frosted dock, solid lime active pill (dark icon+label).
        final vspec =
            (t.isWinter ? t.winterVariant : WinterVariant.heavyFrost).spec;
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF1B4470).withValues(alpha: 0.80),
                const Color(0xFF102E50).withValues(alpha: 0.84),
              ],
            ),
            border: Border.all(
              color: const Color(0xFF7ED6FF).withValues(alpha: 0.45),
              width: 1.1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: const Color(0xFFA7F000),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFA7F000).withValues(alpha: 0.45),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          activeIcon: const Color(0xFF07182B),
          inactiveIcon: const Color(0xFFF5FBFF).withValues(alpha: 0.82),
          activeLabel: const Color(0xFF07182B),
          inactiveLabel: const Color(0xFFF5FBFF).withValues(alpha: 0.70),
          indicatorWidth: (slot) => math.min(slot - 8, 68),
          indicatorHeight: (h) => h - 14,
          glowColor: const Color(0xFF7ED6FF),
          radius: 28,
          blurSigma: vspec.navBlurSigma,
          showLabels: true,
          snowCapHeight: 9,
          icicleHeight: 8,
        );
      case NavDesign.iosLiquidGlass:
        // iOS 26 Liquid Glass: asal refraction shader layer se
        // (_IosGlassLayer); ye spec translucent fallback + icon
        // rang deta hai taaki Impeller na ho toh bhi bar dikhe.
        return _NavSpec(
          bar: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                (isLight ? Colors.white : t.surface).withValues(
                  alpha: isLight ? 0.55 : 0.38,
                ),
                t.surfaceAlt.withValues(alpha: 0.28),
                (isLight ? Colors.white : t.surface).withValues(
                  alpha: isLight ? 0.62 : 0.44,
                ),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: isLight ? 0.80 : 0.35),
              width: 1.1,
            ),
          ),
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                t.primary.withValues(alpha: 0.30),
                t.primary.withValues(alpha: 0.14),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.55),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: t.primary.withValues(alpha: 0.45),
                blurRadius: 18,
                spreadRadius: 1,
              ),
            ],
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          activeLabel: t.primary,
          inactiveLabel: t.textSecondary,
          indicatorWidth: (slot) => slot + 6,
          indicatorHeight: (h) => h + 16,
          glowColor: t.primary,
          blurSigma: 8,
          showLabels: true,
        );
    }
  }
}

/// Side navigation rail (landscape / badi window) — wahi 12 design
/// (iOS 26 Liquid Glass rail mein translucent fallback + label).
class KadakNavigationRail extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final List<KadakNavDestination> destinations;
  final bool enableHaptics;
  final bool menuOpen;
  final VoidCallback? onMenuToggle;

  const KadakNavigationRail({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.destinations,
    this.enableHaptics = true,
    this.menuOpen = false,
    this.onMenuToggle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final spec = _NavSpec.of(tokens.navDesign, tokens);
    final windowClass = KadakBreakpoints.windowClassForWidth(
      MediaQuery.sizeOf(context).width,
    );
    final railWidth = KadakNavMetrics.railWidthFor(windowClass);

    Widget rail = Container(
      width: railWidth,
      margin: const EdgeInsets.fromLTRB(10, 10, 0, 10),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: spec.bar.copyWith(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.26),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: List.generate(destinations.length, (i) {
                  final active = i == currentIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SizedBox(
                      height: 62,
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          if (active)
                            Positioned.fill(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 5,
                                ),
                                child: DecoratedBox(decoration: spec.indicator),
                              ),
                            ),
                          Positioned.fill(
                            child: _NavTab(
                              destination: destinations[i],
                              active: active,
                              design: tokens.navDesign,
                              spec: spec,
                              slotWidth: railWidth - 12,
                              enableHaptics: enableHaptics,
                              showLabel:
                                  spec.showLabels && tokens.showNavLabels,
                              labelMode: spec.showLabels && tokens.showNavLabels
                                  ? 2
                                  : 0,
                              onTap: () => onSelect(i),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          if (onMenuToggle != null) ...[
            const SizedBox(height: 8),
            _MenuButton(
              size: 52,
              menuOpen: menuOpen,
              enableHaptics: enableHaptics,
              winter: tokens.navDesign.isWinter,
              onTap: onMenuToggle!,
            ),
          ],
        ],
      ),
    );
    final blurSigma = KadakPerformance.of(context).blurSigmaFor(spec.blurSigma);
    if (blurSigma > 0.5 && spec.blur) {
      rail = ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: rail,
        ),
      );
    }
    if (tokens.navDesign.isWinter) {
      rail = SnowCap(enabled: true, seed: 9, height: 12, child: rail);
    }
    return SafeArea(right: false, child: rail);
  }
}

/// Ek tab — elastic bounce icon, badge bar ke andar.
class _NavTab extends StatefulWidget {
  final KadakNavDestination destination;
  final bool active;
  final NavDesign design;
  final _NavSpec spec;
  final double slotWidth;
  final bool enableHaptics;
  final VoidCallback onTap;

  /// Winter design: label icon ke neeche dikhe.
  final bool showLabel;

  /// 0 = label nahi, 1 = sirf chune tab ka, 2 = saare label
  /// (iOS 26 Liquid Glass auto-adjust).
  final int labelMode;

  /// Ice Raised ka beech wala ubhra frozen gola.
  final bool raised;

  const _NavTab({
    required this.destination,
    required this.active,
    required this.design,
    required this.spec,
    required this.slotWidth,
    required this.enableHaptics,
    required this.onTap,
    this.showLabel = false,
    this.labelMode = 0,
    this.raised = false,
  });

  @override
  State<_NavTab> createState() => _NavTabState();
}

class _NavTabState extends State<_NavTab> with SingleTickerProviderStateMixin {
  late final AnimationController _bounce;

  @override
  void initState() {
    super.initState();
    _bounce = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(_NavTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduce) _bounce.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final dest = widget.destination;
    final color = widget.active
        ? widget.spec.activeIcon
        : widget.spec.inactiveIcon;
    final expandingLabel =
        widget.design == NavDesign.expandingPill && widget.active;
    final labelColor = widget.active
        ? (widget.spec.activeLabel ?? color)
        : (widget.spec.inactiveLabel ?? color);

    final iconStack = Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Icon(
          widget.active ? dest.activeIcon : dest.icon,
          size: widget.raised
              ? 27
              : (widget.design == NavDesign.iosLiquidGlass && widget.active
                    ? 29
                    : 25),
          color: color,
        ),
        if (dest.badgeCount > 0)
          Positioned(
            right: -9,
            top: -6,
            child: _NavBadge(
              count: dest.badgeCount,
              style: tokens.navBadgeStyle,
            ),
          ),
      ],
    );

    Widget content;
    if (widget.raised) {
      // Ice Raised: ubhra frozen gola, uspar apni snow-cap; selected
      // ho toh lime ring + tez glow. Label gole ke neeche bar ke andar.
      final circle = Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: widget.active
                ? [
                    const Color(0xFFB6FF2E).withValues(alpha: 0.34),
                    const Color(0xFF12365C).withValues(alpha: 0.72),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.22),
                    const Color(0xFF12365C).withValues(alpha: 0.66),
                  ],
          ),
          border: Border.all(
            color: widget.active
                ? const Color(0xFFB6FF2E)
                : const Color(0xFF8BE6FF).withValues(alpha: 0.75),
            width: widget.active ? 1.8 : 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color:
                  (widget.active
                          ? const Color(0xFFB6FF2E)
                          : const Color(0xFF65D9FF))
                      .withValues(alpha: widget.active ? 0.55 : 0.30),
              blurRadius: widget.active ? 20 : 13,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            iconStack,
            Positioned(
              top: -6,
              left: 7,
              right: 7,
              height: 10,
              child: SnowCap(
                enabled: true,
                seed: 21,
                height: 10,
                icicles: false,
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      );
      content = Transform.translate(
        offset: const Offset(0, -14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            circle,
            if (widget.showLabel) ...[
              const SizedBox(height: 3),
              Text(
                dest.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: labelColor,
                  height: 1,
                ),
              ),
            ],
          ],
        ),
      );
    } else if (widget.showLabel || widget.labelMode > 0) {
      // Winter: icon upar label neeche. iOS 26 Liquid Glass:
      // label auto-adjust — chune tab ka label neeche se slide +
      // fade hoke aata hai, baaki smooth gayab (zabardast lekin
      // 60fps, sirf transform/opacity/size animation).
      final isIosGlass = widget.design == NavDesign.iosLiquidGlass;
      final labelVisible = isIosGlass
          ? (widget.labelMode == 2 || (widget.labelMode == 1 && widget.active))
          : (widget.labelMode == 2 ||
                (widget.labelMode == 1 && widget.active) ||
                (widget.labelMode == 0 && widget.showLabel));
      content = Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          iconStack,
          AnimatedSize(
            duration: tokens.motionDuration(isIosGlass ? 420 : 1),
            curve: Curves.easeOutBack,
            child: AnimatedSlide(
              duration: tokens.motionDuration(isIosGlass ? 420 : 1),
              curve: Curves.easeOutBack,
              offset: labelVisible ? Offset.zero : const Offset(0, 0.9),
              child: AnimatedOpacity(
                duration: tokens.motionDuration(isIosGlass ? 300 : 1),
                opacity: labelVisible ? 1 : 0,
                child: labelVisible
                    ? Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          dest.label,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: labelColor,
                            height: 1,
                          ),
                        ),
                      )
                    : const SizedBox(width: 1, height: 0),
              ),
            ),
          ),
        ],
      );
    } else {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          iconStack,
          if (expandingLabel) ...[
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                dest.label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color,
                  height: 1,
                ),
              ),
            ),
          ],
        ],
      );
    }
    // Label slot se bahar na jaaye — andar hi scale-down.
    content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FittedBox(fit: BoxFit.scaleDown, child: content),
    );

    return Semantics(
      button: true,
      selected: widget.active,
      excludeSemantics: true,
      label: dest.badgeCount > 0
          ? '${dest.label}, ${dest.badgeCount} active'
          : dest.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (widget.enableHaptics) HapticFeedback.selectionClick();
          widget.onTap();
        },
        child: AnimatedBuilder(
          animation: _bounce,
          builder: (_, child) {
            final v = Curves.elasticOut.transform(_bounce.value);
            final zabardast = widget.design == NavDesign.iosLiquidGlass;
            var scale = zabardast ? 0.55 + 0.62 * v : 0.72 + 0.28 * v;
            if (zabardast && widget.active) scale *= 1.10;
            final dy =
                -(zabardast ? 10 : 6) *
                math.sin(math.pi * _bounce.value.clamp(0, 1));
            return Transform.translate(
              offset: Offset(0, widget.active ? dy : 0),
              child: Transform.scale(scale: scale, child: child),
            );
          },
          child: Center(child: content),
        ),
      ),
    );
  }
}

class _NavBadge extends StatelessWidget {
  final int count;
  final NavBadgeStyle style;

  const _NavBadge({required this.count, required this.style});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textColor = tokens.primary.computeLuminance() > 0.55
        ? Colors.black
        : Colors.white;
    final text = Text(
      count > 99 ? '99+' : '$count',
      style: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w900,
        color: textColor,
        height: 1,
      ),
    );
    return switch (style) {
      NavBadgeStyle.counterPill => Container(
        constraints: const BoxConstraints(minWidth: 17, minHeight: 15),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: tokens.primary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: tokens.surface, width: 1.2),
        ),
        child: text,
      ),
      NavBadgeStyle.glowDot => Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: tokens.primary,
          shape: BoxShape.circle,
          border: Border.all(color: tokens.surface, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: tokens.primary.withValues(alpha: 0.40),
              blurRadius: 8,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
      NavBadgeStyle.brutalistStamp => Transform.rotate(
        angle: -0.08,
        child: Container(
          constraints: const BoxConstraints(minWidth: 17, minHeight: 15),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          decoration: BoxDecoration(
            color: tokens.primary,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: tokens.border, width: 1.5),
          ),
          child: text,
        ),
      ),
    };
  }
}

class _MenuButton extends StatelessWidget {
  final double size;
  final bool menuOpen;
  final bool enableHaptics;
  final bool winter;
  final VoidCallback onTap;

  const _MenuButton({
    required this.size,
    required this.menuOpen,
    required this.enableHaptics,
    required this.onTap,
    this.winter = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final onPrimary = tokens.primary.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white;
    Widget button = Semantics(
      button: true,
      excludeSemantics: true,
      label: menuOpen ? 'Close menu' : 'Open menu',
      child: GestureDetector(
        onTap: () {
          if (enableHaptics) HapticFeedback.mediumImpact();
          onTap();
        },
        child: AnimatedContainer(
          duration: tokens.motionDuration(260),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: menuOpen
                ? tokens.primary
                : winter
                ? const Color(0xFF12365C).withValues(alpha: 0.88)
                : tokens.surface.withValues(alpha: 0.92),
            border: Border.all(
              color: menuOpen
                  ? tokens.primary
                  : winter
                  ? const Color(0xFF8BE6FF).withValues(alpha: 0.65)
                  : tokens.border,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.24),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(
            menuOpen ? Icons.close_rounded : Icons.menu_rounded,
            size: size * 0.46,
            color: menuOpen ? onPrimary : tokens.textPrimary,
          ),
        ),
      ),
    );
    if (winter) {
      button = SnowCap(enabled: true, seed: 3, height: 10, child: button);
    }
    return button;
  }
}
