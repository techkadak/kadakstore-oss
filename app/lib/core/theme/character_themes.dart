// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'premium_design.dart';

/// v3.4.0 Character Theme Engine (ROHIT spec §4).
/// Character theme existing premium/anime system ke UPAR layer hai:
/// null = Default Kadak, character select ho toh palette/artwork/hero/
/// buttons/splash-tint character se aate hain, purani saved values
/// delete nahi hoti.
enum CharacterThemeId {
  purpleGirl('01', 'Purple Girl', 'Elegant • Intelligent • Futuristic'),
  redGirl('02', 'Red Girl', 'Bold • Energetic • Confident'),
  whiteSilver('03', 'White Silver', 'Minimal • Peaceful • Premium'),
  bluePurple('04', 'Blue Purple', 'Creative • Playful • Neon');

  final String number;
  final String displayName;
  final String tagline;
  const CharacterThemeId(this.number, this.displayName, this.tagline);

  String get artAsset => switch (this) {
    CharacterThemeId.purpleGirl =>
      'assets/images/character_themes/character_purple.webp',
    CharacterThemeId.redGirl =>
      'assets/images/character_themes/character_red.webp',
    CharacterThemeId.whiteSilver =>
      'assets/images/character_themes/character_silver.webp',
    CharacterThemeId.bluePurple =>
      'assets/images/character_themes/character_blue.webp',
  };

  Brightness get defaultBrightness =>
      this == CharacterThemeId.whiteSilver ? Brightness.light : Brightness.dark;

  List<Color> get gradient => switch (this) {
    CharacterThemeId.purpleGirl => const [
      Color(0xFF7C3AED),
      Color(0xFFA855F7),
      Color(0xFFE879F9),
    ],
    CharacterThemeId.redGirl => const [
      Color(0xFF9F1239),
      Color(0xFFE11D48),
      Color(0xFFFB7185),
    ],
    CharacterThemeId.whiteSilver => const [
      Color(0xFF38BDF8),
      Color(0xFF818CF8),
    ],
    CharacterThemeId.bluePurple => const [
      Color(0xFF2563EB),
      Color(0xFF7C3AED),
      Color(0xFF06B6D4),
    ],
  };

  Color get glow => switch (this) {
    CharacterThemeId.purpleGirl => const Color(0xFFA855F7),
    CharacterThemeId.redGirl => const Color(0xFFE11D48),
    CharacterThemeId.whiteSilver => const Color(0xFF38BDF8),
    CharacterThemeId.bluePurple => const Color(0xFF3B82F6),
  };

  String get greeting => switch (this) {
    CharacterThemeId.purpleGirl => 'Purple Girl mode on hai ✨',
    CharacterThemeId.redGirl => 'Red Girl mode on hai 🔥',
    CharacterThemeId.whiteSilver => 'White Silver mode on hai 🤍',
    CharacterThemeId.bluePurple => 'Blue Purple mode on hai 💙',
  };
}

class CharacterPalette {
  final PremiumPalette palette;
  final Color glassTint;
  final Color glassBorder;
  const CharacterPalette(this.palette, this.glassTint, this.glassBorder);
}

PremiumPalette _p({
  required int primary,
  required int secondary,
  required int accent,
  required int bgTop,
  required int bgBottom,
  required int bgSecondary,
  required int surface,
  required int surfaceAlt,
  required int border,
  required int textPrimary,
  required int textSecondary,
  required int onAccent,
  required bool dark,
}) => PremiumPalette(
  primary: Color(primary),
  secondary: Color(secondary),
  accent: Color(accent),
  bgTop: Color(bgTop),
  bgBottom: Color(bgBottom),
  bgSecondary: Color(bgSecondary),
  surface: Color(surface),
  surfaceAlt: Color(surfaceAlt),
  elevated: Color(surfaceAlt),
  border: Color(border),
  textPrimary: Color(textPrimary),
  textSecondary: Color(textSecondary),
  onAccent: Color(onAccent),
  useGlow: true,
  success: dark ? const Color(0xFF34D399) : const Color(0xFF15803D),
  error: dark ? const Color(0xFFFB7185) : const Color(0xFFDC2626),
);

/// Spec §4.4 hex tokens, dark + light dono.
CharacterPalette paletteForCharacter(
  CharacterThemeId id,
  Brightness brightness,
) {
  final dark = brightness == Brightness.dark;
  return switch ((id, dark)) {
    (CharacterThemeId.purpleGirl, true) => CharacterPalette(
      _p(
        primary: 0xFFA855F7,
        secondary: 0xFFC084FC,
        accent: 0xFFE879F9,
        bgTop: 0xFF160B2E,
        bgBottom: 0xFF0D0619,
        bgSecondary: 0xFF1E1140,
        surface: 0xFF241547,
        surfaceAlt: 0xFF2E1B5C,
        border: 0xFF4C3480,
        textPrimary: 0xFFF5F0FF,
        textSecondary: 0xFFC9BCE8,
        onAccent: 0xFFFFFFFF,
        dark: true,
      ),
      Colors.white.withValues(alpha: 0.08),
      const Color(0xFFC4B5FD).withValues(alpha: 0.28),
    ),
    (CharacterThemeId.purpleGirl, false) => CharacterPalette(
      _p(
        primary: 0xFF7C3AED,
        secondary: 0xFF9333EA,
        accent: 0xFFA855F7,
        bgTop: 0xFFF3EFFF,
        bgBottom: 0xFFE7DEFF,
        bgSecondary: 0xFFEDE6FF,
        surface: 0xFFFFFFFF,
        surfaceAlt: 0xFFEFE9FF,
        border: 0xFFD6C8F5,
        textPrimary: 0xFF241040,
        textSecondary: 0xFF5B4A7A,
        onAccent: 0xFFFFFFFF,
        dark: false,
      ),
      Colors.white.withValues(alpha: 0.55),
      const Color(0xFFA78BFA).withValues(alpha: 0.35),
    ),
    (CharacterThemeId.redGirl, true) => CharacterPalette(
      _p(
        primary: 0xFFE11D48,
        secondary: 0xFFF43F5E,
        accent: 0xFFFB7185,
        bgTop: 0xFF14060A,
        bgBottom: 0xFF0A0306,
        bgSecondary: 0xFF1F0A10,
        surface: 0xFF261016,
        surfaceAlt: 0xFF33161E,
        border: 0xFF57222E,
        textPrimary: 0xFFFFF1F2,
        textSecondary: 0xFFD8A7B0,
        onAccent: 0xFFFFFFFF,
        dark: true,
      ),
      Colors.white.withValues(alpha: 0.07),
      const Color(0xFFFB7185).withValues(alpha: 0.26),
    ),
    (CharacterThemeId.redGirl, false) => CharacterPalette(
      _p(
        primary: 0xFFBE123C,
        secondary: 0xFFE11D48,
        accent: 0xFFF43F5E,
        bgTop: 0xFFFFF1F2,
        bgBottom: 0xFFFFE0E5,
        bgSecondary: 0xFFFFE8EC,
        surface: 0xFFFFFFFF,
        surfaceAlt: 0xFFFFF0F2,
        border: 0xFFF3B8C4,
        textPrimary: 0xFF2B0A10,
        textSecondary: 0xFF7A4450,
        onAccent: 0xFFFFFFFF,
        dark: false,
      ),
      Colors.white.withValues(alpha: 0.55),
      const Color(0xFFF43F5E).withValues(alpha: 0.30),
    ),
    (CharacterThemeId.whiteSilver, false) => CharacterPalette(
      _p(
        primary: 0xFF0284C7,
        secondary: 0xFF64748B,
        accent: 0xFF38BDF8,
        bgTop: 0xFFF7FAFF,
        bgBottom: 0xFFE6EFFA,
        bgSecondary: 0xFFEDF3FA,
        surface: 0xFFFFFFFF,
        surfaceAlt: 0xFFF2F7FD,
        border: 0xFFD3DFEE,
        textPrimary: 0xFF0F1E33,
        textSecondary: 0xFF52657D,
        onAccent: 0xFFFFFFFF,
        dark: false,
      ),
      Colors.white.withValues(alpha: 0.60),
      const Color(0xFFBAE6FD).withValues(alpha: 0.60),
    ),
    (CharacterThemeId.whiteSilver, true) => CharacterPalette(
      _p(
        primary: 0xFF7DD3FC,
        secondary: 0xFFCBD5E1,
        accent: 0xFF38BDF8,
        bgTop: 0xFF0B1220,
        bgBottom: 0xFF070D18,
        bgSecondary: 0xFF101A2C,
        surface: 0xFF131E30,
        surfaceAlt: 0xFF1B2A42,
        border: 0xFF2E425F,
        textPrimary: 0xFFF1F7FF,
        textSecondary: 0xFFA9BCD3,
        onAccent: 0xFF06202B,
        dark: true,
      ),
      Colors.white.withValues(alpha: 0.08),
      const Color(0xFF7DD3FC).withValues(alpha: 0.28),
    ),
    (CharacterThemeId.bluePurple, true) => CharacterPalette(
      _p(
        primary: 0xFF3B82F6,
        secondary: 0xFF7C3AED,
        accent: 0xFF22D3EE,
        bgTop: 0xFF070B24,
        bgBottom: 0xFF04061A,
        bgSecondary: 0xFF0D1233,
        surface: 0xFF121A42,
        surfaceAlt: 0xFF182254,
        border: 0xFF2E3A8A,
        textPrimary: 0xFFEEF4FF,
        textSecondary: 0xFFA5B4E8,
        onAccent: 0xFFFFFFFF,
        dark: true,
      ),
      Colors.white.withValues(alpha: 0.08),
      const Color(0xFF60A5FA).withValues(alpha: 0.30),
    ),
    (CharacterThemeId.bluePurple, false) => CharacterPalette(
      _p(
        primary: 0xFF1D4ED8,
        secondary: 0xFF6D28D9,
        accent: 0xFF0891B2,
        bgTop: 0xFFEEF4FF,
        bgBottom: 0xFFE2E7FF,
        bgSecondary: 0xFFE8EDFF,
        surface: 0xFFFFFFFF,
        surfaceAlt: 0xFFEEF2FF,
        border: 0xFFC7D2FE,
        textPrimary: 0xFF101A3A,
        textSecondary: 0xFF4B5A85,
        onAccent: 0xFFFFFFFF,
        dark: false,
      ),
      Colors.white.withValues(alpha: 0.55),
      const Color(0xFF818CF8).withValues(alpha: 0.35),
    ),
  };
}
