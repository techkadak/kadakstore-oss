// v3.17.0: Image 2 ke 11 naye navigation styles.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';

void main() {
  test('11 naye nav design, default Tab with Indicator', () {
    expect(NavDesign.values.length, 11);
    expect(const ThemeStudioConfig().navDesign, NavDesign.tabIndicator);
  });

  test('purane 15 saved naam naye design mein migrate', () {
    const expected = {
      'liquidGlass': NavDesign.glassmorphism,
      'iosDock': NavDesign.glassmorphism,
      'neonDock': NavDesign.gradientBold,
      'animeCard': NavDesign.curvedBackground,
      'minimalLine': NavDesign.outlineIcons,
      'floatingPill': NavDesign.pillHighlight,
      'roundedIcon': NavDesign.outlineIcons,
      'glassmorphism': NavDesign.glassmorphism,
      'expandingLabel': NavDesign.pillHighlight,
      'pillHighlight': NavDesign.pillHighlight,
      'tabIndicator': NavDesign.tabIndicator,
      'centerAction': NavDesign.centerFab,
      'minimalClean': NavDesign.minimalClean,
      'morphingPill': NavDesign.curvedBackground,
      'liquidNotch': NavDesign.curvedBackground,
    };
    expected.forEach((old, design) {
      final c = ThemeStudioConfig.fromJson({'navDesign': old});
      expect(c.navDesign, design, reason: old);
    });
    expect(
      ThemeStudioConfig.fromJson({'navDesign': 'garbage'}).navDesign,
      NavDesign.tabIndicator,
    );
  });

  testWidgets('har design 360px par bina overflow, icon bar ke andar', (
    tester,
  ) async {
    for (final design in NavDesign.values) {
      var selected = -1;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            bottomNavigationBar: SizedBox(
              width: 360,
              child: KadakBottomNav(
                currentIndex: 0,
                designOverride: design,
                onSelect: (i) => selected = i,
                destinations: const [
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
                    badgeCount: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull, reason: design.name);

      final bar = tester.getRect(find.byType(KadakBottomNav));
      for (final icon in find.byType(Icon).evaluate()) {
        final r = tester.getRect(find.byWidget(icon.widget));
        expect(r.top, greaterThanOrEqualTo(bar.top), reason: design.name);
        expect(r.bottom, lessThanOrEqualTo(bar.bottom), reason: design.name);
        expect(r.left, greaterThanOrEqualTo(bar.left), reason: design.name);
        expect(r.right, lessThanOrEqualTo(bar.right), reason: design.name);
      }
      // Tap target: teesra tab tap ho.
      await tester.tap(find.byIcon(Icons.language_outlined));
      await tester.pump(const Duration(milliseconds: 600));
      expect(selected, 2, reason: design.name);
    }
  });
}
