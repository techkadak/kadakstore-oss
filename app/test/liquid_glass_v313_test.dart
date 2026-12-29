// v3.14.0: v3.13.0 ka iOS 26 Liquid Glass nav design hata diya
// gaya (Rohit ka order) — wapas 11 design. Jinhone woh design
// chuna tha, unki saved selection winter default (Frozen Pill)
// par safe fallback kare, crash/reset nahi.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';

const _dests = [
  KadakNavDestination(
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
    label: 'Apps',
  ),
  KadakNavDestination(
    icon: Icons.grid_view_outlined,
    activeIcon: Icons.grid_view_rounded,
    label: 'Categories',
  ),
  KadakNavDestination(
    icon: Icons.language_outlined,
    activeIcon: Icons.language_rounded,
    label: 'Browser',
  ),
  KadakNavDestination(
    icon: Icons.cleaning_services_outlined,
    activeIcon: Icons.cleaning_services_rounded,
    label: 'Cleaner',
  ),
  KadakNavDestination(
    icon: Icons.more_horiz_rounded,
    activeIcon: Icons.more_horiz_rounded,
    label: 'More',
  ),
];

void main() {
  test('11 design, purana iosLiquidGlass Glassmorphism par fallback', () {
    expect(NavDesign.values.length, 11);
    expect(NavDesign.values.last, NavDesign.dockStyle);
    expect(NavDesign.fromSavedName('iosLiquidGlass'), NavDesign.glassmorphism);
    final c = ThemeStudioConfig.fromJson({'navDesign': 'iosLiquidGlass'});
    expect(c.navDesign, NavDesign.glassmorphism);
    expect(c.toJson()['navDesign'], 'glassmorphism');
    // Baaki 11 saved naam round-trip, default nahi badla.
    for (final d in NavDesign.values) {
      expect(NavDesign.fromSavedName(d.name), d);
    }
    expect(const ThemeStudioConfig().navDesign, NavDesign.tabIndicator);
  });

  testWidgets('fallback design 360/430px bina overflow, tap chalta hai', (
    tester,
  ) async {
    var selected = -1;
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final width in [360.0, 430.0]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            bottomNavigationBar: SizedBox(
              width: width,
              child: KadakBottomNav(
                currentIndex: 0,
                designOverride: NavDesign.fromSavedName('iosLiquidGlass'),
                onSelect: (i) => selected = i,
                onMenuToggle: () {},
                destinations: _dests,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
    }
    await tester.tap(find.byIcon(Icons.language_outlined));
    await tester.pump(const Duration(milliseconds: 700));
    expect(selected, 2);
  });
}
