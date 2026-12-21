import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../animations/kadak_motion_tokens.dart';
import '../config/app_config.dart';
import '../theme/kadak_theme.dart';

typedef SocialUrlOpener = Future<bool> Function(Uri uri);

Future<bool> _defaultOpenExternalUrl(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

/// Launches the 3D sequential TechKadak promo popup:
/// 1) Instagram Follow Card -> on cancel/close flips in 3D to
/// 2) YouTube Subscribe Card -> on cancel/close exits smoothly.
Future<void> showSocialPromoSequence(
  BuildContext context, {
  bool enableHaptics = true,
  SocialUrlOpener? onOpenUrl,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Dismiss TechKadak community banner',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 120),
    pageBuilder: (dialogCtx, _, _) => SocialPromoPopupDialog(
      enableHaptics: enableHaptics,
      onOpenUrl: onOpenUrl ?? _defaultOpenExternalUrl,
    ),
  );
}

class _SocialBannerSpec {
  final String id;
  final String assetPath;
  final String platformLabel;
  final String url;
  final String nextHint;
  final Color accentGlow;
  final IconData icon;

  const _SocialBannerSpec({
    required this.id,
    required this.assetPath,
    required this.platformLabel,
    required this.url,
    required this.nextHint,
    required this.accentGlow,
    required this.icon,
  });
}

class SocialPromoPopupDialog extends StatefulWidget {
  final bool enableHaptics;
  final SocialUrlOpener onOpenUrl;

  const SocialPromoPopupDialog({
    super.key,
    this.enableHaptics = true,
    this.onOpenUrl = _defaultOpenExternalUrl,
  });

  @override
  State<SocialPromoPopupDialog> createState() => _SocialPromoPopupDialogState();
}

class _SocialPromoPopupDialogState extends State<SocialPromoPopupDialog>
    with TickerProviderStateMixin {
  static const List<_SocialBannerSpec> _banners = [
    _SocialBannerSpec(
      id: 'instagram',
      assetPath: 'assets/images/banner_instagram.webp',
      platformLabel: 'INSTAGRAM',
      url: AppConfig.instagramUrl,
      nextHint: 'Skip to YouTube',
      accentGlow: Color(0xFFE1306C),
      icon: Icons.camera_alt_rounded,
    ),
    _SocialBannerSpec(
      id: 'youtube',
      assetPath: 'assets/images/banner_youtube.webp',
      platformLabel: 'YOUTUBE',
      url: AppConfig.youtubeUrl,
      nextHint: 'Close',
      accentGlow: Color(0xFFFF1F2D),
      icon: Icons.play_arrow_rounded,
    ),
  ];

  late final AnimationController _enterCtrl;
  late final AnimationController _flipCtrl;
  late final AnimationController _ambientCtrl;
  late final AnimationController _exitCtrl;
  late final AnimationController _springBackCtrl;

  double _touchTiltX = 0;
  double _touchTiltY = 0;
  double _springStartX = 0;
  double _springStartY = 0;
  bool _pressing = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

    _flipCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );

    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    );

    _exitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _springBackCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addListener(() {
        final t = Curves.easeOutBack.transform(_springBackCtrl.value).clamp(0.0, 1.2);
        if (!mounted) return;
        setState(() {
          _touchTiltX = _springStartX * (1 - t);
          _touchTiltY = _springStartY * (1 - t);
        });
      });

    if (widget.enableHaptics) {
      HapticFeedback.lightImpact();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      precacheImage(const AssetImage('assets/images/banner_instagram.webp'), context);
      precacheImage(const AssetImage('assets/images/banner_youtube.webp'), context);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_ambientCtrl, context);
    // Reduced motion: settle entrance/flip/exit instantly instead of
    // animating transforms the user asked the system to suppress.
    if (KadakMotion.isReducedMotion(context) && _enterCtrl.isAnimating) {
      _enterCtrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    _flipCtrl.dispose();
    _ambientCtrl.dispose();
    _exitCtrl.dispose();
    _springBackCtrl.dispose();
    super.dispose();
  }

  bool get _isFlipped => _flipCtrl.value >= 0.5;
  int get _activeIndex => _isFlipped ? 1 : 0;

  Future<void> _handleDismissOrNext() async {
    final flippingMidEdge =
        _flipCtrl.isAnimating && _flipCtrl.value > 0.05 && _flipCtrl.value < 0.90;
    if (_closing || flippingMidEdge) return;

    if (!_isFlipped) {
      if (widget.enableHaptics) HapticFeedback.mediumImpact();
      await _flipCtrl.forward();
      return;
    }

    await _closeDialogAnimated();
  }

  Future<void> _closeDialogAnimated() async {
    if (_closing) return;
    _closing = true;
    if (widget.enableHaptics) HapticFeedback.selectionClick();
    await _exitCtrl.forward();
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  Future<void> _handleBannerTap() async {
    final flippingMidEdge =
        _flipCtrl.isAnimating && _flipCtrl.value > 0.12 && _flipCtrl.value < 0.85;
    if (_closing || flippingMidEdge) return;
    final banner = _banners[_activeIndex];
    if (widget.enableHaptics) HapticFeedback.mediumImpact();

    unawaited(
      widget.onOpenUrl(Uri.parse(banner.url)).catchError((_) => false),
    );

    if (!_isFlipped) {
      // Advance smoothly to the YouTube card so when the user returns from
      // Instagram, the YouTube banner is ready in place.
      await Future<void>.delayed(const Duration(milliseconds: 220));
      if (mounted && !_closing && !_isFlipped) {
        await _flipCtrl.forward();
      }
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (mounted && !_closing) {
        await _closeDialogAnimated();
      }
    }
  }

  void _onPanStart(DragStartDetails details) {
    _springBackCtrl.stop();
    setState(() => _pressing = true);
  }

  void _onPanUpdate(DragUpdateDetails details, double cardSize) {
    if (_flipCtrl.isAnimating || _closing) return;
    setState(() {
      _touchTiltY = (_touchTiltY + details.delta.dx / cardSize * 0.55).clamp(-0.28, 0.28);
      _touchTiltX = (_touchTiltX - details.delta.dy / cardSize * 0.55).clamp(-0.24, 0.24);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final vx = details.velocity.pixelsPerSecond.dx;
    final vy = details.velocity.pixelsPerSecond.dy;
    setState(() => _pressing = false);

    if ((vx.abs() > 540 || vy < -680) && !_flipCtrl.isAnimating && !_closing) {
      _touchTiltX = 0;
      _touchTiltY = 0;
      _handleDismissOrNext();
      return;
    }

    _springStartX = _touchTiltX;
    _springStartY = _touchTiltY;
    _springBackCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final tokens = context.tokens;
    final reduceMotion =
        media.disableAnimations || tokens.motionDuration(100).inMilliseconds == 0;
    final safeHeight = media.size.height - media.padding.top - media.padding.bottom;
    final cardWidth = math
        .min(media.size.width - 48, math.max(220.0, safeHeight - 170.0))
        .clamp(220.0, 344.0);
    // Both banner assets are normalized to 1024x1004 so they align identically.
    final cardHeight = cardWidth * (1004.0 / 1024.0);
    final squircleRadius = cardWidth * 0.112;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleDismissOrNext();
        }
      },
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _enterCtrl,
            _flipCtrl,
            _ambientCtrl,
            _exitCtrl,
          ]),
          builder: (context, _) {
            final enterT = reduceMotion
                ? 1.0
                : Curves.easeOutBack.transform(_enterCtrl.value);
            final enterOpacity = reduceMotion
                ? 1.0
                : Curves.easeOut.transform((_enterCtrl.value / 0.55).clamp(0.0, 1.0));
            final exitT = reduceMotion
                ? 0.0
                : Curves.easeInCubic.transform(_exitCtrl.value);

            final flipT = reduceMotion
                ? (_isFlipped ? 1.0 : 0.0)
                : Curves.easeInOutCubic.transform(_flipCtrl.value);
            final rawFlipAngle = flipT * math.pi;
            final showBack = rawFlipAngle >= (math.pi / 2);
            // Keep Y-rotation within [-pi/2, pi/2] so back face renders upright
            // in a single perspective Transform without hit-test inversion bugs.
            final flipAngle = showBack ? (rawFlipAngle - math.pi) : rawFlipAngle;
            final spec = _banners[showBack ? 1 : 0];

            // Ambient levitation & holographic light sweep.
            final phase = _ambientCtrl.value * math.pi * 2;
            final floatY = reduceMotion ? 0.0 : math.sin(phase) * 5.0;
            final idleTiltY = reduceMotion ? 0.0 : math.sin(phase * 0.5) * 0.042;
            final idleTiltX = reduceMotion ? 0.0 : math.cos(phase) * 0.032;
            final sheenPhase = ((_ambientCtrl.value * 1.45) % 1.0);

            // 3D perspective transform composition.
            final enterScale = (0.64 + 0.36 * enterT).clamp(0.5, 1.08);
            final exitScale = 1.0 - 0.28 * exitT;
            final pressScale = _pressing ? 0.965 : 1.0;
            final flipLiftScale = 1.0 + math.sin(rawFlipAngle) * 0.10;
            final totalScale = enterScale * exitScale * pressScale * flipLiftScale;

            final enterTranslateY = (1 - enterT) * 76.0;
            final exitTranslateY = -exitT * 36.0;
            final combinedRotX =
                ((1 - enterT) * 0.44) + idleTiltX + _touchTiltX - (exitT * 0.32);
            final combinedRotY =
                ((1 - enterT) * -0.34) + idleTiltY + _touchTiltY + flipAngle;
            final combinedRotZ = (1 - enterT) * -0.05;

            final backdropAlpha =
                (enterOpacity * (1.0 - exitT)).clamp(0.0, 1.0);
            const limeGlow = Color(0xFF99FF00);
            final blendAccent = Color.lerp(
                  _banners[0].accentGlow,
                  _banners[1].accentGlow,
                  flipT,
                ) ??
                spec.accentGlow;

            final sigma = (12.0 * backdropAlpha).clamp(0.0, 14.0);

            return Stack(
              fit: StackFit.expand,
              children: [
                // Frosted cinema glass barrier
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _handleDismissOrNext,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.74 * backdropAlpha),
                    ),
                  ),
                ),

                // Centered 3D Promo Stage
                SafeArea(
                  child: Center(
                    child: Opacity(
                      opacity: backdropAlpha,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Aligned Top Header Row (Step pill + Close ×)
                          SizedBox(
                            width: cardWidth,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  child: Container(
                                    key: ValueKey(spec.id),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF121814).withValues(alpha: 0.88),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: limeGlow.withValues(alpha: 0.45),
                                        width: 1.1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: blendAccent.withValues(alpha: 0.25),
                                          blurRadius: 14,
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(spec.icon, size: 14, color: limeGlow),
                                        const SizedBox(width: 6),
                                        Text(
                                          '${showBack ? 2 : 1} / 2  •  ${spec.platformLabel}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.7,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Tooltip(
                                  message: showBack ? 'Close' : 'Close & Next',
                                  child: Material(
                                    color: const Color(0xFF141B16).withValues(alpha: 0.92),
                                    shape: CircleBorder(
                                      side: BorderSide(
                                        color: limeGlow.withValues(alpha: 0.55),
                                        width: 1.2,
                                      ),
                                    ),
                                    elevation: 8,
                                    child: InkWell(
                                      key: const Key('social_promo_close_btn'),
                                      customBorder: const CircleBorder(),
                                      onTap: _handleDismissOrNext,
                                      child: const SizedBox(
                                        width: 38,
                                        height: 38,
                                        child: Icon(
                                          Icons.close_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Dynamic 3D Perspective Card + Ambient Glow Aura
                          Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              // Multi-layer radial neon halo behind 3D card
                              IgnorePointer(
                                child: Container(
                                  width: cardWidth * 0.94,
                                  height: cardHeight * 0.94,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(squircleRadius),
                                    boxShadow: [
                                      BoxShadow(
                                        color: limeGlow.withValues(
                                          alpha: 0.34 * backdropAlpha,
                                        ),
                                        blurRadius: 48,
                                        spreadRadius: 4,
                                      ),
                                      BoxShadow(
                                        color: blendAccent.withValues(
                                          alpha: 0.28 * backdropAlpha,
                                        ),
                                        blurRadius: 62,
                                        spreadRadius: -4,
                                        offset: const Offset(12, -10),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // 3D Transformed Interactive Card
                              Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.identity()
                                  ..setEntry(3, 2, 0.00145)
                                  ..translateByDouble(
                                    0,
                                    enterTranslateY + exitTranslateY + floatY,
                                    0,
                                    1,
                                  )
                                  ..scaleByDouble(totalScale, totalScale, 1, 1)
                                  ..rotateX(combinedRotX)
                                  ..rotateY(combinedRotY)
                                  ..rotateZ(combinedRotZ),
                                child: GestureDetector(
                                  key: Key('social_promo_card_${spec.id}'),
                                  behavior: HitTestBehavior.opaque,
                                  onTapDown: (_) => setState(() => _pressing = true),
                                  onTapCancel: () => setState(() => _pressing = false),
                                  onTapUp: (_) => setState(() => _pressing = false),
                                  onTap: _handleBannerTap,
                                  onPanStart: _onPanStart,
                                  onPanUpdate: (d) => _onPanUpdate(d, cardWidth),
                                  onPanEnd: _onPanEnd,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(squircleRadius),
                                    child: SizedBox(
                                      width: cardWidth,
                                      height: cardHeight,
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          IndexedStack(
                                            index: showBack ? 1 : 0,
                                            sizing: StackFit.expand,
                                            children: [
                                              Image.asset(
                                                _banners[0].assetPath,
                                                fit: BoxFit.cover,
                                                filterQuality: FilterQuality.high,
                                              ),
                                              Image.asset(
                                                _banners[1].assetPath,
                                                fit: BoxFit.cover,
                                                filterQuality: FilterQuality.high,
                                              ),
                                            ],
                                          ),
                                          // Animated diagonal holographic glass sheen
                                          if (!reduceMotion)
                                            IgnorePointer(
                                              child: CustomPaint(
                                                painter: _HolographicSweepPainter(
                                                  progress: sheenPhase,
                                                  tiltShift: _touchTiltY * 0.6,
                                                ),
                                              ),
                                            ),
                                          // Dynamic 3D specular edge catchlight during rotation
                                          if (!reduceMotion)
                                            IgnorePointer(
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  borderRadius: BorderRadius.circular(squircleRadius),
                                                  border: Border.all(
                                                    color: Colors.white.withValues(
                                                      alpha: (0.14 + math.sin(rawFlipAngle).abs() * 0.36).clamp(0.0, 0.5),
                                                    ),
                                                    width: 1.2,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Dynamic floating 3D floor shadow reacting to levitation
                          IgnorePointer(
                            child: Container(
                              width: cardWidth * (0.68 - (floatY * 0.008)),
                              height: 12,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: RadialGradient(
                                  colors: [
                                    limeGlow.withValues(alpha: 0.34 * backdropAlpha),
                                    Colors.black.withValues(alpha: 0.55 * backdropAlpha),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Aligned Footer Bar: Step Dots + Action Button
                          SizedBox(
                            width: cardWidth,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: List.generate(_banners.length, (i) {
                                    final active = i == (showBack ? 1 : 0);
                                    return AnimatedContainer(
                                      duration: const Duration(milliseconds: 260),
                                      margin: const EdgeInsets.only(right: 6),
                                      width: active ? 24 : 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(999),
                                        color: active
                                            ? limeGlow
                                            : Colors.white.withValues(alpha: 0.32),
                                        boxShadow: active
                                            ? [
                                                BoxShadow(
                                                  color: limeGlow.withValues(alpha: 0.6),
                                                  blurRadius: 8,
                                                ),
                                              ]
                                            : null,
                                      ),
                                    );
                                  }),
                                ),
                                TextButton.icon(
                                  key: const Key('social_promo_next_btn'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.10),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                      side: BorderSide(
                                        color: Colors.white.withValues(alpha: 0.22),
                                      ),
                                    ),
                                  ),
                                  onPressed: _handleDismissOrNext,
                                  icon: Icon(
                                    showBack
                                        ? Icons.check_rounded
                                        : Icons.flip_rounded,
                                    size: 16,
                                    color: limeGlow,
                                  ),
                                  label: Text(
                                    spec.nextHint,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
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
    );
  }
}

class _HolographicSweepPainter extends CustomPainter {
  final double progress;
  final double tiltShift;

  const _HolographicSweepPainter({
    required this.progress,
    this.tiltShift = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Only sweep across roughly two-thirds of the cycle, leaving a clean pause
    if (progress > 0.65) return;
    final t = progress / 0.65;
    final diagX = (-0.5 + t * 2.0) + tiltShift;

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(diagX - 0.35, -1.0),
        end: Alignment(diagX + 0.35, 1.0),
        colors: [
          Colors.transparent,
          const Color(0xFFCCFF66).withValues(alpha: 0.08),
          Colors.white.withValues(alpha: 0.20),
          const Color(0xFFCCFF66).withValues(alpha: 0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _HolographicSweepPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.tiltShift != tiltShift;
}
