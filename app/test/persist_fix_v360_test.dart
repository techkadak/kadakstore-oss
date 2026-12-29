// v3.6.0 persist fix: cloud merge, central sync hook, reset preserve,
// partial-JSON defaults, nav chip -> asal navDesign.
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/storage/settings_controller.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('cloud merge (Bug 1)', () {
    test('remote naya ho tabhi laagu', () {
      expect(
        SettingsController.shouldApplyRemoteTheme(
          localUpdatedAtMs: 100,
          remoteUpdatedAtMs: 200,
        ),
        isTrue,
      );
      expect(
        SettingsController.shouldApplyRemoteTheme(
          localUpdatedAtMs: 200,
          remoteUpdatedAtMs: 100,
        ),
        isFalse,
      );
      expect(
        SettingsController.shouldApplyRemoteTheme(
          localUpdatedAtMs: 200,
          remoteUpdatedAtMs: 200,
        ),
        isFalse,
      );
    });

    test('purana cloud (timestamp nahi) nayi local pasand nahi kuchalta', () {
      expect(
        SettingsController.shouldApplyRemoteTheme(
          localUpdatedAtMs: 500,
          remoteUpdatedAtMs: null,
        ),
        isFalse,
      );
      // Local kabhi badla hi na ho toh pehle device ka cloud laagu ho.
      expect(
        SettingsController.shouldApplyRemoteTheme(
          localUpdatedAtMs: 0,
          remoteUpdatedAtMs: null,
        ),
        isTrue,
      );
    });

    test('applyRemoteThemeIfNewer stale remote ko rokta hai', () async {
      SharedPreferences.setMockInitialValues({});
      final c = SettingsController();
      await c.updateTheme(
        const ThemeStudioConfig(navDesign: NavDesign.glassmorphism),
        updatedAtMs: 1000,
      );
      final applied = await c.applyRemoteThemeIfNewer(
        const ThemeStudioConfig(navDesign: NavDesign.tabIndicator),
        500,
      );
      expect(applied, isFalse);
      expect(c.current.theme.navDesign, NavDesign.glassmorphism);
      expect(c.current.themeUpdatedAtMs, 1000);

      final appliedNewer = await c.applyRemoteThemeIfNewer(
        const ThemeStudioConfig(navDesign: NavDesign.tabIndicator),
        2000,
      );
      expect(appliedNewer, isTrue);
      expect(c.current.theme.navDesign, NavDesign.tabIndicator);
      expect(c.current.themeUpdatedAtMs, 2000);
    });
  });

  group('central sync hook (R1.1)', () {
    test('har local change hook chalata hai, remote-apply nahi', () async {
      SharedPreferences.setMockInitialValues({});
      final c = SettingsController();
      final seen = <int>[];
      c.onThemeChanged = (theme, ts) => seen.add(ts);

      await c.updateThemeTransform(
        (t) => t.copyWith(navDesign: NavDesign.glassmorphism),
      );
      await c.updateThemeTransform(
        (t) => t.copyWith(headlineDesign: HeadlineDesign.typewriterReveal),
      );
      expect(seen.length, 2);
      // Transform latest par: pehla change dusre se clobber nahi hua.
      expect(c.current.theme.navDesign, NavDesign.glassmorphism);
      expect(c.current.theme.headlineDesign, HeadlineDesign.typewriterReveal);
      expect(c.current.themeUpdatedAtMs, greaterThan(0));

      await c.applyRemoteThemeIfNewer(
        const ThemeStudioConfig(),
        c.current.themeUpdatedAtMs + 10000,
      );
      expect(seen.length, 2, reason: 'remote apply sync loop na banaye');
    });

    test('timestamp persist hota hai (restart ke baad merge sahi)', () async {
      SharedPreferences.setMockInitialValues({});
      final c = SettingsController();
      await c.updateTheme(
        const ThemeStudioConfig(navDesign: NavDesign.gradientBold),
        updatedAtMs: 424242,
      );
      final sp = await SharedPreferences.getInstance();
      expect(sp.getString('kadak_app_prefs_v1'), contains('424242'));
      expect(sp.getString('kadak_theme_studio_v1'), contains('gradientBold'));
    });
  });

  group('nav selection (Bug 2)', () {
    test(
      'navDesign round-trip — chip wahi field badalta hai jo nav padhta hai',
      () {
        for (final d in NavDesign.values) {
          final cfg = const ThemeStudioConfig().copyWith(navDesign: d);
          final back = ThemeStudioConfig.fromJson(cfg.toJson());
          expect(back.navDesign, d);
        }
        expect(NavDesign.values.length, 11);
      },
    );
  });

  group('reset preserve (Bug 4)', () {
    test('Reset All character/language/animation pasand nahi mitata', () {
      const cfg = ThemeStudioConfig(
        characterTheme: CharacterThemeId.purpleGirl,
        characterThemeChosen: true,
        language: KadakLanguage.english,
        animationSelections: {'card': 7},
        navDesign: NavDesign.glassmorphism,
      );
      final reset = cfg.resetPreservingUserChoices();
      expect(reset.characterTheme, CharacterThemeId.purpleGirl);
      expect(reset.characterThemeChosen, isTrue);
      expect(reset.language, KadakLanguage.english);
      expect(reset.animationSelections, {'card': 7});
      // Studio ke apne fields default par wapas.
      expect(reset.navDesign, const ThemeStudioConfig().navDesign);
    });
  });

  group('partial JSON defaults (R5.2)', () {
    test('sirf preset wala purana JSON constructor defaults deta hai', () {
      final cfg = ThemeStudioConfig.fromJson({'preset': 'techKadak'});
      const d = ThemeStudioConfig();
      expect(cfg.cardAppearance, d.cardAppearance);
      expect(cfg.navBarStyle, d.navBarStyle);
      expect(cfg.animationIntensity, d.animationIntensity);
      expect(cfg.fontFamily, d.fontFamily);
      expect(cfg.pageTransition, d.pageTransition);
    });

    test('khaali JSON poora constructor default deta hai (48/48 fields)', () {
      final cfg = ThemeStudioConfig.fromJson({});
      expect(cfg.toJson(), const ThemeStudioConfig().toJson());
    });

    test('garbage values par bhi defaults, crash nahi', () {
      final cfg = ThemeStudioConfig.fromJson({
        'navDesign': 'nope',
        'cornerRadius': 'big',
        'animationSelections': {'card': 999, 'nav': -5},
      });
      expect(cfg.navDesign, const ThemeStudioConfig().navDesign);
      expect(cfg.animationSelections['card'], lessThanOrEqualTo(14));
      expect(cfg.animationSelections['nav'], greaterThanOrEqualTo(0));
    });
  });

  group('QA v3.6.1', () {
    test(
      'timestamp monotonic — future remote ke baad bhi naya change jeete',
      () async {
        SharedPreferences.setMockInitialValues({});
        final c = SettingsController();
        final future = DateTime.now().millisecondsSinceEpoch + 100000000;
        await c.applyRemoteThemeIfNewer(const ThemeStudioConfig(), future);
        expect(c.current.themeUpdatedAtMs, future);
        await c.updateThemeTransform(
          (t) => t.copyWith(navDesign: NavDesign.glassmorphism),
        );
        expect(c.current.themeUpdatedAtMs, greaterThan(future));
        // Aur wahi purana remote dobara laagu nahi hoga.
        final reapplied = await c.applyRemoteThemeIfNewer(
          const ThemeStudioConfig(),
          future,
        );
        expect(reapplied, isFalse);
        expect(c.current.theme.navDesign, NavDesign.glassmorphism);
      },
    );
  });
}
