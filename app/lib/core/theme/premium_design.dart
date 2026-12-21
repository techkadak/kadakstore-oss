// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'theme_models.dart';

/// KadakStore premium update (2026-12-21) design system.
///
/// Two layers, both selectable in Settings:
///  * [PremiumColorTheme] — the 9 colour themes that re-skin the whole app.
///  * [AnimeTheme] — the 9 anime wallpaper themes (own original art in the
///    reference style/mood; no copyrighted character, logo or watermark).
///    Picking an anime theme also applies its paired colour accent and
///    font pairing, so the whole UI changes, not just the background.
///
/// The old 37 presets are removed from the UI; a saved old preset migrates
/// to the nearest premium colour theme via [premiumThemeForLegacyPreset].
enum PremiumColorTheme {
  neonDark('Neon Dark', 'Kaala canvas, neon-lime glow — Kadak signature'),
  cyberPurple('Cyber Purple', 'Baingani aur magenta neon glow'),
  aquaBlue('Aqua Blue', 'Aqua-cyan glow, gehri neeli raat'),
  sunsetOrange('Sunset Orange', 'Narangi-peeli sunset glow'),
  crimsonRed('Crimson Red', 'Laal neon glow, kaali gehrai'),
  emeraldTeal('Emerald Teal', 'Hara-teal jewel glow'),
  royalBlue('Royal Blue', 'Shahi neela glow'),
  pureLight('Pure Light', 'Safed light mode, lime accent'),
  amoledBlack('AMOLED Black', 'Poora kaala, battery bachane wala');

  final String label;
  final String description;
  const PremiumColorTheme(this.label, this.description);

  bool get isLight => this == PremiumColorTheme.pureLight;
}

class PremiumPalette {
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
  final bool useGlow;

  const PremiumPalette({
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
    this.useGlow = true,
  });
}

PremiumPalette paletteForPremiumTheme(PremiumColorTheme theme) {
  switch (theme) {
    case PremiumColorTheme.neonDark:
      return const PremiumPalette(
        primary: Color(0xFFA8FF00),
        secondary: Color(0xFF7C3AED),
        accent: Color(0xFFA8FF00),
        bgTop: Color(0xFF050505),
        bgBottom: Color(0xFF0D0D12),
        surface: Color(0xFF121218),
        surfaceAlt: Color(0xFF1A1A22),
        border: Color(0xFF2A2A35),
        textPrimary: Color(0xFFFFFFFF),
        textSecondary: Color(0xFFB8B8C4),
      );
    case PremiumColorTheme.cyberPurple:
      return const PremiumPalette(
        primary: Color(0xFFB537F2),
        secondary: Color(0xFFFF2E9E),
        accent: Color(0xFFD946EF),
        bgTop: Color(0xFF0B0218),
        bgBottom: Color(0xFF170A2E),
        surface: Color(0xFF1B0F33),
        surfaceAlt: Color(0xFF261547),
        border: Color(0xFF3D2566),
        textPrimary: Color(0xFFF7F0FF),
        textSecondary: Color(0xFFC4B0E8),
      );
    case PremiumColorTheme.aquaBlue:
      return const PremiumPalette(
        primary: Color(0xFF00E5FF),
        secondary: Color(0xFF2979FF),
        accent: Color(0xFF18FFFF),
        bgTop: Color(0xFF010B14),
        bgBottom: Color(0xFF03202E),
        surface: Color(0xFF062634),
        surfaceAlt: Color(0xFF0A3446),
        border: Color(0xFF11495F),
        textPrimary: Color(0xFFE8FBFF),
        textSecondary: Color(0xFF9FD4E6),
      );
    case PremiumColorTheme.sunsetOrange:
      return const PremiumPalette(
        primary: Color(0xFFFF7A00),
        secondary: Color(0xFFFFC400),
        accent: Color(0xFFFF9100),
        bgTop: Color(0xFF140701),
        bgBottom: Color(0xFF2A0E02),
        surface: Color(0xFF331505),
        surfaceAlt: Color(0xFF452008),
        border: Color(0xFF5F2E0D),
        textPrimary: Color(0xFFFFF3E6),
        textSecondary: Color(0xFFE8C39F),
      );
    case PremiumColorTheme.crimsonRed:
      return const PremiumPalette(
        primary: Color(0xFFFF1744),
        secondary: Color(0xFFD50000),
        accent: Color(0xFFFF5252),
        bgTop: Color(0xFF120103),
        bgBottom: Color(0xFF26040A),
        surface: Color(0xFF2E0710),
        surfaceAlt: Color(0xFF3F0B18),
        border: Color(0xFF5C1224),
        textPrimary: Color(0xFFFFEEF1),
        textSecondary: Color(0xFFE8A9B4),
      );
    case PremiumColorTheme.emeraldTeal:
      return const PremiumPalette(
        primary: Color(0xFF00E676),
        secondary: Color(0xFF00BFA5),
        accent: Color(0xFF1DE9B6),
        bgTop: Color(0xFF01120B),
        bgBottom: Color(0xFF03231A),
        surface: Color(0xFF062B20),
        surfaceAlt: Color(0xFF0A3A2C),
        border: Color(0xFF11523E),
        textPrimary: Color(0xFFE9FFF5),
        textSecondary: Color(0xFF9FE6CC),
      );
    case PremiumColorTheme.royalBlue:
      return const PremiumPalette(
        primary: Color(0xFF448AFF),
        secondary: Color(0xFF651FFF),
        accent: Color(0xFF69A7FF),
        bgTop: Color(0xFF020617),
        bgBottom: Color(0xFF071233),
        surface: Color(0xFF0B1A42),
        surfaceAlt: Color(0xFF11255C),
        border: Color(0xFF1D3880),
        textPrimary: Color(0xFFEEF4FF),
        textSecondary: Color(0xFFA9C2E8),
      );
    case PremiumColorTheme.pureLight:
      return const PremiumPalette(
        primary: Color(0xFF65A30D),
        secondary: Color(0xFF7C3AED),
        accent: Color(0xFF84CC16),
        bgTop: Color(0xFFFFFFFF),
        bgBottom: Color(0xFFF2F7E9),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFF1F5E9),
        border: Color(0xFFD9E2CC),
        textPrimary: Color(0xFF141A0E),
        textSecondary: Color(0xFF5B6650),
        useGlow: false,
      );
    case PremiumColorTheme.amoledBlack:
      return const PremiumPalette(
        primary: Color(0xFFA8FF00),
        secondary: Color(0xFF00E5FF),
        accent: Color(0xFFA8FF00),
        bgTop: Color(0xFF000000),
        bgBottom: Color(0xFF000000),
        surface: Color(0xFF0A0A0A),
        surfaceAlt: Color(0xFF141414),
        border: Color(0xFF242424),
        textPrimary: Color(0xFFFFFFFF),
        textSecondary: Color(0xFFB0B0B0),
      );
  }
}

/// Old 37 presets -> nearest premium colour theme, so a saved choice from
/// v2.8.0 or earlier lands on a sensible new look instead of crashing or
/// resetting to default.
PremiumColorTheme premiumThemeForLegacyPreset(ThemePresetId preset) {
  switch (preset) {
    case ThemePresetId.techKadak:
    case ThemePresetId.neonTech:
    case ThemePresetId.voltOliveObsidian:
    case ThemePresetId.neoBrutalistLime:
    case ThemePresetId.retroPixel:
    case ThemePresetId.bauhausDotted:
    case ThemePresetId.retroFolderBento:
      return PremiumColorTheme.neonDark;
    case ThemePresetId.darkAmoled:
    case ThemePresetId.minimalBw:
    case ThemePresetId.nothingOs:
    case ThemePresetId.kadakCinema:
    case ThemePresetId.kadakTvPremium:
      return PremiumColorTheme.amoledBlack;
    case ThemePresetId.lightMinimal:
    case ThemePresetId.arcDialMinimal:
    case ThemePresetId.pastelEditorial:
    case ThemePresetId.studyBloomPastel:
    case ThemePresetId.berryCreamVelvet:
    case ThemePresetId.warmClay3d:
    case ThemePresetId.mirageDesertGlass:
    case ThemePresetId.noorRamadanGold:
      return PremiumColorTheme.pureLight;
    case ThemePresetId.midnightPurple:
    case ThemePresetId.animeWorld:
    case ThemePresetId.roseGlassNoir:
    case ThemePresetId.soroyaLiquidFrost:
    case ThemePresetId.focusAuroraGlass:
    case ThemePresetId.kadakVideo:
      return PremiumColorTheme.cyberPurple;
    case ThemePresetId.oceanBlue:
    case ThemePresetId.neoTactileGlass:
    case ThemePresetId.iosGlass:
    case ThemePresetId.liquidGlass:
    case ThemePresetId.materialYou:
    case ThemePresetId.premiumDynamic:
      return PremiumColorTheme.royalBlue;
    case ThemePresetId.aurora:
    case ThemePresetId.emerald:
    case ThemePresetId.frostedMintWellness:
      return PremiumColorTheme.emeraldTeal;
    case ThemePresetId.cyberpunk:
      return PremiumColorTheme.aquaBlue;
    case ThemePresetId.crimson:
      return PremiumColorTheme.crimsonRed;
  }
}

/// The 9 anime wallpaper themes. Phase 8: har theme ki apni ORIGINAL
/// code-bani scene art bundle hai (`scripts/generate_anime_theme_art.py`,
/// WebP, sirf rang/mood reference se prerit) — kisi dusre artist ka
/// kaam, koi company/club logo, koi mashhoor character nahi.
/// Character wali generated art abhi bachi hai; tab tak ye scene art +
/// app ke apne character assets saath dikhte hain. Art load na ho toh
/// scene gradient fallback hai (kabhi blank nahi).
enum AnimeTheme {
  violetGym(
    'Violet Gym',
    'Baingani gym energy, neon glow',
    PremiumColorTheme.cyberPurple,
    FontFamilyChoice.orbitron,
    FontFamilyChoice.inter,
    [Color(0xFF2A0A4A), Color(0xFF7C3AED), Color(0xFFFF2E9E)],
  ),
  silverBraid(
    'Silver Braid',
    'Chaandi baal, thanda neela glow',
    PremiumColorTheme.royalBlue,
    FontFamilyChoice.sora,
    FontFamilyChoice.inter,
    [Color(0xFF0B1A42), Color(0xFF448AFF), Color(0xFFB0C4DE)],
  ),
  lavenderDress(
    'Lavender Dress',
    'Halka baingani, safed naram roshni',
    PremiumColorTheme.cyberPurple,
    FontFamilyChoice.poppins,
    FontFamilyChoice.plusJakartaSans,
    [Color(0xFF241038), Color(0xFF9D6BFF), Color(0xFFF3E8FF)],
  ),
  cocoaTee(
    'Cocoa Tee',
    'Bhoora garam andaaz, sunehra glow',
    PremiumColorTheme.sunsetOrange,
    FontFamilyChoice.rajdhani,
    FontFamilyChoice.inter,
    [Color(0xFF2A1503), Color(0xFFB45309), Color(0xFFF59E0B)],
  ),
  violetLace(
    'Violet Lace',
    'Gehra baingani, gulabi chamak',
    PremiumColorTheme.cyberPurple,
    FontFamilyChoice.sora,
    FontFamilyChoice.plusJakartaSans,
    [Color(0xFF1B0533), Color(0xFF7C3AED), Color(0xFFF472B6)],
  ),
  redLibrary(
    'Red Library',
    'Laal library, garam kitaabi roshni',
    PremiumColorTheme.crimsonRed,
    FontFamilyChoice.sora,
    FontFamilyChoice.inter,
    [Color(0xFF2E0710), Color(0xFFDC2626), Color(0xFFFCA5A5)],
  ),
  silverJersey(
    'Silver Jersey',
    'Chaandi jersey, lime-neon khel wala josh',
    PremiumColorTheme.neonDark,
    FontFamilyChoice.spaceGrotesk,
    FontFamilyChoice.inter,
    [Color(0xFF0D0D12), Color(0xFF374151), Color(0xFFA8FF00)],
  ),
  tealGym(
    'Teal Gym',
    'Teal gym taakat, cyan glow',
    PremiumColorTheme.aquaBlue,
    FontFamilyChoice.orbitron,
    FontFamilyChoice.inter,
    [Color(0xFF03202E), Color(0xFF0E7490), Color(0xFF22D3EE)],
  ),
  silverPink(
    'Silver Pink',
    'Chaandi-gulabi naram neon',
    PremiumColorTheme.cyberPurple,
    FontFamilyChoice.poppins,
    FontFamilyChoice.inter,
    [Color(0xFF2A0A2E), Color(0xFFDB2777), Color(0xFFF9A8D4)],
  );

  final String label;
  final String description;
  final PremiumColorTheme pairedColorTheme;
  final FontFamilyChoice headingFont;
  final FontFamilyChoice bodyFont;
  final List<Color> sceneColors;

  const AnimeTheme(
    this.label,
    this.description,
    this.pairedColorTheme,
    this.headingFont,
    this.bodyFont,
    this.sceneColors,
  );

  LinearGradient get sceneGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: sceneColors,
  );

  /// Bundled original scene art (900x1200 WebP).
  String get artAsset => switch (this) {
    AnimeTheme.violetGym => 'assets/images/anime_themes/violet_gym.webp',
    AnimeTheme.silverBraid => 'assets/images/anime_themes/silver_braid.webp',
    AnimeTheme.lavenderDress =>
      'assets/images/anime_themes/lavender_dress.webp',
    AnimeTheme.cocoaTee => 'assets/images/anime_themes/cocoa_tee.webp',
    AnimeTheme.violetLace => 'assets/images/anime_themes/violet_lace.webp',
    AnimeTheme.redLibrary => 'assets/images/anime_themes/red_library.webp',
    AnimeTheme.silverJersey => 'assets/images/anime_themes/silver_jersey.webp',
    AnimeTheme.tealGym => 'assets/images/anime_themes/teal_gym.webp',
    AnimeTheme.silverPink => 'assets/images/anime_themes/silver_pink.webp',
  };

  /// Hero/banner background ke liye art + padhne layak gehra overlay.
  /// Anime theme na ho toh null (caller apna gradient rakhe).
  DecorationImage? get heroDecorationImage => DecorationImage(
    image: AssetImage(artAsset),
    fit: BoxFit.cover,
    colorFilter: ColorFilter.mode(
      Colors.black.withValues(alpha: 0.38),
      BlendMode.darken,
    ),
  );

}



/// Bottom navigation designs — all 6 live in Settings (Rohit, 2026-12-21:
/// "Ye saare rakhne hain setting mein jaakar hum change kar sakein").
enum NavDesign {
  liquidGlass('Liquid Glass', 'Sheeshe jaisi gol pill bar'),
  neonDock('Neon Dock', 'Kate-kone techy bar, neon kinara'),
  animeCard('Anime Card', 'Leher-daar bar, beech wala tab ubhra'),
  minimalLine('Minimal Line', 'Saada bar, chuna tab accent line se'),
  floatingPill('Floating Pill', 'Tairti gol pill, beech wala glow ghara'),
  roundedIcon('Rounded Icon', 'Har tab alag box, chuna box bhara');

  final String label;
  final String description;
  const NavDesign(this.label, this.description);
}

/// Top-bar headline/marquee designs — all 6 live in Settings.
enum HeadlineDesign {
  classicMarquee('Classic Marquee', 'Pill mein lagatar sarakti headline'),
  typewriterReveal(
    'Typewriter Reveal',
    'Akshar-akshar typing, khaas shabd highlight',
  ),
  slideCardNews('Slide Card News', 'Icon wale card ek-ek karke badlein'),
  waveGlowMarquee('Wave Glow Marquee', 'Leher banner par headline'),
  boldBannerRotation('Bold Banner Rotation', 'Bada bold text khud slide ho'),
  neonChipMarquee('Neon Chip Marquee', 'Neon chip ki kataar sarakti hui');

  final String label;
  final String description;
  const HeadlineDesign(this.label, this.description);
}

/// The 10 animation styles. Default intensity is High — Rohit:
/// "Halke nahi rahenge, zabardast rahenge."
///
/// Phase 7 wiring — har style asal jagah par laga hai:
/// Liquid Morph nav pill, Neon Pulse logo/main button, Glass Reveal
/// pop-up/card, Particle Burst download/clean complete + theme
/// badlaav, Magnetic Hover quick tile, Parallax Depth home hero,
/// Smooth Slide page transition, Elastic Bounce button/card tap,
/// Shimmer Sweep Editor's Picks/Today's Pick, Aurora Flow background.
/// Har style Settings se alag band/chalu ho sakta hai.
enum PremiumAnimationStyle {
  liquidMorph('Liquid Morph', 'Fluid shape badlaav', 'Neeche wali nav pill'),
  neonPulse('Neon Pulse', 'Breathing neon glow', 'Logo aur main button'),
  glassReveal('Glass Reveal', 'Sheeshe jaisa reveal', 'Pop-up aur card khulna'),
  particleBurst(
    'Particle Burst',
    'Particle dhamaka',
    'Download/clean complete, theme badlaav',
  ),
  magneticHover('Magnetic Hover', 'Ungli ki taraf ubhaar', 'Home quick tile'),
  parallaxDepth('Parallax Depth', 'Scroll par gehrai', 'Home hero card'),
  smoothSlide('Smooth Slide', 'Smooth slide', 'Page badalna'),
  elasticBounce('Elastic Bounce', 'Spring bounce', 'Button/card dabana'),
  shimmerSweep(
    'Shimmer Sweep',
    'Chamak ki leher',
    "Editor's Picks / Today's Pick card",
  ),
  auroraFlow('Aurora Flow', 'Neon leher', 'Background (dikhti screen par)');

  final String label;
  final String description;

  /// Asal jagah jahan ye style laga hai — Settings mein dikhta hai,
  /// taaki toggle ka matlab saaf rahe (nakli toggle nahi).
  final String whereLabel;
  const PremiumAnimationStyle(this.label, this.description, this.whereLabel);

  /// Sajawati (ambient) style — effect-area setting inhi ko seemit
  /// karti hai; kaam ke feedback (slide/bounce/morph/reveal) har
  /// jagah bane rehte hain.
  bool get isDecorative => switch (this) {
    PremiumAnimationStyle.neonPulse ||
    PremiumAnimationStyle.parallaxDepth ||
    PremiumAnimationStyle.shimmerSweep ||
    PremiumAnimationStyle.auroraFlow => true,
    _ => false,
  };
}

/// Animation effect kahan-kahan lagega — Settings se badalta hai.
enum AnimationEffectArea {
  everywhere('Sab Jagah', 'Har screen par poora effect'),
  homeFocus('Home + Nav', 'Sajawati effect sirf home/nav par'),
  essentials('Sirf Zaroori', 'Sirf slide/bounce/morph/reveal, sajawat band');

  final String label;
  final String description;
  const AnimationEffectArea(this.label, this.description);
}

/// Ek style asal mein chalega ya nahi — shudh faisla, test hota hai.
///
/// Band hone ki wajahen: system reduce-motion, intensity Reduced,
/// user ne style band kiya, ya effect-area seema (essentials mein
/// sajawati + particle/magnetic band; homeFocus mein sajawati sirf
/// home surface par). Nakli deri kahin nahi — band matlab seedha
/// static, kaam turant.
bool kadakAnimationStyleAllowed({
  required PremiumAnimationStyle style,
  required Set<PremiumAnimationStyle> disabledStyles,
  required AnimationEffectArea area,
  required double intensityScale,
  required bool reduceMotion,
  bool isHomeSurface = false,
  bool performanceAllowsDecorative = true,
}) {
  if (reduceMotion || intensityScale <= 0) return false;
  // Phase 8: Maximum Performance mode sajawati repeating animation
  // band kar deta hai (kamzor phone), kaam ke feedback bane rehte hain.
  if (!performanceAllowsDecorative && style.isDecorative) return false;
  if (disabledStyles.contains(style)) return false;
  switch (area) {
    case AnimationEffectArea.everywhere:
      return true;
    case AnimationEffectArea.homeFocus:
      return !style.isDecorative || isHomeSurface;
    case AnimationEffectArea.essentials:
      return switch (style) {
        PremiumAnimationStyle.liquidMorph ||
        PremiumAnimationStyle.glassReveal ||
        PremiumAnimationStyle.smoothSlide ||
        PremiumAnimationStyle.elasticBounce => true,
        _ => false,
      };
  }
}

enum AnimationSpeed {
  slow('Slow', 0.7),
  normal('Normal', 1.0),
  fast('Fast', 1.4);

  final String label;
  final double scale;
  const AnimationSpeed(this.label, this.scale);
}
