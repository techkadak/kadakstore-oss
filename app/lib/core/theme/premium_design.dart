// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'design_tokens.dart';
import '../winter/winter_variant.dart';
import 'theme_models.dart';

export '../winter/winter_variant.dart';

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
  amoledBlack('AMOLED Black', 'Poora kaala, battery bachane wala'),
  liquidGlass('Liquid Glass', 'Translucent glass, aurora roshni'),
  glassmorphism('Glassmorphism', 'Frosted glass card, naram kinare'),
  neumorphism('Neumorphism', 'Soft 3D ubhre hue button'),
  claymorphism('Claymorphism', 'Mitti jaise gol 3D card'),
  neoBrutalism('Neo-Brutalism', 'Moti ink border, hard shadow'),
  bentoGrid('Bento Grid', 'Apple-style modular card grid'),
  // v3.10.0 — appended at the END only (persist by name).
  winterWonderland(
    'Winter Wonderland',
    'Snowy blue glass, girti barf aur lime accent ❄️',
  );

  final String label;
  final String description;
  const PremiumColorTheme(this.label, this.description);

  bool get isLight =>
      this == PremiumColorTheme.pureLight ||
      this == PremiumColorTheme.neumorphism ||
      this == PremiumColorTheme.claymorphism ||
      this == PremiumColorTheme.bentoGrid;
}

/// Ek colour theme ke saare rang.
///
/// 2026-12-22 design-token update: [bgSecondary], [elevated],
/// [success], [error] aur [onAccent] naye token fields hain. Ye
/// optional hain — purani construction bina inke bhi chalti hai
/// (bgSecondary/elevated apne sabse paas wale purane rang par gir
/// jaate hain, baaki master-prompt default le lete hain).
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

  final Color? _bgSecondary;
  final Color? _elevated;

  /// Safalta ka rang (master prompt: #35D399).
  final Color success;

  /// Galti/khatre ka rang (master prompt: #FF5268).
  final Color error;

  /// Accent/primary button ke upar ka text-icon rang.
  final Color onAccent;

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
    Color? bgSecondary,
    Color? elevated,
    this.success = KadakColors.success,
    this.error = KadakColors.error,
    this.onAccent = KadakColors.onAccent,
  }) : _bgSecondary = bgSecondary,
       _elevated = elevated;

  /// Dusra background rang (section/sheet ke peeche).
  Color get bgSecondary => _bgSecondary ?? bgBottom;

  /// Utha hua surface (dialog, sheet, floating bar, snack bar).
  Color get elevated => _elevated ?? surfaceAlt;
}

PremiumPalette paletteForPremiumTheme(PremiumColorTheme theme) {
  switch (theme) {
    case PremiumColorTheme.neonDark:
      // Default theme — master prompt (2026-12-22) ke exact rang.
      // Neon lime sirf important action/active/selected; purple
      // secondary highlight; card par 1px neutral border, glow nahi.
      return const PremiumPalette(
        primary: KadakColors.primaryAccent, // #B6FF00
        secondary: KadakColors.secondaryAccent, // #A855F7
        accent: KadakColors.primaryAccent,
        bgTop: KadakColors.background, // #080B12
        bgBottom: KadakColors.backgroundSecondary, // #101522
        bgSecondary: KadakColors.backgroundSecondary,
        surface: KadakColors.surface, // #171D2B
        surfaceAlt: KadakColors.elevated, // #20283A
        elevated: KadakColors.elevated,
        border: KadakColors.border, // #30394B
        textPrimary: KadakColors.textPrimary, // #F5F7FF
        textSecondary: KadakColors.textSecondary, // #A7B0C2
        success: KadakColors.success, // #35D399
        error: KadakColors.error, // #FF5268
        onAccent: KadakColors.onAccent,
      );
    case PremiumColorTheme.cyberPurple:
      // Pehchan baingani hi, par surface/border neutral-dark —
      // magenta sirf secondary highlight, har jagah glow nahi.
      return const PremiumPalette(
        primary: Color(0xFFA855F7),
        secondary: Color(0xFFEC4899),
        accent: Color(0xFFC084FC),
        bgTop: Color(0xFF0B0814),
        bgBottom: Color(0xFF130E22),
        bgSecondary: Color(0xFF130E22),
        surface: Color(0xFF181422),
        surfaceAlt: Color(0xFF211A30),
        elevated: Color(0xFF211A30),
        border: Color(0xFF332A45),
        textPrimary: Color(0xFFF5F2FF),
        textSecondary: Color(0xFFB3A8C9),
        onAccent: Color(0xFFF5F2FF),
      );
    case PremiumColorTheme.aquaBlue:
      // Naam ka aqua rang accent mein; surface/border/text
      // neutral-dark taaki theme sasta na lage.
      return const PremiumPalette(
        primary: Color(0xFF22D3EE),
        secondary: Color(0xFF38BDF8),
        accent: Color(0xFF67E8F9),
        bgTop: Color(0xFF080D14),
        bgBottom: Color(0xFF0F1722),
        bgSecondary: Color(0xFF0F1722),
        surface: Color(0xFF161E2A),
        surfaceAlt: Color(0xFF1F2A3A),
        elevated: Color(0xFF1F2A3A),
        border: Color(0xFF2E3B4D),
        textPrimary: Color(0xFFEFF8FF),
        textSecondary: Color(0xFFA9BCCB),
        onAccent: Color(0xFF06202B),
      );
    case PremiumColorTheme.sunsetOrange:
      return const PremiumPalette(
        primary: Color(0xFFF97316),
        secondary: Color(0xFFF59E0B),
        accent: Color(0xFFFB923C),
        bgTop: Color(0xFF100B08),
        bgBottom: Color(0xFF181009),
        bgSecondary: Color(0xFF181009),
        surface: Color(0xFF1F1812),
        surfaceAlt: Color(0xFF2A2118),
        elevated: Color(0xFF2A2118),
        border: Color(0xFF3D3023),
        textPrimary: Color(0xFFFFF6EC),
        textSecondary: Color(0xFFC4B29E),
        onAccent: Color(0xFF2A1503),
      );
    case PremiumColorTheme.crimsonRed:
      return const PremiumPalette(
        primary: Color(0xFFF43F5E),
        secondary: Color(0xFFBE123C),
        accent: Color(0xFFFB7185),
        bgTop: Color(0xFF10080B),
        bgBottom: Color(0xFF180D12),
        bgSecondary: Color(0xFF180D12),
        surface: Color(0xFF201318),
        surfaceAlt: Color(0xFF2B1A21),
        elevated: Color(0xFF2B1A21),
        border: Color(0xFF3F2730),
        textPrimary: Color(0xFFFFF1F3),
        textSecondary: Color(0xFFC4A8B0),
        onAccent: Color(0xFFFFF1F3),
      );
    case PremiumColorTheme.emeraldTeal:
      // Naam ka hara-teal accent mein; baaki neutral-dark.
      return const PremiumPalette(
        primary: Color(0xFF34D399),
        secondary: Color(0xFF2DD4BF),
        accent: Color(0xFF6EE7B7),
        bgTop: Color(0xFF08110E),
        bgBottom: Color(0xFF0F1A16),
        bgSecondary: Color(0xFF0F1A16),
        surface: Color(0xFF16211D),
        surfaceAlt: Color(0xFF1F2D28),
        elevated: Color(0xFF1F2D28),
        border: Color(0xFF2E3F38),
        textPrimary: Color(0xFFECFDF5),
        textSecondary: Color(0xFFA8BFB5),
        onAccent: Color(0xFF052E22),
      );
    case PremiumColorTheme.royalBlue:
      return const PremiumPalette(
        primary: Color(0xFF60A5FA),
        secondary: Color(0xFF818CF8),
        accent: Color(0xFF93C5FD),
        bgTop: Color(0xFF080C16),
        bgBottom: Color(0xFF101728),
        bgSecondary: Color(0xFF101728),
        surface: Color(0xFF171F31),
        surfaceAlt: Color(0xFF202B42),
        elevated: Color(0xFF202B42),
        border: Color(0xFF303E5C),
        textPrimary: Color(0xFFEFF4FF),
        textSecondary: Color(0xFFA9B8D0),
        onAccent: Color(0xFF0A1A33),
      );
    case PremiumColorTheme.pureLight:
      // Light mode: safed canvas, lime accent, purple secondary;
      // success/error safed par padhne layak gehre shade mein.
      return const PremiumPalette(
        primary: Color(0xFF65A30D),
        secondary: Color(0xFF9333EA),
        accent: Color(0xFF84CC16),
        bgTop: Color(0xFFFFFFFF),
        bgBottom: Color(0xFFF4F6FA),
        bgSecondary: Color(0xFFEEF1F6),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFF1F4F9),
        elevated: Color(0xFFF1F4F9),
        border: Color(0xFFD8DEE8),
        textPrimary: Color(0xFF141A24),
        textSecondary: Color(0xFF525D6B),
        success: Color(0xFF15803D),
        error: Color(0xFFDC2626),
        onAccent: Color(0xFFFFFFFF),
        useGlow: false,
      );
    case PremiumColorTheme.amoledBlack:
      // Poora kaala canvas; secondary cyan hata kar purple
      // (master prompt), lime sirf important action par.
      return const PremiumPalette(
        primary: KadakColors.primaryAccent,
        secondary: KadakColors.secondaryAccent,
        accent: KadakColors.primaryAccent,
        bgTop: Color(0xFF000000),
        bgBottom: Color(0xFF000000),
        bgSecondary: Color(0xFF0A0A0F),
        surface: Color(0xFF0D0D12),
        surfaceAlt: Color(0xFF16161E),
        elevated: Color(0xFF16161E),
        border: Color(0xFF26262F),
        textPrimary: KadakColors.textPrimary,
        textSecondary: KadakColors.textSecondary,
        onAccent: KadakColors.onAccent,
      );
    case PremiumColorTheme.liquidGlass:
      return const PremiumPalette(
        primary: Color(0xFF67E8F9),
        secondary: Color(0xFFA855F7),
        accent: Color(0xFF22D3EE),
        bgTop: Color(0xFF0A1020),
        bgBottom: Color(0xFF14102E),
        surface: Color(0xFF1B2440),
        surfaceAlt: Color(0xFF27335A),
        border: Color(0xFF3D4E7A),
        textPrimary: Color(0xFFF0F7FF),
        textSecondary: Color(0xFFA9BCD6),
        onAccent: Color(0xFF06202B),
      );
    case PremiumColorTheme.glassmorphism:
      return const PremiumPalette(
        primary: Color(0xFF38BDF8),
        secondary: Color(0xFFF472B6),
        accent: Color(0xFF7DD3FC),
        bgTop: Color(0xFF101A2E),
        bgBottom: Color(0xFF1E1430),
        surface: Color(0xFF22304D),
        surfaceAlt: Color(0xFF2E4066),
        border: Color(0xFF46587E),
        textPrimary: Color(0xFFF2F7FF),
        textSecondary: Color(0xFFB3C2D9),
        onAccent: Color(0xFF06202B),
      );
    case PremiumColorTheme.neumorphism:
      return const PremiumPalette(
        primary: Color(0xFF5B8DEF),
        secondary: Color(0xFF94A3B8),
        accent: Color(0xFF5B8DEF),
        bgTop: Color(0xFFE8ECF3),
        bgBottom: Color(0xFFDDE3EE),
        surface: Color(0xFFE8ECF3),
        surfaceAlt: Color(0xFFF2F5FA),
        border: Color(0xFFCBD5E1),
        textPrimary: Color(0xFF1E293B),
        textSecondary: Color(0xFF4F6076),
        onAccent: Color(0xFFFFFFFF),
        useGlow: false,
      );
    case PremiumColorTheme.claymorphism:
      return const PremiumPalette(
        primary: Color(0xFFFF7A59),
        secondary: Color(0xFF7C6FF0),
        accent: Color(0xFFFFB020),
        bgTop: Color(0xFFFFF3E8),
        bgBottom: Color(0xFFFFE3EC),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFFFEFE3),
        border: Color(0xFFF3D5C0),
        textPrimary: Color(0xFF33231A),
        textSecondary: Color(0xFF7E604D),
        onAccent: Color(0xFFFFFFFF),
        useGlow: false,
      );
    case PremiumColorTheme.neoBrutalism:
      return const PremiumPalette(
        primary: Color(0xFFFFD400),
        secondary: Color(0xFFFF5DA2),
        accent: Color(0xFFB6FF00),
        bgTop: Color(0xFFFFF8E7),
        bgBottom: Color(0xFFFFEFC4),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFFFF1B8),
        border: Color(0xFF111111),
        textPrimary: Color(0xFF111111),
        textSecondary: Color(0xFF444444),
        onAccent: Color(0xFF111111),
        useGlow: false,
      );
    case PremiumColorTheme.bentoGrid:
      return const PremiumPalette(
        primary: Color(0xFF0A84FF),
        secondary: Color(0xFF30D158),
        accent: Color(0xFF0A84FF),
        bgTop: Color(0xFFF5F5F7),
        bgBottom: Color(0xFFE9E9EE),
        surface: Color(0xFFFFFFFF),
        surfaceAlt: Color(0xFFF0F0F5),
        border: Color(0xFFD9D9E0),
        textPrimary: Color(0xFF1D1D1F),
        textSecondary: Color(0xFF636368),
        onAccent: Color(0xFFFFFFFF),
        useGlow: false,
      );
    case PremiumColorTheme.winterWonderland:
      // Winter Wonderland: #07182B -> #0B2542 snowy blue canvas,
      // frosted glass surface, ice #65D9FF, snow #F5FBFF, lime accent.
      return const PremiumPalette(
        primary: Color(0xFF65D9FF),
        secondary: Color(0xFF8BE6FF),
        accent: Color(0xFFA7F000),
        bgTop: Color(0xFF07182B),
        bgBottom: Color(0xFF0B2542),
        bgSecondary: Color(0xFF0B2542),
        surface: Color(0xB81A3A5C),
        surfaceAlt: Color(0xE6224A73),
        elevated: Color(0xFF224A73),
        border: Color(0x668BE6FF),
        textPrimary: Color(0xFFF5FAFF),
        textSecondary: Color(0xFFBBD0E5),
        onAccent: Color(0xFF07182B),
        useGlow: true,
      );
  }
}

/// Frozen Winter variant palette (v3.11.0): ek hi winter theme,
/// 4 look. Accent hamesha Tech Kadak lime, primary ice-blue,
/// text snow-white — sirf bg/surface/border variant se badalte hain.
PremiumPalette paletteForWinterVariant(WinterVariant variant) {
  final spec = variant.spec;
  return PremiumPalette(
    primary: const Color(0xFF65D9FF),
    secondary: const Color(0xFF8BE6FF),
    accent: const Color(0xFFA7F000),
    bgTop: spec.bgTop,
    bgBottom: spec.bgBottom,
    bgSecondary: spec.bgBottom,
    surface: const Color(0xFF1A3A5C).withValues(alpha: spec.surfaceAlpha),
    surfaceAlt: const Color(
      0xFF224A73,
    ).withValues(alpha: (spec.surfaceAlpha + 0.18).clamp(0.0, 1.0)),
    elevated: const Color(0xFF224A73),
    border: spec.borderColor,
    textPrimary: const Color(0xFFF5FAFF),
    textSecondary: const Color(0xFFBBD0E5),
    onAccent: const Color(0xFF07182B),
    useGlow: true,
  );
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
    case ThemePresetId.winterWonderland:
      return PremiumColorTheme.winterWonderland;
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
    [Color(0xFF0D0D12), Color(0xFF374151), Color(0xFFB6FF00)],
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

/// Bottom navigation designs — v3.9.0 ke 8 liquid-glass bouncing
/// design + v3.11.0 ke 3 Frozen Winter (kul 11). v3.13.0 ka
/// iOS 26 Liquid Glass design v3.14.0 mein hata diya gaya.
/// Saare icon bar ke andar, indicator spring bounce se slide karta hai.
enum NavDesign {
  homebarCircle('Homebar Circle', 'Kaali pill, safed gola bounce'),
  expandingPill('Expanding Pill', 'Chuna tab naam ke saath phaila'),
  blueGlassGlow('Blue Glass Glow', 'Neela sheesha, chamakta indicator'),
  liquidCapsule('Liquid Capsule', 'iOS liquid glass lens capsule'),
  neonBubble('Neon Bubble', 'Neon gradient bubble bounce'),
  frostedDock('Frosted Dock', 'Frosted sheesha, squircle indicator'),
  auroraPill('Aurora Pill', 'Aurora gradient pill bounce'),
  glassDot('Glass Dot', 'Sheesha bar, neeche bounce dot'),
  // v3.11.0 Frozen Winter — appended at the END only (persist by name).
  frozenPill('Frozen Pill', 'Barf jami pill, icicles aur lime glow ❄️'),
  iceRaised('Ice Raised', 'Beech mein ubhra frozen gola, crack ice ❄️'),
  softDock('Soft Dock', 'Naram frosted dock, solid lime pill ❄️');

  final String label;
  final String description;
  const NavDesign(this.label, this.description);

  /// Frozen Winter nav designs (snow cap + icicles + tap-poof).
  bool get isWinter => switch (this) {
    NavDesign.frozenPill || NavDesign.iceRaised || NavDesign.softDock => true,
    _ => false,
  };

  /// v3.9.0 migration: purane 15 saved naam -> sabse paas naya design,
  /// taaki existing user ki pasand reset na ho.
  static NavDesign fromSavedName(String? name) {
    for (final d in values) {
      if (d.name == name) return d;
    }
    return switch (name) {
      // v3.13.0 ka hataya gaya design — winter default par safe
      // fallback, taaki selection reset/crash na ho.
      'iosLiquidGlass' => NavDesign.frozenPill,
      'iosDock' || 'liquidGlass' => NavDesign.liquidCapsule,
      'glassmorphism' || 'minimalClean' => NavDesign.frostedDock,
      'neonDock' => NavDesign.blueGlassGlow,
      'animeCard' || 'morphingPill' || 'liquidNotch' => NavDesign.neonBubble,
      'expandingLabel' => NavDesign.expandingPill,
      'pillHighlight' || 'floatingPill' => NavDesign.auroraPill,
      'centerAction' => NavDesign.homebarCircle,
      'roundedIcon' || 'minimalLine' || 'tabIndicator' => NavDesign.glassDot,
      _ => NavDesign.liquidCapsule,
    };
  }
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
  neonChipMarquee('Neon Chip Marquee', 'Neon chip ki kataar sarakti hui'),
  tickerTape('Ticker Tape', 'Bazaar ticker jaisi patti'),
  flipWords('Flip Words', 'Shabd flip hote hue'),
  glowScroll('Glow Scroll', 'Glow ke saath sarakti headline'),
  bounceLetters('Bounce Letters', 'Akshar uchhalte hue'),
  elasticBanner('Elastic Banner', 'Spring banner'),
  glassTicker('Glass Ticker', 'Sheeshe ki patti par headline'),
  rgbHeadline('RGB Headline', 'Rang badalti headline'),
  shimmerText('Shimmer Text', 'Chamakti headline'),
  waveLetters('Wave Letters', 'Leher jaise akshar');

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
