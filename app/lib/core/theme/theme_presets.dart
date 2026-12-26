// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'theme_models.dart';

class PresetPalette {
  final Brightness defaultBrightness;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color bgTop;
  final Color bgBottom;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final CardAppearance suggestedCard;

  /// Deprecated (v3.6.0): asal nav `navDesign` se banta hai; ye sirf
  /// purane preset data ke liye rakha hai, apply nahi hota.
  final NavBarStyle suggestedNav;
  final FontFamilyChoice suggestedFont;
  // Full-UI character applied when the preset is selected in Theme Studio,
  // so choosing a theme restyles shapes/layout/canvas — not just colours.
  final double suggestedCornerRadius;
  final CanvasEffectStyle suggestedCanvasEffect;
  final ButtonChipShape suggestedButtonShape;
  final HomeLayoutStyle suggestedHomeLayout;
  final AppIconShape suggestedIconShape;
  final double suggestedGlassBlur;
  final double suggestedBorderThickness;
  final double suggestedShadowDepth;
  final bool useGlow;
  final bool dotMatrix;
  final bool neoBrutalist;
  final bool folderTabs;
  final bool pastelBloom;

  const PresetPalette({
    required this.defaultBrightness,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.bgTop,
    required this.bgBottom,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    this.suggestedCard = CardAppearance.glass,
    this.suggestedNav = NavBarStyle.floatingGlass,
    this.suggestedFont = FontFamilyChoice.spaceGrotesk,
    this.suggestedCornerRadius = 20.0,
    this.suggestedCanvasEffect = CanvasEffectStyle.glowOrbs,
    this.suggestedButtonShape = ButtonChipShape.pill,
    this.suggestedHomeLayout = HomeLayoutStyle.detailedList,
    this.suggestedIconShape = AppIconShape.squircle,
    this.suggestedGlassBlur = 14.0,
    this.suggestedBorderThickness = 1.2,
    this.suggestedShadowDepth = 1.0,
    this.useGlow = false,
    this.dotMatrix = false,
    this.neoBrutalist = false,
    this.folderTabs = false,
    this.pastelBloom = false,
  });

  /// Applies this preset's full UI character (colours via [preset], plus
  /// card/nav/font, corner radius, canvas effect, button shape, home layout,
  /// icon shape, glass blur, border thickness and shadow depth) onto
  /// [config]. Unrelated user preferences (animation intensity, greeting,
  /// startup tab, download style, etc.) are preserved; custom colour
  /// overrides are cleared so the preset palette shows as designed.
  ThemeStudioConfig applyTo(ThemeStudioConfig config, ThemePresetId preset) {
    return config.copyWith(
      preset: preset,
      themeMode: defaultBrightness == Brightness.light
          ? ThemeModeChoice.light
          : ThemeModeChoice.dark,
      cardAppearance: suggestedCard,
      fontFamily: suggestedFont,
      cornerRadius: suggestedCornerRadius,
      canvasEffect: suggestedCanvasEffect,
      buttonChipShape: suggestedButtonShape,
      homeLayout: suggestedHomeLayout,
      iconShape: suggestedIconShape,
      glassBlurSigma: suggestedGlassBlur,
      borderThickness: suggestedBorderThickness,
      shadowDepth: suggestedShadowDepth,
      customPrimaryArgb: () => null,
      customSecondaryArgb: () => null,
      customBackgroundArgb: () => null,
      customAccentArgb: () => null,
    );
  }
}

PresetPalette paletteForPreset(
  ThemePresetId preset, {
  required Brightness targetBrightness,
  ColorScheme? dynamicScheme,
}) {
  final isDark = targetBrightness == Brightness.dark;
  switch (preset) {
    case ThemePresetId.liquidGlass:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFF38BDF8),
              secondary: Color(0xFFA78BFA),
              accent: Color(0xFF22D3EE),
              bgTop: Color(0xFF070B18),
              bgBottom: Color(0xFF0E172E),
              surface: Color(0xB8141F38),
              surfaceAlt: Color(0xCC1B2A4A),
              border: Color(0x44BAE6FD),
              textPrimary: Color(0xFFF8FAFC),
              textSecondary: Color(0xFF94A3B8),
              useGlow: true,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFF0284C7),
              secondary: Color(0xFF7C3AED),
              accent: Color(0xFF06B6D4),
              bgTop: Color(0xFFEFF6FF),
              bgBottom: Color(0xFFF5F3FF),
              surface: Color(0xCCFFFFFF),
              surfaceAlt: Color(0xE6F8FAFC),
              border: Color(0x5538BDF8),
              textPrimary: Color(0xFF0F172A),
              textSecondary: Color(0xFF475569),
            );

    case ThemePresetId.darkAmoled:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFF60A5FA),
        secondary: Color(0xFF34D399),
        accent: Color(0xFF38BDF8),
        bgTop: Color(0xFF000000),
        bgBottom: Color(0xFF000000),
        surface: Color(0xFF0A0A0D),
        surfaceAlt: Color(0xFF121218),
        border: Color(0xFF22222B),
        textPrimary: Color(0xFFFFFFFF),
        textSecondary: Color(0xFF9CA3AF),
        suggestedCard: CardAppearance.outlined,
      );

    case ThemePresetId.lightMinimal:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFF111827),
        secondary: Color(0xFF2563EB),
        accent: Color(0xFF0EA5E9),
        bgTop: Color(0xFFFAFAFC),
        bgBottom: Color(0xFFF3F4F6),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFF9FAFB),
        border: Color(0xFFE5E7EB),
        textPrimary: Color(0xFF111827),
        textSecondary: Color(0xFF6B7280),
        suggestedCard: CardAppearance.outlined,
        suggestedNav: NavBarStyle.minimalFlat,
        suggestedFont: FontFamilyChoice.inter,
      );

    case ThemePresetId.nothingOs:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFD71921),
              secondary: Color(0xFFE5E7EB),
              accent: Color(0xFFFF3B30),
              bgTop: Color(0xFF0B0B0C),
              bgBottom: Color(0xFF141416),
              surface: Color(0xFF161619),
              surfaceAlt: Color(0xFF1F1F24),
              border: Color(0xFF2E2E35),
              textPrimary: Color(0xFFF9FAFB),
              textSecondary: Color(0xFF9CA3AF),
              suggestedCard: CardAppearance.outlined,
              suggestedNav: NavBarStyle.capsuleDock,
              suggestedFont: FontFamilyChoice.jetbrainsMono,
              dotMatrix: true,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFFD71921),
              secondary: Color(0xFF111111),
              accent: Color(0xFFD71921),
              bgTop: Color(0xFFF5F5F3),
              bgBottom: Color(0xFFEBEBE7),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF1F1ED),
              border: Color(0xFFD4D4CE),
              textPrimary: Color(0xFF111111),
              textSecondary: Color(0xFF52525B),
              suggestedCard: CardAppearance.outlined,
              suggestedFont: FontFamilyChoice.jetbrainsMono,
              dotMatrix: true,
            );

    case ThemePresetId.iosGlass:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFF0A84FF),
              secondary: Color(0xFF5E5CE6),
              accent: Color(0xFF64D2FF),
              bgTop: Color(0xFF101218),
              bgBottom: Color(0xFF1B1F2B),
              surface: Color(0xAA262B38),
              surfaceAlt: Color(0xCC313747),
              border: Color(0x33FFFFFF),
              textPrimary: Color(0xFFFFFFFF),
              textSecondary: Color(0xFFAEAEB2),
              suggestedFont: FontFamilyChoice.inter,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFF007AFF),
              secondary: Color(0xFF5856D6),
              accent: Color(0xFF32ADE6),
              bgTop: Color(0xFFF2F2F7),
              bgBottom: Color(0xFFE5E5EA),
              surface: Color(0xCCFDFDFE),
              surfaceAlt: Color(0xE6FFFFFF),
              border: Color(0x44000000),
              textPrimary: Color(0xFF1C1C1E),
              textSecondary: Color(0xFF636366),
              suggestedFont: FontFamilyChoice.inter,
            );

    case ThemePresetId.cyberpunk:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFFFCEE0A),
        secondary: Color(0xFF00F0FF),
        accent: Color(0xFFFF0055),
        bgTop: Color(0xFF080711),
        bgBottom: Color(0xFF150B24),
        surface: Color(0xCC161129),
        surfaceAlt: Color(0xE01F173B),
        border: Color(0x8800F0FF),
        textPrimary: Color(0xFFF8FAFC),
        textSecondary: Color(0xFFA5B4FC),
        suggestedNav: NavBarStyle.neonRail,
        useGlow: true,
      );

    case ThemePresetId.neonTech:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFF00FFA3),
        secondary: Color(0xFF00D4FF),
        accent: Color(0xFF7C3AED),
        bgTop: Color(0xFF040B0E),
        bgBottom: Color(0xFF091A22),
        surface: Color(0xCC0D222B),
        surfaceAlt: Color(0xE0112D38),
        border: Color(0x6600FFA3),
        textPrimary: Color(0xFFECFDF5),
        textSecondary: Color(0xFF7DD3FC),
        suggestedNav: NavBarStyle.neonRail,
        useGlow: true,
      );

    case ThemePresetId.materialYou:
      if (dynamicScheme != null) {
        return PresetPalette(
          defaultBrightness: dynamicScheme.brightness,
          primary: dynamicScheme.primary,
          secondary: dynamicScheme.secondary,
          accent: dynamicScheme.tertiary,
          bgTop: dynamicScheme.surface,
          bgBottom: dynamicScheme.surfaceContainerLow,
          surface: dynamicScheme.surfaceContainer,
          surfaceAlt: dynamicScheme.surfaceContainerHigh,
          border: dynamicScheme.outlineVariant,
          textPrimary: dynamicScheme.onSurface,
          textSecondary: dynamicScheme.onSurfaceVariant,
          suggestedCard: CardAppearance.elevated,
        );
      }
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFA8C7FA),
              secondary: Color(0xFF7FCFFF),
              accent: Color(0xFFC2E7FF),
              bgTop: Color(0xFF111318),
              bgBottom: Color(0xFF191C22),
              surface: Color(0xFF1E222A),
              surfaceAlt: Color(0xFF282D37),
              border: Color(0xFF3E4452),
              textPrimary: Color(0xFFE2E2E9),
              textSecondary: Color(0xFFC4C6D0),
              suggestedCard: CardAppearance.elevated,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFF2B5EA7),
              secondary: Color(0xFF4E6178),
              accent: Color(0xFF00677F),
              bgTop: Color(0xFFF9F9FF),
              bgBottom: Color(0xFFEEF1F9),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFE7ECF6),
              border: Color(0xFFC4C6D0),
              textPrimary: Color(0xFF1A1C20),
              textSecondary: Color(0xFF44474F),
              suggestedCard: CardAppearance.elevated,
            );

    case ThemePresetId.midnightPurple:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFFC084FC),
        secondary: Color(0xFFF472B6),
        accent: Color(0xFF818CF8),
        bgTop: Color(0xFF0B0617),
        bgBottom: Color(0xFF180C32),
        surface: Color(0xCC1E123D),
        surfaceAlt: Color(0xE0291952),
        border: Color(0x55C084FC),
        textPrimary: Color(0xFFFAF5FF),
        textSecondary: Color(0xFFC4B5FD),
        useGlow: true,
      );

    case ThemePresetId.aurora:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFF2DD4BF),
        secondary: Color(0xFFA855F7),
        accent: Color(0xFF38BDF8),
        bgTop: Color(0xFF04141A),
        bgBottom: Color(0xFF150E29),
        surface: Color(0xB80E222C),
        surfaceAlt: Color(0xCC182F3C),
        border: Color(0x552DD4BF),
        textPrimary: Color(0xFFF0FDFA),
        textSecondary: Color(0xFF99F6E4),
        useGlow: true,
      );

    case ThemePresetId.minimalBw:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFFFFFFF),
              secondary: Color(0xFFD4D4D8),
              accent: Color(0xFFA1A1AA),
              bgTop: Color(0xFF09090B),
              bgBottom: Color(0xFF09090B),
              surface: Color(0xFF121215),
              surfaceAlt: Color(0xFF1C1C21),
              border: Color(0xFF27272A),
              textPrimary: Color(0xFFFAFAFA),
              textSecondary: Color(0xFFA1A1AA),
              suggestedCard: CardAppearance.outlined,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFF09090B),
              secondary: Color(0xFF3F3F46),
              accent: Color(0xFF18181B),
              bgTop: Color(0xFFFFFFFF),
              bgBottom: Color(0xFFFAFAFA),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF4F4F5),
              border: Color(0xFFE4E4E7),
              textPrimary: Color(0xFF09090B),
              textSecondary: Color(0xFF52525B),
              suggestedCard: CardAppearance.outlined,
            );

    case ThemePresetId.premiumDynamic:
      final hour = DateTime.now().hour;
      final daytime = hour >= 6 && hour < 18;
      return isDark
          ? PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: daytime
                  ? const Color(0xFF38BDF8)
                  : const Color(0xFFF59E0B),
              secondary: daytime
                  ? const Color(0xFF818CF8)
                  : const Color(0xFFEC4899),
              accent: daytime
                  ? const Color(0xFF2DD4BF)
                  : const Color(0xFFFB7185),
              bgTop: daytime
                  ? const Color(0xFF0A1428)
                  : const Color(0xFF140B1F),
              bgBottom: daytime
                  ? const Color(0xFF12233E)
                  : const Color(0xFF241226),
              surface: const Color(0xCC181C30),
              surfaceAlt: const Color(0xE0212742),
              border: const Color(0x44FFFFFF),
              textPrimary: const Color(0xFFF8FAFC),
              textSecondary: const Color(0xFFCBD5E1),
              useGlow: true,
            )
          : PresetPalette(
              defaultBrightness: Brightness.light,
              primary: daytime
                  ? const Color(0xFF0284C7)
                  : const Color(0xFFD97706),
              secondary: daytime
                  ? const Color(0xFF6366F1)
                  : const Color(0xFFDB2777),
              accent: const Color(0xFF0D9488),
              bgTop: const Color(0xFFF8FAFC),
              bgBottom: const Color(0xFFEEF2FF),
              surface: const Color(0xE6FFFFFF),
              surfaceAlt: const Color(0xFFF1F5F9),
              border: const Color(0x440F172A),
              textPrimary: const Color(0xFF0F172A),
              textSecondary: const Color(0xFF475569),
            );

    case ThemePresetId.neoBrutalistLime:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFFC8F904),
        secondary: Color(0xFF111111),
        accent: Color(0xFFFF5E7E),
        bgTop: Color(0xFFFDFBF5),
        bgBottom: Color(0xFFF4F8DE),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFFFFDF7),
        border: Color(0xFF111111),
        textPrimary: Color(0xFF111111),
        textSecondary: Color(0xFF4B5563),
        suggestedCard: CardAppearance.brutalist,
        suggestedNav: NavBarStyle.capsuleDock,
        suggestedFont: FontFamilyChoice.spaceGrotesk,
        suggestedCornerRadius: 12.0,
        suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
        suggestedButtonShape: ButtonChipShape.sharpBrutalist,
        suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
        suggestedIconShape: AppIconShape.roundedSquare,
        suggestedGlassBlur: 0.0,
        suggestedBorderThickness: 2.5,
        suggestedShadowDepth: 1.8,
        neoBrutalist: true,
      );

    case ThemePresetId.retroFolderBento:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFFFACC15),
        secondary: Color(0xFF7C3AED),
        accent: Color(0xFFFF4D79),
        bgTop: Color(0xFFFAF6EE),
        bgBottom: Color(0xFFFDF3D7),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFFAF8F2),
        border: Color(0xFF111111),
        textPrimary: Color(0xFF111111),
        textSecondary: Color(0xFF52525B),
        suggestedCard: CardAppearance.brutalist,
        suggestedNav: NavBarStyle.floatingGlass,
        suggestedFont: FontFamilyChoice.spaceGrotesk,
        neoBrutalist: true,
        folderTabs: true,
      );

    case ThemePresetId.bauhausDotted:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFFF5B700),
        secondary: Color(0xFF2563EB),
        accent: Color(0xFFEF4444),
        bgTop: Color(0xFFFBF7EC),
        bgBottom: Color(0xFFFDF2CA),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFFFFBEB),
        border: Color(0xFF141414),
        textPrimary: Color(0xFF141414),
        textSecondary: Color(0xFF57534E),
        suggestedCard: CardAppearance.brutalist,
        suggestedNav: NavBarStyle.capsuleDock,
        suggestedFont: FontFamilyChoice.inter,
        suggestedCornerRadius: 14.0,
        suggestedCanvasEffect: CanvasEffectStyle.cyberGrid,
        suggestedButtonShape: ButtonChipShape.sharpBrutalist,
        suggestedHomeLayout: HomeLayoutStyle.detailedList,
        suggestedIconShape: AppIconShape.roundedSquare,
        suggestedGlassBlur: 0.0,
        suggestedBorderThickness: 2.2,
        suggestedShadowDepth: 1.6,
        dotMatrix: true,
        neoBrutalist: true,
      );

    case ThemePresetId.studyBloomPastel:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFF8B6CE8),
        secondary: Color(0xFFF28DB2),
        accent: Color(0xFF5CC8A8),
        bgTop: Color(0xFFF5EFFD),
        bgBottom: Color(0xFFFCF7F1),
        surface: Color(0xF5FFFFFF),
        surfaceAlt: Color(0xFFF6F1FE),
        border: Color(0xFFE4D9FB),
        textPrimary: Color(0xFF2D2442),
        textSecondary: Color(0xFF6E6288),
        suggestedCard: CardAppearance.elevated,
        suggestedNav: NavBarStyle.capsuleDock,
        suggestedFont: FontFamilyChoice.inter,
        useGlow: true,
        pastelBloom: true,
      );

    case ThemePresetId.berryCreamVelvet:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFF5B0A2B),
        secondary: Color(0xFFFED0AA),
        accent: Color(0xFFE05D7B),
        bgTop: Color(0xFFFFF8F5),
        bgBottom: Color(0xFFFBECEE),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFFAE4E7),
        border: Color(0xFFF1CFD4),
        textPrimary: Color(0xFF3A071B),
        textSecondary: Color(0xFF7D4B59),
        suggestedCard: CardAppearance.elevated,
        suggestedNav: NavBarStyle.capsuleDock,
        suggestedFont: FontFamilyChoice.spaceGrotesk,
        suggestedCornerRadius: 26.0,
        suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
        suggestedIconShape: AppIconShape.circle,
        suggestedGlassBlur: 6.0,
        suggestedBorderThickness: 1.0,
        suggestedShadowDepth: 1.1,
        useGlow: true,
        pastelBloom: true,
      );

    case ThemePresetId.voltOliveObsidian:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFFC5F82A),
        secondary: Color(0xFF7FA61B),
        accent: Color(0xFF9DF235),
        bgTop: Color(0xFF0A0F04),
        bgBottom: Color(0xFF141D07),
        surface: Color(0xFF17220B),
        surfaceAlt: Color(0xFF213010),
        border: Color(0xFF3A5219),
        textPrimary: Color(0xFFF5FCE8),
        textSecondary: Color(0xFFA7C27E),
        suggestedCard: CardAppearance.outlined,
        suggestedNav: NavBarStyle.capsuleDock,
        suggestedFont: FontFamilyChoice.spaceGrotesk,
        useGlow: true,
      );

    case ThemePresetId.mirageDesertGlass:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFF5AF46),
              secondary: Color(0xFF38C6D9),
              accent: Color(0xFFE7D9BE),
              bgTop: Color(0xFF2D312B),
              bgBottom: Color(0xFF1B1E1A),
              surface: Color(0x993E4137),
              surfaceAlt: Color(0xB84E5042),
              border: Color(0x55E7D9BE),
              textPrimary: Color(0xFFFAF6EE),
              textSecondary: Color(0xFFC9C3B4),
              suggestedCard: CardAppearance.glass,
              suggestedNav: NavBarStyle.floatingGlass,
              suggestedFont: FontFamilyChoice.inter,
              useGlow: true,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFFC67E1E),
              secondary: Color(0xFF29A8BA),
              accent: Color(0xFF706B58),
              bgTop: Color(0xFFF6F2E7),
              bgBottom: Color(0xFFDADCD5),
              surface: Color(0xCCEFECE2),
              surfaceAlt: Color(0xFFE4E0D3),
              border: Color(0x889C9888),
              textPrimary: Color(0xFF262A24),
              textSecondary: Color(0xFF5D6158),
              suggestedCard: CardAppearance.glass,
              suggestedNav: NavBarStyle.floatingGlass,
              suggestedFont: FontFamilyChoice.inter,
              useGlow: true,
            );

    case ThemePresetId.frostedMintWellness:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFF0C2D2F),
        secondary: Color(0xFF5D8783),
        accent: Color(0xFFE69138),
        bgTop: Color(0xFF7B9B96),
        bgBottom: Color(0xFFDCE5E3),
        surface: Color(0xCCEEF4F3),
        surfaceAlt: Color(0xE6FFFFFF),
        border: Color(0xAAFFFFFF),
        textPrimary: Color(0xFF0C2628),
        textSecondary: Color(0xFF3E5A58),
        suggestedCard: CardAppearance.glass,
        suggestedNav: NavBarStyle.capsuleDock,
        suggestedFont: FontFamilyChoice.inter,
        useGlow: true,
      );

    case ThemePresetId.neoTactileGlass:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFF3B82F6),
              secondary: Color(0xFF22D3EE),
              accent: Color(0xFF38BDF8),
              bgTop: Color(0xFF26303D),
              bgBottom: Color(0xFF141A22),
              surface: Color(0x99344152),
              surfaceAlt: Color(0xCC242E3B),
              border: Color(0x6638BDF8),
              textPrimary: Color(0xFFF1F5F9),
              textSecondary: Color(0xFFAAB8C8),
              suggestedCard: CardAppearance.glass,
              suggestedNav: NavBarStyle.soRoyaPill,
              suggestedFont: FontFamilyChoice.inter,
              useGlow: true,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFF2563EB),
              secondary: Color(0xFF06B6D4),
              accent: Color(0xFF38BDF8),
              bgTop: Color(0xFFE5ECF4),
              bgBottom: Color(0xFFC9D4E2),
              surface: Color(0xCCEEF3F8),
              surfaceAlt: Color(0xE6FFFFFF),
              border: Color(0xAAFFFFFF),
              textPrimary: Color(0xFF111827),
              textSecondary: Color(0xFF4B5563),
              suggestedCard: CardAppearance.glass,
              suggestedNav: NavBarStyle.soRoyaPill,
              suggestedFont: FontFamilyChoice.inter,
              useGlow: true,
            );

    case ThemePresetId.pastelEditorial:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFF6B7AFF),
        secondary: Color(0xFFC97B9B),
        accent: Color(0xFF8B5CF6),
        bgTop: Color(0xFFFFF6F3),
        bgBottom: Color(0xFFFDECE8),
        surface: Color(0xF5FFFFFF),
        surfaceAlt: Color(0xFFF9F1F4),
        border: Color(0x44C97B9B),
        textPrimary: Color(0xFF1F1D2B),
        textSecondary: Color(0xFF6E6A7C),
        suggestedCard: CardAppearance.elevated,
        suggestedNav: NavBarStyle.floatingGlass,
        suggestedFont: FontFamilyChoice.spaceGrotesk,
        suggestedCornerRadius: 26.0,
        suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.detailedList,
        suggestedIconShape: AppIconShape.roundedSquare,
        suggestedGlassBlur: 8.0,
        suggestedBorderThickness: 0.8,
        suggestedShadowDepth: 0.7,
        pastelBloom: true,
      );

    case ThemePresetId.roseGlassNoir:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFFF28B82),
        secondary: Color(0xFFE8B4B8),
        accent: Color(0xFFFFD6D6),
        bgTop: Color(0xFF281015),
        bgBottom: Color(0xFF100608),
        surface: Color(0x884A2229),
        surfaceAlt: Color(0xB85E2B34),
        border: Color(0x55F4B4B8),
        textPrimary: Color(0xFFFFF5F5),
        textSecondary: Color(0xFFE2BFC2),
        suggestedCard: CardAppearance.glass,
        suggestedNav: NavBarStyle.neonRail,
        suggestedFont: FontFamilyChoice.inter,
        suggestedCornerRadius: 24.0,
        suggestedCanvasEffect: CanvasEffectStyle.glowOrbs,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.detailedList,
        suggestedIconShape: AppIconShape.squircle,
        suggestedGlassBlur: 22.0,
        suggestedBorderThickness: 1.0,
        suggestedShadowDepth: 1.5,
        useGlow: true,
      );

    case ThemePresetId.arcDialMinimal:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFFC054D9),
        secondary: Color(0xFF38BDF8),
        accent: Color(0xFFF59E0B),
        bgTop: Color(0xFFF9FAFB),
        bgBottom: Color(0xFFEEF1F5),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFF3F4F6),
        border: Color(0xFFE5E7EB),
        textPrimary: Color(0xFF111827),
        textSecondary: Color(0xFF6B7280),
        suggestedCard: CardAppearance.outlined,
        suggestedNav: NavBarStyle.soRoyaPill,
        suggestedFont: FontFamilyChoice.inter,
      );

    case ThemePresetId.focusAuroraGlass:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFF93C5FD),
        secondary: Color(0xFFFDBA74),
        accent: Color(0xFFF472B6),
        bgTop: Color(0xFF243B82),
        bgBottom: Color(0xFFE2876B),
        surface: Color(0x44FFFFFF),
        surfaceAlt: Color(0x66FFFFFF),
        border: Color(0x77FFFFFF),
        textPrimary: Color(0xFFFFFFFF),
        textSecondary: Color(0xFFE2E8F0),
        suggestedCard: CardAppearance.glass,
        suggestedNav: NavBarStyle.soRoyaPill,
        suggestedFont: FontFamilyChoice.inter,
        suggestedCornerRadius: 24.0,
        suggestedCanvasEffect: CanvasEffectStyle.auroraMesh,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
        suggestedIconShape: AppIconShape.squircle,
        suggestedGlassBlur: 22.0,
        suggestedBorderThickness: 1.0,
        suggestedShadowDepth: 1.3,
        useGlow: true,
      );

    case ThemePresetId.warmClay3d:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFFF59E0B),
        secondary: Color(0xFFD946EF),
        accent: Color(0xFF10B981),
        bgTop: Color(0xFFE3EAF2),
        bgBottom: Color(0xFFCCD7E4),
        surface: Color(0xEBFAF3EB),
        surfaceAlt: Color(0xF5FFFFFF),
        border: Color(0xCCFFFFFF),
        textPrimary: Color(0xFF1E293B),
        textSecondary: Color(0xFF526071),
        suggestedCard: CardAppearance.glass,
        suggestedNav: NavBarStyle.capsuleDock,
        suggestedFont: FontFamilyChoice.inter,
        suggestedCornerRadius: 28.0,
        suggestedCanvasEffect: CanvasEffectStyle.glowOrbs,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
        suggestedIconShape: AppIconShape.circle,
        suggestedGlassBlur: 20.0,
        suggestedBorderThickness: 0.8,
        suggestedShadowDepth: 1.4,
        useGlow: true,
      );

    case ThemePresetId.soroyaLiquidFrost:
      return const PresetPalette(
        defaultBrightness: Brightness.light,
        primary: Color(0xFFEC4899),
        secondary: Color(0xFF6366F1),
        accent: Color(0xFFA855F7),
        bgTop: Color(0xFFEDE9FE),
        bgBottom: Color(0xFFFCE7F3),
        surface: Color(0xB8FFFFFF),
        surfaceAlt: Color(0xDDFFFFFF),
        border: Color(0xCCFFFFFF),
        textPrimary: Color(0xFF1E1B4B),
        textSecondary: Color(0xFF5B557A),
        suggestedCard: CardAppearance.glass,
        suggestedNav: NavBarStyle.soRoyaPill,
        suggestedFont: FontFamilyChoice.inter,
        suggestedCornerRadius: 28.0,
        suggestedCanvasEffect: CanvasEffectStyle.auroraMesh,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
        suggestedIconShape: AppIconShape.circle,
        suggestedGlassBlur: 24.0,
        suggestedBorderThickness: 0.8,
        suggestedShadowDepth: 1.2,
        useGlow: true,
        pastelBloom: true,
      );
    case ThemePresetId.noorRamadanGold:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFF2C14E),
              secondary: Color(0xFFB98A44),
              accent: Color(0xFFFFE3A3),
              bgTop: Color(0xFF2A1D0E),
              bgBottom: Color(0xFF140D05),
              surface: Color(0xCC3A2A14),
              surfaceAlt: Color(0xE64A3517),
              border: Color(0x66F2C14E),
              textPrimary: Color(0xFFFFF6E0),
              textSecondary: Color(0xFFD8BE8A),
              suggestedCard: CardAppearance.glass,
              suggestedNav: NavBarStyle.capsuleDock,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 26.0,
              suggestedCanvasEffect: CanvasEffectStyle.glowOrbs,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
              suggestedIconShape: AppIconShape.circle,
              suggestedGlassBlur: 18.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 1.2,
              useGlow: true,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFFD97706),
              secondary: Color(0xFF8A7A52),
              accent: Color(0xFFF59E0B),
              bgTop: Color(0xFFFBF3DF),
              bgBottom: Color(0xFFF3E7C8),
              surface: Color(0xF5FFFDF4),
              surfaceAlt: Color(0xFFF7ECD2),
              border: Color(0xFFE7D3A1),
              textPrimary: Color(0xFF3B2A12),
              textSecondary: Color(0xFF7A6A45),
              suggestedCard: CardAppearance.elevated,
              suggestedNav: NavBarStyle.capsuleDock,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 26.0,
              suggestedCanvasEffect: CanvasEffectStyle.glowOrbs,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
              suggestedIconShape: AppIconShape.circle,
              suggestedGlassBlur: 16.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 1.2,
              useGlow: true,
              pastelBloom: true,
            );

    // ---- v2.6 additions (appended; existing palettes untouched) ----
    case ThemePresetId.techKadak:
      // Signature brand: pure black + neon lime #A8FF00 + white, matching
      // the Tech Kadak Instagram identity. Dark-only by design.
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFFA8FF00),
        secondary: Color(0xFFFFFFFF),
        accent: Color(0xFFD4FF4F),
        bgTop: Color(0xFF000000),
        bgBottom: Color(0xFF050505),
        surface: Color(0xFF0D0D0D),
        surfaceAlt: Color(0xFF161616),
        border: Color(0xFF2E3B12),
        textPrimary: Color(0xFFFFFFFF),
        textSecondary: Color(0xFFA3A3A3),
        suggestedCard: CardAppearance.outlined,
        suggestedNav: NavBarStyle.neonRail,
        suggestedFont: FontFamilyChoice.spaceGrotesk,
        suggestedCornerRadius: 20.0,
        suggestedCanvasEffect: CanvasEffectStyle.glowOrbs,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.detailedList,
        suggestedIconShape: AppIconShape.squircle,
        suggestedGlassBlur: 10.0,
        suggestedBorderThickness: 1.2,
        suggestedShadowDepth: 1.0,
        useGlow: true,
      );

    case ThemePresetId.retroPixel:
      // 8-bit arcade: PICO-8-flavoured blocks, chunky borders, mono type.
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFFFF004D),
        secondary: Color(0xFF29ADFF),
        accent: Color(0xFFFFEC27),
        bgTop: Color(0xFF1A1C2C),
        bgBottom: Color(0xFF11131F),
        surface: Color(0xFF262B44),
        surfaceAlt: Color(0xFF333C57),
        border: Color(0xFF000000),
        textPrimary: Color(0xFFFFF1E8),
        textSecondary: Color(0xFFC2C3C7),
        suggestedCard: CardAppearance.brutalist,
        suggestedNav: NavBarStyle.minimalFlat,
        suggestedFont: FontFamilyChoice.jetbrainsMono,
        suggestedCornerRadius: 8.0,
        suggestedCanvasEffect: CanvasEffectStyle.cyberGrid,
        suggestedButtonShape: ButtonChipShape.sharpBrutalist,
        suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
        suggestedIconShape: AppIconShape.cutCorner,
        suggestedGlassBlur: 0.0,
        suggestedBorderThickness: 2.0,
        suggestedShadowDepth: 1.6,
        neoBrutalist: true,
        dotMatrix: true,
      );

    case ThemePresetId.animeWorld:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFFF7EB6),
              secondary: Color(0xFFA78BFA),
              accent: Color(0xFFFFE066),
              bgTop: Color(0xFF1B1035),
              bgBottom: Color(0xFF2D1B4E),
              surface: Color(0xCC2A1B4A),
              surfaceAlt: Color(0xE63A2566),
              border: Color(0x55FF7EB6),
              textPrimary: Color(0xFFFFF5FA),
              textSecondary: Color(0xFFD8B4FE),
              suggestedCard: CardAppearance.glass,
              suggestedNav: NavBarStyle.floatingGlass,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 26.0,
              suggestedCanvasEffect: CanvasEffectStyle.auroraMesh,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
              suggestedIconShape: AppIconShape.circle,
              suggestedGlassBlur: 20.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 1.2,
              useGlow: true,
              pastelBloom: true,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFFDB2777),
              secondary: Color(0xFF7C3AED),
              accent: Color(0xFFF59E0B),
              bgTop: Color(0xFFFFF0F6),
              bgBottom: Color(0xFFEDE9FE),
              surface: Color(0xF5FFFFFF),
              surfaceAlt: Color(0xFFFCE7F3),
              border: Color(0xFFF9A8D4),
              textPrimary: Color(0xFF3B1145),
              textSecondary: Color(0xFF7E5A8A),
              suggestedCard: CardAppearance.elevated,
              suggestedNav: NavBarStyle.floatingGlass,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 26.0,
              suggestedCanvasEffect: CanvasEffectStyle.auroraMesh,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
              suggestedIconShape: AppIconShape.circle,
              suggestedGlassBlur: 16.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 1.0,
              useGlow: true,
              pastelBloom: true,
            );

    case ThemePresetId.oceanBlue:
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFF0EA5E9),
              secondary: Color(0xFF22D3EE),
              accent: Color(0xFF2DD4BF),
              bgTop: Color(0xFF02131F),
              bgBottom: Color(0xFF04263B),
              surface: Color(0xCC07304A),
              surfaceAlt: Color(0xE00A4066),
              border: Color(0x5538BDF8),
              textPrimary: Color(0xFFF0F9FF),
              textSecondary: Color(0xFF7DD3FC),
              suggestedCard: CardAppearance.glass,
              suggestedNav: NavBarStyle.floatingGlass,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 24.0,
              suggestedCanvasEffect: CanvasEffectStyle.auroraMesh,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.detailedList,
              suggestedIconShape: AppIconShape.squircle,
              suggestedGlassBlur: 18.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 1.2,
              useGlow: true,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFF0369A1),
              secondary: Color(0xFF0891B2),
              accent: Color(0xFF0D9488),
              bgTop: Color(0xFFF0F9FF),
              bgBottom: Color(0xFFE0F2FE),
              surface: Color(0xE6FFFFFF),
              surfaceAlt: Color(0xFFEFF6FF),
              border: Color(0xFFBAE6FD),
              textPrimary: Color(0xFF082F49),
              textSecondary: Color(0xFF3E6B8A),
              suggestedCard: CardAppearance.glass,
              suggestedNav: NavBarStyle.floatingGlass,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 24.0,
              suggestedCanvasEffect: CanvasEffectStyle.auroraMesh,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.detailedList,
              suggestedIconShape: AppIconShape.squircle,
              suggestedGlassBlur: 16.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 1.0,
              useGlow: true,
            );

    case ThemePresetId.crimson:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFFDC143C),
        secondary: Color(0xFFF87171),
        accent: Color(0xFFFBBF24),
        bgTop: Color(0xFF140507),
        bgBottom: Color(0xFF240A0E),
        surface: Color(0xCC2B0D12),
        surfaceAlt: Color(0xE63D1219),
        border: Color(0x66DC143C),
        textPrimary: Color(0xFFFFF5F5),
        textSecondary: Color(0xFFFCA5A5),
        suggestedCard: CardAppearance.outlined,
        suggestedNav: NavBarStyle.neonRail,
        suggestedFont: FontFamilyChoice.spaceGrotesk,
        suggestedCornerRadius: 16.0,
        suggestedCanvasEffect: CanvasEffectStyle.glowOrbs,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.detailedList,
        suggestedIconShape: AppIconShape.squircle,
        suggestedGlassBlur: 12.0,
        suggestedBorderThickness: 1.2,
        suggestedShadowDepth: 1.2,
        useGlow: true,
      );

    case ThemePresetId.emerald:
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFF10B981),
        secondary: Color(0xFF34D399),
        accent: Color(0xFF6EE7B7),
        bgTop: Color(0xFF02120C),
        bgBottom: Color(0xFF06231A),
        surface: Color(0xCC0A2E21),
        surfaceAlt: Color(0xE00E3D2C),
        border: Color(0x5510B981),
        textPrimary: Color(0xFFECFDF5),
        textSecondary: Color(0xFF6EE7B7),
        suggestedCard: CardAppearance.glass,
        suggestedNav: NavBarStyle.capsuleDock,
        suggestedFont: FontFamilyChoice.inter,
        suggestedCornerRadius: 22.0,
        suggestedCanvasEffect: CanvasEffectStyle.glowOrbs,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.detailedList,
        suggestedIconShape: AppIconShape.squircle,
        suggestedGlassBlur: 16.0,
        suggestedBorderThickness: 1.0,
        suggestedShadowDepth: 1.1,
        useGlow: true,
      );

    // ---- v2.7 additions: streaming UI experiences (appended) ----
    case ThemePresetId.kadakVideo:
      // Video-first feed: neutral greys so thumbnails pop, one hot red
      // accent (#FF0033 family) for play/live/CTA moments.
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFFF0033),
              secondary: Color(0xFFF1F1F1),
              accent: Color(0xFFFF4D6D),
              bgTop: Color(0xFF0F0F0F),
              bgBottom: Color(0xFF0A0A0A),
              surface: Color(0xFF1F1F1F),
              surfaceAlt: Color(0xFF272727),
              border: Color(0xFF303030),
              textPrimary: Color(0xFFFFFFFF),
              textSecondary: Color(0xFFAAAAAA),
              suggestedCard: CardAppearance.outlined,
              suggestedNav: NavBarStyle.minimalFlat,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 12.0,
              suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.detailedList,
              suggestedIconShape: AppIconShape.roundedSquare,
              suggestedGlassBlur: 0.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 0.8,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFFD9002B),
              secondary: Color(0xFF0F0F0F),
              accent: Color(0xFFFF0033),
              bgTop: Color(0xFFFFFFFF),
              bgBottom: Color(0xFFF9F9F9),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF2F2F2),
              border: Color(0xFFE5E5E5),
              textPrimary: Color(0xFF0F0F0F),
              textSecondary: Color(0xFF606060),
              suggestedCard: CardAppearance.outlined,
              suggestedNav: NavBarStyle.minimalFlat,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 12.0,
              suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.detailedList,
              suggestedIconShape: AppIconShape.roundedSquare,
              suggestedGlassBlur: 0.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 0.8,
            );

    case ThemePresetId.kadakCinema:
      // Cinematic black canvas, deep cinema red, poster-rail corners.
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFE50914),
              secondary: Color(0xFFB00610),
              accent: Color(0xFFFF4D4D),
              bgTop: Color(0xFF000000),
              bgBottom: Color(0xFF050505),
              surface: Color(0xFF141414),
              surfaceAlt: Color(0xFF1F1F1F),
              border: Color(0xFF2A2A2A),
              textPrimary: Color(0xFFFFFFFF),
              textSecondary: Color(0xFFB3B3B3),
              suggestedCard: CardAppearance.outlined,
              suggestedNav: NavBarStyle.minimalFlat,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 8.0,
              suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
              suggestedIconShape: AppIconShape.roundedSquare,
              suggestedGlassBlur: 0.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 1.4,
              useGlow: true,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFFB00610),
              secondary: Color(0xFF7A040B),
              accent: Color(0xFFE50914),
              bgTop: Color(0xFFF7F3F0),
              bgBottom: Color(0xFFEFE9E4),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF3ECE6),
              border: Color(0xFFE3D8D0),
              textPrimary: Color(0xFF141010),
              textSecondary: Color(0xFF6B5D5D),
              suggestedCard: CardAppearance.outlined,
              suggestedNav: NavBarStyle.minimalFlat,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 8.0,
              suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.bentoGrid,
              suggestedIconShape: AppIconShape.roundedSquare,
              suggestedGlassBlur: 0.0,
              suggestedBorderThickness: 1.0,
              suggestedShadowDepth: 1.0,
            );

    case ThemePresetId.kadakTvPremium:
      // Minimal premium TV: elegant dark grey/black + white, spacious
      // hero, soft 18dp corners and quiet Inter type.
      return isDark
          ? const PresetPalette(
              defaultBrightness: Brightness.dark,
              primary: Color(0xFFFFFFFF),
              secondary: Color(0xFFC7C7CC),
              accent: Color(0xFFE8E8ED),
              bgTop: Color(0xFF1C1C1E),
              bgBottom: Color(0xFF000000),
              surface: Color(0xFF2C2C2E),
              surfaceAlt: Color(0xFF3A3A3C),
              border: Color(0xFF48484A),
              textPrimary: Color(0xFFFFFFFF),
              textSecondary: Color(0xFFAEAEB2),
              suggestedCard: CardAppearance.minimal,
              suggestedNav: NavBarStyle.floatingGlass,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 18.0,
              suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.detailedList,
              suggestedIconShape: AppIconShape.squircle,
              suggestedGlassBlur: 12.0,
              suggestedBorderThickness: 0.8,
              suggestedShadowDepth: 0.6,
            )
          : const PresetPalette(
              defaultBrightness: Brightness.light,
              primary: Color(0xFF1C1C1E),
              secondary: Color(0xFF636366),
              accent: Color(0xFF000000),
              bgTop: Color(0xFFF5F5F7),
              bgBottom: Color(0xFFEDEDF0),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF5F5F7),
              border: Color(0xFFDCDCE0),
              textPrimary: Color(0xFF1C1C1E),
              textSecondary: Color(0xFF636366),
              suggestedCard: CardAppearance.minimal,
              suggestedNav: NavBarStyle.floatingGlass,
              suggestedFont: FontFamilyChoice.inter,
              suggestedCornerRadius: 18.0,
              suggestedCanvasEffect: CanvasEffectStyle.cleanMatte,
              suggestedButtonShape: ButtonChipShape.pill,
              suggestedHomeLayout: HomeLayoutStyle.detailedList,
              suggestedIconShape: AppIconShape.squircle,
              suggestedGlassBlur: 12.0,
              suggestedBorderThickness: 0.8,
              suggestedShadowDepth: 0.6,
            );

    case ThemePresetId.winterWonderland:
      // Winter Wonderland (v3.10.0): gehri neeli raat par frosted
      // glass, ice-blue glow, safed barf aur Tech Kadak lime accent.
      // Snowfall/snow-cap effects winter_snow.dart se aate hain.
      return const PresetPalette(
        defaultBrightness: Brightness.dark,
        primary: Color(0xFF65D9FF),
        secondary: Color(0xFF8BE6FF),
        accent: Color(0xFFA7F000),
        bgTop: Color(0xFF07182B),
        bgBottom: Color(0xFF0B2542),
        surface: Color(0xB81A3A5C),
        surfaceAlt: Color(0xE6224A73),
        border: Color(0x668BE6FF),
        textPrimary: Color(0xFFF5FAFF),
        textSecondary: Color(0xFFBBD0E5),
        suggestedCard: CardAppearance.glass,
        suggestedNav: NavBarStyle.floatingGlass,
        suggestedFont: FontFamilyChoice.inter,
        suggestedCornerRadius: 24.0,
        suggestedCanvasEffect: CanvasEffectStyle.auroraMesh,
        suggestedButtonShape: ButtonChipShape.pill,
        suggestedHomeLayout: HomeLayoutStyle.detailedList,
        suggestedIconShape: AppIconShape.squircle,
        suggestedGlassBlur: 18.0,
        suggestedBorderThickness: 1.1,
        suggestedShadowDepth: 1.2,
        useGlow: true,
      );
  }
}
