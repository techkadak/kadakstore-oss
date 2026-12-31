// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'design_tokens.dart';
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

  /// 2026-12-22 design-token fields. Optional hain (master-prompt
  /// default ke saath), isliye purani construction nahi tootti.
  final Color bgSecondary;
  final Color elevated;
  final Color onAccent;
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
  final AppearanceMode appearanceMode;
  final GlassQuality glassQuality;

  /// Winter Wonderland active hai — snowfall/snow-cap isi se chalte
  /// hain. Character theme active ho toh character palette jeet ti
  /// hai, frozen layer band (CODEX QA v3.11.0 — warna halke
  /// character theme par gehra frost texture text kharab karta tha).
  /// Saved winter pasand config mein rehti hai, character band
  /// karte hi wapas.
  /// Winter theme v3.17 mein hat gaya — snowfall layer band hai.
  bool get isWinter => false;

  /// Frozen Winter look (v3.11.0) — sirf [isWinter] par asar.
  final WinterVariant winterVariant;

  /// v3.15.0 card animation pasand (default Card Snow).
  final CardAnimationStyle cardAnimationStyle;
  final AnimeTheme? animeTheme;
  final NavDesign navDesign;
  final HeadlineDesign headlineDesign;
  final AnimationSpeed animationSpeed;
  final PremiumAnimationStyle globalAnimationStyle;
  final AnimationEffectArea animationArea;
  final Set<PremiumAnimationStyle> disabledAnimationStyles;
  // v3.4.0 character theme tokens (safe defaults).
  final CharacterThemeId? characterTheme;
  final Color gradientStart;
  final Color gradientEnd;
  final Color glassTint;
  final Color glassBorder;
  final Color glowColor;
  final String? characterArtAsset;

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
    this.bgSecondary = KadakColors.backgroundSecondary,
    this.elevated = KadakColors.elevated,
    this.onAccent = KadakColors.onAccent,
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
    this.premiumColorTheme = PremiumColorTheme.neonArena,
    this.appearanceMode = AppearanceMode.dark,
    this.glassQuality = GlassQuality.high,
    this.winterVariant = WinterVariant.heavyFrost,
    this.cardAnimationStyle = CardAnimationStyle.cardSnow,
    this.animeTheme,
    this.navDesign = NavDesign.tabIndicator,
    this.headlineDesign = HeadlineDesign.classicMarquee,
    this.animationSpeed = AnimationSpeed.normal,
    this.globalAnimationStyle = PremiumAnimationStyle.elasticBounce,
    this.animationArea = AnimationEffectArea.everywhere,
    this.disabledAnimationStyles = const {},
    this.characterTheme,
    this.gradientStart = KadakColors.primaryAccent,
    this.gradientEnd = KadakColors.accent,
    this.glassTint = const Color(0x14FFFFFF),
    this.glassBorder = const Color(0x33FFFFFF),
    this.glowColor = KadakColors.accent,
    this.characterArtAsset,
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

  /// Subtle background gradient — rang-biranga gradient nahi.
  LinearGradient get backgroundGradient =>
      KadakGradients.backgroundFor(bgTop, bgBottom);

  // --- Design-token helpers (2026-12-22) ---
  // Screens hardcoded size/rang na banayein; yahi getters use karein.

  double get spacingXs => KadakSpacing.xs;
  double get spacingSm => KadakSpacing.sm;
  double get spacingMd => KadakSpacing.md;
  double get spacingLg => KadakSpacing.lg;
  double get spacingXl => KadakSpacing.xl;
  double get spacingXxl => KadakSpacing.xxl;
  double get pagePadding => KadakSpacing.pagePadding;
  double get sectionGap => KadakSpacing.sectionGap;
  double get cardPadding => KadakSpacing.cardPadding;

  double get radiusSm => KadakRadius.sm;
  double get radiusMd => KadakRadius.md;
  double get radiusLg => KadakRadius.lg;
  double get radiusXl => KadakRadius.xl;
  double get radiusPill => KadakRadius.pill;
  BorderRadius get cardBorderRadius => BorderRadius.circular(cardRadius);
  BorderRadius get sheetBorderRadius =>
      const BorderRadius.vertical(top: Radius.circular(KadakRadius.sheet));

  double get iconSize => KadakSizes.icon;
  double get iconSizeSmall => KadakSizes.iconSm;
  double get iconSizeLarge => KadakSizes.iconLg;
  double get buttonHeight => KadakSizes.buttonHeight;

  /// Card ka 1px neutral kinara — glowing border nahi.
  BorderSide get cardBorderSide => KadakBorders.side(border);
  Border get cardBorder => KadakBorders.all(border);

  /// Aam card ki halki parchaai (glow ke bina).
  List<BoxShadow> get cardShadow => KadakShadows.card;

  /// Uthe hue surface ki parchaai.
  List<BoxShadow> get elevatedShadow => KadakShadows.elevated;

  /// Accent glow — SIRF selected button / important icon / promo.
  /// [useGlow] band ho (jaise Pure Light) toh khaali list.
  List<BoxShadow> accentGlowShadow({Color? color, double alpha = 0.35}) =>
      useGlow
      ? KadakShadows.glow(color ?? accent, alpha: alpha)
      : KadakShadows.none;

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
    Color? bgSecondary,
    Color? elevated,
    Color? onAccent,
    double? cardRadius,
    WinterVariant? winterVariant,
    CardAnimationStyle? cardAnimationStyle,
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
      bgSecondary: bgSecondary ?? this.bgSecondary,
      elevated: elevated ?? this.elevated,
      onAccent: onAccent ?? this.onAccent,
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
      appearanceMode: appearanceMode,
      glassQuality: glassQuality,
      winterVariant: winterVariant ?? this.winterVariant,
      cardAnimationStyle: cardAnimationStyle ?? this.cardAnimationStyle,
      animeTheme: animeTheme,
      navDesign: navDesign,
      headlineDesign: headlineDesign,
      animationSpeed: animationSpeed,
      globalAnimationStyle: globalAnimationStyle,
      animationArea: animationArea,
      disabledAnimationStyles: disabledAnimationStyles,
      characterTheme: characterTheme,
      gradientStart: gradientStart,
      gradientEnd: gradientEnd,
      glassTint: glassTint,
      glassBorder: glassBorder,
      glowColor: glowColor,
      characterArtAsset: characterArtAsset,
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
      bgSecondary: Color.lerp(bgSecondary, other.bgSecondary, t) ?? bgSecondary,
      elevated: Color.lerp(elevated, other.elevated, t) ?? elevated,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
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
      appearanceMode: t < 0.5 ? appearanceMode : other.appearanceMode,
      glassQuality: t < 0.5 ? glassQuality : other.glassQuality,
      winterVariant: t < 0.5 ? winterVariant : other.winterVariant,
      cardAnimationStyle: t < 0.5
          ? cardAnimationStyle
          : other.cardAnimationStyle,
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
      characterTheme: t < 0.5 ? characterTheme : other.characterTheme,
      gradientStart:
          Color.lerp(gradientStart, other.gradientStart, t) ?? gradientStart,
      gradientEnd: Color.lerp(gradientEnd, other.gradientEnd, t) ?? gradientEnd,
      glassTint: Color.lerp(glassTint, other.glassTint, t) ?? glassTint,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t) ?? glassBorder,
      glowColor: Color.lerp(glowColor, other.glowColor, t) ?? glowColor,
      characterArtAsset: t < 0.5 ? characterArtAsset : other.characterArtAsset,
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
  // v3.17.0 multi-theme: 6 UI themes, har theme ke light+dark
  // palette. Brightness Appearance mode se aati hai
  // (System/Light/Dark/AMOLED). Purane character/anime/winter
  // themes hat gaye — saved pasand config mein rehti hai par
  // render nahi hoti, isliye koi purana look wapas nahi aata.
  final effectiveBrightness = switch (config.appearanceMode) {
    AppearanceMode.light => Brightness.light,
    AppearanceMode.dark || AppearanceMode.amoled => Brightness.dark,
    AppearanceMode.system => platformBrightness,
  };
  final effectivePremiumTheme = config.premiumColorTheme;
  var premium = paletteForPremiumTheme(
    effectivePremiumTheme,
    effectiveBrightness,
  );
  // Anime video theme mein AMOLED override nahi — video aur
  // transparent ambient cards hi pehchan hain.
  if (config.appearanceMode == AppearanceMode.amoled &&
      !effectivePremiumTheme.isAnime) {
    // AMOLED: poora kaala background, theme ka accent bana rahe.
    premium = PremiumPalette(
      primary: premium.primary,
      secondary: premium.secondary,
      accent: premium.accent,
      bgTop: const Color(0xFF000000),
      bgBottom: const Color(0xFF000000),
      bgSecondary: const Color(0xFF050505),
      surface: const Color(0xFF0A0A0F),
      surfaceAlt: const Color(0xFF14141C),
      elevated: const Color(0xFF14141C),
      border: premium.border,
      textPrimary: const Color(0xFFFFFFFF),
      textSecondary: const Color(0xFFB8B8C7),
      success: premium.success,
      error: premium.error,
      onAccent: premium.onAccent,
      useGlow: premium.useGlow,
    );
  }
  // Play Material: wallpaper dynamic color mile toh primary wahi
  // (prompt: dynamic color where supported, fallback green).
  if (effectivePremiumTheme == PremiumColorTheme.playMaterial &&
      config.customPrimaryArgb == null) {
    final dyn = effectiveBrightness == Brightness.dark
        ? dynamicDark
        : dynamicLight;
    if (dyn != null) {
      premium = PremiumPalette(
        primary: dyn.primary,
        secondary: dyn.secondary,
        accent: dyn.primary,
        bgTop: premium.bgTop,
        bgBottom: premium.bgBottom,
        bgSecondary: premium.bgSecondary,
        surface: premium.surface,
        surfaceAlt: premium.surfaceAlt,
        elevated: premium.elevated,
        border: premium.border,
        textPrimary: premium.textPrimary,
        textSecondary: premium.textSecondary,
        success: premium.success,
        error: premium.error,
        onAccent: dyn.onPrimary,
        useGlow: premium.useGlow,
      );
    }
  }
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

  // Accent palette (MeeTube effects): Kadak Lime = theme ka rang,
  // baaki palette primary ko apna START rang deti hai.
  final primary = config.customPrimaryArgb != null
      ? Color(config.customPrimaryArgb!)
      : config.effects.accentPalette != AccentPalette.kadakLime
      ? config.effects.accentPalette.start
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
    bgSecondary: premium.bgSecondary,
    elevated: premium.elevated,
    onAccent: premium.onAccent,
    // Master prompt: success #35D399, error #FF5268 (light theme
    // mein palette padhne layak gehra shade deti hai).
    success: premium.success,
    warning: KadakColors.warning,
    danger: premium.error,
    cardRadius: effectivePremiumTheme.cardRadius,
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
    glassBlurSigma: config.glassBlurSigma * config.glassQuality.blurScale,
    borderThickness: config.borderThickness,
    shadowDepth: config.shadowDepth,
    uiFontScale: config.uiFontScale,
    enableSoundFx: config.enableSoundFx,
    adaptiveCardTint: config.adaptiveCardTint,
    enableCardSwipes: config.enableCardSwipes,
    zenMinimalDetails: config.zenMinimalDetails,
    navBadgeStyle: config.navBadgeStyle,
    premiumColorTheme: effectivePremiumTheme,
    appearanceMode: config.appearanceMode,
    glassQuality: config.glassQuality,
    winterVariant: config.winterVariant,
    cardAnimationStyle: config.cardAnimationStyle,
    // CODEX QA precedence (spec §4.1): character active ho toh anime
    // background inactive — saved value config mein rehti hai, sirf
    // token view se hat ti hai taaki header/drawer par purani anime
    // art character ke upar na dikhe.
    animeTheme: null,
    navDesign: config.effectiveNavDesign,
    headlineDesign: config.headlineDesign,
    animationSpeed: config.animationSpeed,
    globalAnimationStyle: config.globalAnimationStyle,
    animationArea: config.animationArea,
    disabledAnimationStyles: config.disabledAnimationStyles,
    characterTheme: null,
    gradientStart: effectivePremiumTheme.gradientColors.first,
    gradientEnd: effectivePremiumTheme.gradientColors.last,
    glassTint: const Color(0x14FFFFFF),
    glassBorder: const Color(0x59FFFFFF),
    glowColor: accent,
    characterArtAsset: null,
  );

  // v3.18.0: glass alpha treatment sirf Liquid Glass theme par —
  // pehle effects.liquidGlass (default on) har theme ke card/chip/
  // input ko translucent glass bana deta tha, theme pehchan mit
  // jaati thi.
  final glassFx =
      effectivePremiumTheme == PremiumColorTheme.liquidGlass &&
      config.effects.liquidGlass;
  // Button shakal theme ki pehchan hai: Paper sticker (8), Neon
  // angular (12), Soft Cloud (18), baaki pill.
  final shapeRadius = switch (effectivePremiumTheme) {
    PremiumColorTheme.paperCraft => 8.0,
    PremiumColorTheme.neonArena => 12.0,
    PremiumColorTheme.softCloud => 18.0,
    _ => 999.0,
  };
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(shapeRadius),
  );

  final onPrimary = primary.computeLuminance() > 0.5
      ? Colors.black
      : Colors.white;
  // User ne khud primary rang badla ho toh usi par padhne wala rang,
  // warna palette ka onAccent token.
  final effectiveOnAccent = config.customPrimaryArgb != null
      ? onPrimary
      : premium.onAccent;
  final colorScheme = ColorScheme(
    brightness: effectiveBrightness,
    primary: primary,
    onPrimary: onPrimary,
    secondary: secondary,
    onSecondary: secondary.computeLuminance() > 0.5
        ? Colors.black
        : Colors.white,
    tertiary: accent,
    onTertiary: effectiveOnAccent,
    error: tokens.danger,
    onError: Colors.white,
    surface: preset.surface,
    onSurface: preset.textPrimary,
    onSurfaceVariant: preset.textSecondary,
    surfaceContainerLowest: bgTop,
    surfaceContainerLow: premium.bgSecondary,
    surfaceContainer: preset.surface,
    surfaceContainerHigh: premium.elevated,
    surfaceContainerHighest: preset.surfaceAlt,
    outline: preset.border,
    outlineVariant: preset.border.withValues(alpha: 0.6),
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
  final mergedTextTheme = bodyTextTheme.copyWith(
    displayLarge: headingTextTheme.displayLarge,
    displayMedium: headingTextTheme.displayMedium,
    displaySmall: headingTextTheme.displaySmall,
    headlineLarge: headingTextTheme.headlineLarge,
    headlineMedium: headingTextTheme.headlineMedium,
    headlineSmall: headingTextTheme.headlineSmall,
    titleLarge: headingTextTheme.titleLarge,
    titleMedium: headingTextTheme.titleMedium,
  );
  // Ek-si typography scale (KadakTypography) — font family user ki
  // pasand rehti hai, size/weight/line-height har theme mein ek jaise.
  final textTheme = mergedTextTheme.copyWith(
    displayLarge: mergedTextTheme.displayLarge?.copyWith(
      fontSize: KadakTypography.displayLarge,
      fontWeight: KadakTypography.weightBold,
      height: KadakTypography.heightTight,
    ),
    displayMedium: mergedTextTheme.displayMedium?.copyWith(
      fontSize: KadakTypography.displayMedium,
      fontWeight: KadakTypography.weightBold,
      height: KadakTypography.heightTight,
    ),
    headlineLarge: mergedTextTheme.headlineLarge?.copyWith(
      fontSize: KadakTypography.headlineLarge,
      fontWeight: KadakTypography.weightBold,
      height: KadakTypography.heightTight,
    ),
    headlineMedium: mergedTextTheme.headlineMedium?.copyWith(
      fontSize: KadakTypography.headlineMedium,
      fontWeight: KadakTypography.weightSemiBold,
      height: KadakTypography.heightTight,
    ),
    headlineSmall: mergedTextTheme.headlineSmall?.copyWith(
      fontSize: KadakTypography.headlineSmall,
      fontWeight: KadakTypography.weightSemiBold,
      height: KadakTypography.heightTight,
    ),
    titleLarge: mergedTextTheme.titleLarge?.copyWith(
      fontSize: KadakTypography.titleLarge,
      fontWeight: KadakTypography.weightSemiBold,
    ),
    titleMedium: mergedTextTheme.titleMedium?.copyWith(
      fontSize: KadakTypography.titleMedium,
      fontWeight: KadakTypography.weightSemiBold,
    ),
    titleSmall: mergedTextTheme.titleSmall?.copyWith(
      fontSize: KadakTypography.titleSmall,
      fontWeight: KadakTypography.weightMedium,
    ),
    bodyLarge: mergedTextTheme.bodyLarge?.copyWith(
      fontSize: KadakTypography.bodyLarge,
      height: KadakTypography.heightBody,
    ),
    bodyMedium: mergedTextTheme.bodyMedium?.copyWith(
      fontSize: KadakTypography.bodyMedium,
      height: KadakTypography.heightBody,
    ),
    bodySmall: mergedTextTheme.bodySmall?.copyWith(
      fontSize: KadakTypography.bodySmall,
      height: KadakTypography.heightBody,
    ),
    labelLarge: mergedTextTheme.labelLarge?.copyWith(
      fontSize: KadakTypography.labelLarge,
      fontWeight: KadakTypography.weightSemiBold,
    ),
    labelMedium: mergedTextTheme.labelMedium?.copyWith(
      fontSize: KadakTypography.labelMedium,
      fontWeight: KadakTypography.weightMedium,
    ),
    labelSmall: mergedTextTheme.labelSmall?.copyWith(
      fontSize: KadakTypography.labelSmall,
      fontWeight: KadakTypography.weightMedium,
    ),
  );

  // Ek-si button unchai (48) aur icon size (22) — KadakSizes tokens.
  final buttonStyle = ButtonStyle(
    shape: WidgetStatePropertyAll(buttonShape),
    minimumSize: const WidgetStatePropertyAll(Size(0, KadakSizes.buttonHeight)),
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: KadakSpacing.xl),
    ),
    textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
    iconSize: const WidgetStatePropertyAll(KadakSizes.icon),
  );
  final neutralBorderSide = KadakBorders.side(
    preset.border,
    width: preset.neoBrutalist
        ? KadakSizes.borderWidthEmphasis
        : KadakSizes.borderWidth,
  );
  final inputRadius = BorderRadius.circular(switch (effectivePremiumTheme) {
    PremiumColorTheme.cupertinoStore => 14.0,
    PremiumColorTheme.paperCraft => 10.0,
    PremiumColorTheme.neonArena => 16.0,
    PremiumColorTheme.playMaterial => 28.0,
    _ => 999.0,
  });

  return ThemeData(
    useMaterial3: true,
    brightness: effectiveBrightness,
    colorScheme: colorScheme,
    // Anime theme: scaffold transparent, peeche video chalti hai.
    scaffoldBackgroundColor:
        effectivePremiumTheme.isAnime ? Colors.transparent : bgTop,
    textTheme: textTheme,
    iconTheme: IconThemeData(size: KadakSizes.icon, color: preset.textPrimary),
    primaryIconTheme: IconThemeData(
      size: KadakSizes.icon,
      color: preset.textPrimary,
    ),
    dividerTheme: DividerThemeData(
      color: preset.border,
      thickness: KadakSizes.borderWidth,
      space: KadakSpacing.lg,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: preset.textPrimary,
      iconTheme: IconThemeData(
        size: KadakSizes.icon,
        color: preset.textPrimary,
      ),
      titleTextStyle: textTheme.titleLarge?.copyWith(color: preset.textPrimary),
    ),
    // Card: 1px neutral border, elevation 0 — glowing border nahi.
    cardTheme: CardThemeData(
      color: glassFx
          ? preset.surface.withValues(alpha: 0.72)
          : preset.surface,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(effectivePremiumTheme.cardRadius),
        side: KadakBorders.side(preset.border),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: glassFx
          ? preset.surfaceAlt.withValues(alpha: 0.60)
          : preset.surfaceAlt,
      selectedColor: primary.withValues(alpha: 0.22),
      checkmarkColor: primary,
      side: neutralBorderSide,
      shape: buttonShape,
      labelStyle: textTheme.labelMedium?.copyWith(color: preset.textPrimary),
      secondaryLabelStyle: textTheme.labelMedium?.copyWith(color: primary),
      iconTheme: IconThemeData(size: KadakSizes.iconSm, color: primary),
      padding: const EdgeInsets.symmetric(
        horizontal: KadakSpacing.md,
        vertical: KadakSpacing.sm,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: buttonStyle.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? preset.surfaceAlt
              : kadakReadableShade(primary, effectiveOnAccent),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? preset.textSecondary
              : effectiveOnAccent,
        ),
        shadowColor: WidgetStatePropertyAll(
          primary.withValues(alpha: preset.useGlow ? 0.45 : 0.18),
        ),
        elevation: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled) ? 0 : 6,
        ),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: buttonStyle.copyWith(
        backgroundColor: WidgetStatePropertyAll(
          glassFx
              ? premium.elevated.withValues(alpha: 0.55)
              : premium.elevated,
        ),
        foregroundColor: WidgetStatePropertyAll(preset.textPrimary),
        elevation: const WidgetStatePropertyAll(0),
        side: WidgetStatePropertyAll(neutralBorderSide),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: buttonStyle.copyWith(
        backgroundColor: WidgetStatePropertyAll(
          glassFx
              ? preset.surface.withValues(alpha: 0.45)
              : Colors.transparent,
        ),
        foregroundColor: WidgetStatePropertyAll(preset.textPrimary),
        side: WidgetStatePropertyAll(neutralBorderSide),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: buttonStyle.copyWith(
        foregroundColor: WidgetStatePropertyAll(
          kadakReadableShade(primary, preset.surface),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: KadakSpacing.lg),
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primary,
      foregroundColor: effectiveOnAccent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KadakRadius.lg),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: config.effects.sheetStyle == GlassSheetStyle.amoled
          ? Colors.black
          : premium.elevated.withValues(alpha: 0.92),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KadakRadius.lg),
        side: KadakBorders.side(preset.border),
      ),
      titleTextStyle: textTheme.titleLarge?.copyWith(color: preset.textPrimary),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: preset.textSecondary,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: switch (config.effects.sheetStyle) {
        GlassSheetStyle.amoled => Colors.black,
        GlassSheetStyle.mist => preset.surface.withValues(alpha: 0.78),
        GlassSheetStyle.glass => preset.surface.withValues(alpha: 0.86),
      },
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      showDragHandle: true,
      dragHandleColor: preset.border,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(KadakRadius.sheet),
        ),
        side: KadakBorders.side(preset.border),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: glassFx
          ? premium.elevated.withValues(alpha: 0.88)
          : premium.elevated,
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: preset.textPrimary,
      ),
      actionTextColor: primary,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KadakRadius.md),
        side: KadakBorders.side(preset.border),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => glassFx
            ? Colors.white.withValues(alpha: 0.92)
            : states.contains(WidgetState.selected)
            ? effectiveOnAccent
            : preset.textSecondary,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? primary : preset.surfaceAlt,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? primary : preset.border,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: primary,
      inactiveTrackColor: preset.border,
      thumbColor: glassFx ? Colors.white : primary,
      overlayColor: primary.withValues(alpha: 0.12),
      valueIndicatorColor: premium.elevated,
      valueIndicatorTextStyle: textTheme.labelMedium?.copyWith(
        color: preset.textPrimary,
      ),
      trackHeight: 6,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: preset.surfaceAlt,
      circularTrackColor: preset.surfaceAlt,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: preset.textSecondary,
      textColor: preset.textPrimary,
      titleTextStyle: textTheme.titleSmall?.copyWith(color: preset.textPrimary),
      subtitleTextStyle: textTheme.bodySmall?.copyWith(
        color: preset.textSecondary,
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: KadakSpacing.lg,
        vertical: KadakSpacing.xs,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KadakRadius.md),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: glassFx
          ? preset.surfaceAlt.withValues(alpha: 0.55)
          : preset.surfaceAlt,
      hintStyle: textTheme.bodyMedium?.copyWith(color: preset.textSecondary),
      labelStyle: textTheme.bodyMedium?.copyWith(color: preset.textSecondary),
      floatingLabelStyle: textTheme.labelMedium?.copyWith(color: primary),
      errorStyle: textTheme.bodySmall?.copyWith(color: premium.error),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: KadakSpacing.lg,
        vertical: KadakSpacing.md,
      ),
      border: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: KadakBorders.side(preset.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: KadakBorders.side(preset.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(
          color: primary,
          width: KadakSizes.borderWidthFocus,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: KadakBorders.side(premium.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: inputRadius,
        borderSide: BorderSide(
          color: premium.error,
          width: KadakSizes.borderWidthFocus,
        ),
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
