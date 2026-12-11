// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/cleaner/models/cleaner_models.dart';
import 'package:kadakstore_oss/features/cleaner/providers/cleaner_provider.dart';
import 'package:kadakstore_oss/features/cleaner/screens/cleaner_action_screens.dart';
import 'package:kadakstore_oss/features/cleaner/screens/cleaner_dashboard_screen.dart';
import 'package:kadakstore_oss/features/cleaner/screens/cleaner_duplicates_screens.dart';
import 'package:kadakstore_oss/features/cleaner/screens/cleaner_junk_apk_screens.dart';
import 'package:kadakstore_oss/features/cleaner/screens/cleaner_large_analyzer_screens.dart';
import 'package:kadakstore_oss/features/cleaner/screens/cleaner_scan_screen.dart';
import 'package:kadakstore_oss/features/cleaner/widgets/cleaner_anime_mascot.dart';

CleanerScanResult _sampleScan() {
  const ov = StorageOverview(
    totalBytes: 128 * 1024 * 1024 * 1024,
    usedBytes: 80 * 1024 * 1024 * 1024,
    freeBytes: 48 * 1024 * 1024 * 1024,
    imagesBytes: 12 * 1024 * 1024 * 1024,
    imagesCount: 420,
    videosBytes: 24 * 1024 * 1024 * 1024,
    videosCount: 38,
    audioBytes: 2 * 1024 * 1024 * 1024,
    audioCount: 120,
    downloadsBytes: 4 * 1024 * 1024 * 1024,
    downloadsCount: 19,
    appTempBytes: 42 * 1024 * 1024,
    systemAndOtherBytes: 38 * 1024 * 1024 * 1024,
    sdkInt: 35,
  );
  const junk = CleanerFileItem(
    id: 'junk_1',
    uri: 'file:///cache/old.tmp',
    name: 'old_cache.tmp',
    sizeBytes: 15 * 1024 * 1024,
    modifiedMillis: 1765000000000,
    category: 'junk',
    source: 'app_file',
    tag: 'App Temp File',
  );
  const photoA = CleanerFileItem(
    id: 'media_img:1',
    uri: 'content://media/external/images/media/1',
    name: 'IMG_001.jpg',
    sizeBytes: 4 * 1024 * 1024,
    modifiedMillis: 1765000005000,
    category: 'image',
    width: 4000,
    height: 3000,
  );
  const photoB = CleanerFileItem(
    id: 'media_img:2',
    uri: 'content://media/external/images/media/2',
    name: 'IMG_001_copy.jpg',
    sizeBytes: 4 * 1024 * 1024,
    modifiedMillis: 1765000000000,
    category: 'image',
    width: 4000,
    height: 3000,
  );
  const bigVid = CleanerFileItem(
    id: 'media_vid:1',
    uri: 'content://media/external/video/media/1',
    name: '4K_trip.mp4',
    sizeBytes: 450 * 1024 * 1024,
    modifiedMillis: 1765000001000,
    category: 'video',
  );
  return CleanerScanResult(
    scannedAt: DateTime(2026, 12, 11),
    scannedTotalFiles: 602,
    storageOverview: ov,
    junkItems: const [junk],
    exactDuplicatePhotoGroups: const [
      DuplicateGroup(
        groupId: 'dup_1',
        kind: 'exact',
        category: 'image',
        hash: 'abcdef123456',
        reclaimableBytes: 4 * 1024 * 1024,
        items: [photoA, photoB],
      ),
    ],
    largeFiles: const [bigVid, photoA],
    topFolders: const [
      FolderUsageItem(name: 'Movies', sizeBytes: 24 * 1024 * 1024 * 1024),
      FolderUsageItem(name: 'Camera', sizeBytes: 12 * 1024 * 1024 * 1024),
    ],
  );
}

void main() {
  test('Cleaner models format bytes, compute reclaimable size, and filter large files', () {
    expect(formatCleanerBytes(0), '0 B');
    expect(formatCleanerBytes(512), '512 B');
    expect(formatCleanerBytes(15 * 1024 * 1024), '15.0 MB');
    expect(formatCleanerBytes(2 * 1024 * 1024 * 1024), '2.00 GB');

    final scan = _sampleScan();
    expect(scan.junkTotalBytes, 15 * 1024 * 1024);
    expect(scan.exactDupPhotoReclaimBytes, 4 * 1024 * 1024);
    expect(scan.totalReclaimableBytes, 19 * 1024 * 1024);

    final afterDelete = scan.withoutDeletedIds({'junk_1', 'media_img:2'});
    expect(afterDelete.junkItems, isEmpty);
    expect(afterDelete.exactDuplicatePhotoGroups, isEmpty);

    final videosOnly = sortLargeFilesList(
      scan.largeFiles,
      LargeFileSort.largestFirst,
      categoryFilter: 'videos',
    );
    expect(videosOnly.length, 1);
    expect(videosOnly.first.name, '4K_trip.mp4');
  });

  testWidgets('KadakCleanerMascot renders all 9 states and responds to tap', (tester) async {
    var tappedCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MascotState.values
                  .map(
                    (s) => KadakCleanerMascot(
                      state: s,
                      size: 80,
                      badgeText: s.name,
                      onTap: () => tappedCount++,
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(KadakCleanerMascot), findsNWidgets(MascotState.values.length));

    await tester.tap(find.byType(KadakCleanerMascot).first);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tappedCount, 1);
  });

  testWidgets('Phone Cleaner core screens render cleanly with real scan state', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(cleanerProvider.notifier).loadTestScanResult(_sampleScan());

    Widget wrapScreen(Widget child) => UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildKadakTheme(
              const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
              platformBrightness: Brightness.dark,
            ),
            home: Scaffold(body: child),
          ),
        );

    // 1. Cleaner Dashboard
    await tester.pumpWidget(wrapScreen(const CleanerDashboardScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Kira Phone Cleaner'), findsOneWidget);
    expect(find.text('48.0 GB Free'), findsOneWidget);

    // 2. Scan Results
    await tester.pumpWidget(wrapScreen(const CleanerResultsScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Scan Results'), findsOneWidget);

    // 3. Junk Screen
    await tester.pumpWidget(wrapScreen(const CleanerJunkScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('old_cache.tmp'), findsOneWidget);

    // 4. Duplicate Photos
    await tester.pumpWidget(wrapScreen(const CleanerDuplicatePhotosScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Duplicate & Similar Photos'), findsOneWidget);

    // 5. Large Files & Storage Analyzer
    await tester.pumpWidget(wrapScreen(const CleanerLargeFilesScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('4K_trip.mp4'), findsOneWidget);

    await tester.pumpWidget(wrapScreen(const CleanerAnalyzerScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Storage Analyzer'), findsOneWidget);

    // 6. Permissions & Complete & Progress & History
    await tester.pumpWidget(wrapScreen(const CleanerPermissionsScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Permissions & SAF Access'), findsOneWidget);

    await tester.pumpWidget(wrapScreen(const CleanerProgressScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Digital Cleanup Running...'), findsOneWidget);

    await tester.pumpWidget(wrapScreen(const CleanerCompleteScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Nothing Deleted'), findsOneWidget);

    await tester.pumpWidget(wrapScreen(const CleanerHistoryScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Scan & Cleaning History'), findsOneWidget);

    await tester.pumpWidget(
      wrapScreen(const CleanerToolkitScreen(toolType: CleanerToolkitType.apkFinder)),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('APK File Finder'), findsOneWidget);
  });
}
