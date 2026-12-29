// ignore: deprecated_member_use
import 'dart:io';
import 'dart:ui' as ui;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/ui_themes/theme_components.dart';
import 'package:kadakstore_oss/core/widgets/glass_surface.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';

void main() {
  testWidgets('capture theme and nav previews', (tester) async {
    final out = Directory(
      '${Platform.environment['HOME']}/workspace/your_files/kadakstore-multitheme',
    );
    out.createSync(recursive: true);
    for (final width in [360.0, 430.0]) {
      for (final theme in PremiumColorTheme.values) {
        tester.view.physicalSize = Size(width, 760);
        tester.view.devicePixelRatio = 1;
        final key = GlobalKey();
        final cfg = ThemeStudioConfig(premiumColorTheme: theme);
        await tester.pumpWidget(
          MaterialApp(
            theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
            home: RepaintBoundary(
              key: key,
              child: Scaffold(
                bottomNavigationBar: KadakBottomNav(
                  currentIndex: 0,
                  onSelect: (_) {},
                  destinations: const [
                    KadakNavDestination(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Apps'),
                    KadakNavDestination(icon: Icons.grid_view_outlined, activeIcon: Icons.grid_view_rounded, label: 'Categories'),
                    KadakNavDestination(icon: Icons.language_outlined, activeIcon: Icons.language_rounded, label: 'Browser'),
                    KadakNavDestination(icon: Icons.cleaning_services_outlined, activeIcon: Icons.cleaning_services_rounded, label: 'Cleaner'),
                    KadakNavDestination(icon: Icons.more_horiz_rounded, activeIcon: Icons.more_horiz_rounded, label: 'More'),
                  ],
                ),
                body: SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      UiThemePageHeader(title: theme.label, subtitle: theme.description),
                      const SizedBox(height: 14),
                      const UiSearchBar(hint: 'Search apps, tools…'),
                      const SizedBox(height: 14),
                      const UiThemeHomeStrip(totalApps: 377, updatesCount: 2, categoriesCount: 18),
                      const SizedBox(height: 14),
                      KadakSurface(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(width: 58, height: 58, decoration: BoxDecoration(color: theme.gradientColors.first, borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.apps_rounded, color: Colors.white, size: 30)),
                            const SizedBox(width: 14),
                            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Open Source App', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)), Text('Real catalog app preview')])) ,
                            UiInstallButton(label: 'Install', onPressed: () {}),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      const UiSectionHeader(title: 'Trending Apps', subtitle: 'Theme layout preview'),
                      const SizedBox(height: 10),
                      const Wrap(spacing: 8, children: [UiCategoryChip(label: 'Tools', selected: true), UiCategoryChip(label: 'Games'), UiCategoryChip(label: 'Privacy')]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 450));
        expect(tester.takeException(), isNull, reason: '$theme $width');
        await tester.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          File(
            '${out.path}/${width.toInt()}-${theme.name}.png',
          ).writeAsBytesSync(bytes!.buffer.asUint8List());
        });
      }
    }
    addTearDown(tester.view.reset);
  });
}
