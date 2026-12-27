// v3.13.0: iOS 26 Liquid Glass navigation (12va design, auto-adjust).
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

Widget _app(double width, {double shrink = 0, int index = 0}) {
  return MaterialApp(
    theme: buildKadakTheme(
      const ThemeStudioConfig(),
      platformBrightness: Brightness.dark,
    ),
    home: Scaffold(
      bottomNavigationBar: SizedBox(
        width: width,
        child: KadakBottomNav(
          currentIndex: index,
          designOverride: NavDesign.iosLiquidGlass,
          scrollShrink: shrink,
          onSelect: (_) {},
          onMenuToggle: () {},
          destinations: _dests,
        ),
      ),
    ),
  );
}

void main() {
  test('12 design, iosLiquidGlass persist naam se roundtrip', () {
    expect(NavDesign.values.length, 12);
    expect(NavDesign.values.last, NavDesign.iosLiquidGlass);
    final c = ThemeStudioConfig.fromJson({'navDesign': 'iosLiquidGlass'});
    expect(c.navDesign, NavDesign.iosLiquidGlass);
    expect(c.toJson()['navDesign'], 'iosLiquidGlass');
    // Default nahi badla — winter/frozen pasand waisi hi.
    expect(const ThemeStudioConfig().navDesign, NavDesign.liquidCapsule);
  });

  testWidgets('360/390/430px bina overflow, label auto-adjust', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    // 360: slot chhota -> label nahi.
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpWidget(_app(360));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
    expect(find.text('Apps'), findsNothing);
    // 430: slot bada -> chune tab ka label dikhe.
    tester.view.physicalSize = const Size(430, 800);
    await tester.pumpWidget(_app(430));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
    expect(find.text('Apps'), findsOneWidget);
    // 390 beech wala bhi theek chale.
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpWidget(_app(390, index: 2));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('scroll-shrink par bar sikudta hai, tap chalta hai', (
    tester,
  ) async {
    var selected = -1;
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 800);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildKadakTheme(
          const ThemeStudioConfig(),
          platformBrightness: Brightness.dark,
        ),
        home: Scaffold(
          bottomNavigationBar: SizedBox(
            width: 430,
            child: KadakBottomNav(
              currentIndex: 0,
              designOverride: NavDesign.iosLiquidGlass,
              scrollShrink: 1,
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
    // Shrink mein label gayab (icon-only auto-adjust).
    expect(find.text('Apps'), findsNothing);
    await tester.tap(find.byIcon(Icons.language_outlined));
    await tester.pump(const Duration(milliseconds: 700));
    expect(selected, 2);
  });
}
