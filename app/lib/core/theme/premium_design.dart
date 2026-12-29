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
/// v3.17.0 multi-theme UI (Rohit ka prompt, 2026-12-29): purane
/// saare themes (38 presets, 9+ colour, winter, anime, character)
/// hata diye gaye. Ab sirf ye 6 complete UI themes hain — har theme
/// layout + components + motion badalta hai, sirf rang nahi.
/// Saved purani pasand [PremiumColorTheme.fromSavedName] se sabse
/// paas wale naye theme par migrate hoti hai, crash/reset nahi.
enum PremiumColorTheme {
  liquidGlass('Liquid Glass', 'Mesh gradient par translucent glass panels'),
  cupertinoStore('Cupertino Store', 'Saaf editorial store, bada title, pill GET'),
  playMaterial('Play Material', 'Material 3 Expressive, tonal surfaces'),
  neonArena('Neon Arena', 'Gehra baingani gaming arena, glow cards'),
  auroraPop('Aurora Pop', 'Indigo-violet-pink gradient, bento pop'),
  softCloud('Soft Cloud', 'Neumorphic naram dual-shadow surfaces'),
  // v3.18.0 (Rohit): Paper Craft + Claymorphism — naam se persist,
  // isliye hamesha END par append, purani pasand nahi hilti.
  paperCraft('Paper Craft', 'Cream kagaz, dashed stitch, tape-sticker cards'),
  claymorphism('Claymorphism', 'Puffy 3D clay, pastel rang, naram gol kinare');

  final String label;
  final String description;
  const PremiumColorTheme(this.label, this.description);

  /// Default roop halka hai ya gehra (mode System/Light/Dark/AMOLED
  /// isse alag hai — har theme ke light+dark dono palette hain).
  bool get isLight =>
      this == PremiumColorTheme.cupertinoStore ||
      this == PremiumColorTheme.softCloud ||
      this == PremiumColorTheme.paperCraft ||
      this == PremiumColorTheme.claymorphism;

  /// Theme ka natural mode — select karte hi yahi lagta hai taaki
  /// Cupertino safed, Paper cream, Clay pastel pehli nazar mein
  /// dikhe (v3.17 bug: mode Dark par atka rehne se sab gehre
  /// ek-jaise lagte the). User baad mein Mode badal sakta hai.
  AppearanceMode get naturalMode =>
      isLight ? AppearanceMode.light : AppearanceMode.dark;

  /// Icon ka andaaz (v3.18.0): container shape, background, border,
  /// shadow/glow, outline/filled — har theme ka apna.
  ThemeIconStyle get iconStyle => switch (this) {
    PremiumColorTheme.liquidGlass => ThemeIconStyle.glassPill,
    PremiumColorTheme.cupertinoStore => ThemeIconStyle.cupertinoClean,
    PremiumColorTheme.playMaterial => ThemeIconStyle.materialFilled,
    PremiumColorTheme.neonArena => ThemeIconStyle.neonAngular,
    PremiumColorTheme.auroraPop => ThemeIconStyle.gradientBubble,
    PremiumColorTheme.softCloud => ThemeIconStyle.neumorphicPressed,
    PremiumColorTheme.paperCraft => ThemeIconStyle.paperSticker,
    PremiumColorTheme.claymorphism => ThemeIconStyle.clayPuffy,
  };

  bool get isGlass => this == PremiumColorTheme.liquidGlass;

  /// Theme ka apna card corner radius.
  double get cardRadius => switch (this) {
    PremiumColorTheme.liquidGlass => 28,
    PremiumColorTheme.cupertinoStore => 20,
    PremiumColorTheme.playMaterial => 16,
    PremiumColorTheme.neonArena => 18,
    PremiumColorTheme.auroraPop => 24,
    PremiumColorTheme.softCloud => 22,
    PremiumColorTheme.paperCraft => 10,
    PremiumColorTheme.claymorphism => 32,
  };

  /// Theme ka default navigation style (Appearance mein
  /// "Theme default" chuna ho tab yahi lagta hai).
  NavDesign get defaultNavDesign => switch (this) {
    PremiumColorTheme.liquidGlass => NavDesign.glassmorphism,
    PremiumColorTheme.cupertinoStore => NavDesign.minimalClean,
    PremiumColorTheme.playMaterial => NavDesign.pillHighlight,
    PremiumColorTheme.neonArena => NavDesign.tabIndicator,
    PremiumColorTheme.auroraPop => NavDesign.curvedBackground,
    PremiumColorTheme.softCloud => NavDesign.neumorphism,
    PremiumColorTheme.paperCraft => NavDesign.outlineIcons,
    PremiumColorTheme.claymorphism => NavDesign.neumorphism,
  };

  /// Background mesh/gradient ke rang (prompt ke hisaab se).
  List<Color> get gradientColors => switch (this) {
    PremiumColorTheme.liquidGlass => const [
      Color(0xFF312E81),
      Color(0xFF7C3AED),
      Color(0xFF06B6D4),
      Color(0xFFEC4899),
    ],
    PremiumColorTheme.cupertinoStore => const [
      Color(0xFF0A84FF),
      Color(0xFF5E5CE6),
    ],
    PremiumColorTheme.playMaterial => const [
      Color(0xFF01875F),
      Color(0xFF34D399),
    ],
    PremiumColorTheme.neonArena => const [
      Color(0xFF07071A),
      Color(0xFF6C3BFF),
      Color(0xFFA855F7),
    ],
    PremiumColorTheme.auroraPop => const [
      Color(0xFF6366F1),
      Color(0xFFA855F7),
      Color(0xFFEC4899),
    ],
    PremiumColorTheme.softCloud => const [
      Color(0xFFE9ECF3),
      Color(0xFFD6DAEA),
    ],
    PremiumColorTheme.paperCraft => const [
      Color(0xFFF3E5C3),
      Color(0xFFE07A3F),
      Color(0xFF7A9B4E),
    ],
    PremiumColorTheme.claymorphism => const [
      Color(0xFFF9C6D8),
      Color(0xFFB8C6F5),
      Color(0xFFA8E6CF),
    ],
  };

  /// Purana saved naam -> sabse paas naya theme (v3.17 migration).
  static PremiumColorTheme fromSavedName(String? name) {
    for (final t in values) {
      if (t.name == name) return t;
    }
    return switch (name) {
      'neonDark' || 'cyberPurple' || 'amoledBlack' => PremiumColorTheme.neonArena,
      'aquaBlue' || 'royalBlue' || 'glassmorphism' || 'winterWonderland' =>
        PremiumColorTheme.liquidGlass,
      'pureLight' || 'bentoGrid' => PremiumColorTheme.cupertinoStore,
      'emeraldTeal' => PremiumColorTheme.playMaterial,
      'sunsetOrange' || 'crimsonRed' || 'neoBrutalism' =>
        PremiumColorTheme.auroraPop,
      'neumorphism' => PremiumColorTheme.softCloud,
      // 'claymorphism' purana saved naam ab asal naye Clay theme
      // par jaata hai (upar values loop mein match ho jaata hai).
      _ => PremiumColorTheme.neonArena,
    };
  }
}

/// Appearance mode (Settings > Appearance): System / Light / Dark /
/// AMOLED black. Har theme ke light+dark palette hain; AMOLED mein
/// background poora kaala ho jata hai, theme ka accent bana rehta hai.
enum AppearanceMode {
  system('System'),
  light('Light'),
  dark('Dark'),
  amoled('AMOLED Black');

  final String label;
  const AppearanceMode(this.label);

  static AppearanceMode fromSavedName(String? name) {
    for (final m in values) {
      if (m.name == name) return m;
    }
    return AppearanceMode.dark;
  }
}

/// Glass blur quality: High / Medium / Off (kamzor phone ke liye).
enum GlassQuality {
  high('High'),
  medium('Medium'),
  off('Off');

  final String label;
  const GlassQuality(this.label);

  double get blurScale => switch (this) {
    GlassQuality.high => 1.0,
    GlassQuality.medium => 0.5,
    GlassQuality.off => 0.0,
  };

  static GlassQuality fromSavedName(String? name) {
    for (final q in values) {
      if (q.name == name) return q;
    }
    return GlassQuality.high;
  }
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

/// Har theme ke light + dark palette (v3.17.0). [brightness] mode
/// se aata hai (System/Light/Dark/AMOLED); AMOLED ka poora-kaala
/// background buildKadakTheme mein lagta hai.
PremiumPalette paletteForPremiumTheme(
  PremiumColorTheme theme, [
  Brightness brightness = Brightness.dark,
]) {
  final dark = brightness == Brightness.dark;
  switch (theme) {
    case PremiumColorTheme.liquidGlass:
      return dark
          ? const PremiumPalette(
              primary: Color(0xFF8B5CF6),
              secondary: Color(0xFF06B6D4),
              accent: Color(0xFFEC4899),
              bgTop: Color(0xFF312E81),
              bgBottom: Color(0xFF1E1B4B),
              bgSecondary: Color(0xFF25215E),
              surface: Color(0xB32A2666),
              surfaceAlt: Color(0xCC3730A3),
              elevated: Color(0xFF3730A3),
              border: Color(0x59FFFFFF),
              textPrimary: Color(0xFFFFFFFF),
              textSecondary: Color(0xFFC7D2FE),
              onAccent: Color(0xFFFFFFFF),
            )
          : const PremiumPalette(
              primary: Color(0xFF7C3AED),
              secondary: Color(0xFF0891B2),
              accent: Color(0xFFDB2777),
              bgTop: Color(0xFFE0E7FF),
              bgBottom: Color(0xFFFCE7F3),
              bgSecondary: Color(0xFFEDE9FE),
              surface: Color(0xA6FFFFFF),
              surfaceAlt: Color(0xCCFFFFFF),
              elevated: Color(0xFFFFFFFF),
              border: Color(0x66FFFFFF),
              textPrimary: Color(0xFF1E1B4B),
              textSecondary: Color(0xFF4C1D95),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            );
    case PremiumColorTheme.cupertinoStore:
      return dark
          ? const PremiumPalette(
              primary: Color(0xFF0A84FF),
              secondary: Color(0xFF5E5CE6),
              accent: Color(0xFF0A84FF),
              bgTop: Color(0xFF000000),
              bgBottom: Color(0xFF000000),
              bgSecondary: Color(0xFF1C1C1E),
              surface: Color(0xFF1C1C1E),
              surfaceAlt: Color(0xFF2C2C2E),
              elevated: Color(0xFF2C2C2E),
              border: Color(0xFF38383A),
              textPrimary: Color(0xFFFFFFFF),
              textSecondary: Color(0xFFAEAEB2),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            )
          : const PremiumPalette(
              primary: Color(0xFF007AFF),
              secondary: Color(0xFF5856D6),
              accent: Color(0xFF007AFF),
              bgTop: Color(0xFFF5F5F7),
              bgBottom: Color(0xFFF5F5F7),
              bgSecondary: Color(0xFFFFFFFF),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF2F2F7),
              elevated: Color(0xFFFFFFFF),
              border: Color(0xFFE5E5EA),
              textPrimary: Color(0xFF1D1D1F),
              textSecondary: Color(0xFF6E6E73),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            );
    case PremiumColorTheme.playMaterial:
      return dark
          ? const PremiumPalette(
              primary: Color(0xFF34D399),
              secondary: Color(0xFF6EE7B7),
              accent: Color(0xFF34D399),
              bgTop: Color(0xFF0E1512),
              bgBottom: Color(0xFF0E1512),
              bgSecondary: Color(0xFF16211B),
              surface: Color(0xFF1B2A22),
              surfaceAlt: Color(0xFF24382D),
              elevated: Color(0xFF24382D),
              border: Color(0xFF2E4638),
              textPrimary: Color(0xFFE6F4EA),
              textSecondary: Color(0xFFA8C3B2),
              onAccent: Color(0xFF052E1B),
              useGlow: false,
            )
          : const PremiumPalette(
              primary: Color(0xFF01875F),
              secondary: Color(0xFF00A86B),
              accent: Color(0xFF01875F),
              bgTop: Color(0xFFF6FBF7),
              bgBottom: Color(0xFFF6FBF7),
              bgSecondary: Color(0xFFE8F5EE),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFE8F5EE),
              elevated: Color(0xFFFFFFFF),
              border: Color(0xFFD3E8DB),
              textPrimary: Color(0xFF14231B),
              textSecondary: Color(0xFF4A5D52),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            );
    case PremiumColorTheme.neonArena:
      // Prompt Image 1 ke exact rang.
      return dark
          ? const PremiumPalette(
              primary: Color(0xFF6C3BFF),
              secondary: Color(0xFFA855F7),
              accent: Color(0xFFFBBF24),
              bgTop: Color(0xFF07071A),
              bgBottom: Color(0xFF0B0B24),
              bgSecondary: Color(0xFF0E0E2A),
              surface: Color(0xFF121230),
              surfaceAlt: Color(0xFF1A1A42),
              elevated: Color(0xFF1A1A42),
              border: Color(0xFF23234A),
              textPrimary: Color(0xFFF4F2FF),
              textSecondary: Color(0xFFA5A3C7),
              success: Color(0xFF2DD4BF),
              onAccent: Color(0xFFFFFFFF),
            )
          : const PremiumPalette(
              primary: Color(0xFF6C3BFF),
              secondary: Color(0xFFA855F7),
              accent: Color(0xFFD97706),
              bgTop: Color(0xFFF3F0FF),
              bgBottom: Color(0xFFEDE9FE),
              bgSecondary: Color(0xFFE9E4FF),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF1ECFF),
              elevated: Color(0xFFFFFFFF),
              border: Color(0xFFD9D0F5),
              textPrimary: Color(0xFF17122B),
              textSecondary: Color(0xFF5B5570),
              success: Color(0xFF0F766E),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            );
    case PremiumColorTheme.auroraPop:
      return dark
          ? const PremiumPalette(
              primary: Color(0xFFA855F7),
              secondary: Color(0xFFEC4899),
              accent: Color(0xFF6366F1),
              bgTop: Color(0xFF1B1035),
              bgBottom: Color(0xFF2A1042),
              bgSecondary: Color(0xFF241447),
              surface: Color(0xFF2A1B4D),
              surfaceAlt: Color(0xFF37235F),
              elevated: Color(0xFF37235F),
              border: Color(0xFF4C2E7A),
              textPrimary: Color(0xFFF5F0FF),
              textSecondary: Color(0xFFC4B5E8),
              onAccent: Color(0xFFFFFFFF),
            )
          : const PremiumPalette(
              primary: Color(0xFF7C3AED),
              secondary: Color(0xFFDB2777),
              accent: Color(0xFF4F46E5),
              bgTop: Color(0xFFF5F3FF),
              bgBottom: Color(0xFFFDF2F8),
              bgSecondary: Color(0xFFEDE9FE),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFF5F0FF),
              elevated: Color(0xFFFFFFFF),
              border: Color(0xFFE3D7FA),
              textPrimary: Color(0xFF2A1650),
              textSecondary: Color(0xFF6B5B8E),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            );
    case PremiumColorTheme.softCloud:
      return dark
          ? const PremiumPalette(
              primary: Color(0xFF8B8BE8),
              secondary: Color(0xFF6D6DD6),
              accent: Color(0xFF8B8BE8),
              bgTop: Color(0xFF1E2130),
              bgBottom: Color(0xFF1E2130),
              bgSecondary: Color(0xFF23263B),
              surface: Color(0xFF23263B),
              surfaceAlt: Color(0xFF2A2E47),
              elevated: Color(0xFF2A2E47),
              border: Color(0xFF31365A),
              textPrimary: Color(0xFFE9ECF3),
              textSecondary: Color(0xFFA6ABC4),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            )
          : const PremiumPalette(
              primary: Color(0xFF5B5BD6),
              secondary: Color(0xFF7A7AE0),
              accent: Color(0xFF5B5BD6),
              bgTop: Color(0xFFE9ECF3),
              bgBottom: Color(0xFFE9ECF3),
              bgSecondary: Color(0xFFE2E6F0),
              surface: Color(0xFFE9ECF3),
              surfaceAlt: Color(0xFFF0F2F8),
              elevated: Color(0xFFF0F2F8),
              border: Color(0xFFD6DAEA),
              textPrimary: Color(0xFF23263B),
              textSecondary: Color(0xFF5A5E78),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            );
    case PremiumColorTheme.paperCraft:
      // Cream kagaz, syahi-bhoora text, garam narangi + hara accent.
      return dark
          ? const PremiumPalette(
              primary: Color(0xFFE8915A),
              secondary: Color(0xFF9DBE6E),
              accent: Color(0xFFE0B341),
              bgTop: Color(0xFF2B2118),
              bgBottom: Color(0xFF241B12),
              bgSecondary: Color(0xFF33281C),
              surface: Color(0xFF3A2D1F),
              surfaceAlt: Color(0xFF463722),
              elevated: Color(0xFF463722),
              border: Color(0xFF6B543A),
              textPrimary: Color(0xFFF7EBD3),
              textSecondary: Color(0xFFCDB894),
              onAccent: Color(0xFF2B1A0A),
              useGlow: false,
            )
          : const PremiumPalette(
              primary: Color(0xFFD96C2C),
              secondary: Color(0xFF6E8F3E),
              accent: Color(0xFFC9930A),
              bgTop: Color(0xFFF7EDD4),
              bgBottom: Color(0xFFF1E0BC),
              bgSecondary: Color(0xFFFBF4E0),
              surface: Color(0xFFFFFBEC),
              surfaceAlt: Color(0xFFF3E5C3),
              elevated: Color(0xFFFFFBEC),
              border: Color(0xFFD9BE8C),
              textPrimary: Color(0xFF3D2C17),
              textSecondary: Color(0xFF7A6440),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            );
    case PremiumColorTheme.claymorphism:
      // Pastel clay: gulabi-baingani primary, mint secondary.
      return dark
          ? const PremiumPalette(
              primary: Color(0xFFF2A7C3),
              secondary: Color(0xFF8FD8C0),
              accent: Color(0xFFB8C6F5),
              bgTop: Color(0xFF2A2438),
              bgBottom: Color(0xFF241E33),
              bgSecondary: Color(0xFF322A45),
              surface: Color(0xFF3B3352),
              surfaceAlt: Color(0xFF463C60),
              elevated: Color(0xFF463C60),
              border: Color(0xFF554A75),
              textPrimary: Color(0xFFF6F0FF),
              textSecondary: Color(0xFFC4B8E0),
              onAccent: Color(0xFF3A1030),
              useGlow: false,
            )
          : const PremiumPalette(
              primary: Color(0xFFEC7FA8),
              secondary: Color(0xFF4FBF9A),
              accent: Color(0xFF7C8FE8),
              bgTop: Color(0xFFFDF0F4),
              bgBottom: Color(0xFFF3EFFF),
              bgSecondary: Color(0xFFFFF7FA),
              surface: Color(0xFFFFFFFF),
              surfaceAlt: Color(0xFFFDE7EF),
              elevated: Color(0xFFFFFFFF),
              border: Color(0xFFF3CFE0),
              textPrimary: Color(0xFF3D2B45),
              textSecondary: Color(0xFF7A6A8A),
              onAccent: Color(0xFFFFFFFF),
              useGlow: false,
            );
  }
}

/// Icon style system (v3.18.0, Rohit: "icon wagera sab change ho
/// jana chahiye"). Har theme ka icon container + variant alag hai;
/// asal catalog app-icon wahi rehta hai, uska frame badalta hai.
enum ThemeIconStyle {
  glassPill('Glass pill par halka icon'),
  cupertinoClean('Saaf SF-style outline/filled'),
  materialFilled('Material bhara hua icon'),
  neonAngular('Glow wala angular gaming icon'),
  gradientBubble('Gradient bubble mein icon'),
  neumorphicPressed('Daba hua naram icon'),
  paperSticker('Dashed sticker, tape, halki rotation'),
  clayPuffy('Puffy 3D pastel blob icon');

  final String description;
  const ThemeIconStyle(this.description);

  /// Bhara (filled) variant use ho ya outline.
  bool get preferFilled => switch (this) {
    ThemeIconStyle.materialFilled ||
    ThemeIconStyle.clayPuffy ||
    ThemeIconStyle.gradientBubble ||
    ThemeIconStyle.neonAngular => true,
    _ => false,
  };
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
      return PremiumColorTheme.neonArena;
    case ThemePresetId.darkAmoled:
    case ThemePresetId.minimalBw:
    case ThemePresetId.nothingOs:
    case ThemePresetId.kadakCinema:
    case ThemePresetId.kadakTvPremium:
      return PremiumColorTheme.neonArena;
    case ThemePresetId.lightMinimal:
    case ThemePresetId.arcDialMinimal:
    case ThemePresetId.pastelEditorial:
    case ThemePresetId.studyBloomPastel:
    case ThemePresetId.berryCreamVelvet:
        case ThemePresetId.mirageDesertGlass:
    case ThemePresetId.noorRamadanGold:
      return PremiumColorTheme.cupertinoStore;
    case ThemePresetId.midnightPurple:
    case ThemePresetId.animeWorld:
    case ThemePresetId.roseGlassNoir:
    case ThemePresetId.soroyaLiquidFrost:
    case ThemePresetId.focusAuroraGlass:
    case ThemePresetId.kadakVideo:
      return PremiumColorTheme.neonArena;
    case ThemePresetId.oceanBlue:
    case ThemePresetId.neoTactileGlass:
    case ThemePresetId.iosGlass:
    case ThemePresetId.liquidGlass:
    case ThemePresetId.materialYou:
    case ThemePresetId.premiumDynamic:
      return PremiumColorTheme.liquidGlass;
    case ThemePresetId.warmClay3d:
      return PremiumColorTheme.claymorphism;
    case ThemePresetId.aurora:
    case ThemePresetId.emerald:
    case ThemePresetId.frostedMintWellness:
      return PremiumColorTheme.playMaterial;
    case ThemePresetId.cyberpunk:
      return PremiumColorTheme.liquidGlass;
    case ThemePresetId.crimson:
      return PremiumColorTheme.auroraPop;
    case ThemePresetId.winterWonderland:
      return PremiumColorTheme.liquidGlass;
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
    PremiumColorTheme.neonArena,
    FontFamilyChoice.orbitron,
    FontFamilyChoice.inter,
    [Color(0xFF2A0A4A), Color(0xFF7C3AED), Color(0xFFFF2E9E)],
  ),
  silverBraid(
    'Silver Braid',
    'Chaandi baal, thanda neela glow',
    PremiumColorTheme.liquidGlass,
    FontFamilyChoice.sora,
    FontFamilyChoice.inter,
    [Color(0xFF0B1A42), Color(0xFF448AFF), Color(0xFFB0C4DE)],
  ),
  lavenderDress(
    'Lavender Dress',
    'Halka baingani, safed naram roshni',
    PremiumColorTheme.neonArena,
    FontFamilyChoice.poppins,
    FontFamilyChoice.plusJakartaSans,
    [Color(0xFF241038), Color(0xFF9D6BFF), Color(0xFFF3E8FF)],
  ),
  cocoaTee(
    'Cocoa Tee',
    'Bhoora garam andaaz, sunehra glow',
    PremiumColorTheme.auroraPop,
    FontFamilyChoice.rajdhani,
    FontFamilyChoice.inter,
    [Color(0xFF2A1503), Color(0xFFB45309), Color(0xFFF59E0B)],
  ),
  violetLace(
    'Violet Lace',
    'Gehra baingani, gulabi chamak',
    PremiumColorTheme.neonArena,
    FontFamilyChoice.sora,
    FontFamilyChoice.plusJakartaSans,
    [Color(0xFF1B0533), Color(0xFF7C3AED), Color(0xFFF472B6)],
  ),
  redLibrary(
    'Red Library',
    'Laal library, garam kitaabi roshni',
    PremiumColorTheme.auroraPop,
    FontFamilyChoice.sora,
    FontFamilyChoice.inter,
    [Color(0xFF2E0710), Color(0xFFDC2626), Color(0xFFFCA5A5)],
  ),
  silverJersey(
    'Silver Jersey',
    'Chaandi jersey, lime-neon khel wala josh',
    PremiumColorTheme.neonArena,
    FontFamilyChoice.spaceGrotesk,
    FontFamilyChoice.inter,
    [Color(0xFF0D0D12), Color(0xFF374151), Color(0xFFB6FF00)],
  ),
  tealGym(
    'Teal Gym',
    'Teal gym taakat, cyan glow',
    PremiumColorTheme.liquidGlass,
    FontFamilyChoice.orbitron,
    FontFamilyChoice.inter,
    [Color(0xFF03202E), Color(0xFF0E7490), Color(0xFF22D3EE)],
  ),
  silverPink(
    'Silver Pink',
    'Chaandi-gulabi naram neon',
    PremiumColorTheme.neonArena,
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

/// Bottom navigation designs — v3.17.0 ke naye 11 styles
/// (Rohit ke prompt Image 2). Purane 11 designs hata diye gaye;
/// saved purana naam [NavDesign.fromSavedName] se sabse paas naye
/// style par migrate hota hai. Destinations wahi hain:
/// Apps, Categories, Browser, Cleaner, More.
enum NavDesign {
  minimalClean('Minimal Clean', 'Simple, clean, focused bar'),
  glassmorphism('Glassmorphism', 'Modern blurred glass bar'),
  floatingDetached('Floating Detached', 'Floating premium elevated pill'),
  neumorphism('Neumorphism', 'Soft subtle smooth pressed look'),
  pillHighlight('Pill Highlight', 'Clear friendly pill indicator'),
  centerFab('Center FAB', 'Beech mein bada action button'),
  gradientBold('Gradient Bold', 'Vibrant gradient bar'),
  outlineIcons('Outline Icons', 'Light minimal outline icons'),
  tabIndicator('Tab with Indicator', 'Upar patli indicator line'),
  curvedBackground('Curved Background', 'Soft curve, alag stylish bar'),
  dockStyle('Dock Style iOS', 'iOS floating dock, smooth');

  final String label;
  final String description;
  const NavDesign(this.label, this.description);

  /// Purane winter designs hat gaye — hamesha false (purane call
  /// sites ke liye rakha hai, snow layer ab nahi chalti).
  bool get isWinter => false;

  /// Label dikhne wale styles ko unchi bar chahiye.
  bool get showLabels => switch (this) {
    NavDesign.minimalClean ||
    NavDesign.pillHighlight ||
    NavDesign.tabIndicator ||
    NavDesign.dockStyle ||
    NavDesign.outlineIcons => true,
    _ => false,
  };

  /// Bar ke upar kitni jagah reserve rakhein (FAB/curve overflow).
  double get topReserve => switch (this) {
    NavDesign.centerFab => 22,
    NavDesign.curvedBackground => 14,
    _ => 0,
  };

  static NavDesign fromSavedName(String? name) {
    for (final d in values) {
      if (d.name == name) return d;
    }
    return switch (name) {
      // v3.16 tak ke 11 designs -> sabse paas naya style.
      'homebarCircle' || 'frostedDock' => NavDesign.dockStyle,
      'expandingPill' => NavDesign.pillHighlight,
      'blueGlassGlow' || 'liquidCapsule' || 'iosLiquidGlass' =>
        NavDesign.glassmorphism,
      'neonBubble' || 'auroraPill' => NavDesign.gradientBold,
      'glassDot' => NavDesign.tabIndicator,
      'frozenPill' || 'softDock' => NavDesign.floatingDetached,
      'iceRaised' => NavDesign.centerFab,
      // Usse bhi purane naam.
      'iosDock' || 'liquidGlass' => NavDesign.glassmorphism,
      'neonDock' => NavDesign.gradientBold,
      'animeCard' || 'morphingPill' || 'liquidNotch' =>
        NavDesign.curvedBackground,
      'expandingLabel' || 'floatingPill' => NavDesign.pillHighlight,
      'centerAction' => NavDesign.centerFab,
      'roundedIcon' || 'minimalLine' => NavDesign.outlineIcons,
      _ => NavDesign.tabIndicator,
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
