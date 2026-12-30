// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/logic/app_catalog_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/features/discover/reel_section.dart';

StoreApp _app(String id, String name) => StoreApp(
  id: id,
  githubOwner: '',
  githubRepo: '',
  fullName: '',
  name: name,
  tagline: '$name ka fayda',
  description: '',
  category: 'tools',
  developerName: '',
  developerUrl: '',
  repoUrl: '',
);

void main() {
  test('parseReels: sahi entry aati hai, aadhi entry skip hoti hai', () {
    final reels = parseReels([
      {
        'title': '10 apps',
        'date': '2026-12-30',
        'url': 'https://www.instagram.com/reel/ABC/',
        'cover': '',
        'apps': ['chromium', 'oneos'],
      },
      {
        'title': 'bina url',
        'apps': ['x'],
      },
      {'url': 'https://www.instagram.com/reel/DEF/', 'apps': <String>[]},
      'garbage',
    ]);
    expect(reels.length, 1);
    expect(reels.first.appSlugs, ['chromium', 'oneos']);
    expect(reels.first.coverUrl, isNull);
    expect(parseReels(null), isEmpty);
    expect(parseReels('nope'), isEmpty);
  });

  testWidgets('Reel section: 9:16 reel + Reel Apps button, pop-up khulta hai', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final apps = [_app('chromium', 'Chromium'), _app('oneos', 'OneOS')];
    StoreApp? downloaded;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ReelSection(
              reels: const [
                CatalogReel(
                  title: 'Phone mein DOOSRA phone?! 10 FREE apps',
                  date: '2026-12-30',
                  url: 'https://www.instagram.com/reel/ABC/',
                  appSlugs: ['chromium', 'oneos'],
                ),
              ],
              allApps: apps,
              installedIds: const {},
              onAppTap: (_) {},
              onDownloadTap: (app) => downloaded = app,
            ),
          ),
        ),
      ),
    );
    expect(find.text('🎬 Aaj ki Reel'), findsOneWidget);
    expect(find.text('Reel Apps'), findsOneWidget);
    // Reel card 9:16 hai.
    final aspect = tester.widget<AspectRatio>(find.byType(AspectRatio));
    expect(aspect.aspectRatio, closeTo(9 / 16, 0.001));

    await tester.tap(find.text('Reel Apps'));
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('1. Chromium'), findsOneWidget);
    expect(find.text('2. OneOS'), findsOneWidget);
    expect(find.text('Download'), findsNWidgets(2));

    await tester.tap(find.text('Download').first);
    await tester.pump(const Duration(milliseconds: 700));
    expect(downloaded?.id, 'chromium');
  });
}
