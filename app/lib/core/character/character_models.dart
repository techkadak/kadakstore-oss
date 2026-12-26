// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/theme_models.dart';

/// Dynamic Anime Character Engine — data model (KadakStore v2.6 Phase A).
///
/// Seven anime variants of the Tech Kadak mascot, one per weekday. The
/// daily pick is deterministic (weekday-based, never random per refresh),
/// the user can pin an override, and every [ThemePresetId] maps to a
/// character style so theme changes restyle the hero's glow/accent.
enum CharacterVariantId {
  monNeon(
    weekday: DateTime.monday,
    dayLabel: 'Monday',
    displayName: 'Neon Kadak',
    title: 'Original Tech Boy',
    tagline: 'Hafta shuru, full neon charge!',
    assetPath: 'assets/images/characters/character_mon_neon.webp',
    primary: Color(0xFFB6FF00),
    secondary: Color(0xFF2E7D00),
    icon: Icons.bolt_rounded,
  ),
  tueHacker(
    weekday: DateTime.tuesday,
    dayLabel: 'Tuesday',
    displayName: 'White Hacker',
    title: 'Silver Code Phantom',
    tagline: 'Code crack, system hack — style ke saath.',
    assetPath: 'assets/images/characters/character_tue_hacker.webp',
    primary: Color(0xFF38BDF8),
    secondary: Color(0xFF2563EB),
    icon: Icons.terminal_rounded,
  ),
  wedCyberpunk(
    weekday: DateTime.wednesday,
    dayLabel: 'Wednesday',
    displayName: 'Cyberpunk Kadak',
    title: 'Neon City Rebel',
    tagline: 'Mid-week, magenta mode ON.',
    assetPath: 'assets/images/characters/character_wed_cyberpunk.webp',
    primary: Color(0xFFFF00FF),
    secondary: Color(0xFF7C3AED),
    icon: Icons.nightlife_rounded,
  ),
  thuNinja(
    weekday: DateTime.thursday,
    dayLabel: 'Thursday',
    displayName: 'Ninja Dev',
    title: 'Silent Ship Master',
    tagline: 'Chup-chaap code, seedha deploy.',
    assetPath: 'assets/images/characters/character_thu_ninja.webp',
    primary: Color(0xFFA78BFA),
    secondary: Color(0xFF6D28D9),
    icon: Icons.visibility_off_rounded,
  ),
  friWarrior(
    weekday: DateTime.friday,
    dayLabel: 'Friday',
    displayName: 'Tech Warrior',
    title: 'Ember Blade Fighter',
    tagline: 'Friday fight mode — bugs khatam!',
    assetPath: 'assets/images/characters/character_fri_warrior.webp',
    primary: Color(0xFFFF6B00),
    secondary: Color(0xFFDC2626),
    icon: Icons.local_fire_department_rounded,
  ),
  satHeadphones(
    weekday: DateTime.saturday,
    dayLabel: 'Saturday',
    displayName: 'Beat Kadak',
    title: 'Headphone Groove Boy',
    tagline: 'Weekend vibes, bass full volume.',
    assetPath: 'assets/images/characters/character_sat_headphones.webp',
    primary: Color(0xFF2DD4BF),
    secondary: Color(0xFF0D9488),
    icon: Icons.headphones_rounded,
  ),
  sunLegendary(
    weekday: DateTime.sunday,
    dayLabel: 'Sunday',
    displayName: 'Legendary Kadak',
    title: 'Crown Wala Mascot King',
    tagline: 'Sunday special — legend entry!',
    assetPath: 'assets/images/characters/character_sun_legendary.webp',
    primary: Color(0xFFFFD700),
    secondary: Color(0xFFB6FF00),
    icon: Icons.workspace_premium_rounded,
  );

  const CharacterVariantId({
    required this.weekday,
    required this.dayLabel,
    required this.displayName,
    required this.title,
    required this.tagline,
    required this.assetPath,
    required this.primary,
    required this.secondary,
    required this.icon,
  });

  /// [DateTime.weekday] value (Mon = 1 … Sun = 7) this variant owns.
  final int weekday;
  final String dayLabel;
  final String displayName;
  final String title;
  final String tagline;
  final String assetPath;

  /// Signature glow colour of the artwork.
  final Color primary;

  /// Companion colour used for gradients / ring blends.
  final Color secondary;
  final IconData icon;

  static CharacterVariantId? fromName(String? name) {
    if (name == null) return null;
    for (final variant in values) {
      if (variant.name == name) return variant;
    }
    return null;
  }
}

/// How a theme preset restyles the character hero: which variant it
/// pairs with by default and the accent colours the glow ring blends in.
class CharacterThemeStyle {
  const CharacterThemeStyle({
    required this.variant,
    required this.accent,
    required this.companion,
    required this.styleLabel,
  });

  final CharacterVariantId variant;
  final Color accent;
  final Color companion;
  final String styleLabel;
}

/// Exhaustive ThemePresetId -> character style mapping. The switch has
/// no default arm, so adding a preset without a character style is a
/// compile error — the mapping can never silently go stale.
CharacterThemeStyle characterStyleForTheme(ThemePresetId preset) {
  switch (preset) {
    case ThemePresetId.liquidGlass:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.tueHacker,
        accent: Color(0xFF38BDF8),
        companion: Color(0xFF818CF8),
        styleLabel: 'Glass Hacker Glow',
      );
    case ThemePresetId.darkAmoled:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.monNeon,
        accent: Color(0xFFB6FF00),
        companion: Color(0xFF14532D),
        styleLabel: 'AMOLED Neon Pulse',
      );
    case ThemePresetId.lightMinimal:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.satHeadphones,
        accent: Color(0xFF0D9488),
        companion: Color(0xFF99F6E4),
        styleLabel: 'Clean Beat Minimal',
      );
    case ThemePresetId.nothingOs:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.tueHacker,
        accent: Color(0xFFD71921),
        companion: Color(0xFF9CA3AF),
        styleLabel: 'Mono Dot Hacker',
      );
    case ThemePresetId.iosGlass:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.satHeadphones,
        accent: Color(0xFF0A84FF),
        companion: Color(0xFFBFDBFE),
        styleLabel: 'Frosted Groove Glass',
      );
    case ThemePresetId.cyberpunk:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.wedCyberpunk,
        accent: Color(0xFFFCEE0A),
        companion: Color(0xFF00F0FF),
        styleLabel: 'Cyberpunk Overdrive',
      );
    case ThemePresetId.neonTech:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.monNeon,
        accent: Color(0xFF00FFA3),
        companion: Color(0xFF4F46E5),
        styleLabel: 'Neon Tech Core',
      );
    case ThemePresetId.materialYou:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.satHeadphones,
        accent: Color(0xFF6750A4),
        companion: Color(0xFFD0BCFF),
        styleLabel: 'Dynamic You Beat',
      );
    case ThemePresetId.midnightPurple:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.thuNinja,
        accent: Color(0xFFA78BFA),
        companion: Color(0xFF4C1D95),
        styleLabel: 'Midnight Ninja Veil',
      );
    case ThemePresetId.aurora:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.tueHacker,
        accent: Color(0xFF2DD4BF),
        companion: Color(0xFF8B5CF6),
        styleLabel: 'Aurora Sky Hacker',
      );
    case ThemePresetId.minimalBw:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.thuNinja,
        accent: Color(0xFFFFFFFF),
        companion: Color(0xFF6B7280),
        styleLabel: 'Mono Shadow Ninja',
      );
    case ThemePresetId.premiumDynamic:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.sunLegendary,
        accent: Color(0xFFFFB020),
        companion: Color(0xFF7C3AED),
        styleLabel: 'Horizon Legend',
      );
    case ThemePresetId.neoBrutalistLime:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.monNeon,
        accent: Color(0xFFB6FF00),
        companion: Color(0xFF111111),
        styleLabel: 'Brutalist Lime Pop',
      );
    case ThemePresetId.retroFolderBento:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.friWarrior,
        accent: Color(0xFFFF6B00),
        companion: Color(0xFF2563EB),
        styleLabel: 'Retro Folder Fighter',
      );
    case ThemePresetId.bauhausDotted:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.friWarrior,
        accent: Color(0xFFEAB308),
        companion: Color(0xFFDC2626),
        styleLabel: 'Bauhaus Dot Warrior',
      );
    case ThemePresetId.studyBloomPastel:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.satHeadphones,
        accent: Color(0xFFA78BFA),
        companion: Color(0xFFFBCFE8),
        styleLabel: 'Bloom Pastel Beat',
      );
    case ThemePresetId.berryCreamVelvet:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.wedCyberpunk,
        accent: Color(0xFFDB2777),
        companion: Color(0xFF581C87),
        styleLabel: 'Berry Velvet Rebel',
      );
    case ThemePresetId.voltOliveObsidian:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.monNeon,
        accent: Color(0xFFBFFF00),
        companion: Color(0xFF3F6212),
        styleLabel: 'Volt Olive Charge',
      );
    case ThemePresetId.mirageDesertGlass:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.friWarrior,
        accent: Color(0xFFF59E0B),
        companion: Color(0xFF22D3EE),
        styleLabel: 'Mirage Ember Glass',
      );
    case ThemePresetId.frostedMintWellness:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.satHeadphones,
        accent: Color(0xFF10B981),
        companion: Color(0xFFA7F3D0),
        styleLabel: 'Mint Fresh Groove',
      );
    case ThemePresetId.neoTactileGlass:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.tueHacker,
        accent: Color(0xFF22D3EE),
        companion: Color(0xFF2563EB),
        styleLabel: 'Tactile Ring Hacker',
      );
    case ThemePresetId.pastelEditorial:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.wedCyberpunk,
        accent: Color(0xFFF472B6),
        companion: Color(0xFFC4B5FD),
        styleLabel: 'Pastel Editorial Rebel',
      );
    case ThemePresetId.roseGlassNoir:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.wedCyberpunk,
        accent: Color(0xFFF43F5E),
        companion: Color(0xFF881337),
        styleLabel: 'Rose Noir Glow',
      );
    case ThemePresetId.arcDialMinimal:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.thuNinja,
        accent: Color(0xFFFB923C),
        companion: Color(0xFFE5E7EB),
        styleLabel: 'Arc Dial Shadow',
      );
    case ThemePresetId.focusAuroraGlass:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.tueHacker,
        accent: Color(0xFF818CF8),
        companion: Color(0xFFFDBA74),
        styleLabel: 'Focus Aurora Hacker',
      );
    case ThemePresetId.warmClay3d:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.friWarrior,
        accent: Color(0xFFEA580C),
        companion: Color(0xFFFDE68A),
        styleLabel: 'Warm Clay Warrior',
      );
    case ThemePresetId.soroyaLiquidFrost:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.wedCyberpunk,
        accent: Color(0xFFF0ABFC),
        companion: Color(0xFFA5B4FC),
        styleLabel: 'Liquid Frost Rebel',
      );
    case ThemePresetId.noorRamadanGold:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.sunLegendary,
        accent: Color(0xFFD4AF37),
        companion: Color(0xFF78350F),
        styleLabel: 'Noor Gold Legend',
      );
    // v2.6 presets.
    case ThemePresetId.techKadak:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.monNeon,
        accent: Color(0xFFB6FF00),
        companion: Color(0xFF000000),
        styleLabel: 'Tech Kadak Signature',
      );
    case ThemePresetId.retroPixel:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.friWarrior,
        accent: Color(0xFF22C55E),
        companion: Color(0xFFFACC15),
        styleLabel: 'Retro Pixel Fighter',
      );
    case ThemePresetId.animeWorld:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.wedCyberpunk,
        accent: Color(0xFFF9A8D4),
        companion: Color(0xFF8B5CF6),
        styleLabel: 'Sakura Anime Rebel',
      );
    case ThemePresetId.oceanBlue:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.tueHacker,
        accent: Color(0xFF22D3EE),
        companion: Color(0xFF1E3A8A),
        styleLabel: 'Ocean Tide Hacker',
      );
    case ThemePresetId.crimson:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.friWarrior,
        accent: Color(0xFFEF4444),
        companion: Color(0xFF450A0A),
        styleLabel: 'Crimson Ember Warrior',
      );
    case ThemePresetId.emerald:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.satHeadphones,
        accent: Color(0xFF10B981),
        companion: Color(0xFF064E3B),
        styleLabel: 'Emerald Groove Jewel',
      );
    // v2.7 streaming presets.
    case ThemePresetId.kadakVideo:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.friWarrior,
        accent: Color(0xFFFF0033),
        companion: Color(0xFF272727),
        styleLabel: 'KadakPlay Warrior',
      );
    case ThemePresetId.kadakCinema:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.sunLegendary,
        accent: Color(0xFFE50914),
        companion: Color(0xFF000000),
        styleLabel: 'KadakCinema Legend',
      );
    case ThemePresetId.kadakTvPremium:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.thuNinja,
        accent: Color(0xFFFFFFFF),
        companion: Color(0xFF48484A),
        styleLabel: 'KadakTV Shadow',
      );
    case ThemePresetId.winterWonderland:
      return const CharacterThemeStyle(
        variant: CharacterVariantId.satHeadphones,
        accent: Color(0xFF65D9FF),
        companion: Color(0xFFA7F000),
        styleLabel: 'Winter Wonderland Frost',
      );
  }
}
