import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../character/character_models.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';

/// Premium anime character hero (KadakStore v2.6 Phase A).
///
/// Shows a [CharacterVariantId] artwork inside a theme-tinted glow
/// ring with an entry animation, a gentle idle float + breathing loop
/// and an optional celebration particle burst (flip [celebrate] to
/// true to fire it). Motion fully respects reduced-motion settings
/// (platform disable-animations + the app's AnimationIntensity) and
/// [TickerMode] — off-screen heroes stop ticking. If the asset fails
/// to load, a code-drawn gradient avatar is shown instead.
class AnimeCharacterHero extends StatefulWidget {
  const AnimeCharacterHero({
    super.key,
    required this.variant,
    this.size = 220,
    this.themeStyle,
    this.celebrate = false,
    this.showNamePlate = false,
    this.onTap,
  });

  final CharacterVariantId variant;

  /// Square edge length of the artwork card.
  final double size;

  /// Optional theme pairing; its accent colours join the glow ring.
  final CharacterThemeStyle? themeStyle;

  /// Rising edge (false -> true) fires the celebration burst.
  final bool celebrate;

  final bool showNamePlate;
  final VoidCallback? onTap;

  @override
  State<AnimeCharacterHero> createState() => _AnimeCharacterHeroState();
}

class _AnimeCharacterHeroState extends State<AnimeCharacterHero>
    with TickerProviderStateMixin {
  late final AnimationController _entry;
  late final AnimationController _idle;
  late final AnimationController _burst;
  bool _motionAllowed = true;

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _burst = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.celebrate) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fireBurst());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        context.tokens.animationIntensity == AnimationIntensity.reduced;
    // TickerMode mutes tickers automatically; checking it explicitly
    // also lets us park the idle loop instead of burning frames.
    _motionAllowed = !reduced && TickerMode.valuesOf(context).enabled;
    if (_motionAllowed) {
      if (_entry.status == AnimationStatus.dismissed) _entry.forward();
      if (!_idle.isAnimating) _idle.repeat(reverse: true);
    } else {
      _entry.value = 1;
      _idle.stop();
      _idle.value = 0.5;
    }
  }

  @override
  void didUpdateWidget(AnimeCharacterHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.celebrate && !oldWidget.celebrate) _fireBurst();
    if (widget.variant != oldWidget.variant && _motionAllowed) {
      _entry.forward(from: 0.35);
    }
  }

  void _fireBurst() {
    if (!mounted || !_motionAllowed) return;
    _burst.forward(from: 0);
  }

  @override
  void dispose() {
    _entry.dispose();
    _idle.dispose();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final variant = widget.variant;
    final ringA = widget.themeStyle?.accent ?? variant.primary;
    final ringB = widget.themeStyle?.companion ?? tokens.primary;
    final radius = BorderRadius.circular(widget.size * 0.14);

    final card = Container(
      width: widget.size,
      height: widget.size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [ringA, variant.primary, ringB],
        ),
        boxShadow: [
          BoxShadow(
            color: variant.primary.withValues(alpha: 0.45),
            blurRadius: 28,
            spreadRadius: 2,
          ),
          BoxShadow(
            color: ringB.withValues(alpha: 0.25),
            blurRadius: 44,
            spreadRadius: 6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              variant.assetPath,
              fit: BoxFit.cover,
              semanticLabel: '${variant.displayName} — ${variant.title}',
              errorBuilder: (_, _, _) =>
                  CharacterFallbackAvatar(variant: variant),
            ),
            if (widget.showNamePlate)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 26, 14, 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        variant.displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                      Text(
                        variant.title,
                        style: TextStyle(
                          color: variant.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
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

    final animated = AnimatedBuilder(
      animation: Listenable.merge([_entry, _idle]),
      builder: (context, child) {
        final entryT = Curves.easeOutBack.transform(_entry.value);
        final idleT = Curves.easeInOut.transform(_idle.value);
        final floatY = (idleT - 0.5) * 10;
        final breathe = 1 + (idleT - 0.5) * 0.05;
        return Opacity(
          opacity: _entry.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, floatY + (1 - entryT) * 22),
            child: Transform.scale(
              scale: (0.88 + 0.12 * entryT) * breathe,
              child: child,
            ),
          ),
        );
      },
      child: card,
    );

    return Semantics(
      label: '${variant.displayName}, ${variant.title}',
      image: true,
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: widget.size + 36,
          height: widget.size + 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              animated,
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _burst,
                  builder: (context, _) {
                    if (_burst.value == 0 || _burst.value == 1) {
                      return const SizedBox.shrink();
                    }
                    return CustomPaint(
                      size: Size(widget.size + 36, widget.size + 36),
                      painter: _CelebrationBurstPainter(
                        progress: _burst.value,
                        colors: [variant.primary, ringA, ringB],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Code-drawn fallback if a character asset is missing: gradient
/// canvas, orbiting ring, variant icon and monogram. Never a blank box.
class CharacterFallbackAvatar extends StatelessWidget {
  const CharacterFallbackAvatar({super.key, required this.variant});

  final CharacterVariantId variant;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF050505),
            variant.secondary.withValues(alpha: 0.55),
            const Color(0xFF050505),
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: variant.primary, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: variant.primary.withValues(alpha: 0.5),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: Icon(variant.icon, size: 44, color: variant.primary),
            ),
            const SizedBox(height: 12),
            Text(
              variant.displayName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            Text(
              variant.dayLabel,
              style: TextStyle(
                color: variant.primary,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CelebrationBurstPainter extends CustomPainter {
  const _CelebrationBurstPainter({
    required this.progress,
    required this.colors,
  });

  final double progress;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.min(size.width, size.height) / 2;
    final eased = Curves.easeOutCubic.transform(progress);
    final alpha = (1 - progress).clamp(0.0, 1.0);
    const count = 30;
    for (var i = 0; i < count; i++) {
      // Deterministic golden-angle spread — no Random, stable frames.
      final angle = i * 2.399963 + (i.isEven ? 0.35 : -0.2);
      final distance =
          maxRadius * (0.35 + 0.65 * eased) * (0.75 + 0.25 * math.sin(i * 1.7));
      final pos =
          center +
          Offset(math.cos(angle) * distance, math.sin(angle) * distance);
      final color = colors[i % colors.length].withValues(alpha: alpha);
      final paint = Paint()..color = color;
      if (i % 3 == 0) {
        // Spark streak pointing outward.
        final tail =
            center +
            Offset(
              math.cos(angle) * (distance - 14),
              math.sin(angle) * (distance - 14),
            );
        canvas.drawLine(
          tail,
          pos,
          paint
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawCircle(pos, 2.2 + (i % 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_CelebrationBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.colors != colors;
}
