import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/design_tokens.dart';
import 'new_year_character.dart';
import 'new_year_celebration.dart';
import 'new_year_countdown.dart';

/// New Year banner carousel (Rohit, 2026-12-28 reference image:
/// "Countdown live chalna chahiye upar. Aur pages swap hone chahiye
/// countdown ke.").
///
/// Upar 3 pages auto-swap (~4 second) + haath se swipe, neeche dots:
/// 1. Happy New Year 2027 — Rohit ka character, patakhe background.
/// 2. Bada LIVE countdown (har second tick, carousel chalte hue bhi).
/// 3. Naye saal ke naye apps explore karo (sachha text, koi fake
///    offer/claim nahi) — tap par discover/apps.
///
/// Sirf 1 January 2027 ke din tak rehta hai; 2 January aate hi
/// countdown/banner/celebration sab khud hat jata hai (Rohit).
class NewYearBannerCarousel extends StatefulWidget {
  const NewYearBannerCarousel({super.key, this.nowProvider, this.onExplore});

  final DateTime Function()? nowProvider;

  /// Page 3 tap par apps/discover kholna (discover screen deta hai).
  final VoidCallback? onExplore;

  @override
  State<NewYearBannerCarousel> createState() => _NewYearBannerCarouselState();
}

class _NewYearBannerCarouselState extends State<NewYearBannerCarousel>
    with SingleTickerProviderStateMixin {
  static const _pageCount = 3;
  final _pageController = PageController();
  late final AnimationController _autoSwap;
  int _page = 0;
  bool _reduceMotion = false;

  DateTime get _now => widget.nowProvider?.call() ?? newYearNow();

  @override
  void initState() {
    super.initState();
    // Timer.periodic ki jagah AnimationController (countdown jaisa hi)
    // taaki widget test mein pending-timer fail na aaye.
    _autoSwap =
        AnimationController(vsync: this, duration: const Duration(seconds: 4))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _nextPage();
          });
  }

  void _nextPage() {
    if (!mounted) return;
    final next = (_page + 1) % _pageCount;
    _pageController.animateToPage(
      next,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _autoSwap.stop();
    } else if (!_autoSwap.isAnimating) {
      _autoSwap.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _autoSwap.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phase = newYearPhaseFor(_now);
    if (phase == NewYearPhase.hidden) return const SizedBox.shrink();
    final lime = KadakColors.primaryAccent;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            // Auto-adjust: chhoti screen par thoda chhota banner.
            final height = constraints.maxWidth < 340 ? 162.0 : 172.0;
            return SizedBox(
              height: height,
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) {
                  setState(() => _page = index);
                  // Swipe ho ya auto, agli swap poore 4 second baad.
                  if (!_reduceMotion) _autoSwap.forward(from: 0);
                },
                children: [
                  _characterPage(context, lime, phase),
                  _countdownPage(lime, phase),
                  _explorePage(lime),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _pageCount; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == _page
                      ? lime
                      : Colors.white.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _shell({required Widget child, VoidCallback? onTap}) {
    final lime = KadakColors.primaryAccent;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF05070C), Color(0xFF0B1626), Color(0xFF07130A)],
          ),
          border: Border.all(color: lime.withValues(alpha: 0.6), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: lime.withValues(alpha: 0.18),
              blurRadius: 22,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            const Positioned.fill(child: _FireworksBackdrop()),
            child,
          ],
        ),
      ),
    );
  }

  Widget _characterPage(BuildContext context, Color lime, NewYearPhase phase) {
    return _shell(
      onTap: () => NewYearCelebrationScreen.show(
        context,
        preview: phase == NewYearPhase.countdown,
      ),
      child: Row(
        children: [
          // Rohit ka character, baayein taraf bada.
          SizedBox(
            width: 118,
            child: Image.memory(
              _characterBytes,
              fit: BoxFit.cover,
              height: double.infinity,
              gaplessPlayback: true,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 14, 12),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Happy',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        fontStyle: FontStyle.italic,
                        height: 1,
                      ),
                    ),
                    Text(
                      'New Year',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: lime,
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        height: 1.05,
                        shadows: [
                          Shadow(
                            color: lime.withValues(alpha: 0.6),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                    ),
                    const Text(
                      '2027',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        height: 1.02,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'New Year, New Apps! 💚',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _countdownPage(Color lime, NewYearPhase phase) {
    return _shell(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.calendar_month_rounded, color: lime, size: 18),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    'New Year 2027 Countdown',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF2D55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            NewYearLiveCountdownBoxes(nowProvider: widget.nowProvider),
          ],
        ),
      ),
    );
  }

  Widget _explorePage(Color lime) {
    return _shell(
      onTap: widget.onExplore,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: lime.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: lime.withValues(alpha: 0.55)),
              ),
              child: Icon(Icons.redeem_rounded, color: lime, size: 34),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Naye Saal, Naye Apps 🎁',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Naye saal ke naye free apps explore karo',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: lime,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Explore Karo',
                          style: TextStyle(
                            color: KadakColors.onAccent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(width: 5),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: KadakColors.onAccent,
                          size: 15,
                        ),
                      ],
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

Uint8List get _characterBytes => base64Decode(newYearCharacterJpegBase64);

/// Bade neon-lime number wale 4 boxes (Days/Hours/Minutes/Seconds),
/// har second LIVE tick — carousel swap ke dauraan bhi rukta nahi,
/// kyunki iska apna controller hai.
class NewYearLiveCountdownBoxes extends StatefulWidget {
  const NewYearLiveCountdownBoxes({super.key, this.nowProvider, this.compact});

  final DateTime Function()? nowProvider;
  final bool? compact;

  @override
  State<NewYearLiveCountdownBoxes> createState() =>
      _NewYearLiveCountdownBoxesState();
}

class _NewYearLiveCountdownBoxesState extends State<NewYearLiveCountdownBoxes>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _shownSecond = -1;

  DateTime get _now => widget.nowProvider?.call() ?? newYearNow();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..addListener(_onTick);
  }

  void _onTick() {
    final second = _now.millisecondsSinceEpoch ~/ 1000;
    if (second == _shownSecond) return;
    _shownSecond = second;
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lime = KadakColors.primaryAccent;
    final r = newYearRemaining(_now);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = widget.compact ?? constraints.maxWidth < 320;
        return Row(
          children: [
            _box(r.days, 'Days', compact, lime),
            const SizedBox(width: 8),
            _box(r.hours, 'Hours', compact, lime),
            const SizedBox(width: 8),
            _box(r.minutes, 'Minutes', compact, lime),
            const SizedBox(width: 8),
            _box(r.seconds, 'Seconds', compact, lime),
          ],
        );
      },
    );
  }

  Widget _box(int value, String label, bool compact, Color lime) {
    final text = value.toString().padLeft(2, '0');
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: compact ? 7 : 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: lime.withValues(alpha: 0.45)),
        ),
        child: Column(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, animation) => SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, 0.45),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutBack,
                      ),
                    ),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Text(
                text,
                key: ValueKey('$label$text'),
                style: TextStyle(
                  color: lime,
                  fontSize: compact ? 24 : 32,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  height: 1.05,
                  shadows: [
                    Shadow(color: lime.withValues(alpha: 0.55), blurRadius: 12),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: compact ? 9.5 : 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Patakho wala background (fixed seed, halka — text hamesha saaf).
class _FireworksBackdrop extends StatelessWidget {
  const _FireworksBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _FireworksPainter());
  }
}

class _FireworksPainter extends CustomPainter {
  static const _colors = [
    Color(0xFFFF5DA2),
    Color(0xFFB6FF00),
    Color(0xFFFFD54F),
    Color(0xFF4FC3F7),
    Color(0xFFCE93D8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(20270101);
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var burst = 0; burst < 5; burst++) {
      final center = Offset(
        size.width * (0.12 + random.nextDouble() * 0.8),
        size.height * (0.15 + random.nextDouble() * 0.55),
      );
      final color = _colors[burst % _colors.length];
      final radius = 22 + random.nextDouble() * 30;
      for (var i = 0; i < 14; i++) {
        final angle = i / 14 * math.pi * 2;
        final inner =
            center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.35;
        final outer =
            center + Offset(math.cos(angle), math.sin(angle)) * radius;
        paint
          ..color = color.withValues(alpha: 0.5)
          ..strokeWidth = 1.6;
        canvas.drawLine(inner, outer, paint);
        paint.color = color.withValues(alpha: 0.8);
        canvas.drawCircle(outer, 1.7, paint);
      }
    }
    // Taare.
    for (var i = 0; i < 40; i++) {
      paint.color = Colors.white.withValues(
        alpha: 0.25 + random.nextDouble() * 0.5,
      );
      canvas.drawCircle(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
        0.9,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_FireworksPainter old) => false;
}
