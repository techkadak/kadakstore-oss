import 'dart:convert';
import '../effects/effects_config.dart';
import 'character_themes.dart';
import 'premium_design.dart';

export 'character_themes.dart';

export '../effects/effects_config.dart';

enum ThemePresetId {
  liquidGlass('Liquid Glass', 'Translucent liquid layers & ambient light'),
  darkAmoled('Dark AMOLED', 'Pure #000000 OLED canvas with razor clarity'),
  lightMinimal('Light Minimal', 'Crisp editorial surfaces & airy whitespace'),
  nothingOs(
    'Nothing OS Inspired',
    'Monochrome modularity with crimson dot pulse',
  ),
  iosGlass('iOS-Inspired Glass', 'Soft frosted surfaces & refined pill depth'),
  cyberpunk('Cyberpunk', 'Electric yellow & neon cyan over void slate'),
  neonTech('Neon Tech', 'Bioluminescent emerald & cyber indigo glow'),
  materialYou('Material You', 'Dynamic wallpaper-reactive tonal palette'),
  midnightPurple('Midnight Purple', 'Deep ultraviolet obsidian & orchid glow'),
  aurora('Aurora', 'Northern-lights teal & violet gradient mesh'),
  minimalBw('Minimal Black & White', 'Pure monochrome high-contrast focus'),
  premiumDynamic('Dynamic Horizon', 'Time-adaptive horizon tones & sheen'),
  neoBrutalistLime(
    'Neo-Brutalist Lime',
    'Cream cards, 2px ink borders & neon lime pop',
  ),
  retroFolderBento(
    'Retro Folder Bento',
    'Folder-tab cards, hard shadows & vibrant icons',
  ),
  bauhausDotted(
    'Bauhaus Dotted Studio',
    'Mustard dotted canvas & sharp studio pills',
  ),
  studyBloomPastel(
    'StudyBloom Lavender',
    'Soft lilac-cream pastels & dreamy rounded UI',
  ),
  berryCreamVelvet(
    'Berry Cream Velvet',
    'Warm blush cream, deep plum velvet & peach pills',
  ),
  voltOliveObsidian(
    'Volt Olive Obsidian',
    'Deep olive-black canvas with electric volt lime deck',
  ),
  mirageDesertGlass(
    'Mirage Desert Glass',
    'Frosted sand-taupe glass with amber & aqua accents',
  ),
  frostedMintWellness(
    'Frosted Mint Wellness',
    'Misty eucalyptus glass & crisp spruce pill dock',
  ),
  neoTactileGlass(
    'Neo-Tactile Glass',
    'Slate frost glass, glowing cyan rings & royal blue pills',
  ),
  pastelEditorial(
    'Pastel Editorial',
    'Blush cream canvas, lavender sky cards & editorial serif',
  ),
  roseGlassNoir(
    'Rose Glass Noir',
    'Translucent rose-tinted glass over deep obsidian bloom',
  ),
  arcDialMinimal(
    'Arc Dial Minimal',
    'Clean porcelain white with pastel orbital ring accents',
  ),
  focusAuroraGlass(
    'Focus Aurora Glass',
    'Indigo-to-peach liquid aurora with frosted bento cards',
  ),
  warmClay3d('Warm Clay 3D', 'Warm porcelain glow cards over soft 3D sky clay'),
  soroyaLiquidFrost(
    'SoRoya Liquid Frost',
    'Icy lavender-pink liquid glass & auto-compact pill dock',
  ),
  noorRamadanGold(
    'Noor Ramadan Gold',
    'Warm cream & gold by day, deep evening brown & gold by night',
  ),
  // v2.6 additions — appended at the END only: presets persist by name, and
  // existing indices/order must never shift for saved choices.
  techKadak(
    'Tech Kadak Default',
    'Pure black canvas, neon lime #A8FF00 & bold white — signature brand',
  ),
  retroPixel(
    'Retro Pixel',
    '8-bit arcade blocks, chunky ink borders & mono type',
  ),
  animeWorld(
    'Anime World',
    'Sakura pink & violet sky over dreamy pastel glass',
  ),
  oceanBlue('Ocean Blue', 'Deep-sea navy, tide cyan & glassy wave surfaces'),
  crimson('Crimson', 'Blood-red neon glow over blackened wine depths'),
  emerald('Emerald', 'Jewel emerald glow over deep forest black'),
  // v2.7 additions — streaming UI experiences, appended at the END only:
  // presets persist by name, existing indices/order must never shift.
  kadakVideo(
    'KadakPlay',
    'Video-first feed — bade thumbnails, chips aur Shorts-style rail',
  ),
  kadakCinema(
    'KadakCinema',
    'Cinematic black, bada hero banner aur poster rails',
  ),
  kadakTvPremium('KadakTV', 'Minimal TV — spacious hero, elegant type'),
  // v3.10.0 Winter Wonderland — appended at the END only: presets
  // persist by name, existing indices/order must never shift.
  winterWonderland(
    'Winter Wonderland',
    'Snowy blue glass, girti barf, snow caps aur lime accent',
  );

  final String label;
  final String description;
  const ThemePresetId(this.label, this.description);
}

enum CardAppearance {
  glass('Liquid Glass'),
  elevated('Elevated Depth'),
  outlined('Crisp Outlined'),
  minimal('Flat Minimal'),
  brutalist('Neo-Brutalist Ink');

  final String label;
  const CardAppearance(this.label);
}

enum SpotlightMotionStyle {
  cube3d('3D Rotating Cube'),
  cinema3d('Cinema 3D Stack'),
  editorialDeck('Editorial Deck'),
  classic('Classic Parallax');

  final String label;
  const SpotlightMotionStyle(this.label);
}

enum NavBarStyle {
  floatingGlass('Floating Glass Pill'),
  soRoyaPill('Liquid Compact Pill'),
  capsuleDock('Capsule Dock'),
  neonRail('Neon Glow Bar'),
  minimalFlat('Minimal Sleek Bar');

  final String label;
  const NavBarStyle(this.label);
}

enum AppIconShape {
  squircle('Squircle'),
  circle('Circle'),
  roundedSquare('Rounded'),
  cutCorner('Tech Chamfer');

  final String label;
  const AppIconShape(this.label);
}

enum AnimationIntensity {
  expressive('Expressive 120Hz', 1.2),
  balanced('Balanced', 1.0),
  subtle('Subtle', 0.55),
  reduced('Reduced / Off', 0.0);

  final String label;
  final double scale;
  const AnimationIntensity(this.label, this.scale);
}

enum FontFamilyChoice {
  spaceGrotesk('Space Grotesk', 'Techy • Kadak feel'),
  inter('Inter', 'Clean • Modern UI'),
  poppins('Poppins', 'Round • Friendly'),
  montserrat('Montserrat', 'Bold • Poster style'),
  roboto('Roboto', 'Classic Android'),
  openSans('Open Sans', 'Soft • Readable'),
  lato('Lato', 'Warm • Humanist'),
  nunito('Nunito', 'Cute • Rounded'),
  raleway('Raleway', 'Elegant • Thin headings'),
  ubuntu('Ubuntu', 'Friendly • Distinct'),
  oswald('Oswald', 'Condensed • Sporty'),
  bebasNeue('Bebas Neue', 'Tall • Cinematic'),
  playfairDisplay('Playfair Display', 'Serif • Elegant'),
  orbitron('Orbitron', 'Futuristic • Sci-fi'),
  rajdhani('Rajdhani', 'Desi tech • Sharp'),
  exo2('Exo 2', 'Gaming • Geometric'),
  manrope('Manrope', 'Modern • Smooth'),
  dmSans('DM Sans', 'Minimal • Crisp'),
  rubik('Rubik', 'Rounded corners'),
  sora('Sora', 'Crypto • Futuristic'),
  outfit('Outfit', 'Geometric • Fresh'),
  plusJakartaSans('Plus Jakarta Sans', 'Modern UI'),
  lexend('Lexend', 'Easy reading'),
  comfortaa('Comfortaa', 'Soft • Bubbly'),
  quicksand('Quicksand', 'Light • Playful'),
  jetbrainsMono('JetBrains Mono', 'Mono • Developer'),
  system('System Default', 'Phone ka apna font');

  final String label;
  final String styleTag;
  const FontFamilyChoice(this.label, this.styleTag);
}

enum KadakLanguage {
  hindi('हिंदी'),
  english('English'),
  hinglish('Hinglish');

  final String label;
  const KadakLanguage(this.label);
}

enum ThemeModeChoice {
  system('System'),
  dark('Dark'),
  light('Light');

  final String label;
  const ThemeModeChoice(this.label);
}

enum HomeLayoutStyle {
  detailedList('Detailed List'),
  bentoGrid('2-Col Bento Grid'),
  compactList('Ultra-Compact');

  final String label;
  const HomeLayoutStyle(this.label);
}

enum CanvasEffectStyle {
  auroraMesh('Aurora Mesh'),
  cyberGrid('Cyber Dot Grid'),
  glowOrbs('Glow Orbs'),
  cleanMatte('Pure Clean Matte');

  final String label;
  const CanvasEffectStyle(this.label);
}

enum PageTransitionStyle {
  cinemaZoom('Cinema Hero Zoom'),
  flip3d('3D Card Flip'),
  slideMotion('Smooth Slide'),
  frostGlass('Frost Glass'),
  crispFade('Crisp Fade');

  final String label;
  const PageTransitionStyle(this.label);
}

enum ButtonChipShape {
  pill('Smooth Pill'),
  squircle('Squircle'),
  sharpBrutalist('Sharp Brutalist');

  final String label;
  const ButtonChipShape(this.label);
}

// 12 Custom Animated Downloading Progress Visualizers
enum DownloadAnimStyle {
  liquidWave('Liquid Wave'),
  neonPulseBar('Neon Cyber Pulse'),
  orbitalRadar('Orbital Radar'),
  segmentedBlocks('Pixel Equalizer'),
  dnaHelix('DNA Helix Stream'),
  speedometerArc('Nitro Speed Gauge'),
  bouncingDots('Kinetic Dot Wave'),
  particleStream('Data Packet Beam'),
  shimmerRibbon('Silk Ribbon'),
  rocketThrust('Rocket Thrust'),
  brutalistBlocks('Brutalist Ink'),
  heartbeatEkg('Pulse EKG'),
  ringFill('Ring Fill'),
  waveTank('Wave Tank'),
  cometTrail('Comet Trail');

  final String label;
  const DownloadAnimStyle(this.label);
}

// C16: Nav Badge Styles
enum NavBadgeStyle {
  counterPill('Counter Pill'),
  glowDot('Glowing Dot'),
  brutalistStamp('Square Stamp');

  final String label;
  const NavBadgeStyle(this.label);
}

/// Card animation style (v3.15.0, Rohit ke 3 + 3 aur): app
/// cards par chalne wala selectable effect. Default Card Snow —
/// winter theme se milta hai. Naam Hinglish saaf, Settings aur
/// Theme Studio dono se chun sakte ho, selection persist hoti hai.
enum CardAnimationStyle {
  rainbowBorder(
    'Rainbow Border',
    'Card ke border par rang-birangi line ghumti hui 🌈',
  ),
  cardSnow('Card Snow', 'Card ke andar halki barf girti hui ❄️'),
  lightSweep('Light Sweep', 'Card par roshni ki lehar guzarti hui ✨'),
  neonGlow('Neon Glow', 'Border neon rang mein dhadakta hua 💚'),
  sparkle('Sparkle', 'Card par chhoti chamak taare jaise ⭐'),
  gradientWave('Gradient Wave', 'Rangon ki lehar card par behti hui 🌊'),
  rainbowSnake(
    'Rainbow Snake',
    'Rainbow snake card ke border par ghumta hua — scroll karne par fast! 🐍🌈',
  );

  final String label;
  final String description;
  const CardAnimationStyle(this.label, this.description);

  static CardAnimationStyle fromSavedName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return CardAnimationStyle.cardSnow;
  }
}

class ThemeStudioConfig {
  final ThemePresetId preset;
  final ThemeModeChoice themeMode;
  final int? customPrimaryArgb;
  final int? customSecondaryArgb;
  final int? customBackgroundArgb;
  final int? customAccentArgb;
  final CardAppearance cardAppearance;

  /// Deprecated (v3.6.0): asal bottom nav `navDesign` padhta hai.
  /// Ye field sirf purani saved pasand/share-code migration ke liye
  /// rakha hai — koi widget ise render nahi karta, UI mein mat dikhao.
  final NavBarStyle navBarStyle;
  final AppIconShape iconShape;
  final AnimationIntensity animationIntensity;
  final double cornerRadius;
  final FontFamilyChoice fontFamily;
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
  // v1.4.0 additions (C9-C16 + DownloadAnimStyle)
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
  // Premium update (2026-12-21): 9 colour themes + 9 anime themes,
  // nav/headline designs and animation speed — all in Settings.
  final PremiumColorTheme premiumColorTheme;

  /// v3.17.0 Appearance: mode System/Light/Dark/AMOLED, glass
  /// quality, aur nav "Theme default" hai ya user ka chuna style.
  final AppearanceMode appearanceMode;
  final GlassQuality glassQuality;
  final bool navUseThemeDefault;

  /// v3.11.0 Frozen Winter look (sirf winter theme active ho tab
  /// asar karta hai; baaki theme par stored rehta hai).
  final WinterVariant winterVariant;

  /// v3.15.0 card animation pasand (default Card Snow).
  final CardAnimationStyle cardAnimationStyle;
  final AnimeTheme? animeTheme;
  final NavDesign navDesign;

  /// v3.8.0: user ne nav design khud chuna hai ya nahi. Default ab
  /// iOS Liquid Glass hai; saved pasand kabhi nahi badlegi — migration
  /// sirf tab jab saved JSON mein navDesign hai hi nahi.
  final bool navDesignChosen;
  final HeadlineDesign headlineDesign;
  final AnimationSpeed animationSpeed;
  final FontFamilyChoice headingFont;
  // Phase 7 animation settings: global style (button/card dabane aur
  // pop-up khulne ka andaaz), effect area, aur band kiye gaye style.
  // Default sab chalu + Expressive intensity — zabardast, halka nahi.
  final PremiumAnimationStyle globalAnimationStyle;
  final AnimationEffectArea animationArea;
  final Set<PremiumAnimationStyle> disabledAnimationStyles;
  // MeeTube effects (2026-12-22): liquid glass, nav lens, jelly
  // controls, particles, sheet style, bounce, search glow, accent,
  // loader, card FX, launch FX — sab Settings se, turant laagu.
  final KadakEffectsConfig effects;
  final KadakLanguage language;
  final Map<String, int> animationSelections;
  // v3.4.0 character themes: null = Default Kadak.
  final CharacterThemeId? characterTheme;
  final bool characterThemeChosen;

  /// v3.18.0 theme-engine fix marker. Purani saved pasand mein ye
  /// nahi hota — tab ek-baar masking saaf hoti hai (custom rang,
  /// accent palette, atka hua mode/nav) taaki theme asal mein
  /// badle. Nayi pasand mein hamesha true save hota hai.
  final bool uiThemeV318;

  /// v3.24.0 anime video theme ka sound on/off (Appearance >
  /// Anime Themes). Default band — achanak awaaz nahi aayegi;
  /// pasand restart ke baad bhi rehti hai.
  final bool animeThemeSound;

  const ThemeStudioConfig({
    this.preset = ThemePresetId.techKadak,
    this.themeMode = ThemeModeChoice.dark,
    this.customPrimaryArgb,
    this.customSecondaryArgb,
    this.customBackgroundArgb,
    this.customAccentArgb,
    this.cardAppearance = CardAppearance.outlined,
    this.navBarStyle = NavBarStyle.neonRail,
    this.iconShape = AppIconShape.squircle,
    this.animationIntensity = AnimationIntensity.expressive,
    this.cornerRadius = 20.0,
    this.fontFamily = FontFamilyChoice.inter,
    this.spotlightStyle = SpotlightMotionStyle.cinema3d,
    this.homeLayout = HomeLayoutStyle.detailedList,
    this.canvasEffect = CanvasEffectStyle.glowOrbs,
    this.showQuickInstallOnCard = true,
    this.showCardMetaPills = true,
    this.cardDescriptionLines = 2,
    this.pageTransition = PageTransitionStyle.frostGlass,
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
    this.navUseThemeDefault = true,
    this.winterVariant = WinterVariant.heavyFrost,
    this.cardAnimationStyle = CardAnimationStyle.cardSnow,
    this.animeTheme,
    this.navDesign = NavDesign.tabIndicator,
    this.navDesignChosen = false,
    this.headlineDesign = HeadlineDesign.classicMarquee,
    this.animationSpeed = AnimationSpeed.normal,
    this.headingFont = FontFamilyChoice.sora,
    this.globalAnimationStyle = PremiumAnimationStyle.elasticBounce,
    this.animationArea = AnimationEffectArea.everywhere,
    this.disabledAnimationStyles = const {},
    this.effects = const KadakEffectsConfig(),
    this.language = KadakLanguage.hinglish,
    this.animationSelections = const {},
    this.characterTheme,
    this.characterThemeChosen = false,
    this.uiThemeV318 = true,
    this.animeThemeSound = false,
  });

  /// Asal mein lagne wala nav style: "Theme default" chuna ho toh
  /// theme ka apna style, warna user ka chuna hua.
  NavDesign get effectiveNavDesign =>
      navUseThemeDefault ? premiumColorTheme.defaultNavDesign : navDesign;

  /// v3.18.0: theme select = POORA look badlo. Sirf
  /// premiumColorTheme badalna kaafi nahi tha (Rohit ka bug:
  /// "theme change hi nahi ho raha") — purane custom rang, accent
  /// palette, atka Dark mode aur purana nav style naye theme ko
  /// mask kar dete the. Isliye select par: theme ka natural mode,
  /// theme-default nav, custom rang saaf, accent palette theme par
  /// wapas, character/anime mask band. User baad mein Mode/Accent/
  /// Nav alag se badal sakta hai — woh pasand phir bani rehti hai.
  ThemeStudioConfig applyUiTheme(PremiumColorTheme theme) => copyWith(
    premiumColorTheme: theme,
    appearanceMode: theme.naturalMode,
    navUseThemeDefault: true,
    customPrimaryArgb: () => null,
    customSecondaryArgb: () => null,
    customBackgroundArgb: () => null,
    customAccentArgb: () => null,
    characterTheme: () => null,
    animeTheme: () => null,
    effects: effects.copyWith(accentPalette: AccentPalette.kadakLime),
    uiThemeV318: true,
  );

  ThemeStudioConfig copyWith({
    ThemePresetId? preset,
    ThemeModeChoice? themeMode,
    int? Function()? customPrimaryArgb,
    int? Function()? customSecondaryArgb,
    int? Function()? customBackgroundArgb,
    int? Function()? customAccentArgb,
    CardAppearance? cardAppearance,
    NavBarStyle? navBarStyle,
    AppIconShape? iconShape,
    AnimationIntensity? animationIntensity,
    double? cornerRadius,
    FontFamilyChoice? fontFamily,
    SpotlightMotionStyle? spotlightStyle,
    HomeLayoutStyle? homeLayout,
    CanvasEffectStyle? canvasEffect,
    bool? showQuickInstallOnCard,
    bool? showCardMetaPills,
    int? cardDescriptionLines,
    PageTransitionStyle? pageTransition,
    bool? showNavLabels,
    int? startupTabIndex,
    String? customGreetingName,
    bool? compactHeader,
    ButtonChipShape? buttonChipShape,
    DownloadAnimStyle? downloadAnimStyle,
    double? glassBlurSigma,
    double? borderThickness,
    double? shadowDepth,
    double? uiFontScale,
    bool? enableSoundFx,
    bool? adaptiveCardTint,
    bool? enableCardSwipes,
    bool? zenMinimalDetails,
    NavBadgeStyle? navBadgeStyle,
    PremiumColorTheme? premiumColorTheme,
    AppearanceMode? appearanceMode,
    GlassQuality? glassQuality,
    bool? navUseThemeDefault,
    WinterVariant? winterVariant,
    CardAnimationStyle? cardAnimationStyle,
    AnimeTheme? Function()? animeTheme,
    NavDesign? navDesign,
    bool? navDesignChosen,
    HeadlineDesign? headlineDesign,
    AnimationSpeed? animationSpeed,
    FontFamilyChoice? headingFont,
    PremiumAnimationStyle? globalAnimationStyle,
    AnimationEffectArea? animationArea,
    Set<PremiumAnimationStyle>? disabledAnimationStyles,
    KadakEffectsConfig? effects,
    KadakLanguage? language,
    Map<String, int>? animationSelections,
    CharacterThemeId? Function()? characterTheme,
    bool? characterThemeChosen,
    bool? uiThemeV318,
    bool? animeThemeSound,
  }) {
    return ThemeStudioConfig(
      preset: preset ?? this.preset,
      themeMode: themeMode ?? this.themeMode,
      customPrimaryArgb: customPrimaryArgb != null
          ? customPrimaryArgb()
          : this.customPrimaryArgb,
      customSecondaryArgb: customSecondaryArgb != null
          ? customSecondaryArgb()
          : this.customSecondaryArgb,
      customBackgroundArgb: customBackgroundArgb != null
          ? customBackgroundArgb()
          : this.customBackgroundArgb,
      customAccentArgb: customAccentArgb != null
          ? customAccentArgb()
          : this.customAccentArgb,
      cardAppearance: cardAppearance ?? this.cardAppearance,
      navBarStyle: navBarStyle ?? this.navBarStyle,
      iconShape: iconShape ?? this.iconShape,
      animationIntensity: animationIntensity ?? this.animationIntensity,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      fontFamily: fontFamily ?? this.fontFamily,
      spotlightStyle: spotlightStyle ?? this.spotlightStyle,
      homeLayout: homeLayout ?? this.homeLayout,
      canvasEffect: canvasEffect ?? this.canvasEffect,
      showQuickInstallOnCard:
          showQuickInstallOnCard ?? this.showQuickInstallOnCard,
      showCardMetaPills: showCardMetaPills ?? this.showCardMetaPills,
      cardDescriptionLines: cardDescriptionLines ?? this.cardDescriptionLines,
      pageTransition: pageTransition ?? this.pageTransition,
      showNavLabels: showNavLabels ?? this.showNavLabels,
      startupTabIndex: startupTabIndex ?? this.startupTabIndex,
      customGreetingName: customGreetingName ?? this.customGreetingName,
      compactHeader: compactHeader ?? this.compactHeader,
      buttonChipShape: buttonChipShape ?? this.buttonChipShape,
      downloadAnimStyle: downloadAnimStyle ?? this.downloadAnimStyle,
      glassBlurSigma: glassBlurSigma ?? this.glassBlurSigma,
      borderThickness: borderThickness ?? this.borderThickness,
      shadowDepth: shadowDepth ?? this.shadowDepth,
      uiFontScale: uiFontScale ?? this.uiFontScale,
      enableSoundFx: enableSoundFx ?? this.enableSoundFx,
      adaptiveCardTint: adaptiveCardTint ?? this.adaptiveCardTint,
      enableCardSwipes: enableCardSwipes ?? this.enableCardSwipes,
      zenMinimalDetails: zenMinimalDetails ?? this.zenMinimalDetails,
      navBadgeStyle: navBadgeStyle ?? this.navBadgeStyle,
      premiumColorTheme: premiumColorTheme ?? this.premiumColorTheme,
      appearanceMode: appearanceMode ?? this.appearanceMode,
      glassQuality: glassQuality ?? this.glassQuality,
      navUseThemeDefault: navUseThemeDefault ?? this.navUseThemeDefault,
      winterVariant: winterVariant ?? this.winterVariant,
      cardAnimationStyle: cardAnimationStyle ?? this.cardAnimationStyle,
      animeTheme: animeTheme != null ? animeTheme() : this.animeTheme,
      navDesign: navDesign ?? this.navDesign,
      navDesignChosen: navDesignChosen ?? this.navDesignChosen,
      headlineDesign: headlineDesign ?? this.headlineDesign,
      animationSpeed: animationSpeed ?? this.animationSpeed,
      headingFont: headingFont ?? this.headingFont,
      globalAnimationStyle: globalAnimationStyle ?? this.globalAnimationStyle,
      animationArea: animationArea ?? this.animationArea,
      disabledAnimationStyles:
          disabledAnimationStyles ?? this.disabledAnimationStyles,
      effects: effects ?? this.effects,
      language: language ?? this.language,
      animationSelections: animationSelections ?? this.animationSelections,
      characterTheme: characterTheme != null
          ? characterTheme()
          : this.characterTheme,
      characterThemeChosen: characterThemeChosen ?? this.characterThemeChosen,
      uiThemeV318: uiThemeV318 ?? this.uiThemeV318,
      animeThemeSound: animeThemeSound ?? this.animeThemeSound,
    );
  }

  /// Theme Studio "Reset All" (v3.6.0): sirf studio ke apne fields
  /// default hote hain. Character pasand, language aur animation
  /// selections user ki alag pasand hain — reset unhe nahi mitata,
  /// warna agle launch par character-selection zabardasti khulta tha.
  ThemeStudioConfig resetPreservingUserChoices() =>
      const ThemeStudioConfig().copyWith(
        characterTheme: () => characterTheme,
        characterThemeChosen: characterThemeChosen,
        language: language,
        animationSelections: animationSelections,
      );

  Map<String, dynamic> toJson() => {
    'preset': preset.name,
    'themeMode': themeMode.name,
    'customPrimaryArgb': customPrimaryArgb,
    'customSecondaryArgb': customSecondaryArgb,
    'customBackgroundArgb': customBackgroundArgb,
    'customAccentArgb': customAccentArgb,
    'cardAppearance': cardAppearance.name,
    'navBarStyle': navBarStyle.name,
    'iconShape': iconShape.name,
    'animationIntensity': animationIntensity.name,
    'cornerRadius': cornerRadius,
    'fontFamily': fontFamily.name,
    'spotlightStyle': spotlightStyle.name,
    'homeLayout': homeLayout.name,
    'canvasEffect': canvasEffect.name,
    'showQuickInstallOnCard': showQuickInstallOnCard,
    'showCardMetaPills': showCardMetaPills,
    'cardDescriptionLines': cardDescriptionLines,
    'pageTransition': pageTransition.name,
    'showNavLabels': showNavLabels,
    'startupTabIndex': startupTabIndex,
    'customGreetingName': customGreetingName,
    'compactHeader': compactHeader,
    'buttonChipShape': buttonChipShape.name,
    'downloadAnimStyle': downloadAnimStyle.name,
    'glassBlurSigma': glassBlurSigma,
    'borderThickness': borderThickness,
    'shadowDepth': shadowDepth,
    'uiFontScale': uiFontScale,
    'enableSoundFx': enableSoundFx,
    'adaptiveCardTint': adaptiveCardTint,
    'enableCardSwipes': enableCardSwipes,
    'zenMinimalDetails': zenMinimalDetails,
    'navBadgeStyle': navBadgeStyle.name,
    'premiumColorTheme': premiumColorTheme.name,
    'appearanceMode': appearanceMode.name,
    'glassQuality': glassQuality.name,
    'navUseThemeDefault': navUseThemeDefault,
    'winterVariant': winterVariant.name,
    'cardAnimationStyle': cardAnimationStyle.name,
    'animeTheme': animeTheme?.name,
    'navDesign': navDesign.name,
    'navDesignChosen': navDesignChosen,
    'headlineDesign': headlineDesign.name,
    'animationSpeed': animationSpeed.name,
    'headingFont': headingFont.name,
    'globalAnimationStyle': globalAnimationStyle.name,
    'animationArea': animationArea.name,
    'disabledAnimationStyles': disabledAnimationStyles
        .map((e) => e.name)
        .toList(),
    'effects': effects.toJson(),
    'language': language.name,
    'animationSelections': animationSelections,
    'characterTheme': characterTheme?.name,
    'characterThemeChosen': characterThemeChosen,
    'uiThemeV318': uiThemeV318,
    'animeThemeSound': animeThemeSound,
  };

  String toShareCode() {
    final encoded = base64UrlEncode(utf8.encode(jsonEncode(toJson())));
    return 'KADAKTHEME:$encoded';
  }

  static ThemeStudioConfig? tryParseShareCode(String raw) {
    final cleaned = raw.trim();
    final payload = cleaned.startsWith('KADAKTHEME:')
        ? cleaned.substring('KADAKTHEME:'.length)
        : cleaned;
    try {
      final decoded = utf8.decode(base64Url.decode(payload));
      final map = jsonDecode(decoded);
      if (map is Map<String, dynamic>) {
        return ThemeStudioConfig.fromJson(map);
      }
    } catch (_) {}
    return null;
  }

  factory ThemeStudioConfig.fromJson(Map<String, dynamic> json) {
    // Type-mismatch wala purana/cloud JSON (string ki jagah number
    // ulta) cast crash karke poori pasand default par gira deta tha.
    num? numOf(Object? v) => v is num ? v : null;

    T byName<T extends Enum>(List<T> values, String? raw, T fallback) {
      if (raw == null) return fallback;
      return values.firstWhere((e) => e.name == raw, orElse: () => fallback);
    }

    final legacyPreset = byName(
      ThemePresetId.values,
      json['preset']?.toString(),
      ThemePresetId.techKadak,
    );
    // v3.18.0 ek-baar migration: purani pasand (marker nahi) mein
    // masking saaf karo warna theme badalne par bhi purana look
    // chipka rehta tha. Baaki saari pasand (font, animation,
    // card animation, language...) bilkul waisi rehti hai.
    final v318Migrated = json['uiThemeV318'] == true;
    final parsed = ThemeStudioConfig(
      preset: legacyPreset,
      themeMode: byName(
        ThemeModeChoice.values,
        json['themeMode']?.toString(),
        ThemeModeChoice.dark,
      ),
      customPrimaryArgb: numOf(json['customPrimaryArgb'])?.toInt(),
      customSecondaryArgb: numOf(json['customSecondaryArgb'])?.toInt(),
      customBackgroundArgb: numOf(json['customBackgroundArgb'])?.toInt(),
      customAccentArgb: numOf(json['customAccentArgb'])?.toInt(),
      cardAppearance: byName(
        CardAppearance.values,
        json['cardAppearance']?.toString(),
        const ThemeStudioConfig().cardAppearance,
      ),
      navBarStyle: byName(
        NavBarStyle.values,
        json['navBarStyle']?.toString(),
        const ThemeStudioConfig().navBarStyle,
      ),
      iconShape: byName(
        AppIconShape.values,
        json['iconShape']?.toString(),
        AppIconShape.squircle,
      ),
      animationIntensity: byName(
        AnimationIntensity.values,
        json['animationIntensity']?.toString(),
        const ThemeStudioConfig().animationIntensity,
      ),
      cornerRadius: (numOf(json['cornerRadius'])?.toDouble() ?? 20.0).clamp(
        4.0,
        28.0,
      ),
      fontFamily: byName(
        FontFamilyChoice.values,
        json['fontFamily']?.toString(),
        const ThemeStudioConfig().fontFamily,
      ),
      spotlightStyle: byName(
        SpotlightMotionStyle.values,
        json['spotlightStyle']?.toString(),
        SpotlightMotionStyle.cinema3d,
      ),
      homeLayout: byName(
        HomeLayoutStyle.values,
        json['homeLayout']?.toString(),
        HomeLayoutStyle.detailedList,
      ),
      canvasEffect: byName(
        CanvasEffectStyle.values,
        json['canvasEffect']?.toString(),
        CanvasEffectStyle.glowOrbs,
      ),
      showQuickInstallOnCard: json['showQuickInstallOnCard'] != false,
      showCardMetaPills: json['showCardMetaPills'] != false,
      cardDescriptionLines: (numOf(json['cardDescriptionLines'])?.toInt() ?? 2)
          .clamp(1, 3),
      pageTransition: byName(
        PageTransitionStyle.values,
        json['pageTransition']?.toString(),
        const ThemeStudioConfig().pageTransition,
      ),
      showNavLabels: json['showNavLabels'] != false,
      startupTabIndex: (numOf(json['startupTabIndex'])?.toInt() ?? 0).clamp(
        0,
        7,
      ),
      customGreetingName: json['customGreetingName']?.toString() ?? '',
      compactHeader: json['compactHeader'] == true,
      buttonChipShape: byName(
        ButtonChipShape.values,
        json['buttonChipShape']?.toString(),
        ButtonChipShape.pill,
      ),
      downloadAnimStyle: byName(
        DownloadAnimStyle.values,
        json['downloadAnimStyle']?.toString(),
        DownloadAnimStyle.liquidWave,
      ),
      glassBlurSigma: (numOf(json['glassBlurSigma'])?.toDouble() ?? 14.0).clamp(
        0.0,
        28.0,
      ),
      borderThickness: (numOf(json['borderThickness'])?.toDouble() ?? 1.2)
          .clamp(0.5, 3.5),
      shadowDepth: (numOf(json['shadowDepth'])?.toDouble() ?? 1.0).clamp(
        0.0,
        2.0,
      ),
      uiFontScale: (numOf(json['uiFontScale'])?.toDouble() ?? 1.0).clamp(
        0.85,
        1.20,
      ),
      enableSoundFx: json['enableSoundFx'] == true,
      adaptiveCardTint: json['adaptiveCardTint'] == true,
      enableCardSwipes: json['enableCardSwipes'] != false,
      zenMinimalDetails: json['zenMinimalDetails'] == true,
      navBadgeStyle: byName(
        NavBadgeStyle.values,
        json['navBadgeStyle']?.toString(),
        NavBadgeStyle.counterPill,
      ),
      // Purani pasand migration: premium theme saved na ho toh purane
      // preset ke sabse paas wala premium colour theme lagega.
      premiumColorTheme: json['premiumColorTheme'] == null
          ? premiumThemeForLegacyPreset(legacyPreset)
          : PremiumColorTheme.fromSavedName(
              json['premiumColorTheme']?.toString(),
            ),
      appearanceMode: json['appearanceMode'] == null
          ? (json['premiumColorTheme']?.toString() == 'amoledBlack'
                ? AppearanceMode.amoled
                : json['premiumColorTheme']?.toString() == 'pureLight'
                ? AppearanceMode.light
                : switch (json['themeMode']?.toString()) {
                    'light' => AppearanceMode.light,
                    'system' => AppearanceMode.system,
                    _ => AppearanceMode.dark,
                  })
          : AppearanceMode.fromSavedName(json['appearanceMode']?.toString()),
      glassQuality: GlassQuality.fromSavedName(
        json['glassQuality']?.toString(),
      ),
      navUseThemeDefault:
          json['navUseThemeDefault'] is bool
              ? json['navUseThemeDefault'] as bool
              : json['navDesignChosen'] != true,
      // Purana JSON/share-code (field nahi) -> Heavy Frost default.
      winterVariant: WinterVariant.fromSavedName(
        json['winterVariant']?.toString(),
      ),
      cardAnimationStyle: CardAnimationStyle.fromSavedName(
        json['cardAnimationStyle']?.toString(),
      ),
      animeTheme: json['animeTheme'] == null
          ? null
          : byName(
              AnimeTheme.values,
              json['animeTheme']?.toString(),
              AnimeTheme.silverJersey,
            ),
      // v3.8.0 default iOS Liquid Glass — sirf tab jab saved pasand
      // hai hi nahi. Saved floatingPill (purana default) bhi preserve:
      // pata nahi user ne khud chuna tha ya nahi, pasand kuchalna mana.
      // v3.9.0: purane 15 naam naye 8 mein migrate — pasand reset nahi.
      navDesign: NavDesign.fromSavedName(json['navDesign']?.toString()),
      navDesignChosen: json['navDesignChosen'] == true,
      headlineDesign: byName(
        HeadlineDesign.values,
        json['headlineDesign']?.toString(),
        HeadlineDesign.classicMarquee,
      ),
      animationSpeed: byName(
        AnimationSpeed.values,
        json['animationSpeed']?.toString(),
        AnimationSpeed.normal,
      ),
      headingFont: byName(
        FontFamilyChoice.values,
        json['headingFont']?.toString(),
        FontFamilyChoice.sora,
      ),
      globalAnimationStyle: byName(
        PremiumAnimationStyle.values,
        json['globalAnimationStyle']?.toString(),
        PremiumAnimationStyle.elasticBounce,
      ),
      animationArea: byName(
        AnimationEffectArea.values,
        json['animationArea']?.toString(),
        AnimationEffectArea.everywhere,
      ),
      disabledAnimationStyles: {
        for (final raw
            in (json['disabledAnimationStyles'] is List
                ? json['disabledAnimationStyles'] as List
                : const []))
          ...PremiumAnimationStyle.values.where(
            (e) => e.name == raw.toString(),
          ),
      },
      language: byName(
        KadakLanguage.values,
        json['language']?.toString(),
        KadakLanguage.hinglish,
      ),
      animationSelections: {
        for (final e
            in (json['animationSelections'] is Map
                    ? (json['animationSelections'] as Map)
                    : const {})
                .entries)
          e.key.toString(): ((numOf(e.value))?.toInt() ?? 0).clamp(0, 14),
      },
      effects: KadakEffectsConfig.fromJson(
        json['effects'] is Map
            ? Map<String, dynamic>.from(json['effects'] as Map)
            : null,
      ),
      characterTheme: json['characterTheme'] == null
          ? null
          : CharacterThemeId.values
                .where((e) => e.name == json['characterTheme']?.toString())
                .firstOrNull,
      characterThemeChosen: json['characterThemeChosen'] == true,
      uiThemeV318: true,
      animeThemeSound: json['animeThemeSound'] == true,
    );
    if (v318Migrated) return parsed;
    return parsed.copyWith(
      appearanceMode: parsed.premiumColorTheme.naturalMode,
      navUseThemeDefault: true,
      customPrimaryArgb: () => null,
      customSecondaryArgb: () => null,
      customBackgroundArgb: () => null,
      customAccentArgb: () => null,
      effects: parsed.effects.copyWith(
        accentPalette: AccentPalette.kadakLime,
      ),
    );
  }
}
