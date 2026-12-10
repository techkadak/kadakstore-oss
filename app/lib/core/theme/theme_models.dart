enum ThemePresetId {
  liquidGlass('Liquid Glass', 'Translucent liquid layers & ambient light'),
  darkAmoled('Dark AMOLED', 'Pure #000000 OLED canvas with razor clarity'),
  lightMinimal('Light Minimal', 'Crisp editorial surfaces & airy whitespace'),
  nothingOs('Nothing OS Inspired', 'Monochrome modularity with crimson dot pulse'),
  iosGlass('iOS-Inspired Glass', 'Soft frosted surfaces & refined pill depth'),
  cyberpunk('Cyberpunk', 'Electric yellow & neon cyan over void slate'),
  neonTech('Neon Tech', 'Bioluminescent emerald & cyber indigo glow'),
  materialYou('Material You', 'Dynamic wallpaper-reactive tonal palette'),
  midnightPurple('Midnight Purple', 'Deep ultraviolet obsidian & orchid glow'),
  aurora('Aurora', 'Northern-lights teal & violet gradient mesh'),
  minimalBw('Minimal Black & White', 'Pure monochrome high-contrast focus'),
  premiumDynamic('Premium Dynamic', 'Time-adaptive horizon tones & sheen'),
  neoBrutalistLime('Neo-Brutalist Lime', 'Cream cards, 2px ink borders & neon lime pop'),
  retroFolderBento('Retro Folder Bento', 'Folder-tab cards, hard shadows & vibrant icons'),
  bauhausDotted('Bauhaus Dotted Studio', 'Mustard dotted canvas & sharp studio pills'),
  studyBloomPastel('StudyBloom Lavender', 'Soft lilac-cream pastels & dreamy rounded UI');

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
  cinema3d('Cinema 3D Stack'),
  editorialDeck('Editorial Deck'),
  classic('Classic Parallax');

  final String label;
  const SpotlightMotionStyle(this.label);
}

enum NavBarStyle {
  floatingGlass('Floating Glass Pill'),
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
  spaceGrotesk('Space Grotesk'),
  inter('Inter'),
  jetbrainsMono('JetBrains Mono'),
  system('System Default');

  final String label;
  const FontFamilyChoice(this.label);
}

enum ThemeModeChoice {
  system('System'),
  dark('Dark'),
  light('Light');

  final String label;
  const ThemeModeChoice(this.label);
}

class ThemeStudioConfig {
  final ThemePresetId preset;
  final ThemeModeChoice themeMode;
  final int? customPrimaryArgb;
  final int? customSecondaryArgb;
  final int? customBackgroundArgb;
  final int? customAccentArgb;
  final CardAppearance cardAppearance;
  final NavBarStyle navBarStyle;
  final AppIconShape iconShape;
  final AnimationIntensity animationIntensity;
  final double cornerRadius;
  final FontFamilyChoice fontFamily;
  final SpotlightMotionStyle spotlightStyle;

  const ThemeStudioConfig({
    this.preset = ThemePresetId.liquidGlass,
    this.themeMode = ThemeModeChoice.dark,
    this.customPrimaryArgb,
    this.customSecondaryArgb,
    this.customBackgroundArgb,
    this.customAccentArgb,
    this.cardAppearance = CardAppearance.glass,
    this.navBarStyle = NavBarStyle.floatingGlass,
    this.iconShape = AppIconShape.squircle,
    this.animationIntensity = AnimationIntensity.balanced,
    this.cornerRadius = 20.0,
    this.fontFamily = FontFamilyChoice.spaceGrotesk,
    this.spotlightStyle = SpotlightMotionStyle.cinema3d,
  });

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
  }) {
    return ThemeStudioConfig(
      preset: preset ?? this.preset,
      themeMode: themeMode ?? this.themeMode,
      customPrimaryArgb: customPrimaryArgb != null ? customPrimaryArgb() : this.customPrimaryArgb,
      customSecondaryArgb: customSecondaryArgb != null ? customSecondaryArgb() : this.customSecondaryArgb,
      customBackgroundArgb: customBackgroundArgb != null ? customBackgroundArgb() : this.customBackgroundArgb,
      customAccentArgb: customAccentArgb != null ? customAccentArgb() : this.customAccentArgb,
      cardAppearance: cardAppearance ?? this.cardAppearance,
      navBarStyle: navBarStyle ?? this.navBarStyle,
      iconShape: iconShape ?? this.iconShape,
      animationIntensity: animationIntensity ?? this.animationIntensity,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      fontFamily: fontFamily ?? this.fontFamily,
      spotlightStyle: spotlightStyle ?? this.spotlightStyle,
    );
  }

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
      };

  factory ThemeStudioConfig.fromJson(Map<String, dynamic> json) {
    T byName<T extends Enum>(List<T> values, String? raw, T fallback) {
      if (raw == null) return fallback;
      return values.firstWhere((e) => e.name == raw, orElse: () => fallback);
    }

    return ThemeStudioConfig(
      preset: byName(ThemePresetId.values, json['preset']?.toString(), ThemePresetId.liquidGlass),
      themeMode: byName(ThemeModeChoice.values, json['themeMode']?.toString(), ThemeModeChoice.dark),
      customPrimaryArgb: (json['customPrimaryArgb'] as num?)?.toInt(),
      customSecondaryArgb: (json['customSecondaryArgb'] as num?)?.toInt(),
      customBackgroundArgb: (json['customBackgroundArgb'] as num?)?.toInt(),
      customAccentArgb: (json['customAccentArgb'] as num?)?.toInt(),
      cardAppearance: byName(CardAppearance.values, json['cardAppearance']?.toString(), CardAppearance.glass),
      navBarStyle: byName(NavBarStyle.values, json['navBarStyle']?.toString(), NavBarStyle.floatingGlass),
      iconShape: byName(AppIconShape.values, json['iconShape']?.toString(), AppIconShape.squircle),
      animationIntensity: byName(AnimationIntensity.values, json['animationIntensity']?.toString(), AnimationIntensity.balanced),
      cornerRadius: ((json['cornerRadius'] as num?)?.toDouble() ?? 20.0).clamp(4.0, 28.0),
      fontFamily: byName(FontFamilyChoice.values, json['fontFamily']?.toString(), FontFamilyChoice.spaceGrotesk),
      spotlightStyle: byName(SpotlightMotionStyle.values, json['spotlightStyle']?.toString(), SpotlightMotionStyle.cinema3d),
    );
  }
}
