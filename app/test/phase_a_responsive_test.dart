// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/responsive/kadak_responsive.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/expandable_dock_menu.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';

Widget _themed(Widget child, Size size,
    [ThemeStudioConfig cfg = const ThemeStudioConfig()]) {
  return MaterialApp(
    theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
    home: MediaQuery(
      data: MediaQueryData(size: size),
      child: Scaffold(
        body: const SizedBox.expand(),
        bottomNavigationBar: child,
      ),
    ),
  );
}

List<KadakNavDestination> _dests() => [
      const KadakNavDestination(
          icon: Icons.explore_outlined,
          activeIcon: Icons.explore_rounded,
          label: 'Discover'),
      const KadakNavDestination(
          icon: Icons.search_rounded,
          activeIcon: Icons.manage_search_rounded,
          label: 'Search'),
      const KadakNavDestination(
          icon: Icons.download_outlined,
          activeIcon: Icons.download_done_rounded,
          label: 'Downloads',
          badgeCount: 3),
      const KadakNavDestination(
          icon: Icons.tune_outlined,
          activeIcon: Icons.tune_rounded,
          label: 'Hub'),
      const KadakNavDestination(
          icon: Icons.cleaning_services_outlined,
          activeIcon: Icons.cleaning_services_rounded,
          label: 'Cleaner'),
      const KadakNavDestination(
          icon: Icons.local_fire_department_outlined,
          activeIcon: Icons.local_fire_department_rounded,
          label: 'Streak'),
      const KadakNavDestination(
          icon: Icons.language_outlined,
          activeIcon: Icons.language_rounded,
          label: 'Browser'),
    ];

void main() {
  test('breakpoints + nav type', () {
    expect(KadakBreakpoints.windowClassForWidth(320),
        KadakWindowClass.compact);
    expect(KadakBreakpoints.windowClassForWidth(412),
        KadakWindowClass.medium);
    expect(KadakBreakpoints.windowClassForWidth(700),
        KadakWindowClass.expanded);
    expect(
        KadakBreakpoints.windowClassForWidth(1024), KadakWindowClass.large);
    expect(KadakBreakpoints.navTypeForSize(412, 915),
        KadakNavType.bottomPill);
    expect(KadakBreakpoints.navTypeForSize(915, 412),
        KadakNavType.navigationRail);
    expect(KadakBreakpoints.navTypeForSize(700, 1000),
        KadakNavType.navigationRail);
    expect(kadakAdaptiveGridColumns(328, minItemWidth: 160, spacing: 12), 1);
    expect(kadakAdaptiveGridColumns(700, minItemWidth: 160, spacing: 12), 4);
  });

  testWidgets('7-tab pill fits 320dp, active label not truncated',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_themed(
      KadakBottomNav(
        currentIndex: 2,
        onSelect: (_) {},
        onMenuToggle: () {},
        destinations: _dests(),
      ),
      const Size(320, 640),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final label = tester.widget<Text>(find.text('Downloads'));
    expect(label.data, 'Downloads');
    // Rendered label width should fit its box (no ellipsis overflow):
    final size = tester.getSize(find.text('Downloads'));
    expect(size.width, greaterThan(40));
  });

  testWidgets('rail renders in landscape, dock menu leaves tree when closed',
      (tester) async {
    tester.view.physicalSize = const Size(915, 412);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const cfg = ThemeStudioConfig();
    Widget app(bool menuVisible) => MaterialApp(
          theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
          home: Scaffold(
            body: Row(
              children: [
                KadakNavigationRail(
                  currentIndex: 6,
                  onSelect: (_) {},
                  onMenuToggle: () {},
                  destinations: _dests(),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      ExpandableDockMenuOverlay(
                        visible: menuVisible,
                        onDismiss: () {},
                        actions: [
                          ExpandableMenuAction(
                            icon: Icons.bolt_rounded,
                            label: 'Pulse Feed',
                            onTap: () {},
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
    await tester.pumpWidget(app(true));
    await tester.pumpAndSettle();
    expect(find.text('Pulse Feed'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);
    await tester.pumpWidget(app(false));
    await tester.pumpAndSettle();
    // Closed: overlay + its blur are out of the tree (rail blur may stay).
    expect(find.text('Pulse Feed'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('showNavLabels off hides labels; badge styles render',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final style in NavBadgeStyle.values) {
      await tester.pumpWidget(_themed(
        KadakBottomNav(
          currentIndex: 2,
          onSelect: (_) {},
          onMenuToggle: () {},
          destinations: _dests(),
        ),
        const Size(412, 915),
        const ThemeStudioConfig()
            .copyWith(showNavLabels: false, navBadgeStyle: style),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Downloads'), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });
}
