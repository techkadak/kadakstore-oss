// ignore: deprecated_member_use
import 'dart:io';
import 'dart:ui' as ui;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/ui_themes/theme_components.dart';
import 'package:kadakstore_oss/core/widgets/app_icon_avatar.dart';
import 'package:kadakstore_oss/core/widgets/glass_surface.dart';
import 'package:kadakstore_oss/core/widgets/kadak_bottom_nav.dart';

/// v3.18.0 previews: 8 themes, 360px, theme ke natural mode mein,
/// asal bundled font (Sora/Inter) load karke — test-font blocks nahi.
void main() {
  testWidgets('capture 8 theme home previews 360px real font', (tester) async {
    await tester.runAsync(() async {
      final icons = FontLoader('MaterialIcons');
      icons.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      for (final family in ['Sora', 'Inter']) {
        final loader = FontLoader(family);
        for (final weight in [400, 600, 700, 800]) {
          try {
            loader.addFont(rootBundle.load('assets/fonts/$family-$weight.ttf'));
          } catch (_) {}
        }
        await loader.load();
      }
    });
    final out = Directory(
      '${Platform.environment['HOME']}/workspace/your_files/kadakstore-multitheme-v318',
    );
    out.createSync(recursive: true);
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const apps = [
      ('Obtainium', 'Apps seedha source se update'),
      ('NewPipe', 'Halka video player, bina ads'),
      ('AntennaPod', 'Podcast manager, open source'),
    ];
    const cats = [
      (Icons.sports_esports_outlined, 'Games'),
      (Icons.build_outlined, 'Tools'),
      (Icons.shield_outlined, 'Privacy'),
      (Icons.music_note_outlined, 'Music'),
    ];

    for (final theme in PremiumColorTheme.values) {
      final cfg = const ThemeStudioConfig().applyUiTheme(theme);
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
          home: KadakEffectsScope(
            config: cfg.effects,
            child: RepaintBoundary(
              key: key,
              child: Scaffold(
                bottomNavigationBar: KadakBottomNav(
                  currentIndex: 0,
                  onSelect: (_) {},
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
                    ),
                  ],
                ),
                body: UiThemeBackground(
                  child: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      children: [
                        UiThemePageHeader(
                          title: theme == PremiumColorTheme.cupertinoStore
                              ? 'KadakStore'
                              : theme.label,
                          subtitle: theme.description,
                        ),
                        const SizedBox(height: 14),
                        const UiSearchBar(hint: 'Search apps, tools…'),
                        const SizedBox(height: 14),
                        const UiThemeHomeStrip(
                          totalApps: 377,
                          updatesCount: 2,
                          categoriesCount: 18,
                        ),
                        const SizedBox(height: 16),
                        const UiSectionHeader(
                          title: 'Trending Apps',
                          subtitle: 'Aaj ke sabse zyada download',
                        ),
                        const SizedBox(height: 10),
                        for (final (name, tag) in apps) ...[
                          KadakSurface(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                AppIconAvatar(
                                  imageUrl: null,
                                  name: name,
                                  size: 54,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        tag,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ],
                                  ),
                                ),
                                UiInstallButton(
                                  label: 'Install',
                                  onPressed: () {},
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        const UiSectionHeader(title: 'Categories'),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (final (icon, label) in cats)
                              Column(
                                children: [
                                  UiThemeIcon(
                                    icon: icon,
                                    active: label == 'Games',
                                    size: 26,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    label,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull, reason: '$theme');
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '${out.path}/360-${theme.name}.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    }
  });
}
