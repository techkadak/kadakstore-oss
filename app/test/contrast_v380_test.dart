// v3.8.0 R2 contrast gate: har PremiumColorTheme (15) + har character
// theme (dark+light) mein textPrimary/textSecondary background aur
// surface par >= 4.5:1, onAccent gradient ke dono ends par >= 4.5:1
// (neon button wali darken suraksha ke saath, jaisa asal UI mein
// hota hai), nav inactive label (textSecondary on surface) >= 4.5:1.
// Jo theme fail kare uske token theek karo — test dheela mat karo.
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/character_themes.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/widgets/kadak_neon_button.dart';

double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrast(Color fg, Color bg) {
  final a = _luminance(fg);
  final b = _luminance(bg);
  final hi = math.max(a, b);
  final lo = math.min(a, b);
  return (hi + 0.05) / (lo + 0.05);
}

/// Asal KadakNeonButton wali adaptive suraksha hi test hoti hai.
Color neonShade(Color c, Color onAccent) => kadakNeonShade(c, onAccent);

void checkPalette(
  String name,
  PremiumPalette p, {
  required Color gradientStart,
  required Color gradientEnd,
}) {
  for (final bg in [p.bgTop, p.bgBottom, p.surface, p.surfaceAlt]) {
    expect(
      contrast(p.textPrimary, bg),
      greaterThanOrEqualTo(4.5),
      reason: '$name textPrimary on $bg',
    );
    expect(
      contrast(p.textSecondary, bg),
      greaterThanOrEqualTo(4.5),
      reason: '$name textSecondary (nav inactive label) on $bg',
    );
  }
  for (final end in [gradientStart, gradientEnd]) {
    expect(
      contrast(p.onAccent, neonShade(end, p.onAccent)),
      greaterThanOrEqualTo(4.5),
      reason: '$name onAccent on neon gradient end $end',
    );
  }
}

void main() {
  group('v3.8.0 contrast gate', () {
    for (final theme in PremiumColorTheme.values) {
      test('${theme.name} >= 4.5:1', () {
        final p = paletteForPremiumTheme(theme);
        checkPalette(
          theme.name,
          p,
          gradientStart: p.primary,
          gradientEnd: p.accent,
        );
      });
    }
    for (final id in CharacterThemeId.values) {
      for (final brightness in Brightness.values) {
        test('${id.name} ${brightness.name} >= 4.5:1', () {
          final p = paletteForCharacter(id, brightness).palette;
          checkPalette(
            '${id.name}-${brightness.name}',
            p,
            gradientStart: id.gradient.first,
            gradientEnd: id.gradient.last,
          );
        });
      }
    }
  });
}
