// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'kadak_fonts.dart';
import 'premium_design.dart';
import 'theme_models.dart';
import 'theme_presets.dart';

class KadakDesignTokens extends ThemeExtension<KadakDesignTokens> {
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
  final Color success;
  final Color warning;
  final Color danger;
  final double cardRadius;
  final CardAppearance cardAppearance;
  final NavBarStyle navBarStyle;
  final AppIconShape iconShape;
  final AnimationIntensity animationIntensity;
  final FontFamilyChoice fontFamily;
  final bool useGlow;
  final bool dotMatrix;
  final bool neoBrutalist;
  final bool folderTabs;
  final bool pastelBloom;
  final SpotlightMotionStyle spotlightStyle;
  final HomeLayoutStyle homeLayout;
  final CanvasEffectStyle canvasEffect;
  final bool showQuickInstallOnCard;
  final bool showCardMetaPills;
  final int cardDescriptionLines;
  final PageTransitionStyle pageTransition;
  final bool showNavLabels;
  final int startupTabIndex;
  final String customGreetingName;
  final bool compactHeader;
  final ButtonChipShape buttonChipShape;
  final DownloadAnimStyle downloadAnimStyle;
  final double glassBlurSigma;
  final double borderThickness;
  final double shadowDepth;
  final double uiFontScale;
  final bool enableSoundFx;
  final bool adaptiveCardTint;
  final bool enableCardSwipes;
  final bool zenMinimalDetails;
  final NavBadgeStyle navBadgeStyle;
  final PremiumColorTheme premiumColorTheme;
  final AnimeTheme? animeTheme;
  final NavDesign navDesign;
  final HeadlineDesign headlineDesign;
  final AnimationSpeed animationSpeed;
  final PremiumAnimationStyle globalAnimationStyle;
  final AnimationEffectArea animationArea;
  final Set<PremiumAnimationStyle> disabledAnimationStyles;

  const KadakDesignTokens({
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
    required this.success,
    required this.warning,
    required this.danger,
    required this.cardRadius,
    required this.cardAppearance,
    required this.navBarStyle,
    required this.iconShape,
    required this.animationIntensity,
    required this.fontFamily,
    required this.useGlow,
    required this.dotMatrix,
    this.neoBrutalist = false,
    this.folderTabs = false,
    this.pastelBloom = false,
    this.spotlightStyle = SpotlightMotionStyle.cinema3d,
    this.homeLayout = HomeLayoutStyle.detailedList,
    this.canvasEffect = CanvasEffectStyle.glowOrbs,
    this.showQuickInstallOnCard = true,
    this.showCardMetaPills = true,
    this.cardDescriptionLines = 2,
    this.pageTransition = PageTransitionStyle.slideMotion,
    this.showNavLabels = true,
    this.startupTabIndex = 0,
    this.customGreetingName = '',
    this.compactHeader = false,
    this.buttonChipShape = ButtonChipShape.pill,
    this.downloadAnimStyle = DownloadAnimStyle.liquidWave,
    this.glassBlurSigma = 14.0,
    this.borderThickness = 1.2,
    this.shadowDepth = 1.0,
    this.uiFontScale = 1.0,
    this.enableSoundFx = false,
    this.adaptiveCardTint = false,
    this.enableCardSwipes = true,
    this.zenMinimalDetails = false,
    this.navBadgeStyle = NavBadgeStyle.counterPill,
    this.premiumColorTheme = PremiumColorTheme.neonDark,
    this.animeTheme,
    this.navDesign = NavDesign.floatingPill,
    this.headlineDesign = HeadlineDesign.classicMarquee,
    this.animationSpeed = AnimationSpeed.normal,
    this.globalAnimationStyle = PremiumAnimationStyle.elasticBounce,
    this.animationArea = AnimationEffectArea.everywhere,
    this.disabledAnimationStyles = const {},
  });

  /// Phase 7: ye style is surface par chalega ya nahi (Settings ke
  /// toggle + effect area + intensity). Reduce-motion caller alag se
  /// MediaQuery se dekhta hai — dono ka samman hota hai.
  bool styleEnabled(
    PremiumAnimationStyle style, {
    bool isHomeSurface = false,
  }) => kadakAnimationStyleAllowed(
    style: style,
    disabledStyles: disabledAnimationStyles,
    area: animationArea,
    intensityScale: animationIntensity.scale,
    reduceMotion: false,
    isHomeSurface: isHomeSurface,
  );

  Duration motionDuration(int baseMs) {
    final scaled = (baseMs * animationIntensity.scale / animationSpeed.scale)
        .round();
    return Duration(milliseconds: scaled.clamp(0, 1200));
  }

  LinearGradient get backgroundGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bgTop, bgBottom],
  );

  @override
  KadakDesignTokens copyWith({
    Color? primary,
    Color? secondary,
    Color? accent,
    Color? bgTop,
    Color? bgBottom,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    double? cardRadius,
  }) {
    return KadakDesignTokens(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      accent: accent ?? this.accent,
      bgTop: bgTop ?? this.bgTop,
      bgBottom: bgBottom ?? this.bgBottom,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      success: success,
      warning: warning,
      danger: danger,
      cardRadius: cardRadius ?? this.cardRadius,
      cardAppearance: cardAppearance,
      navBarStyle: navBarStyle,
      iconShape: iconShape,
      animationIntensity: animationIntensity,
      fontFamily: fontFamily,
      useGlow: useGlow,
      dotMatrix: dotMatrix,
      neoBrutalist: neoBrutalist,
      folderTabs: folderTabs,
      pastelBloom: pastelBloom,
      spotlightStyle: spotlightStyle,
      homeLayout: homeLayout,
      canvasEffect: canvasEffect,
      showQuickInstallOnCard: showQuickInstallOnCard,
      showCardMetaPills: showCardMetaPills,
      cardDescriptionLines: cardDescriptionLines,
      pageTransition: pageTransition,
      showNavLabels: showNavLabels,
      startupTabIndex: startupTabIndex,
      customGreetingName: customGreetingName,
      compactHeader: compactHeader,
      buttonChipShape: buttonChipShape,
      downloadAnimStyle: downloadAnimStyle,
      glassBlurSigma: glassBlurSigma,
      borderThickness: borderThickness,
      shadowDepth: shadowDepth,
      uiFontScale: uiFontScale,
      enableSoundFx: enableSoundFx,
      adaptiveCardTint: adaptiveCardTint,
      enableCardSwipes: enableCardSwipes,
      zenMinimalDetails: zenMinimalDetails,
      navBadgeStyle: navBadgeStyle,
      premiumColorTheme: premiumColorTheme,
      animeTheme: animeTheme,
      navDesign: navDesign,
      headlineDesign: headlineDesign,
      animationSpeed: animationSpeed,
      globalAnimationStyle: globalAnimationStyle,
      animationArea: animationArea,
      disabledAnimationStyles: disabledAnimationStyles,
    );
  }

  @override
  KadakDesignTokens lerp(ThemeExtension<KadakDesignTokens>? other, double t) {
    if (other is! KadakDesignTokens) return this;
    return KadakDesignTokens(
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      secondary: Color.lerp(secondary, other.secondary, t) ?? secondary,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      bgTop: Color.lerp(bgTop, other.bgTop, t) ?? bgTop,
      bgBottom: Color.lerp(bgBottom, other.bgBottom, t) ?? bgBottom,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t) ?? surfaceAlt,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary:
          Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      cardAppearance: t < 0.5 ? cardAppearance : other.cardAppearance,
      navBarStyle: t < 0.5 ? navBarStyle : other.navBarStyle,
      iconShape: t < 0.5 ? iconShape : other.iconShape,
      animationIntensity: t < 0.5
          ? animationIntensity
          : other.animationIntensity,
      fontFamily: t < 0.5 ? fontFamily : other.fontFamily,
      useGlow: t < 0.5 ? useGlow : other.useGlow,
      dotMatrix: t < 0.5 ? dotMatrix : other.dotMatrix,
      neoBrutalist: t < 0.5 ? neoBrutalist : other.neoBrutalist,
      folderTabs: t < 0.5 ? folderTabs : other.folderTabs,
      pastelBloom: t < 0.5 ? pastelBloom : other.pastelBloom,
      spotlightStyle: t < 0.5 ? spotlightStyle : other.spotlightStyle,
      homeLayout: t < 0.5 ? homeLayout : other.homeLayout,
      canvasEffect: t < 0.5 ? canvasEffect : other.canvasEffect,
      showQuickInstallOnCard: t < 0.5
          ? showQuickInstallOnCard
          : other.showQuickInstallOnCard,
      showCardMetaPills: t < 0.5 ? showCardMetaPills : other.showCardMetaPills,
      cardDescriptionLines: t < 0.5
          ? cardDescriptionLines
          : other.cardDescriptionLines,
      pageTransition: t < 0.5 ? pageTransition : other.pageTransition,
      showNavLabels: t < 0.5 ? showNavLabels : other.showNavLabels,
      startupTabIndex: t < 0.5 ? startupTabIndex : other.startupTabIndex,
      customGreetingName: t < 0.5
          ? customGreetingName
          : other.customGreetingName,
      compactHeader: t < 0.5 ? compactHeader : other.compactHeader,
      buttonChipShape: t < 0.5 ? buttonChipShape : other.buttonChipShape,
      downloadAnimStyle: t < 0.5 ? downloadAnimStyle : other.downloadAnimStyle,
      glassBlurSigma:
          glassBlurSigma + (other.glassBlurSigma - glassBlurSigma) * t,
      borderThickness:
          borderThickness + (other.borderThickness - borderThickness) * t,
      shadowDepth: shadowDepth + (other.shadowDepth - shadowDepth) * t,
      uiFontScale: uiFontScale + (other.uiFontScale - uiFontScale) * t,
      enableSoundFx: t < 0.5 ? enableSoundFx : other.enableSoundFx,
      adaptiveCardTint: t < 0.5 ? adaptiveCardTint : other.adaptiveCardTint,
      enableCardSwipes: t < 0.5 ? enableCardSwipes : other.enableCardSwipes,
      zenMinimalDetails: t < 0.5 ? zenMinimalDetails : other.zenMinimalDetails,
      navBadgeStyle: t < 0.5 ? navBadgeStyle : other.navBadgeStyle,
      premiumColorTheme: t < 0.5 ? premiumColorTheme : other.premiumColorTheme,
      animeTheme: t < 0.5 ? animeTheme : other.animeTheme,
      navDesign: t < 0.5 ? navDesign : other.navDesign,
      headlineDesign: t < 0.5 ? headlineDesign : other.headlineDesign,
      animationSpeed: t < 0.5 ? animationSpeed : other.animationSpeed,
      globalAnimationStyle: t < 0.5
          ? globalAnimationStyle
          : other.globalAnimationStyle,
      animationArea: t < 0.5 ? animationArea : other.animationArea,
      disabledAnimationStyles: t < 0.5
          ? disabledAnimationStyles
          : other.disabledAnimationStyles,
    );
  }
}

TextTheme _buildTextTheme(
  FontFamilyChoice choice,
  Brightness brightness,
  Color primaryText,
  Color secondaryText,
) {
  final base = brightness == Brightness.dark
      ? ThemeData.dark().textTheme
      : ThemeData.light().textTheme;
  TextTheme applied;
  final bundledFamily = kadakBundledFontFamily(choice);
  if (bundledFamily != null) {
    // Phase 8: bundled OFL font — offline bhi asal font, koi download nahi.
    applied = base.apply(fontFamily: bundledFamily);
    return applied
        .apply(bodyColor: primaryText, displayColor: primaryText)
        .copyWith(
          bodySmall: applied.bodySmall?.copyWith(color: secondaryText),
          labelSmall: applied.labelSmall?.copyWith(color: secondaryText),
        );
  }
  switch (choice) {
    case FontFamilyChoice.spaceGrotesk:
      applied = GoogleFonts.spaceGroteskTextTheme(base);
      break;
    case FontFamilyChoice.inter:
      applied = GoogleFonts.interTextTheme(base);
      break;
    case FontFamilyChoice.poppins:
      applied = GoogleFonts.poppinsTextTheme(base);
      break;
    case FontFamilyChoice.montserrat:
      applied = GoogleFonts.montserratTextTheme(base);
      break;
    case FontFamilyChoice.roboto:
      applied = GoogleFonts.robotoTextTheme(base);
      break;
    case FontFamilyChoice.openSans:
      applied = GoogleFonts.openSansTextTheme(base);
      break;
    case FontFamilyChoice.lato:
      applied = GoogleFonts.latoTextTheme(base);
      break;
    case FontFamilyChoice.nunito:
      applied = GoogleFonts.nunitoTextTheme(base);
      break;
    case FontFamilyChoice.raleway:
      applied = GoogleFonts.ralewayTextTheme(base);
      break;
    case FontFamilyChoice.ubuntu:
      applied = GoogleFonts.ubuntuTextTheme(base);
      break;
    case FontFamilyChoice.oswald:
      applied = GoogleFonts.oswaldTextTheme(base);
      break;
    case FontFamilyChoice.bebasNeue:
      applied = GoogleFonts.bebasNeueTextTheme(base);
      break;
    case FontFamilyChoice.playfairDisplay:
      applied = GoogleFonts.playfairDisplayTextTheme(base);
      break;
    case FontFamilyChoice.orbitron:
      applied = GoogleFonts.orbitronTextTheme(base);
      break;
    case FontFamilyChoice.rajdhani:
      applied = GoogleFonts.rajdhaniTextTheme(base);
      break;
    case FontFamilyChoice.exo2:
      applied = GoogleFonts.exo2TextTheme(base);
      break;
    case FontFamilyChoice.manrope:
      applied = GoogleFonts.manropeTextTheme(base);
      break;
    case FontFamilyChoice.dmSans:
      applied = GoogleFonts.dmSansTextTheme(base);
      break;
    case FontFamilyChoice.rubik:
      applied = GoogleFonts.rubikTextTheme(base);
      break;
    case FontFamilyChoice.sora:
      applied = GoogleFonts.soraTextTheme(base);
      break;
    case FontFamilyChoice.outfit:
      applied = GoogleFonts.outfitTextTheme(base);
      break;
    case FontFamilyChoice.plusJakartaSans:
      applied = GoogleFonts.plusJakartaSansTextTheme(base);
      break;
    case FontFamilyChoice.lexend:
      applied = GoogleFonts.lexendTextTheme(base);
      break;
    case FontFamilyChoice.comfortaa:
      applied = GoogleFonts.comfortaaTextTheme(base);
      break;
    case FontFamilyChoice.quicksand:
      applied = GoogleFonts.quicksandTextTheme(base);
      break;
    case FontFamilyChoice.jetbrainsMono:
      applied = GoogleFonts.jetBrainsMonoTextTheme(base);
      break;
    case FontFamilyChoice.system:
      applied = base;
      break;
  }
  return applied
      .apply(bodyColor: primaryText, displayColor: primaryText)
      .copyWith(
        bodySmall: applied.bodySmall?.copyWith(color: secondaryText),
        labelSmall: applied.labelSmall?.copyWith(color: secondaryText),
      );
}

ThemeData buildKadakTheme(
  ThemeStudioConfig config, {
  required Brightness platformBrightness,
  ColorScheme? dynamicLight,
  ColorScheme? dynamicDark,
}) {
  // Premium update: the 9 colour themes are the design system. Pure
  // Light is the only light theme; the other eight are dark designs, so
  // the chosen theme decides brightness (readability har theme mein).
  final effectiveBrightness = config.premiumColorTheme.isLight
      ? Brightness.light
      : Brightness.dark;

  final premium = paletteForPremiumTheme(config.premiumColorTheme);
  final preset = PresetPalette(
    defaultBrightness: effectiveBrightness,
    primary: premium.primary,
    secondary: premium.secondary,
    accent: premium.accent,
    bgTop: premium.bgTop,
    bgBottom: premium.bgBottom,
    surface: premium.surface,
    surfaceAlt: premium.surfaceAlt,
    border: premium.border,
    textPrimary: premium.textPrimary,
    textSecondary: premium.textSecondary,
    useGlow: premium.useGlow,
  );

  final primary = config.customPrimaryArgb != null
      ? Color(config.customPrimaryArgb!)
      : preset.primary;
  final secondary = config.customSecondaryArgb != null
      ? Color(config.customSecondaryArgb!)
      : preset.secondary;
  final accent = config.customAccentArgb != null
      ? Color(config.customAccentArgb!)
      : preset.accent;
  final bgTop = config.customBackgroundArgb != null
      ? Color(config.customBackgroundArgb!)
      : preset.bgTop;
  final bgBottom = config.customBackgroundArgb != null
      ? Color.lerp(
          Color(config.customBackgroundArgb!),
          Colors.black,
          effectiveBrightness == Brightness.dark ? 0.25 : 0.05,
        )!
      : preset.bgBottom;

  final tokens = KadakDesignTokens(
    primary: primary,
    secondary: secondary,
    accent: accent,
    bgTop: bgTop,
    bgBottom: bgBottom,
    surface: preset.surface,
    surfaceAlt: preset.surfaceAlt,
    border: preset.border,
    textPrimary: preset.textPrimary,
    textSecondary: preset.textSecondary,
    success: const Color(0xFF10B981),
    warning: const Color(0xFFF59E0B),
    danger: const Color(0xFFEF4444),
    cardRadius: config.cornerRadius,
    cardAppearance: config.cardAppearance,
    navBarStyle: config.navBarStyle,
    iconShape: config.iconShape,
    animationIntensity: config.animationIntensity,
    fontFamily: config.fontFamily,
    useGlow: preset.useGlow,
    dotMatrix: preset.dotMatrix,
    neoBrutalist: preset.neoBrutalist,
    folderTabs: preset.folderTabs,
    pastelBloom: preset.pastelBloom,
    spotlightStyle: config.spotlightStyle,
    homeLayout: config.homeLayout,
    canvasEffect: config.canvasEffect,
    showQuickInstallOnCard: config.showQuickInstallOnCard,
    showCardMetaPills: config.showCardMetaPills,
    cardDescriptionLines: config.cardDescriptionLines,
    pageTransition: config.pageTransition,
    showNavLabels: config.showNavLabels,
    startupTabIndex: config.startupTabIndex,
    customGreetingName: config.customGreetingName,
    compactHeader: config.compactHeader,
    buttonChipShape: config.buttonChipShape,
    downloadAnimStyle: config.downloadAnimStyle,
    glassBlurSigma: config.glassBlurSigma,
    borderThickness: config.borderThickness,
    shadowDepth: config.shadowDepth,
    uiFontScale: config.uiFontScale,
    enableSoundFx: config.enableSoundFx,
    adaptiveCardTint: config.adaptiveCardTint,
    enableCardSwipes: config.enableCardSwipes,
    zenMinimalDetails: config.zenMinimalDetails,
    navBadgeStyle: config.navBadgeStyle,
    premiumColorTheme: config.premiumColorTheme,
    animeTheme: config.animeTheme,
    navDesign: config.navDesign,
    headlineDesign: config.headlineDesign,
    animationSpeed: config.animationSpeed,
    globalAnimationStyle: config.globalAnimationStyle,
    animationArea: config.animationArea,
    disabledAnimationStyles: config.disabledAnimationStyles,
  );

  final shapeRadius = switch (config.buttonChipShape) {
    ButtonChipShape.pill => 999.0,
    ButtonChipShape.squircle => 14.0,
    ButtonChipShape.sharpBrutalist => 4.0,
  };
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(shapeRadius),
  );

  final onPrimary = primary.computeLuminance() > 0.5
      ? Colors.black
      : Colors.white;
  final colorScheme = ColorScheme(
    brightness: effectiveBrightness,
    primary: primary,
    onPrimary: onPrimary,
    secondary: secondary,
    onSecondary: secondary.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white,
    tertiary: accent,
    error: tokens.danger,
    onError: Colors.white,
    surface: preset.surface,
    onSurface: preset.textPrimary,
    surfaceContainerHighest: preset.surfaceAlt,
    outline: preset.border,
  );

  final bodyTextTheme = _buildTextTheme(
    config.fontFamily,
    effectiveBrightness,
    preset.textPrimary,
    preset.textSecondary,
  );
  final headingTextTheme = _buildTextTheme(
    config.headingFont,
    effectiveBrightness,
    preset.textPrimary,
    preset.textSecondary,
  );
  // Default Sora headings + Inter body; user ki font pasand body par
  // aur heading font alag se Settings mein badla ja sakta hai.
  final textTheme = bodyTextTheme.copyWith(
    displayLarge: headingTextTheme.displayLarge,
    displayMedium: headingTextTheme.displayMedium,
    displaySmall: headingTextTheme.displaySmall,
    headlineLarge: headingTextTheme.headlineLarge,
    headlineMedium: headingTextTheme.headlineMedium,
    headlineSmall: headingTextTheme.headlineSmall,
    titleLarge: headingTextTheme.titleLarge,
    titleMedium: headingTextTheme.titleMedium,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: effectiveBrightness,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: bgTop,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: preset.textPrimary,
    ),
    cardTheme: CardThemeData(
      color: preset.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(config.cornerRadius),
        side: BorderSide(color: preset.border, width: 1),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: preset.surfaceAlt,
      selectedColor: primary.withValues(alpha: 0.22),
      side: BorderSide(
        color: preset.border,
        width: preset.neoBrutalist ? 1.5 : 1.0,
      ),
      shape: buttonShape,
      labelStyle: textTheme.labelMedium?.copyWith(color: preset.textPrimary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: buttonShape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        side: BorderSide(
          color: preset.border,
          width: preset.neoBrutalist ? 1.5 : 1.0,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: preset.surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(config.cornerRadius * 0.75),
        borderSide: BorderSide(color: preset.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(config.cornerRadius * 0.75),
        borderSide: BorderSide(color: preset.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(config.cornerRadius * 0.75),
        borderSide: BorderSide(color: primary, width: 1.6),
      ),
    ),
    extensions: [tokens],
  );
}

extension KadakThemeContext on BuildContext {
  KadakDesignTokens get tokens =>
      Theme.of(this).extension<KadakDesignTokens>() ??
      buildKadakTheme(
        const ThemeStudioConfig(),
        platformBrightness: Brightness.dark,
      ).extension<KadakDesignTokens>()!;
}
