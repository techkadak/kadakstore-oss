import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../effects/liquid_glass.dart';
import '../responsive/kadak_breakpoints.dart';
import '../responsive/kadak_performance_mode.dart';
import '../responsive/kadak_responsive_tokens.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';
import '../ui_themes/theme_components.dart';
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

  const KadakBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.destinations,
    this.enableHaptics = true,
    this.menuOpen = false,
    this.onMenuToggle,
    this.designOverride,
  });

  @override
  State<KadakBottomNav> createState() => _KadakBottomNavState();
}

class _KadakBottomNavState extends State<KadakBottomNav>
    with TickerProviderStateMixin {
  int? _dragPreview;

  // v3.21.0: nav slide hota hai — Chat tab last mein hai, swipe
  // karke dikhta hai. Chuna tab khud slide hokar saamne aata hai.
  final ScrollController _slideCtrl = ScrollController();
  double _lastSlotWidth = 0;
  double _lastBarWidth = 0;

  @override
  void didUpdateWidget(KadakBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _slideToCurrent();
    }
  }

  void _slideToCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_slideCtrl.hasClients || _lastSlotWidth <= 0) return;
      final target =
          (widget.currentIndex * _lastSlotWidth) -
          (_lastBarWidth - _lastSlotWidth) / 2;
      _slideCtrl.animateTo(
        target.clamp(0.0, _slideCtrl.position.maxScrollExtent),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    });
  }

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
    _slideCtrl.dispose();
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
        final sidePadding = KadakNavMetrics.bottomNavSidePaddingFor(width);
        final bottomMargin = KadakNavMetrics.bottomNavMarginFor(width);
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
        final barHeight = chrome.barHeight;
        final topReserve = chrome.topReserve;
        final barWidth =
            width -
            sidePadding * 2 -
            (widget.onMenuToggle != null ? menuSize + menuGap : 0);
        final slotWidth = _count == 0
            ? barWidth
            : math.max(barWidth / _count, 62.0);
        final contentWidth = slotWidth * _count;
        _lastSlotWidth = slotWidth;
        _lastBarWidth = barWidth;

        // Bar background (blur + texture sirf yahin clip hota hai;
        // tab/snow/icicle overlay clip ke bahar paint ho sakte hain).
        Widget barBg = Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(decoration: spec.bar),
            if (winterDesign && !maxPerf)
              Image.asset(
                design == NavDesign.centerFab
                    ? WinterAssets.iceCracks
                    : WinterAssets.frostTexture,
                fit: BoxFit.cover,
                cacheWidth: 512,
                filterQuality: FilterQuality.low,
                // Alpha color se, Opacity saveLayer se nahi.
                color: Colors.white.withValues(
                  alpha: design == NavDesign.centerFab ? 0.30 : 0.20,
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
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(spec.radius),
                  child: SingleChildScrollView(
                    controller: _slideCtrl,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: SizedBox(
                      width: contentWidth,
                      height: barHeight,
                      child: _tabRow(
                        context,
                        tokens,
                        design,
                        spec,
                        barWidth: contentWidth,
                        barHeight: barHeight,
                        current: current,
                        preview: preview,
                        showLabels: showLabels,
                        labelMode: showLabels ? 2 : 0,
                        slideable: contentWidth > barWidth + 1,
                      ),
                    ),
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
              ...(spec.barShadows ??
                  [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.30),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ]),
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
    bool slideable = false,
  }) {
    final slotWidth = _count == 0 ? barWidth : barWidth / _count;
    // Indicator bar ke andar (kinare se 6dp).
    final indW = math.min(spec.indicatorWidth(slotWidth), slotWidth - 8);
    final indH = spec.indicatorHeight(barHeight);
    const edge = 6.0;
    final double indLeft = math.min(
      math.max(edge, slotWidth * preview + (slotWidth - indW) / 2),
      math.max(edge, barWidth - indW - edge),
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: slideable
          ? null
          : (d) => _dragTo(d.localPosition.dx, slotWidth),
      onHorizontalDragUpdate: slideable
          ? null
          : (d) => _dragTo(d.localPosition.dx, slotWidth),
      onHorizontalDragEnd: slideable
          ? null
          : (_) {
              final target = _dragPreview;
              setState(() => _dragPreview = null);
              if (target != null && target != current) {
                _winterTapFx(target, barWidth);
                widget.onSelect(target);
              }
            },
      onHorizontalDragCancel: slideable
          ? null
          : () => setState(() => _dragPreview = null),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Bouncing indicator — easeOutBack overshoot, bar ke andar.
          // Ice Raised mein beech wala gola hi indicator hai, isliye
          // pill wahan gayab ho jaati hai.
          AnimatedPositioned(
            duration: tokens.motionDuration(480),
            curve: Curves.easeOutBack,
            left: indLeft,
            top: switch (spec.indicatorKind) {
              'lineTop' => 0,
              'lineBottom' || 'dot' => barHeight - indH - 6,
              _ => (barHeight - indH) / 2,
            },
            width: indW,
            height: indH,
            child: AnimatedOpacity(
              duration: tokens.motionDuration(220),
              opacity: spec.raisedCenter && preview == (_count - 1) ~/ 2
                  ? 0.0
                  : 1.0,
              child: DecoratedBox(decoration: spec.indicator),
            ),
          ),
          Row(
            children: List.generate(_count, (i) {
              final dest = widget.destinations[i];
              return SizedBox(
                width: slotWidth,
                child: _NavTab(
                  destination: dest,
                  active: i == preview,
                  design: design,
                  spec: spec,
                  slotWidth: slotWidth,
                  enableHaptics: widget.enableHaptics,
                  showLabel: showLabels,
                  labelMode: labelMode,
                  raised: spec.raisedCenter && i == (_count - 1) ~/ 2,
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

  /// Center FAB / Curved: beech wala tab ubhra gola.
  final bool raisedCenter;
  final Color? raisedBg;
  final Color? raisedIcon;

  /// Indicator ki shakal: pill / circle / dot / lineTop / lineBottom.
  final String indicatorKind;

  /// Bar ke bahari shadows (neumorphism dual shadow ke liye).
  final List<BoxShadow>? barShadows;

  /// Outline Icons style: active bhi outline icon hi rahe.
  final bool outlineAlways;
  double get snowCapHeight => 0;
  double get icicleHeight => 0;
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
    this.raisedBg,
    this.raisedIcon,
    this.indicatorKind = 'pill',
    this.barShadows,
    this.outlineAlways = false,
  });

  static Color _on(Color c) =>
      c.computeLuminance() > 0.5 ? Colors.black : Colors.white;

  factory _NavSpec.of(NavDesign design, KadakDesignTokens t) {
    final light =
        t.appearanceMode == AppearanceMode.light ||
        (t.appearanceMode == AppearanceMode.system &&
            t.bgTop.computeLuminance() > 0.5);
    final blur = t.glassQuality != GlassQuality.off;
    final blurSigma = 18 * t.glassQuality.blurScale;
    BoxDecoration barOf(Color c, {Color? border, Gradient? gradient}) =>
        BoxDecoration(
          color: gradient == null ? c : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border ?? t.border),
        );
    switch (design) {
      case NavDesign.minimalClean:
        // 01: safed/saaf bar, neeche chhota dot, label ke saath.
        return _NavSpec(
          bar: barOf(light ? Colors.white : t.surface),
          indicator: const BoxDecoration(),
          indicatorKind: 'dot',
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          activeLabel: t.primary,
          inactiveLabel: t.textSecondary,
          blur: false,
          topSheen: false,
          radius: 28,
          showLabels: true,
          indicatorWidth: (_) => 6,
          indicatorHeight: (_) => 6,
        );
      case NavDesign.glassmorphism:
        // 02: blurred glass, liquid lens indicator.
        return _NavSpec(
          bar: barOf(
            t.surface.withValues(alpha: 0.55),
            border: Colors.white.withValues(alpha: 0.35),
            gradient: LinearGradient(
              colors: [
                t.primary.withValues(alpha: 0.28),
                t.secondary.withValues(alpha: 0.28),
              ],
            ),
          ),
          indicator: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
          ),
          activeIcon: t.textPrimary,
          inactiveIcon: t.textSecondary,
          blur: blur,
          blurSigma: blurSigma,
          glowColor: t.primary,
          indicatorWidth: (slot) => slot - 10,
          indicatorHeight: (h) => h - 16,
        );
      case NavDesign.floatingDetached:
        // 03: tairti hui pill, gehri parchaai, beech wala gola accent.
        return _NavSpec(
          bar: barOf(light ? Colors.white : t.elevated),
          indicator: BoxDecoration(
            color: t.primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          blur: false,
          topSheen: false,
          barShadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
          indicatorWidth: (slot) => slot - 14,
          indicatorHeight: (h) => h - 18,
        );
      case NavDesign.neumorphism:
        // 04: soft dual-shadow, chuna tab andar dhansa hua.
        final base = light ? const Color(0xFFE9ECF3) : const Color(0xFF23263B);
        return _NavSpec(
          bar: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(28),
          ),
          indicator: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: light ? 0.14 : 0.45),
                blurRadius: 8,
                offset: const Offset(3, 3),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: light ? 0.85 : 0.08),
                blurRadius: 8,
                offset: const Offset(-3, -3),
              ),
            ],
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          blur: false,
          topSheen: false,
          radius: 28,
          barShadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: light ? 0.16 : 0.5),
              blurRadius: 16,
              offset: const Offset(6, 6),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: light ? 0.9 : 0.07),
              blurRadius: 16,
              offset: const Offset(-6, -6),
            ),
          ],
          indicatorWidth: (slot) => slot - 12,
          indicatorHeight: (h) => h - 16,
        );
      case NavDesign.pillHighlight:
        // 05: chune tab ke peeche bhari pill, label ke saath.
        return _NavSpec(
          bar: barOf(light ? Colors.white : t.surface),
          indicator: BoxDecoration(
            color: t.primary.withValues(alpha: light ? 0.14 : 0.24),
            borderRadius: BorderRadius.circular(999),
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          activeLabel: t.primary,
          inactiveLabel: t.textSecondary,
          blur: false,
          topSheen: false,
          radius: 30,
          showLabels: true,
          indicatorWidth: (slot) => slot - 8,
          indicatorHeight: (h) => h - 14,
        );
      case NavDesign.centerFab:
        // 06: beech wala (Browser) bada FAB gola.
        return _NavSpec(
          bar: barOf(light ? Colors.white : t.surface),
          indicator: BoxDecoration(
            color: t.primary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          blur: false,
          topSheen: false,
          radius: 30,
          raisedCenter: true,
          raisedBg: t.primary,
          raisedIcon: _on(t.primary),
          glowColor: t.primary,
          indicatorWidth: (slot) => slot - 14,
          indicatorHeight: (h) => h - 20,
        );
      case NavDesign.gradientBold:
        // 07: poori gradient bar, safed pill indicator.
        return _NavSpec(
          bar: barOf(
            t.primary,
            border: Colors.transparent,
            gradient: LinearGradient(colors: [t.primary, t.secondary]),
          ),
          indicator: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(999),
          ),
          activeIcon: t.primary,
          inactiveIcon: Colors.white.withValues(alpha: 0.85),
          blur: false,
          glowColor: t.secondary,
          indicatorWidth: (slot) => 52,
          indicatorHeight: (_) => 52,
        );
      case NavDesign.outlineIcons:
        // 08: outline icons, neeche patli line.
        return _NavSpec(
          bar: barOf(light ? Colors.white : t.surface),
          indicator: BoxDecoration(
            color: t.primary,
            borderRadius: BorderRadius.circular(999),
          ),
          indicatorKind: 'lineBottom',
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          activeLabel: t.primary,
          inactiveLabel: t.textSecondary,
          blur: false,
          topSheen: false,
          radius: 26,
          showLabels: true,
          outlineAlways: true,
          indicatorWidth: (_) => 28,
          indicatorHeight: (_) => 3,
        );
      case NavDesign.tabIndicator:
        // 09: upar patli indicator line, label ke saath (Neon Arena
        // default — Image 1 jaisa dark bar).
        return _NavSpec(
          bar: barOf(light ? Colors.white : t.surface),
          indicator: BoxDecoration(
            color: t.primary,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: t.primary.withValues(alpha: 0.6),
                blurRadius: 10,
              ),
            ],
          ),
          indicatorKind: 'lineTop',
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          activeLabel: t.primary,
          inactiveLabel: t.textSecondary,
          blur: blur,
          blurSigma: blurSigma * 0.6,
          radius: 24,
          showLabels: true,
          glowColor: t.primary,
          indicatorWidth: (_) => 34,
          indicatorHeight: (_) => 3.5,
        );
      case NavDesign.curvedBackground:
        // 10: gradient bar, chuna tab bubble mein upar uthta hai
        // (beech wala raised; baaki par pill indicator).
        return _NavSpec(
          bar: barOf(
            t.primary,
            border: Colors.transparent,
            gradient: LinearGradient(colors: [t.secondary, t.primary]),
          ),
          indicator: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
          ),
          activeIcon: Colors.white,
          inactiveIcon: Colors.white.withValues(alpha: 0.75),
          blur: false,
          radius: 32,
          raisedCenter: true,
          raisedBg: Colors.white,
          raisedIcon: t.primary,
          glowColor: t.primary,
          indicatorWidth: (slot) => slot - 12,
          indicatorHeight: (h) => h - 18,
        );
      case NavDesign.dockStyle:
        // 11: iOS floating dock, frosted, squircle indicator.
        return _NavSpec(
          bar: barOf(
            t.surface.withValues(alpha: 0.72),
            border: Colors.white.withValues(alpha: light ? 0.5 : 0.18),
          ),
          indicator: BoxDecoration(
            color: t.surfaceAlt,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          activeIcon: t.primary,
          inactiveIcon: t.textSecondary,
          activeLabel: t.primary,
          inactiveLabel: t.textSecondary,
          blur: blur,
          blurSigma: blurSigma,
          radius: 30,
          showLabels: true,
          indicatorWidth: (slot) => slot - 10,
          indicatorHeight: (h) => h - 14,
        );
    }
  }
}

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

  /// 0 = label nahi, 1 = sirf chune tab ka, 2 = saare label.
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
        widget.design == NavDesign.pillHighlight && widget.active;
    final labelColor = widget.active
        ? (widget.spec.activeLabel ?? color)
        : (widget.spec.inactiveLabel ?? color);

    final iconStack = Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        // v3.18.0: nav icon bhi theme ke andaaz mein (paper
        // sticker, clay puffy, neon glow, glass pill...).
        UiThemeIcon(
          icon: widget.spec.outlineAlways
              ? dest.icon
              : (widget.active ? dest.activeIcon : dest.icon),
          active: widget.active,
          size: widget.raised ? 24 : 21,
          color: widget.raised ? (widget.spec.raisedIcon ?? color) : color,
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
          color: widget.spec.raisedBg ?? tokens.primary,
          border: Border.all(
            color: Colors.white.withValues(alpha: widget.active ? 0.65 : 0.3),
            width: widget.active ? 1.8 : 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: (widget.spec.raisedBg ?? tokens.primary).withValues(
                alpha: widget.active ? 0.55 : 0.32,
              ),
              blurRadius: widget.active ? 20 : 13,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [iconStack],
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
      // Winter: icon upar, label neeche.
      final labelVisible =
          widget.labelMode == 2 ||
          (widget.labelMode == 1 && widget.active) ||
          (widget.labelMode == 0 && widget.showLabel);
      content = Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          iconStack,
          AnimatedSize(
            duration: tokens.motionDuration(1),
            curve: Curves.easeOutBack,
            child: AnimatedSlide(
              duration: tokens.motionDuration(1),
              curve: Curves.easeOutBack,
              offset: labelVisible ? Offset.zero : const Offset(0, 0.9),
              child: AnimatedOpacity(
                duration: tokens.motionDuration(1),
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
            final scale = 0.72 + 0.28 * v;
            final dy = -6 * math.sin(math.pi * _bounce.value.clamp(0, 1));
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
