// v3.24.0 anime video themes: 12 themes, har ek ki apni video,
// apna palette/nav/icon/search andaaz, sound pasand persist.
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';

void main() {
  final anime = PremiumColorTheme.values.where((t) => t.isAnime).toList();

  test('12 anime themes, naam Rohit ke order jaise', () {
    expect(anime.map((t) => t.label), [
      'Jujutsu Kaisen — Gojo',
      'Honkai Star Rail — Castorice',
      'Black Clover — Asta',
      'Jujutsu Kaisen — Megumi',
      'Genshin Impact — Nefer',
      'Naruto — Hinata',
      'Gulabi Sapna',
      'Tokyo Ghoul — Rize',
      'Naruto — Tenten',
      'Honkai Star Rail — The Dahlia',
      'Na Na Na Mix',
      'Your Name',
    ]);
    // Purane 8 themes waise hi, pehle.
    expect(PremiumColorTheme.values.where((t) => !t.isAnime).length, 8);
    expect(NavDesign.values.length, 11);
  });

  test('har anime theme ki poori video asset maujood hai', () {
    for (final theme in anime) {
      final asset = theme.animeVideoAsset;
      expect(asset, isNotNull, reason: '$theme');
      final file = File(asset!);
      if (file.existsSync()) {
        // Local par decoded MP4 hai — poori video, halki ki hui nahi.
        expect(file.lengthSync(), greaterThan(2 * 1024 * 1024),
            reason: '$theme ${file.lengthSync()}');
        continue;
      }
      // CI/repo mein MP4 nahi hoti: videos base64 hisso mein hain aur
      // Gradle build ke samay decode hoti hain (tests ke baad). Isliye
      // hisso se hi pakka karo ki poori video maujood hai: hisse bina
      // gap ke hon, shuruaat MP4 header (ftyp) se ho, aur decode hone
      // par size 2 MB se bada ho.
      final name = asset.split('/').last;
      final dir = Directory('assets/videos/anime_themes_b64');
      final parts = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.split('/').last.startsWith('$name.b64.part'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
      expect(parts, isNotEmpty, reason: '$theme $name ke hisse nahi mile');
      for (var i = 0; i < parts.length; i++) {
        final expected =
            '$name.b64.part${(i + 1).toString().padLeft(2, '0')}';
        expect(parts[i].path.split('/').last, expected,
            reason: '$theme hissa ${i + 1} gayab/galat hai');
      }
      final head = parts.first.readAsStringSync().substring(0, 16);
      // 'AAAAIGZ0eX...' = MP4 box size + 'ftyp'.
      expect(head, contains('Z0eX'), reason: '$theme MP4 header nahi');
      var b64Length = 0;
      for (final part in parts) {
        b64Length += part.lengthSync();
      }
      final tail = parts.last.readAsStringSync();
      final padding = tail.endsWith('==')
          ? 2
          : tail.endsWith('=')
              ? 1
              : 0;
      final decodedSize = b64Length * 3 ~/ 4 - padding;
      expect(decodedSize, greaterThan(2 * 1024 * 1024),
          reason: '$theme decoded size $decodedSize');
    }
  });

  test('har anime theme ka poora UI andaaz alag hai', () {
    final seen = <String>{};
    for (final theme in anime) {
      final cfg = const ThemeStudioConfig().applyUiTheme(theme);
      final built = buildKadakTheme(cfg, platformBrightness: Brightness.dark);
      final t = built.extension<KadakDesignTokens>()!;
      // Video dikhe isliye scaffold transparent.
      expect(built.scaffoldBackgroundColor, Colors.transparent,
          reason: '$theme');
      final key = '${t.primary.toARGB32()}-${t.cardRadius}-'
          '${t.navDesign.name}-${theme.iconStyle.name}-'
          '${theme.searchRadius}';
      expect(seen.add(key), isTrue, reason: '$theme dusre jaisa: $key');
      expect(theme.ambientColors.length, greaterThanOrEqualTo(3));
      expect(theme.videoOverlayAlpha, greaterThan(0));
    }
    // Tokyo Ghoul light hai, baaki dark.
    expect(PremiumColorTheme.animeTokyoGhoulRize.isLight, isTrue);
    expect(PremiumColorTheme.animeJujutsuGojo.isLight, isFalse);
  });

  test('theme + sound pasand restart ke baad bhi rehti hai', () {
    final cfg = const ThemeStudioConfig()
        .applyUiTheme(PremiumColorTheme.animeNarutoHinata)
        .copyWith(animeThemeSound: true);
    final restored = ThemeStudioConfig.fromJson(cfg.toJson());
    expect(restored.premiumColorTheme, PremiumColorTheme.animeNarutoHinata);
    expect(restored.animeThemeSound, isTrue);
    // Default sound band hai.
    expect(const ThemeStudioConfig().animeThemeSound, isFalse);
    final restoredOff = ThemeStudioConfig.fromJson(
        const ThemeStudioConfig().applyUiTheme(
                PremiumColorTheme.animeYourName)
            .toJson());
    expect(restoredOff.animeThemeSound, isFalse);
  });
}
