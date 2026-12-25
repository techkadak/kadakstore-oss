// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// KadakStore centralized design-token system (Rohit master prompt,
/// 2026-12-22).
///
/// Ek hi jagah se rang, spacing, radius, size aur shadow — screens apne
/// hardcoded rang/size na banayein, yahi tokens use karein.
///
/// Rang ke niyam:
///  * Neon lime ([KadakColors.primaryAccent]) sirf important action,
///    active aur selected state ke liye hai.
///  * Purple ([KadakColors.secondaryAccent]) secondary highlight hai.
///  * Cyan/teal ke random gradient nahi; gradient hamesha subtle
///    ([KadakGradients.background]).
///  * Glow sirf selected button / important icon / promo par
///    ([KadakShadows.glow]) — har card par glowing border nahi; card
///    ka kinara 1px neutral border hai.
abstract final class KadakColors {
  /// Default (Neon Dark) palette — master prompt ke exact rang.
  static const Color background = Color(0xFF080B12);
  static const Color backgroundSecondary = Color(0xFF101522);
  static const Color surface = Color(0xFF171D2B);
  static const Color elevated = Color(0xFF20283A);
  static const Color primaryAccent = Color(0xFFB6FF00);
  static const Color secondaryAccent = Color(0xFFA855F7);
  static const Color textPrimary = Color(0xFFF5F7FF);
  static const Color textSecondary = Color(0xFFA7B0C2);
  static const Color border = Color(0xFF30394B);
  static const Color success = Color(0xFF35D399);
  static const Color error = Color(0xFFFF5268);

  /// Warning master prompt mein nahi tha; purana amber hi rakha hai.
  static const Color warning = Color(0xFFF59E0B);

  /// Neon lime ke upar padhne layak gehra text/icon.
  static const Color onAccent = Color(0xFF080B12);

  /// Purple highlight ke upar safed text/icon.
  static const Color onSecondaryAccent = Color(0xFFF5F7FF);

  // Chhote alias — purane naam wale code ke liye.
  static const Color bg = background;
  static const Color bgSecondary = backgroundSecondary;
  static const Color accent = primaryAccent;
  static const Color text = textPrimary;
}

/// 4-point spacing scale. Screen padding aur section gap bhi yahi se.
abstract final class KadakSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;

  /// Screen ke kinare ki aam padding.
  static const double pagePadding = lg;

  /// Do section ke beech ka aam faasla.
  static const double sectionGap = xxl;

  /// Card ke andar ki aam padding.
  static const double cardPadding = lg;

  /// List item ke beech ka aam faasla.
  static const double itemGap = md;
}

/// Corner radius scale — card, button, sheet sab isi se.
abstract final class KadakRadius {
  static const double xs = 8;
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 22;
  static const double xxl = 28;
  static const double pill = 999;

  /// Aam card ka radius (user ki corner setting isse upar rehti hai).
  static const double card = lg;

  /// Dialog / bottom-sheet ka radius.
  static const double sheet = xl;

  static BorderRadius borderRadius(double radius) =>
      BorderRadius.circular(radius);
}

/// Icon, button aur border ke size tokens.
abstract final class KadakSizes {
  static const double iconXs = 16;
  static const double iconSm = 18;

  /// Poore app ka aam icon size.
  static const double icon = 22;
  static const double iconLg = 26;
  static const double iconXl = 32;

  /// Har button ki ek-si unchai.
  static const double buttonHeight = 48;
  static const double buttonHeightSmall = 40;
  static const double buttonHeightLarge = 56;

  /// Ungli se dabane layak kam-se-kam size.
  static const double minTouchTarget = 48;

  /// Card/input ka neutral kinara — glow nahi, sirf 1px.
  static const double borderWidth = 1;
  static const double borderWidthEmphasis = 1.5;
  static const double borderWidthFocus = 1.6;

  static const double avatarSm = 36;
  static const double avatar = 48;
  static const double avatarLg = 72;
}

/// Typography scale — font family user ki pasand, size/weight yahi se.
abstract final class KadakTypography {
  static const double displayLarge = 32;
  static const double displayMedium = 28;
  static const double headlineLarge = 24;
  static const double headlineMedium = 22;
  static const double headlineSmall = 20;
  static const double titleLarge = 18;
  static const double titleMedium = 16;
  static const double titleSmall = 15;
  static const double bodyLarge = 16;
  static const double bodyMedium = 15;
  static const double bodySmall = 13;
  static const double labelLarge = 14;
  static const double labelMedium = 13;
  static const double labelSmall = 11;

  static const FontWeight weightRegular = FontWeight.w400;
  static const FontWeight weightMedium = FontWeight.w500;
  static const FontWeight weightSemiBold = FontWeight.w600;
  static const FontWeight weightBold = FontWeight.w700;

  static const double heightTight = 1.2;
  static const double heightBody = 1.45;
}

/// Shadow tokens — halki, professional. Glow alag se, sirf khaas jagah.
abstract final class KadakShadows {
  static const List<BoxShadow> none = [];

  /// Aam card ki halki parchaai (border ke saath, glow ke bina).
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x1F000000), blurRadius: 12, offset: Offset(0, 4)),
  ];

  /// Uthe hue surface (sheet, dialog, floating bar) ki parchaai.
  static const List<BoxShadow> elevated = [
    BoxShadow(color: Color(0x33000000), blurRadius: 24, offset: Offset(0, 8)),
  ];

  /// Accent glow — SIRF selected button, important icon ya promo ke
  /// liye. Har card par ye lagana design niyam ke khilaf hai.
  static List<BoxShadow> glow(
    Color accent, {
    double alpha = 0.35,
    double blurRadius = 18,
    double spreadRadius = 0,
  }) => [
    BoxShadow(
      color: accent.withValues(alpha: alpha),
      blurRadius: blurRadius,
      spreadRadius: spreadRadius,
      offset: const Offset(0, 4),
    ),
  ];

  /// Default neon-lime glow (selected/important state).
  static List<BoxShadow> get accentGlow => glow(KadakColors.primaryAccent);
}

/// Gradient tokens — hamesha subtle, rang-biranga nahi.
abstract final class KadakGradients {
  /// Default background: gehra canvas se secondary bg tak, halka sa.
  static const LinearGradient background = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [KadakColors.background, KadakColors.backgroundSecondary],
  );

  /// Kisi bhi theme ke bg rangon se wahi subtle background gradient.
  static LinearGradient backgroundFor(Color top, Color bottom) =>
      LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [top, bottom],
      );
}

/// Border helper — 1px neutral kinara, glow ke bina.
abstract final class KadakBorders {
  static BorderSide side(
    Color color, {
    double width = KadakSizes.borderWidth,
  }) => BorderSide(color: color, width: width);

  static Border all(Color color, {double width = KadakSizes.borderWidth}) =>
      Border.all(color: color, width: width);
}

/// WCAG contrast ratio (1..21) — theme/button gate ka asal number.
double kadakContrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// [color] ko kaale/safed ki taraf tab tak sarakao jab tak [against]
/// ke saath contrast >= 4.5:1 na ho — neon gradient end aur text
/// button dono ki suraksha yahi hai (v3.8.0, andaz nahi).
Color kadakReadableShade(Color color, Color against) {
  final target = against.computeLuminance() > 0.5 ? Colors.black : Colors.white;
  var result = color;
  for (var t = 0.0; t <= 0.9; t += 0.05) {
    result = Color.lerp(color, target, t)!;
    if (kadakContrastRatio(against, result) >= 4.5) break;
  }
  return result;
}
