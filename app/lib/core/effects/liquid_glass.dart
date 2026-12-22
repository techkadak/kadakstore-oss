// Credit: MeeTube (yashoncode/meetube, GPLv3) ke UI effects ko
// Dart/Flutter mein port kiya gaya hai — Java code seedha copy-paste
// nahi chalta kyunki KadakStore Flutter hai, isliye wahi technique,
// spring numbers aur timing Dart mein utaare gaye hain. Lens
// refraction ka andaaz Kyant ke backdrop project (Apache-2.0) se
// prerit hai. KadakStore bhi open-source hai, licence ke saath.
import 'dart:math' as math;
import 'dart:ui';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/kadak_theme.dart';
import 'effects_config.dart';
import 'kadak_motion_fx.dart';

/// Liquid Glass surface — MeeTube ke numbers par:
/// backdrop blur 8dp, saturation 1.5x, tint #121212 40%, kinare par
/// 24dp gehra refraction band, 7-rang chromatic dispersion, 45°
/// rim light (safed 50%), grain ~4%.
///
/// Sach seema: Flutter mein backdrop ko fragment shader se sample
/// nahi kar sakte, isliye asal lens-bend ki jagah kinare par
/// dispersion band + rim light se wahi andaaz banaya hai. Blur aur
/// saturation asal live backdrop par hain (BackdropFilter).
class LiquidGlass extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  /// Blur sigma — glass 8, disc 12, pill 28, page 24 (source).
  final double blurSigma;
  final Color? tint;
  final bool showDispersion;

  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.padding = EdgeInsets.zero,
    this.blurSigma = 8,
    this.tint,
    this.showDispersion = true,
  });

  /// Saturation 1.5x ka color matrix.
  static ColorFilter saturationFilter(double saturation) {
    const lumR = 0.213;
    const lumG = 0.715;
    const lumB = 0.072;
    final inv = 1 - saturation;
    return ColorFilter.matrix(<double>[
      lumR * inv + saturation, lumG * inv, lumB * inv, 0, 0, //
      lumR * inv, lumG * inv + saturation, lumB * inv, 0, 0, //
      lumR * inv, lumG * inv, lumB * inv + saturation, 0, 0, //
      0, 0, 0, 1, 0,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fx = KadakEffectsScope.of(context);
    final performance = KadakPerformance.of(context);
    final isLight = tokens.premiumColorTheme.isLight;
    final radius = BorderRadius.circular(borderRadius);
    final effectiveTint =
        tint ??
        (isLight
            ? Colors.white.withValues(alpha: 0.45)
            : const Color(0xFF121212).withValues(alpha: 0.40));

    final sigma = performance.blurSigmaFor(blurSigma);
    final useBlur = fx.liquidGlass && sigma > 0.5;

    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: useBlur
            ? effectiveTint
            : tokens.surface.withValues(alpha: isLight ? 0.96 : 0.92),
        border: Border.all(color: tokens.border, width: 1),
      ),
      child: child,
    );

    if (fx.liquidGlass) {
      surface = Stack(
        children: [
          surface,
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _GlassRimPainter(
                  borderRadius: borderRadius,
                  isLight: isLight,
                  dispersion: showDispersion,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (!useBlur) {
      return ClipRRect(borderRadius: radius, child: surface);
    }

    // Pehle saturation, phir blur — source ka order yahi hai.
    final filter = ImageFilter.compose(
      outer: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      inner: saturationFilter(1.5),
    );
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(filter: filter, child: surface),
    );
  }
}

/// Rim light + grain + dispersion band painter.
class _GlassRimPainter extends CustomPainter {
  final double borderRadius;
  final bool isLight;
  final bool dispersion;

  const _GlassRimPainter({
    required this.borderRadius,
    required this.isLight,
    required this.dispersion,
  });

  static const List<Color> _bands = [
    Color(0xFFFF3B30),
    Color(0xFFFF9500),
    Color(0xFFFFCC00),
    Color(0xFF34C759),
    Color(0xFF32ADE6),
    Color(0xFF007AFF),
    Color(0xFFAF52DE),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.75),
      Radius.circular(math.max(0, borderRadius - 0.75)),
    );

    // 45° rim light: upar-bayein tez, neeche-dayein halki.
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: isLight ? 0.65 : 0.50),
          Colors.white.withValues(alpha: 0.08),
          Colors.white.withValues(alpha: 0.22),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, rimPaint);

    // Refraction band: kinare se 24dp andar tak halki chamak,
    // dispersion ke 7 rang sabse bahari kinare par.
    if (dispersion && size.shortestSide > 48) {
      for (var i = 0; i < _bands.length; i++) {
        final inset = 1.5 + i * 1.1;
        final band = RRect.fromRectAndRadius(
          rect.deflate(inset),
          Radius.circular(math.max(0, borderRadius - inset)),
        );
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = _bands[i].withValues(alpha: 0.10);
        canvas.drawRRect(band, paint);
      }
      final innerGlow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
        ..color = Colors.white.withValues(alpha: isLight ? 0.10 : 0.05);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.deflate(6),
          Radius.circular(math.max(0, borderRadius - 6)),
        ),
        innerGlow,
      );
    }

    // Grain ~4%: deterministic noise dots, har frame same.
    final grainPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.04)
      ..strokeWidth = 1.0;
    final random = math.Random(42);
    final dots = (size.width * size.height / 900).clamp(12, 220).round();
    final points = <Offset>[];
    for (var i = 0; i < dots; i++) {
      points.add(
        Offset(
          random.nextDouble() * size.width,
          random.nextDouble() * size.height,
        ),
      );
    }
    canvas.drawPoints(PointMode.points, points, grainPaint);
  }

  @override
  bool shouldRepaint(_GlassRimPainter oldDelegate) =>
      oldDelegate.borderRadius != borderRadius ||
      oldDelegate.isLight != isLight ||
      oldDelegate.dispersion != dispersion;
}

/// Glass sheet ka dabba — style Settings se (Glass/AMOLED/Mist).
/// Enter 250ms emphasized-decelerate, exit 200ms.
class KadakGlassSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const KadakGlassSheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fx = KadakEffectsScope.of(context);
    final handle = Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: tokens.textSecondary.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
    final content = Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [handle, child],
      ),
    );

    switch (fx.sheetStyle) {
      case GlassSheetStyle.amoled:
        return Container(
          decoration: const BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: content,
        );
      case GlassSheetStyle.mist:
        return LiquidGlass(
          borderRadius: 28,
          blurSigma: 24,
          tint: tokens.surface.withValues(alpha: 0.55),
          child: content,
        );
      case GlassSheetStyle.glass:
        return LiquidGlass(borderRadius: 28, blurSigma: 24, child: content);
    }
  }
}

/// Glass sheet kholo — enter/exit timing source wali.
Future<T?> showKadakGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  final reduced = fxReducedMotion(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    sheetAnimationStyle: reduced
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: KadakMotionFx.enter,
            reverseDuration: KadakMotionFx.exit,
            curve: KadakMotionFx.emphasizedDecelerate,
            reverseCurve: KadakMotionFx.emphasizedAccelerate,
          ),
    builder: (sheetContext) => KadakGlassSheet(child: builder(sheetContext)),
  );
}
