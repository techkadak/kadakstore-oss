// Frozen Winter (v3.11.0): 4 selectable winter variants.
//
// Variant premium colour theme se ALAG dimension hai: ek hi
// PremiumColorTheme.winterWonderland hai, uske andar 4 frozen look.
// Enum order/name persist hote hain (by-name JSON) — naye variant
// hamesha END mein append karo, purane naam kabhi mat badlo.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Bundled winter art (AI-generated, provenance ASSETS_LICENSE.md).
abstract final class WinterAssets {
  static const frostTexture = 'assets/images/winter/frost_texture.webp';
  static const iceCracks = 'assets/images/winter/ice_cracks.webp';
  static const winterBg = 'assets/images/winter/winter_bg.webp';
  static const icicleStrip = 'assets/images/winter/icicle_strip.webp';
}

enum WinterVariant {
  heavyFrost('Heavy Frost', 'Moti barf, cracks aur latakti icicles ❄️'),
  iceBlock('Ice Block', 'Saaf barf ka block, bubbles aur chamak'),
  snowstorm('Snowstorm', 'Toofani barf — sabse zyada frozen'),
  softFrost('Soft Frost', 'Halki frost, naram aur saaf');

  final String label;
  final String description;
  const WinterVariant(this.label, this.description);

  WinterVariantSpec get spec => WinterVariantSpec.of(this);

  static WinterVariant fromSavedName(String? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return WinterVariant.heavyFrost;
  }
}

/// Ek variant ke saare visual parameters (REQUIREMENTS §5.3 table).
/// Texture alpha jaan-bujh kar cap hai taaki card text hamesha
/// padhne layak rahe (contrast test isi par hai).
class WinterVariantSpec {
  final Color bgTop;
  final Color bgBottom;

  /// Card surface ki opacity (iceBlock sabse clear).
  final double surfaceAlpha;

  /// Frost texture overlay ki opacity.
  final double frostAlpha;

  /// Crack lines ki opacity + ginti (painter seeded hai).
  final double crackAlpha;
  final int crackCount;

  /// Ice ke andar bubbles (sirf Ice Block).
  final bool bubbles;

  /// Corner frost-fern kitne konon par (0/2/4).
  final int cornerFerns;

  /// Card snow-cap ki unchai (px).
  final double snowCapHeight;

  /// Card ke neeche latakti icicles: ginti aur lambai range (px).
  final int icicleMin;
  final int icicleMax;
  final double icicleLenMin;
  final double icicleLenMax;

  final Color borderColor;
  final double borderWidth;

  /// 400px chaudi screen, High performance par flake count.
  final int snowfallBase;
  final double snowfallSpeed;
  final double snowfallWind;

  /// Background scene (aurora/pine) ki opacity + garam glow.
  final double bgSceneAlpha;
  final double warmGlowAlpha;

  /// Kinaron par frost vignette (Snowstorm).
  final bool frostVignette;

  /// Winter nav bar ka backdrop blur sigma (perf mode cap karega).
  final double navBlurSigma;

  const WinterVariantSpec({
    required this.bgTop,
    required this.bgBottom,
    required this.surfaceAlpha,
    required this.frostAlpha,
    required this.crackAlpha,
    required this.crackCount,
    required this.bubbles,
    required this.cornerFerns,
    required this.snowCapHeight,
    required this.icicleMin,
    required this.icicleMax,
    required this.icicleLenMin,
    required this.icicleLenMax,
    required this.borderColor,
    required this.borderWidth,
    required this.snowfallBase,
    required this.snowfallSpeed,
    required this.snowfallWind,
    required this.bgSceneAlpha,
    required this.warmGlowAlpha,
    required this.frostVignette,
    required this.navBlurSigma,
  });

  static WinterVariantSpec of(WinterVariant v) => switch (v) {
    WinterVariant.heavyFrost => const WinterVariantSpec(
      bgTop: Color(0xFF061426),
      bgBottom: Color(0xFF0B2542),
      surfaceAlpha: 0.72,
      frostAlpha: 0.30, // QA: bright patch contrast (spec 0.34)
      crackAlpha: 0.35,
      crackCount: 5,
      bubbles: false,
      cornerFerns: 2,
      snowCapHeight: 15,
      icicleMin: 5,
      icicleMax: 9,
      icicleLenMin: 6,
      icicleLenMax: 12,
      borderColor: Color(0x668BE6FF),
      borderWidth: 1.1,
      snowfallBase: 75,
      snowfallSpeed: 1.0,
      snowfallWind: 1.0,
      bgSceneAlpha: 0.44,
      warmGlowAlpha: 0.0,
      frostVignette: false,
      navBlurSigma: 12,
    ),
    WinterVariant.iceBlock => const WinterVariantSpec(
      bgTop: Color(0xFF04101F),
      bgBottom: Color(0xFF08223F),
      surfaceAlpha: 0.55,
      frostAlpha: 0.16,
      crackAlpha: 0.50,
      crackCount: 8,
      bubbles: true,
      cornerFerns: 2,
      snowCapHeight: 12,
      icicleMin: 3,
      icicleMax: 6,
      icicleLenMin: 5,
      icicleLenMax: 9,
      borderColor: Color(0x995ED6FF),
      borderWidth: 1.3,
      snowfallBase: 55,
      snowfallSpeed: 0.85,
      snowfallWind: 0.8,
      bgSceneAlpha: 0.45,
      warmGlowAlpha: 0.10,
      frostVignette: false,
      navBlurSigma: 8,
    ),
    WinterVariant.snowstorm => const WinterVariantSpec(
      bgTop: Color(0xFF050F22),
      bgBottom: Color(0xFF0A1E3A),
      surfaceAlpha: 0.78,
      frostAlpha: 0.34, // QA: bright patch contrast (spec 0.42)
      crackAlpha: 0.40,
      crackCount: 6,
      bubbles: false,
      cornerFerns: 4,
      snowCapHeight: 18,
      icicleMin: 7,
      icicleMax: 12,
      icicleLenMin: 8,
      icicleLenMax: 16,
      borderColor: Color(0x778BE6FF),
      borderWidth: 1.2,
      snowfallBase: 125,
      snowfallSpeed: 1.45,
      snowfallWind: 1.8,
      bgSceneAlpha: 0.50,
      warmGlowAlpha: 0.0,
      frostVignette: true,
      navBlurSigma: 14,
    ),
    WinterVariant.softFrost => const WinterVariantSpec(
      bgTop: Color(0xFF0A1B33),
      bgBottom: Color(0xFF12294A),
      surfaceAlpha: 0.82,
      frostAlpha: 0.18,
      crackAlpha: 0.12,
      crackCount: 2,
      bubbles: false,
      cornerFerns: 0,
      snowCapHeight: 10,
      icicleMin: 0,
      icicleMax: 3,
      icicleLenMin: 4,
      icicleLenMax: 6,
      borderColor: Color(0x44A8D8F0),
      borderWidth: 1.0,
      snowfallBase: 40,
      snowfallSpeed: 0.7,
      snowfallWind: 0.5,
      bgSceneAlpha: 0.50,
      warmGlowAlpha: 0.16,
      frostVignette: false,
      navBlurSigma: 14,
    ),
  };
}
