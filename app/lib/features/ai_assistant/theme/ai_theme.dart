import 'dart:ui';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../models/ai_models.dart';

class AiThemeTokens {
  final AiThemePreset preset;
  final bool isDark;
  final Color bgTop;
  final Color bgBottom;
  final Color glowPrimary;
  final Color glowSecondary;
  final Color cardBg;
  final Color cardBorder;
  final Color userBubbleStart;
  final Color userBubbleEnd;
  final Color assistantBubbleBg;
  final Color accent;
  final Color accentAlt;
  final Color textPrimary;
  final Color textSecondary;
  final double blurSigma;
  final bool drawCyberGrid;

  const AiThemeTokens({
    required this.preset,
    required this.isDark,
    required this.bgTop,
    required this.bgBottom,
    required this.glowPrimary,
    required this.glowSecondary,
    required this.cardBg,
    required this.cardBorder,
    required this.userBubbleStart,
    required this.userBubbleEnd,
    required this.assistantBubbleBg,
    required this.accent,
    required this.accentAlt,
    required this.textPrimary,
    required this.textSecondary,
    this.blurSigma = 18.0,
    this.drawCyberGrid = false,
  });

  static AiThemeTokens resolve(AiThemePreset preset) {
    switch (preset) {
      case AiThemePreset.liquidGlass:
        return const AiThemeTokens(
          preset: AiThemePreset.liquidGlass,
          isDark: false,
          bgTop: Color(0xFFF3ECFA),
          bgBottom: Color(0xFFE3F0FC),
          glowPrimary: Color(0xFFF7A8D8),
          glowSecondary: Color(0xFF7CD4FF),
          cardBg: Color(0xB8FFFFFF),
          cardBorder: Color(0x99FFFFFF),
          userBubbleStart: Color(0xFF7D5FFF),
          userBubbleEnd: Color(0xFFE86AD0),
          assistantBubbleBg: Color(0xCCFFFFFF),
          accent: Color(0xFF6B4EFF),
          accentAlt: Color(0xFFEC59B8),
          textPrimary: Color(0xFF1A1633),
          textSecondary: Color(0xFF5D577A),
          blurSigma: 22,
        );
      case AiThemePreset.auroraGradient:
        return const AiThemeTokens(
          preset: AiThemePreset.auroraGradient,
          isDark: false,
          bgTop: Color(0xFFFDF3EA),
          bgBottom: Color(0xFFEBF6FA),
          glowPrimary: Color(0xFF64C8FF),
          glowSecondary: Color(0xFFFF8F5C),
          cardBg: Color(0xC8FFFFFF),
          cardBorder: Color(0xAAFFFFFF),
          userBubbleStart: Color(0xFFFF7A45),
          userBubbleEnd: Color(0xFF28B5F4),
          assistantBubbleBg: Color(0xD6FFFFFF),
          accent: Color(0xFFFF6D3F),
          accentAlt: Color(0xFF1CA6E8),
          textPrimary: Color(0xFF191D26),
          textSecondary: Color(0xFF5A6270),
          blurSigma: 20,
        );
      case AiThemePreset.pastelAi:
        return const AiThemeTokens(
          preset: AiThemePreset.pastelAi,
          isDark: false,
          bgTop: Color(0xFFF5F0FF),
          bgBottom: Color(0xFFFEEFF8),
          glowPrimary: Color(0xFFB59CFF),
          glowSecondary: Color(0xFFFFB2DC),
          cardBg: Color(0xD9FFFFFF),
          cardBorder: Color(0xFFE9E0FF),
          userBubbleStart: Color(0xFF7F68FF),
          userBubbleEnd: Color(0xFFA77BFF),
          assistantBubbleBg: Color(0xEBFFFFFF),
          accent: Color(0xFF745BFF),
          accentAlt: Color(0xFFF279C0),
          textPrimary: Color(0xFF1F1A3D),
          textSecondary: Color(0xFF675F88),
          blurSigma: 16,
        );
      case AiThemePreset.deepSpace:
        return const AiThemeTokens(
          preset: AiThemePreset.deepSpace,
          isDark: true,
          bgTop: Color(0xFF070B19),
          bgBottom: Color(0xFF101936),
          glowPrimary: Color(0xFF3A7BFF),
          glowSecondary: Color(0xFF8E55FF),
          cardBg: Color(0x8A151E3B),
          cardBorder: Color(0x456B8BFF),
          userBubbleStart: Color(0xFF356BFF),
          userBubbleEnd: Color(0xFF7C4DFF),
          assistantBubbleBg: Color(0xBD131B33),
          accent: Color(0xFF5C9DFF),
          accentAlt: Color(0xFFAC7DFF),
          textPrimary: Color(0xFFF3F6FF),
          textSecondary: Color(0xFF9EADD6),
          blurSigma: 18,
        );
      case AiThemePreset.darkNeon:
        return const AiThemeTokens(
          preset: AiThemePreset.darkNeon,
          isDark: true,
          bgTop: Color(0xFF070A0F),
          bgBottom: Color(0xFF0D131D),
          glowPrimary: Color(0xFF00F0FF),
          glowSecondary: Color(0xFF9BFF00),
          cardBg: Color(0xB2111824),
          cardBorder: Color(0x5500F0FF),
          userBubbleStart: Color(0xFF00C2FF),
          userBubbleEnd: Color(0xFF0077FF),
          assistantBubbleBg: Color(0xCF121923),
          accent: Color(0xFF00F0FF),
          accentAlt: Color(0xFFB4FF29),
          textPrimary: Color(0xFFF5FBFF),
          textSecondary: Color(0xFF8EA7BD),
          blurSigma: 14,
        );
      case AiThemePreset.purpleGalaxy:
        return const AiThemeTokens(
          preset: AiThemePreset.purpleGalaxy,
          isDark: true,
          bgTop: Color(0xFF140B29),
          bgBottom: Color(0xFF0D071B),
          glowPrimary: Color(0xFF9D4EDD),
          glowSecondary: Color(0xFF3EE5FF),
          cardBg: Color(0x8C231542),
          cardBorder: Color(0x52B983FF),
          userBubbleStart: Color(0xFF7C4DFF),
          userBubbleEnd: Color(0xFFC850FF),
          assistantBubbleBg: Color(0xC21F133A),
          accent: Color(0xFFB983FF),
          accentAlt: Color(0xFF3EE5FF),
          textPrimary: Color(0xFFF9F6FF),
          textSecondary: Color(0xFFB6A8D6),
          blurSigma: 20,
        );
      case AiThemePreset.minimalWhite:
        return const AiThemeTokens(
          preset: AiThemePreset.minimalWhite,
          isDark: false,
          bgTop: Color(0xFFFAFAFC),
          bgBottom: Color(0xFFF1F3F6),
          glowPrimary: Color(0xFFDCE4F2),
          glowSecondary: Color(0xFFE7ECF5),
          cardBg: Color(0xF2FFFFFF),
          cardBorder: Color(0xFFE1E5EC),
          userBubbleStart: Color(0xFF171A21),
          userBubbleEnd: Color(0xFF2D3340),
          assistantBubbleBg: Color(0xFFFFFFFF),
          accent: Color(0xFF181B22),
          accentAlt: Color(0xFF4C6FFF),
          textPrimary: Color(0xFF111318),
          textSecondary: Color(0xFF666D7A),
          blurSigma: 8,
        );
      case AiThemePreset.cyberAi:
        return const AiThemeTokens(
          preset: AiThemePreset.cyberAi,
          isDark: true,
          bgTop: Color(0xFF090714),
          bgBottom: Color(0xFF170B28),
          glowPrimary: Color(0xFFFF2E93),
          glowSecondary: Color(0xFF00F5D4),
          cardBg: Color(0xB3151029),
          cardBorder: Color(0x6600F5D4),
          userBubbleStart: Color(0xFFFF2E93),
          userBubbleEnd: Color(0xFF7B2CBF),
          assistantBubbleBg: Color(0xCC130E24),
          accent: Color(0xFF00F5D4),
          accentAlt: Color(0xFFFF2E93),
          textPrimary: Color(0xFFFDF8FF),
          textSecondary: Color(0xFFB6A5CE),
          blurSigma: 14,
          drawCyberGrid: true,
        );
    }
  }
}

const kCharacterAccentColors = <Color>[
  Color(0xFF42E8FF), // Cyan Neon
  Color(0xFFA76BFF), // Cosmic Purple
  Color(0xFF47F0B2), // Aurora Mint
  Color(0xFFFF8F5C), // Solar Peach
  Color(0xFFFF59B2), // Rose Quartz
  Color(0xFFC8F904), // Kadak Lime Volt
];

class AiThemeBackdrop extends StatelessWidget {
  final AiThemeTokens theme;
  final Widget child;

  const AiThemeBackdrop({
    super.key,
    required this.theme,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.bgTop, theme.bgBottom],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            left: -50,
            child: _GlowBlob(color: theme.glowPrimary.withValues(alpha: theme.isDark ? 0.26 : 0.34), size: 280),
          ),
          Positioned(
            bottom: 80,
            right: -70,
            child: _GlowBlob(color: theme.glowSecondary.withValues(alpha: theme.isDark ? 0.24 : 0.30), size: 300),
          ),
          if (theme.drawCyberGrid)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _CyberGridPainter(color: theme.accent.withValues(alpha: 0.08)),
                ),
              ),
            ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  final Color color;
  final double size;
  const _GlowBlob({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 52, sigmaY: 52),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      ),
    );
  }
}

class _CyberGridPainter extends CustomPainter {
  final Color color;
  _CyberGridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 0.8;
    const step = 32.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _CyberGridPainter oldDelegate) => oldDelegate.color != color;
}

class AiGlassCard extends StatelessWidget {
  final AiThemeTokens theme;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Color? borderColorOverride;

  const AiGlassCard({
    super.key,
    required this.theme,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 22,
    this.onTap,
    this.borderColorOverride,
  });

  @override
  Widget build(BuildContext context) {
    final card = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: theme.blurSigma, sigmaY: theme.blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: theme.cardBg,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColorOverride ?? theme.cardBorder,
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: (theme.isDark ? Colors.black : theme.accent).withValues(alpha: theme.isDark ? 0.28 : 0.08),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: card,
      ),
    );
  }
}
