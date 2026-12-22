// Credit: MeeTube (yashoncode/meetube, GPLv3) ke UI effects ko
// Dart/Flutter mein port kiya gaya hai — Java code seedha copy-paste
// nahi chalta kyunki KadakStore Flutter hai, isliye wahi technique,
// spring numbers aur timing Dart mein utaare gaye hain. Lens
// refraction ka andaaz Kyant ke backdrop project (Apache-2.0) se
// prerit hai. KadakStore bhi open-source hai, licence ke saath.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// MeeTube-style UI effects ki pasand (2026-12-22, Rohit ka order:
/// "jaise wo work karta hai, waise motion karta hai, jaise effect
/// hai, waise sare"). Behaviour ke numbers source se match kiye
/// gaye hain; code apna likha hai, copy nahi.

enum ParticleEffect {
  none('Band', 'Koi particle nahi'),
  snow('Snow', 'Barf ke gole, 3 gehrai'),
  sakura('Sakura', 'Gulabi pankhudiyan behte hue'),
  stars('Stars', 'Dheere chamakte taare');

  final String label;
  final String description;
  const ParticleEffect(this.label, this.description);

  /// 400x850dp screen par particle ginti (source ke number).
  int get count => switch (this) {
    ParticleEffect.none => 0,
    ParticleEffect.snow => 40,
    ParticleEffect.sakura => 18,
    ParticleEffect.stars => 56,
  };

  /// Frame ke beech ka gap — snow/sakura ~30fps, stars dheere.
  int get gapMs => switch (this) {
    ParticleEffect.stars => 48,
    _ => 30,
  };
}

enum GlassSheetStyle {
  glass('Glass', 'Frosted glass, peeche blur dikhe'),
  amoled('AMOLED', 'Poora kaala panel'),
  mist('Mist', 'Dhundhla + halki grain');

  final String label;
  final String description;
  const GlassSheetStyle(this.label, this.description);
}

/// 8 accent palette — gradient jodi ke saath. Theme ke upar accent
/// rang badalta hai; baaki palette wahi rehti hai.
enum AccentPalette {
  ember('Ember', Color(0xFFFF453A), Color(0xFFFF2791)),
  sakura('Sakura', Color(0xFFFF2D87), Color(0xFFFF7AC6)),
  sunset('Sunset', Color(0xFFFF7A00), Color(0xFFFFB340)),
  honey('Honey', Color(0xFFFFC300), Color(0xFFFFE066)),
  jade('Jade', Color(0xFF1FD67A), Color(0xFF7BF1A8)),
  ocean('Ocean', Color(0xFF0A84FF), Color(0xFF40C8FF)),
  amethyst('Amethyst', Color(0xFF8E5CFF), Color(0xFFD17BFF)),
  pearl('Pearl', Color(0xFFF2F2F7), Color(0xFFC7D2FE)),
  kadakLime('Kadak Lime', Color(0xFFB6FF00), Color(0xFFA855F7));

  final String label;
  final Color start;
  final Color end;
  const AccentPalette(this.label, this.start, this.end);
}

enum LoaderStyle {
  neonRing('Neon Ring'),
  frosted('Frosted'),
  cookie('Cookie'),
  frostedCookie('Frosted Cookie'),
  liquidRing('Liquid Ring'),
  glassOrb('Glass Orb'),
  morphingBlob('Morphing Blob'),
  glassOrbit('Glass Orbit');

  final String label;
  const LoaderStyle(this.label);
}

enum CardFxStyle {
  minimal('Minimal'),
  cornerEmber('Corner Ember'),
  frostedGlass('Frosted Glass'),
  accentMist('Accent Mist'),
  litRim('Lit Rim'),
  dualLight('Dual Light'),
  plain('Plain'),
  youGlass('You Glass');

  final String label;
  const CardFxStyle(this.label);
}

enum LaunchFxStyle {
  glassTile('Glass Tile'),
  glassShadow('Glass Shadow'),
  trace('Trace'),
  pill('Pill'),
  ripple('Ripple'),
  off('Band');

  final String label;
  const LaunchFxStyle(this.label);
}

/// Saari effects pasand ek jagah; Settings se badalti hai, turant
/// laagu hoti hai. Default sab chalu — zabardast, halka nahi.
@immutable
class KadakEffectsConfig {
  final bool liquidGlass;
  final bool navLens;
  final bool jellyControls;
  final ParticleEffect particleEffect;
  final GlassSheetStyle sheetStyle;
  final bool bounceScroll;
  final bool searchGlow;
  final AccentPalette accentPalette;
  final LoaderStyle loaderStyle;
  final CardFxStyle cardFxStyle;
  final LaunchFxStyle launchFxStyle;

  const KadakEffectsConfig({
    this.liquidGlass = true,
    this.navLens = true,
    this.jellyControls = true,
    this.particleEffect = ParticleEffect.stars,
    this.sheetStyle = GlassSheetStyle.glass,
    this.bounceScroll = true,
    this.searchGlow = true,
    this.accentPalette = AccentPalette.kadakLime,
    this.loaderStyle = LoaderStyle.liquidRing,
    this.cardFxStyle = CardFxStyle.frostedGlass,
    this.launchFxStyle = LaunchFxStyle.glassTile,
  });

  KadakEffectsConfig copyWith({
    bool? liquidGlass,
    bool? navLens,
    bool? jellyControls,
    ParticleEffect? particleEffect,
    GlassSheetStyle? sheetStyle,
    bool? bounceScroll,
    bool? searchGlow,
    AccentPalette? accentPalette,
    LoaderStyle? loaderStyle,
    CardFxStyle? cardFxStyle,
    LaunchFxStyle? launchFxStyle,
  }) {
    return KadakEffectsConfig(
      liquidGlass: liquidGlass ?? this.liquidGlass,
      navLens: navLens ?? this.navLens,
      jellyControls: jellyControls ?? this.jellyControls,
      particleEffect: particleEffect ?? this.particleEffect,
      sheetStyle: sheetStyle ?? this.sheetStyle,
      bounceScroll: bounceScroll ?? this.bounceScroll,
      searchGlow: searchGlow ?? this.searchGlow,
      accentPalette: accentPalette ?? this.accentPalette,
      loaderStyle: loaderStyle ?? this.loaderStyle,
      cardFxStyle: cardFxStyle ?? this.cardFxStyle,
      launchFxStyle: launchFxStyle ?? this.launchFxStyle,
    );
  }

  Map<String, dynamic> toJson() => {
    'liquidGlass': liquidGlass,
    'navLens': navLens,
    'jellyControls': jellyControls,
    'particleEffect': particleEffect.name,
    'sheetStyle': sheetStyle.name,
    'bounceScroll': bounceScroll,
    'searchGlow': searchGlow,
    'accentPalette': accentPalette.name,
    'loaderStyle': loaderStyle.name,
    'cardFxStyle': cardFxStyle.name,
    'launchFxStyle': launchFxStyle.name,
  };

  factory KadakEffectsConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const KadakEffectsConfig();
    T byName<T extends Enum>(List<T> values, String? raw, T fallback) {
      if (raw == null) return fallback;
      return values.firstWhere((e) => e.name == raw, orElse: () => fallback);
    }

    return KadakEffectsConfig(
      liquidGlass: json['liquidGlass'] != false,
      navLens: json['navLens'] != false,
      jellyControls: json['jellyControls'] != false,
      particleEffect: byName(
        ParticleEffect.values,
        json['particleEffect']?.toString(),
        ParticleEffect.stars,
      ),
      sheetStyle: byName(
        GlassSheetStyle.values,
        json['sheetStyle']?.toString(),
        GlassSheetStyle.glass,
      ),
      bounceScroll: json['bounceScroll'] != false,
      searchGlow: json['searchGlow'] != false,
      accentPalette: byName(
        AccentPalette.values,
        json['accentPalette']?.toString(),
        AccentPalette.kadakLime,
      ),
      loaderStyle: byName(
        LoaderStyle.values,
        json['loaderStyle']?.toString(),
        LoaderStyle.liquidRing,
      ),
      cardFxStyle: byName(
        CardFxStyle.values,
        json['cardFxStyle']?.toString(),
        CardFxStyle.frostedGlass,
      ),
      launchFxStyle: byName(
        LaunchFxStyle.values,
        json['launchFxStyle']?.toString(),
        LaunchFxStyle.glassTile,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is KadakEffectsConfig &&
      other.liquidGlass == liquidGlass &&
      other.navLens == navLens &&
      other.jellyControls == jellyControls &&
      other.particleEffect == particleEffect &&
      other.sheetStyle == sheetStyle &&
      other.bounceScroll == bounceScroll &&
      other.searchGlow == searchGlow &&
      other.accentPalette == accentPalette &&
      other.loaderStyle == loaderStyle &&
      other.cardFxStyle == cardFxStyle &&
      other.launchFxStyle == launchFxStyle;

  @override
  int get hashCode => Object.hash(
    liquidGlass,
    navLens,
    jellyControls,
    particleEffect,
    sheetStyle,
    bounceScroll,
    searchGlow,
    accentPalette,
    loaderStyle,
    cardFxStyle,
    launchFxStyle,
  );
}

/// Effects pasand poore tree mein. App builder se lagta hai;
/// na mile toh default (sab chalu).
class KadakEffectsScope extends InheritedWidget {
  final KadakEffectsConfig config;

  const KadakEffectsScope({
    super.key,
    required this.config,
    required super.child,
  });

  static KadakEffectsConfig of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<KadakEffectsScope>();
    return scope?.config ?? const KadakEffectsConfig();
  }

  @override
  bool updateShouldNotify(KadakEffectsScope oldWidget) =>
      oldWidget.config != config;
}
