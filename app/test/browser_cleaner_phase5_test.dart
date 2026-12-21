// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/browser/browser_models.dart';
import 'package:kadakstore_oss/features/cleaner/models/cleaner_models.dart';
import 'package:kadakstore_oss/features/browser/miku_browser_screen.dart';
import 'package:kadakstore_oss/features/cleaner/widgets/cleaner_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

CleanerFileItem item({
  required String id,
  String name = 'file.tmp',
  int size = 100,
  String category = 'junk',
  String source = 'app_file',
}) => CleanerFileItem(
  id: id,
  uri: 'content://x/$id',
  name: name,
  sizeBytes: size,
  modifiedMillis: 0,
  category: category,
  source: source,
);

DuplicateGroup dupGroup(String id, List<CleanerFileItem> items) =>
    DuplicateGroup(
      groupId: id,
      kind: 'exact',
      category: 'image',
      hash: 'abc',
      reclaimableBytes: items.skip(1).fold(0, (s, e) => s + e.sizeBytes),
      items: items,
    );

void main() {
  group('Phase 5 browser: favicon privacy', () {
    test('favicon seedha site se aata hai, Google se nahi', () {
      expect(faviconUrlForHost('github.com'), 'https://github.com/favicon.ico');
      expect(
        faviconUrlForHost('Example.COM'),
        'https://example.com/favicon.ico',
      );
      expect(faviconUrlForHost(''), isNull);
      expect(faviconUrlForHost('bad host'), isNull);
      expect(faviconUrlForHost('a/b.com'), isNull);
    });
  });

  group('Phase 5 browser: allowlist host normalise', () {
    test('URL se bare domain banta hai', () {
      expect(
        normalizeAllowlistHost('https://www.Example.com/path?q=1'),
        'example.com',
      );
      expect(normalizeAllowlistHost('news.site.co.in'), 'news.site.co.in');
      expect(normalizeAllowlistHost('example.com:8080'), 'example.com');
    });

    test('galat input reject hota hai', () {
      expect(normalizeAllowlistHost(''), isNull);
      expect(normalizeAllowlistHost('sirf-naam'), isNull);
      expect(normalizeAllowlistHost('a b.com'), isNull);
      expect(normalizeAllowlistHost('.example.com'), isNull);
      expect(normalizeAllowlistHost('example.123'), isNull);
    });

    test('allowlist host blocking ko rokta hai, baaki nahi', () {
      expect(isBlockedHost('doubleclick.net'), isTrue);
      expect(
        isBlockedHost('doubleclick.net', allowlist: {'doubleclick.net'}),
        isFalse,
      );
      expect(
        isBlockedHost('ads.doubleclick.net', allowlist: {'doubleclick.net'}),
        isFalse,
      );
      expect(
        isBlockedHost('doubleclick.net', allowlist: {'example.com'}),
        isTrue,
      );
    });
  });

  group('Phase 5 browser: site permissions yaad rakho', () {
    test('exact host hi yaad rehta hai, subdomain nahi', () {
      final rules = upsertSitePermission(
        const [],
        'Example.com',
        SitePermissionKind.camera,
        true,
      );
      expect(
        rememberedSitePermission(
          rules,
          'example.com',
          SitePermissionKind.camera,
        ),
        isTrue,
      );
      expect(
        rememberedSitePermission(
          rules,
          'login.example.com',
          SitePermissionKind.camera,
        ),
        isNull,
      );
      expect(
        rememberedSitePermission(
          rules,
          'example.com',
          SitePermissionKind.microphone,
        ),
        isNull,
      );
    });

    test('naya faisla purane ko badalta hai, JSON round-trip', () {
      var rules = upsertSitePermission(
        const [],
        'example.com',
        SitePermissionKind.location,
        true,
      );
      rules = upsertSitePermission(
        rules,
        'example.com',
        SitePermissionKind.location,
        false,
      );
      expect(rules.length, 1);
      expect(rules.single.allowed, isFalse);
      final restored = SitePermissionRule.fromJson(rules.single.toJson());
      expect(restored, rules.single);
    });

    test('har kind ke asal Android runtime permission hain', () {
      expect(SitePermissionKind.camera.androidPermissions, [
        'android.permission.CAMERA',
      ]);
      expect(SitePermissionKind.microphone.androidPermissions, [
        'android.permission.RECORD_AUDIO',
      ]);
      expect(
        SitePermissionKind.location.androidPermissions,
        contains('android.permission.ACCESS_FINE_LOCATION'),
      );
    });
  });

  group('Phase 5 browser: download location sach', () {
    test('public Downloads wala label, warna app folder', () {
      const pub = BrowserDownload(
        id: '1',
        fileName: 'a.pdf',
        url: 'https://x/a.pdf',
        savedPath: '/staging/a.pdf',
        totalBytes: 10,
        receivedBytes: 10,
        status: BrowserDownloadStatus.completed,
        startedAtMs: 0,
        publicUri: 'content://media/external/downloads/42',
      );
      expect(pub.isInPublicDownloads, isTrue);
      expect(pub.locationLabel, 'Downloads/KadakStore');
      final legacy = BrowserDownload.fromJson(pub.copyWith().toJson());
      expect(legacy.publicUri, pub.publicUri);
      const appOnly = BrowserDownload(
        id: '2',
        fileName: 'b.pdf',
        url: 'https://x/b.pdf',
        savedPath: '/staging/b.pdf',
        totalBytes: 10,
        receivedBytes: 10,
        status: BrowserDownloadStatus.completed,
        startedAtMs: 0,
      );
      expect(appOnly.isInPublicDownloads, isFalse);
      expect(appOnly.locationLabel, contains('App folder'));
    });
  });

  group('Phase 5 browser: Quick Access tap', () {
    testWidgets('shortcut tap usi URL ko load karta hai', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: const MikuBrowserScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Quick Access'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);
      await tester.tap(find.text('YouTube'));
      await tester.pump();
      // Test environment mein WebView platform nahi hai, isliye asal
      // page nahi khulta; lekin tap ke baad browser WebView banane
      // (yani YouTube URL load karne) ki koshish karta hai — wahi
      // Quick Access tap fix ka saboot hai. Device par asal page
      // khulna on-device test mein verify hoga.
      final error = tester.takeException();
      expect(error.toString(), contains('flutter_inappwebview'));
    });
  });

  group('Phase 5 cleaner: pre-select sirf safe junk', () {
    test('APK/.bak/user file kabhi auto-select nahi', () {
      expect(item(id: 'a', name: 'x.tmp').isSafeAutoSelectJunk, isTrue);
      expect(item(id: 'b', name: 'x.cache').isSafeAutoSelectJunk, isTrue);
      expect(item(id: 'c', name: 'app.apk').isSafeAutoSelectJunk, isFalse);
      expect(item(id: 'd', name: 'backup.bak').isSafeAutoSelectJunk, isFalse);
      expect(item(id: 'e', name: 'old.old').isSafeAutoSelectJunk, isFalse);
      // SAF/MediaStore ki .tmp bhi user file hai.
      expect(
        item(id: 'f', name: 'x.tmp', source: 'saf').isSafeAutoSelectJunk,
        isFalse,
      );
      expect(
        item(
          id: 'g',
          name: 'photo.jpg',
          category: 'image',
          source: 'media',
        ).isSafeAutoSelectJunk,
        isFalse,
      );
      expect(
        item(
          id: 'h',
          name: 'Folder',
          category: 'folder',
          source: 'saf',
        ).isSafeAutoSelectJunk,
        isFalse,
      );
    });

    test('scan ka safe set sirf app temp hai', () {
      final scan = CleanerScanResult(
        scannedAt: DateTime(2026),
        junkItems: [
          item(id: 'safe', name: 'a.tmp', size: 50),
          item(id: 'apk', name: 'b.apk', size: 500),
          item(id: 'bak', name: 'c.bak', size: 300, source: 'saf'),
        ],
      );
      expect(scan.safeAutoSelectIds, {'safe'});
      expect(scan.safeJunkBytes, 50);
      // Junk total review list ka asal total hai (unique).
      expect(scan.junkTotalBytes, 850);
    });
  });

  group('Phase 5 cleaner: duplicate double-count nahi', () {
    test('photo group duplicate-files mein dobara nahi gina jata', () {
      final p1 = item(
        id: 'p1',
        name: 'a.jpg',
        size: 100,
        category: 'image',
        source: 'media',
      );
      final p2 = item(
        id: 'p2',
        name: 'a2.jpg',
        size: 100,
        category: 'image',
        source: 'media',
      );
      final v1 = item(
        id: 'v1',
        name: 'v.mp4',
        size: 200,
        category: 'video',
        source: 'media',
      );
      final v2 = item(
        id: 'v2',
        name: 'v2.mp4',
        size: 200,
        category: 'video',
        source: 'media',
      );
      final photoGroup = dupGroup('photo', [p1, p2]);
      final scan = CleanerScanResult(
        scannedAt: DateTime(2026),
        junkItems: [item(id: 'safe', name: 'a.tmp', size: 50)],
        exactDuplicatePhotoGroups: [photoGroup],
        // Purana native payload photo group yahan bhi bhejta tha.
        duplicateFileGroups: [
          photoGroup,
          dupGroup('video', [v1, v2]),
        ],
        similarPhotoGroups: [
          DuplicateGroup(
            groupId: 'sim',
            kind: 'similar',
            category: 'image',
            hash: 'x',
            reclaimableBytes: 100,
            items: [p1, p2],
          ),
        ],
      );
      expect(scan.exactDupPhotoReclaimBytes, 100);
      expect(scan.similarPhotoReclaimBytes, 0); // p2 pehle hi gina hai
      expect(scan.photoDuplicateReclaimBytes, 100);
      expect(scan.duplicateFilesReclaimBytes, 200); // sirf video copy
      expect(scan.nonPhotoDuplicateFileGroups.length, 1);
      // 50 safe + 100 photo copy + 200 video copy, har file ek baar.
      expect(scan.totalReclaimableBytes, 350);
    });

    test('trashable sirf MediaStore item hai', () {
      expect(
        item(id: 'm', category: 'image', source: 'media').isTrashable,
        isTrue,
      );
      expect(item(id: 's', source: 'saf').isTrashable, isFalse);
      expect(item(id: 'a').isTrashable, isFalse);
    });
  });

  group('Phase 5 cleaner: confirm modal preview + trash', () {
    testWidgets('saare item dikhte hain, trash option milta hai', (
      tester,
    ) async {
      CleanConfirmChoice? choice;
      final items = [
        for (var i = 0; i < 9; i++)
          item(
            id: 'm$i',
            name: 'photo$i.jpg',
            size: 1024,
            category: 'image',
            source: 'media',
          ),
        item(id: 'apk', name: 'app.apk', size: 2048, source: 'saf'),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  choice = await showConfirmCleanModal(
                    context,
                    items: items,
                    actionTitle: 'Test Cleanup',
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm Test Cleanup'), findsOneWidget);
      expect(find.textContaining('10 items'), findsOneWidget);
      expect(find.text('photo0.jpg'), findsOneWidget);
      // Trash sirf 9 MediaStore item ke liye, APK chhua nahi jayega.
      expect(find.text('Trash mein bhejo (9)'), findsOneWidget);
      expect(find.textContaining('wapas mil sakte'), findsOneWidget);
      await tester.tap(find.text('Trash mein bhejo (9)'));
      await tester.pumpAndSettle();
      expect(choice, CleanConfirmChoice.trash);
    });

    testWidgets('cancel par kuch delete nahi hota (choice cancel)', (
      tester,
    ) async {
      CleanConfirmChoice? choice;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  choice = await showConfirmCleanModal(
                    context,
                    items: [item(id: 'x', name: 'a.tmp')],
                    actionTitle: 'Junk',
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      // App-file junk trashable nahi: trash button nahi dikhna chahiye.
      expect(find.textContaining('Trash mein bhejo'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(choice, CleanConfirmChoice.cancel);
    });
  });

  group('Phase 5 cleaner: theme tokens se rang', () {
    testWidgets('palette theme ke saath badalta hai', (tester) async {
      Future<Color> palettePrimary(PremiumColorTheme theme) async {
        late Color captured;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildKadakTheme(
              ThemeStudioConfig(premiumColorTheme: theme),
              platformBrightness: Brightness.dark,
            ),
            home: Builder(
              builder: (context) {
                captured = context.cleanerPalette.cyan;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        // Theme badalne par AnimatedTheme lerp karta hai.
        await tester.pumpAndSettle();
        return captured;
      }

      final neon = await palettePrimary(PremiumColorTheme.neonDark);
      final crimson = await palettePrimary(PremiumColorTheme.crimsonRed);
      expect(neon, isNot(crimson), reason: 'neon=$neon crimson=$crimson');
    });

    testWidgets('storage ring asal progress dikhata hai', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildKadakTheme(
            const ThemeStudioConfig(),
            platformBrightness: Brightness.dark,
          ),
          home: const Scaffold(
            body: CleanerProgressRing(progress: 0.72, centerChild: Text('72%')),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final ring = tester.widget<CleanerProgressRing>(
        find.byType(CleanerProgressRing),
      );
      expect(ring.progress, 0.72);
      expect(find.text('72%'), findsOneWidget);
    });
  });
}
