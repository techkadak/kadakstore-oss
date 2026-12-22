import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/animations/kadak_motion_tokens.dart';
import '../models/cleaner_models.dart';

class KadakCleanerMascot extends StatefulWidget {
  final MascotState state;
  final double size;
  final VoidCallback? onTap;
  final String? badgeText;

  const KadakCleanerMascot({
    super.key,
    required this.state,
    this.size = 148,
    this.onTap,
    this.badgeText,
  });

  @override
  State<KadakCleanerMascot> createState() => _KadakCleanerMascotState();
}

class _KadakCleanerMascotState extends State<KadakCleanerMascot>
    with TickerProviderStateMixin {
  late final AnimationController _loopCtrl;
  late final AnimationController _pokeCtrl;

  @override
  void initState() {
    super.initState();
    _loopCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _pokeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_loopCtrl, context);
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    _pokeCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _pokeCtrl.forward(from: 0);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([_loopCtrl, _pokeCtrl]),
              builder: (context, _) {
                final pokeBounce = math.sin(_pokeCtrl.value * math.pi) * 0.14;
                return Transform.scale(
                  scale: 1.0 + pokeBounce,
                  child: CustomPaint(
                    size: Size.square(widget.size),
                    painter: _AnimeMascot3DPainter(
                      state: widget.state,
                      t: _loopCtrl.value,
                      poke: _pokeCtrl.value,
                    ),
                  ),
                );
              },
            ),
            if (widget.badgeText != null && widget.badgeText!.isNotEmpty)
              Positioned(
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        _accentForState(widget.state),
                        const Color(0xFF7C3AED),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: _accentForState(
                          widget.state,
                        ).withValues(alpha: 0.25),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Text(
                    widget.badgeText!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _accentForState(MascotState s) => switch (s) {
    MascotState.scanning => const Color(0xFFA855F7),
    MascotState.searching => const Color(0xFF8B5CF6),
    MascotState.cleaning => const Color(0xFF35D399),
    MascotState.success => const Color(0xFF35D399),
    MascotState.warning => const Color(0xFFF59E0B),
    MascotState.permission => const Color(0xFF8B5CF6),
    _ => const Color(0xFFA855F7),
  };
}

class _AnimeMascot3DPainter extends CustomPainter {
  final MascotState state;
  final double t;
  final double poke;

  const _AnimeMascot3DPainter({
    required this.state,
    required this.t,
    required this.poke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final unit = size.width / 140.0;
    final angle = t * math.pi * 2;

    final primaryGlow = switch (state) {
      MascotState.scanning => const Color(0xFFA855F7),
      MascotState.searching => const Color(0xFFC084FC),
      MascotState.thinking => const Color(0xFFA78BFA),
      MascotState.cleaning => const Color(0xFF35D399),
      MascotState.success => const Color(0xFF34D399),
      MascotState.warning => const Color(0xFFFB923C),
      MascotState.permission => const Color(0xFF8B5CF6),
      _ => const Color(0xFFA78BFA),
    };

    // Vertical float per contextual state
    final bobY = switch (state) {
      MascotState.success => -math.sin(angle * 2).abs() * 8 * unit,
      MascotState.cleaning => math.sin(angle * 3) * 4 * unit,
      MascotState.warning => math.sin(angle * 4) * 2.5 * unit,
      _ => math.sin(angle) * 4.5 * unit,
    };

    final leanX = switch (state) {
      MascotState.searching => 3.5 * unit,
      MascotState.cleaning => math.sin(angle * 3) * 4 * unit,
      MascotState.warning => math.sin(angle * 5) * 2.5 * unit,
      _ => 0.0,
    };

    // 1. Soft 3D Aura Halo + Orbital Scanner Ring
    final haloPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [
              primaryGlow.withValues(alpha: 0.22),
              const Color(0xFF7C3AED).withValues(alpha: 0.16),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(center: Offset(cx, cy), radius: 66 * unit),
          );
    canvas.drawCircle(Offset(cx, cy), 66 * unit, haloPaint);

    if (state == MascotState.scanning ||
        state == MascotState.permission ||
        state == MascotState.cleaning) {
      final ringPaint = Paint()
        ..color = primaryGlow.withValues(alpha: 0.40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * unit;
      canvas.save();
      canvas.translate(cx, cy + 4 * unit);
      canvas.rotate(angle);
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset.zero,
          width: 112 * unit,
          height: 112 * unit,
        ),
        0,
        math.pi * 0.72,
        false,
        ringPaint,
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset.zero,
          width: 112 * unit,
          height: 112 * unit,
        ),
        math.pi,
        math.pi * 0.65,
        false,
        ringPaint..color = const Color(0xFFA855F7).withValues(alpha: 0.25),
      );
      canvas.restore();
    }

    // Ground soft shadow
    final shadowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [Colors.black.withValues(alpha: 0.28), Colors.transparent],
          ).createShader(
            Rect.fromCenter(
              center: Offset(cx, cy + 56 * unit),
              width: 68 * unit - bobY * 0.7,
              height: 16 * unit,
            ),
          );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + 56 * unit),
        width: 68 * unit - bobY * 0.7,
        height: 16 * unit,
      ),
      shadowPaint,
    );

    // Move character group
    canvas.save();
    canvas.translate(cx + leanX, cy + bobY);

    // 2. Back Fluffy Anime Twin-Tails (Violet -> Cyan 3D gradient spheres)
    void drawTwinTail(double side) {
      final sway = math.sin(angle + side) * 2.5 * unit;
      final tailCenter = Offset(side * 33 * unit, -12 * unit + sway);
      final tailUpper = Offset(side * 27 * unit, -22 * unit + sway * 0.5);
      final tailPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [
            const Color(0xFF67E8F9),
            const Color(0xFF4F46E5),
            const Color(0xFF312E81),
          ],
        ).createShader(Rect.fromCircle(center: tailCenter, radius: 17 * unit));
      canvas.drawCircle(tailCenter, 15 * unit, tailPaint);
      canvas.drawCircle(tailUpper, 11 * unit, tailPaint);
    }

    drawTwinTail(-1);
    drawTwinTail(1);

    // 3. 3D Cyber Hoodie / Suit Body
    final bodyRect = Rect.fromCenter(
      center: Offset(0, 26 * unit),
      width: 44 * unit,
      height: 44 * unit,
    );
    final bodyRRect = RRect.fromRectAndRadius(
      bodyRect,
      Radius.circular(18 * unit),
    );
    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFFFFFFFF),
          const Color(0xFFE0F2FE),
          const Color(0xFF93C5FD),
        ],
      ).createShader(bodyRect);
    canvas.drawRRect(bodyRRect, bodyPaint);

    // Neon chest core badge
    final chestCore = Offset(0, 22 * unit);
    canvas.drawCircle(
      chestCore,
      7.5 * unit,
      Paint()
        ..shader = RadialGradient(
          colors: [primaryGlow, const Color(0xFF6366F1)],
        ).createShader(Rect.fromCircle(center: chestCore, radius: 8 * unit)),
    );
    canvas.drawCircle(
      chestCore,
      3.5 * unit,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );

    // Collar jacket accent
    final collarPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
      ).createShader(Rect.fromLTWH(-18 * unit, 4 * unit, 36 * unit, 12 * unit));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, 9 * unit),
          width: 34 * unit,
          height: 10 * unit,
        ),
        Radius.circular(5 * unit),
      ),
      collarPaint,
    );

    // 4. Articulated Left & Right 3D Arms
    void drawArm(double x, double y, double rotRad, Color cuffColor) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotRad);
      final armRect = Rect.fromLTWH(-5 * unit, 0, 10 * unit, 22 * unit);
      canvas.drawRRect(
        RRect.fromRectAndRadius(armRect, Radius.circular(5 * unit)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF60A5FA), Color(0xFF4F46E5)],
          ).createShader(armRect),
      );
      canvas.drawCircle(
        Offset(0, 23 * unit),
        5.5 * unit,
        Paint()..color = const Color(0xFFFFDFC4),
      );
      canvas.drawCircle(
        Offset(0, 18 * unit),
        4.8 * unit,
        Paint()..color = cuffColor,
      );
      canvas.restore();
    }

    final leftArmAngle = switch (state) {
      MascotState.welcome => 0.35,
      MascotState.cleaning => -0.85 + math.sin(angle * 3) * 0.45,
      MascotState.success => -2.4 + math.sin(angle * 2) * 0.25,
      MascotState.permission => -0.7,
      _ => 0.22 + math.sin(angle) * 0.08,
    };
    final rightArmAngle = switch (state) {
      MascotState.welcome => -2.25 + math.sin(angle * 3) * 0.42,
      MascotState.searching => -1.35 + math.cos(angle * 2) * 0.2,
      MascotState.thinking => -1.9,
      MascotState.cleaning => -0.65 + math.sin(angle * 3) * 0.45,
      MascotState.success => 2.4 - math.sin(angle * 2) * 0.25,
      MascotState.warning => -1.8,
      _ => -0.22 - math.sin(angle) * 0.08,
    };

    drawArm(-20 * unit, 12 * unit, leftArmAngle, primaryGlow);
    drawArm(20 * unit, 12 * unit, rightArmAngle, primaryGlow);

    // 5. 3D Chibi Anime Head with Soft Subsurface Gradient
    final headCenter = Offset(0, -14 * unit);
    final headRect = Rect.fromCenter(
      center: headCenter,
      width: 50 * unit,
      height: 46 * unit,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(headRect, Radius.circular(22 * unit)),
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.35),
          colors: const [
            Color(0xFFFFEFE2),
            Color(0xFFFFD8BD),
            Color(0xFFF3B796),
          ],
        ).createShader(headRect),
    );

    // Front Anime Bangs
    final bangsPath = Path()
      ..moveTo(-25 * unit, -17 * unit)
      ..quadraticBezierTo(-24 * unit, -39 * unit, 0, -40 * unit)
      ..quadraticBezierTo(24 * unit, -39 * unit, 25 * unit, -17 * unit)
      ..quadraticBezierTo(15 * unit, -28 * unit, 8 * unit, -20 * unit)
      ..quadraticBezierTo(2 * unit, -30 * unit, -6 * unit, -20 * unit)
      ..quadraticBezierTo(-15 * unit, -29 * unit, -25 * unit, -17 * unit)
      ..close();
    canvas.drawPath(
      bangsPath,
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF22D3EE), Color(0xFF4F46E5), Color(0xFF312E81)],
            ).createShader(
              Rect.fromLTWH(-26 * unit, -41 * unit, 52 * unit, 26 * unit),
            ),
    );

    // Cute Hair Gloss Highlight
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(-4 * unit, -32 * unit),
        width: 22 * unit,
        height: 9 * unit,
      ),
      math.pi * 1.08,
      math.pi * 0.72,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.4 * unit,
    );

    // 6. Signature Oversized Neon Headphones (Inspired by Ref Image 1)
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(0, -17 * unit),
        width: 56 * unit,
        height: 54 * unit,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..shader =
            const LinearGradient(
              colors: [Color(0xFF06B6D4), Color(0xFF8B5CF6)],
            ).createShader(
              Rect.fromLTWH(-28 * unit, -45 * unit, 56 * unit, 30 * unit),
            )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2 * unit
        ..strokeCap = StrokeCap.round,
    );
    for (final side in [-1.0, 1.0]) {
      final cupCenter = Offset(side * 27 * unit, -14 * unit);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: cupCenter,
            width: 11 * unit,
            height: 18 * unit,
          ),
          Radius.circular(5 * unit),
        ),
        Paint()
          ..shader =
              LinearGradient(
                colors: [primaryGlow, const Color(0xFF4F46E5)],
              ).createShader(
                Rect.fromCenter(
                  center: cupCenter,
                  width: 12 * unit,
                  height: 18 * unit,
                ),
              ),
      );
      canvas.drawCircle(
        cupCenter,
        3.2 * unit,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }

    // 7. Expressive Anime Eyes + Cheeks + Mouth
    final blinkCycle = t % 1.0;
    final isBlinking =
        (blinkCycle > 0.91 && blinkCycle < 0.96) || poke > 0.25 && poke < 0.6;

    // Blush cheeks
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(side * 14 * unit, -8 * unit),
          width: 7 * unit,
          height: 3.8 * unit,
        ),
        Paint()..color = const Color(0xFFFB7185).withValues(alpha: 0.35),
      );
    }

    void drawEye(double side) {
      final ex = side * 10 * unit;
      final ey = -13 * unit;
      if (state == MascotState.success) {
        // Happy ^ ^ eyes
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(ex, ey + 1 * unit),
            width: 9 * unit,
            height: 8 * unit,
          ),
          math.pi * 1.15,
          math.pi * 0.7,
          false,
          Paint()
            ..color = const Color(0xFF1E1B4B)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 2.5 * unit,
        );
        return;
      }
      if (isBlinking) {
        canvas.drawLine(
          Offset(ex - 4.5 * unit, ey),
          Offset(ex + 4.5 * unit, ey),
          Paint()
            ..color = const Color(0xFF1E1B4B)
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 2.4 * unit,
        );
        return;
      }

      // Glossy 3D anime iris
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(ex, ey),
          width: 9.5 * unit,
          height: 11 * unit,
        ),
        Paint()..color = const Color(0xFF0F172A),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(ex, ey + 1.2 * unit),
          width: 7.4 * unit,
          height: 7.4 * unit,
        ),
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [const Color(0xFF312E81), primaryGlow],
              ).createShader(
                Rect.fromCenter(
                  center: Offset(ex, ey),
                  width: 8 * unit,
                  height: 8 * unit,
                ),
              ),
      );
      // Big anime specular sparkle
      canvas.drawCircle(
        Offset(ex - 2.0 * unit, ey - 2.2 * unit),
        2.1 * unit,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        Offset(ex + 1.8 * unit, ey + 2.0 * unit),
        1.0 * unit,
        Paint()..color = Colors.white.withValues(alpha: 0.85),
      );
    }

    drawEye(-1);
    drawEye(1);

    // Cyber Scanner Visor Overlay (Scanning / Welcome / Searching shades vibe)
    if (state == MascotState.scanning || state == MascotState.searching) {
      final visorRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -13 * unit),
          width: 38 * unit,
          height: 12 * unit,
        ),
        Radius.circular(6 * unit),
      );
      canvas.drawRRect(
        visorRect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0xFF06B6D4).withValues(alpha: 0.42),
              const Color(0xFF8B5CF6).withValues(alpha: 0.36),
            ],
          ).createShader(visorRect.outerRect),
      );
      canvas.drawRRect(
        visorRect,
        Paint()
          ..color = const Color(0xFF67E8F9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 * unit,
      );
    }

    // Mouth Expression
    final mouthPaint = Paint()
      ..color = const Color(0xFF9F1239)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.0 * unit;
    switch (state) {
      case MascotState.warning:
        canvas.drawCircle(
          Offset(0, -3.5 * unit),
          2.6 * unit,
          Paint()..color = const Color(0xFF9F1239),
        );
      case MascotState.thinking:
        canvas.drawLine(
          Offset(-3 * unit, -3.5 * unit),
          Offset(3 * unit, -4.5 * unit),
          mouthPaint,
        );
      case MascotState.welcome:
      case MascotState.success:
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(0, -4.5 * unit),
            width: 9 * unit,
            height: 7 * unit,
          ),
          0.15,
          math.pi - 0.3,
          true,
          Paint()..color = const Color(0xFFF43F5E),
        );
      default:
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(0, -5 * unit),
            width: 8 * unit,
            height: 5.5 * unit,
          ),
          0.2,
          math.pi - 0.4,
          false,
          mouthPaint,
        );
    }

    // 8. Contextual Floating Props per State
    switch (state) {
      case MascotState.scanning:
        // Sweeping holographic beam downward
        final beamY = (math.sin(angle * 2) * 0.5 + 0.5) * 44 * unit;
        final beamPaint = Paint()
          ..shader =
              LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFFA855F7).withValues(alpha: 0.70),
                  Colors.transparent,
                ],
              ).createShader(
                Rect.fromLTWH(
                  -40 * unit,
                  -6 * unit + beamY,
                  80 * unit,
                  4 * unit,
                ),
              );
        canvas.drawRect(
          Rect.fromLTWH(-38 * unit, -6 * unit + beamY, 76 * unit, 3.2 * unit),
          beamPaint,
        );

      case MascotState.searching:
        // Neon magnifying lens panning over files
        final lx = 26 * unit + math.cos(angle * 2) * 7 * unit;
        final ly = -2 * unit + math.sin(angle * 2) * 6 * unit;
        canvas.drawCircle(
          Offset(lx, ly),
          10 * unit,
          Paint()..color = const Color(0xFFA855F7).withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          Offset(lx, ly),
          10 * unit,
          Paint()
            ..color = const Color(0xFFA855F7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5 * unit,
        );
        canvas.drawLine(
          Offset(lx + 7 * unit, ly + 7 * unit),
          Offset(lx + 14 * unit, ly + 14 * unit),
          Paint()
            ..color = const Color(0xFF6366F1)
            ..strokeWidth = 3.5 * unit
            ..strokeCap = StrokeCap.round,
        );

      case MascotState.thinking:
        // Orbiting thought nodes (?)
        for (int i = 0; i < 3; i++) {
          final r = (2.8 + i * 1.4) * unit;
          final oy =
              -28 * unit - i * 8 * unit + math.sin(angle * 2 + i) * 2 * unit;
          canvas.drawCircle(
            Offset(24 * unit + i * 5 * unit, oy),
            r,
            Paint()..color = const Color(0xFFA78BFA).withValues(alpha: 0.85),
          );
        }

      case MascotState.cleaning:
        // Glowing plasma broom / vacuum particles rising cleanly
        final sweepX = math.sin(angle * 3) * 14 * unit;
        canvas.drawLine(
          Offset(-18 * unit + sweepX * 0.4, 18 * unit),
          Offset(26 * unit + sweepX, 42 * unit),
          Paint()
            ..color = const Color(0xFFB6FF00)
            ..strokeWidth = 3.2 * unit
            ..strokeCap = StrokeCap.round,
        );
        for (int i = 0; i < 6; i++) {
          final pt = (t + i / 6.0) % 1.0;
          final px = (-20 + (i * 9) % 40) * unit + math.sin(pt * 6) * 4 * unit;
          final py = (38 - pt * 66) * unit;
          canvas.drawCircle(
            Offset(px, py),
            (2.2 + (i % 2)) * unit,
            Paint()..color = primaryGlow.withValues(alpha: (1 - pt) * 0.9),
          );
        }

      case MascotState.success:
        // Celebratory sparkle confetti + neon star burst
        const colors = [
          Color(0xFF34D399),
          Color(0xFFB6FF00),
          Color(0xFFA78BFA),
          Color(0xFFFBBF24),
        ];
        for (int i = 0; i < 8; i++) {
          final theta = (i / 8.0) * math.pi * 2 + angle * 0.4;
          final dist = (42 + math.sin(angle * 2 + i) * 6) * unit;
          canvas.drawCircle(
            Offset(math.cos(theta) * dist, -6 * unit + math.sin(theta) * dist),
            3.0 * unit,
            Paint()..color = colors[i % colors.length],
          );
        }

      case MascotState.warning:
        // Floating glowing amber alert badge
        final wy = -38 * unit + math.sin(angle * 4) * 3 * unit;
        final tri = Path()
          ..moveTo(28 * unit, wy - 9 * unit)
          ..lineTo(37 * unit, wy + 7 * unit)
          ..lineTo(19 * unit, wy + 7 * unit)
          ..close();
        canvas.drawPath(tri, Paint()..color = const Color(0xFFF59E0B));
        canvas.drawCircle(
          Offset(28 * unit, wy + 4 * unit),
          1.4 * unit,
          Paint()..color = Colors.white,
        );
        canvas.drawLine(
          Offset(28 * unit, wy - 3 * unit),
          Offset(28 * unit, wy + 1 * unit),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 2.0 * unit
            ..strokeCap = StrokeCap.round,
        );

      case MascotState.permission:
        // Floating holographic security shield
        final sy = 8 * unit + math.sin(angle * 2) * 3 * unit;
        final shield = Path()
          ..moveTo(-34 * unit, sy - 10 * unit)
          ..lineTo(-24 * unit, sy - 6 * unit)
          ..lineTo(-25 * unit, sy + 6 * unit)
          ..lineTo(-34 * unit, sy + 12 * unit)
          ..lineTo(-43 * unit, sy + 6 * unit)
          ..lineTo(-44 * unit, sy - 6 * unit)
          ..close();
        canvas.drawPath(
          shield,
          Paint()
            ..shader =
                const LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFFA855F7)],
                ).createShader(
                  Rect.fromLTWH(
                    -44 * unit,
                    sy - 10 * unit,
                    20 * unit,
                    22 * unit,
                  ),
                ),
        );
        canvas.drawPath(
          shield,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5 * unit,
        );

      default:
        // Subtle floating cyber sparkles in idle/welcome
        for (int i = 0; i < 3; i++) {
          final theta = angle + i * 2.1;
          canvas.drawCircle(
            Offset(
              math.cos(theta) * 42 * unit,
              -12 * unit + math.sin(theta * 2) * 14 * unit,
            ),
            2.2 * unit,
            Paint()..color = primaryGlow.withValues(alpha: 0.7),
          );
        }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AnimeMascot3DPainter old) =>
      old.state != state || old.t != t || old.poke != poke;
}
