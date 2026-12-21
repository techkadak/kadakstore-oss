// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kadakstore_oss/core/logic/download_logic.dart';
import 'package:kadakstore_oss/core/network/app_catalog_service.dart';
import 'package:kadakstore_oss/core/network/backend_api_service.dart';
import 'package:kadakstore_oss/core/network/github_api_service.dart';
import 'package:kadakstore_oss/core/platform/android_platform_service.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/storage/local_database.dart';
import 'package:kadakstore_oss/features/downloads/downloads_screen.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/storage/settings_controller.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/core/widgets/download_state_visual.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phase 3 (2026-12-21): background download + My Downloads +
/// dead-switch fix ke niyam. Count/search/sort/filter/wifi/retry/
/// "Baad Mein" — sab asal list par, nakli number kahin nahi.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  DownloadTaskItem task(
    String id,
    String appId,
    String name,
    DownloadStatus status, {
    int total = 1000,
    int downloaded = 0,
    DateTime? updatedAt,
  }) => DownloadTaskItem(
    id: id,
    appId: appId,
    appName: name,
    version: '1.0.0',
    downloadUrl: 'https://example.com/$id.apk',
    fileName: '$id.apk',
    totalBytes: total,
    downloadedBytes: downloaded,
    status: status,
    updatedAt: updatedAt ?? DateTime(2026, 12, 21),
  );

  StoreApp app(
    String id,
    String name, {
    String? packageName,
    String? latestVersion,
    bool downloadAvailable = true,
    int apkSizeBytes = 0,
  }) => StoreApp(
    id: id,
    githubOwner: 'owner',
    githubRepo: id,
    fullName: 'owner/$id',
    packageName: packageName,
    name: name,
    tagline: '',
    description: '',
    category: 'Tools',
    developerName: 'Dev',
    developerUrl: '',
    repoUrl: 'https://github.com/owner/$id',
    latestVersion: latestVersion,
    downloadAvailable: downloadAvailable,
    apkSizeBytes: apkSizeBytes,
  );

  group('My Downloads tab count asal list se', () {
    final tasks = [
      task('t1', 'alpha', 'Alpha', DownloadStatus.downloading),
      task('t2', 'beta', 'Beta', DownloadStatus.completed),
      task('t3', 'gamma', 'Gamma', DownloadStatus.failed),
      task('t4', 'delta', 'Delta', DownloadStatus.installing),
      task('t5', 'epsilon', 'Epsilon', DownloadStatus.paused),
    ];
    final installed = installedCatalogApps(
      [
        app('beta', 'Beta', packageName: 'com.beta', latestVersion: '2.0.0'),
        app('zeta', 'Zeta', packageName: 'com.zeta', latestVersion: '1.0.0'),
        app('eta', 'Eta', packageName: 'com.eta', latestVersion: '3.0.0'),
      ],
      {
        'com.beta': const InstalledPackageInfo(
          packageName: 'com.beta',
          versionName: '1.0.0',
          versionCode: 1,
        ),
        'com.zeta': const InstalledPackageInfo(
          packageName: 'com.zeta',
          versionName: '1.0.0',
          versionCode: 1,
        ),
      },
    );

    test('installed/updates sirf asal package + bade version par', () {
      expect(installed.length, 2);
      expect(installed.where((e) => e.hasUpdate).length, 1);
      expect(installed.firstWhere((e) => e.hasUpdate).app.id, 'beta');
    });

    test('guide-only app ko update ka jhootha vaada nahi', () {
      final guideOnly = installedCatalogApps(
        [
          app(
            'guide',
            'Guide',
            packageName: 'com.guide',
            latestVersion: '9.0.0',
            downloadAvailable: false,
          ),
        ],
        {
          'com.guide': const InstalledPackageInfo(
            packageName: 'com.guide',
            versionName: '1.0.0',
            versionCode: 1,
          ),
        },
      );
      expect(guideOnly.single.hasUpdate, isFalse);
    });

    test('counts: All mein dohra app nahi gina jata', () {
      final counts = downloadsTabCounts(tasks: tasks, installed: installed);
      // 5 task + 1 installed jiska task nahi (zeta); beta dohra nahi.
      expect(counts[DownloadsTab.all], 6);
      expect(counts[DownloadsTab.downloaded], 1);
      // downloading + installing + paused = chal raha pipeline.
      expect(counts[DownloadsTab.installing], 3);
      expect(counts[DownloadsTab.updates], 1);
      expect(counts[DownloadsTab.installed], 2);
    });
  });

  group('Search / sort / filter', () {
    final tasks = [
      task(
        't1',
        'alpha',
        'Alpha Player',
        DownloadStatus.completed,
        total: 500,
        updatedAt: DateTime(2026, 12, 20),
      ),
      task(
        't2',
        'beta',
        'Beta Notes',
        DownloadStatus.failed,
        total: 9000,
        updatedAt: DateTime(2026, 12, 21),
      ),
      task(
        't3',
        'gamma',
        'Gamma Player',
        DownloadStatus.paused,
        total: 2000,
        updatedAt: DateTime(2026, 12, 19),
      ),
    ];

    test('search naam se', () {
      final result = visibleDownloadTasks(tasks, query: 'player');
      expect(result.map((t) => t.appId), containsAll(['alpha', 'gamma']));
      expect(result.length, 2);
    });

    test('filter status se', () {
      expect(
        visibleDownloadTasks(
          tasks,
          filter: DownloadsFilter.failed,
        ).single.appId,
        'beta',
      );
      expect(
        visibleDownloadTasks(
          tasks,
          filter: DownloadsFilter.active,
        ).single.appId,
        'gamma',
      );
    });

    test('sort recent / naam / size', () {
      expect(visibleDownloadTasks(tasks).first.appId, 'beta');
      expect(
        visibleDownloadTasks(tasks, sort: DownloadsSort.nameAz).first.appId,
        'alpha',
      );
      expect(
        visibleDownloadTasks(tasks, sort: DownloadsSort.sizeDesc).first.appId,
        'beta',
      );
    });
  });

  group('Wi-Fi only + auto-retry faisle', () {
    test('wifi-only ON: cellular/none par intezaar, wifi par nahi', () {
      expect(
        shouldWaitForWifi(wifiOnly: true, network: KadakNetworkType.cellular),
        isTrue,
      );
      expect(
        shouldWaitForWifi(wifiOnly: true, network: KadakNetworkType.none),
        isTrue,
      );
      expect(
        shouldWaitForWifi(wifiOnly: true, network: KadakNetworkType.wifi),
        isFalse,
      );
      expect(
        shouldWaitForWifi(wifiOnly: true, network: KadakNetworkType.ethernet),
        isFalse,
      );
      // Unknown par galat rok nahi — koshish hogi, asal error dikhega.
      expect(
        shouldWaitForWifi(wifiOnly: true, network: KadakNetworkType.unknown),
        isFalse,
      );
      expect(
        shouldWaitForWifi(wifiOnly: false, network: KadakNetworkType.cellular),
        isFalse,
      );
    });

    test('auto-retry sirf retryable galti par, zyada se zyada 2 baar', () {
      expect(shouldAutoRetryDownload(retryable: true, retriesSoFar: 0), isTrue);
      expect(shouldAutoRetryDownload(retryable: true, retriesSoFar: 1), isTrue);
      expect(
        shouldAutoRetryDownload(retryable: true, retriesSoFar: 2),
        isFalse,
      );
      expect(
        shouldAutoRetryDownload(retryable: false, retriesSoFar: 0),
        isFalse,
      );
      expect(autoRetryDelay(0), const Duration(seconds: 5));
      expect(autoRetryDelay(1), const Duration(seconds: 15));
    });
  });

  group('"Baad Mein" persist niyam', () {
    final now = DateTime(2026, 12, 21, 22);
    test('wahi version 24 ghante chhupta hai, naya version dikhta hai', () {
      expect(
        isDismissedUpdateStillHidden(
          dismissedTag: 'v2.9.0',
          dismissedAtMs: now
              .subtract(const Duration(hours: 2))
              .millisecondsSinceEpoch,
          candidateTag: 'v2.9.0',
          isMandatory: false,
          now: now,
        ),
        isTrue,
      );
      expect(
        isDismissedUpdateStillHidden(
          dismissedTag: 'v2.9.0',
          dismissedAtMs: now
              .subtract(const Duration(hours: 2))
              .millisecondsSinceEpoch,
          candidateTag: 'v3.0.0',
          isMandatory: false,
          now: now,
        ),
        isFalse,
      );
      expect(
        isDismissedUpdateStillHidden(
          dismissedTag: 'v2.9.0',
          dismissedAtMs: now
              .subtract(const Duration(hours: 25))
              .millisecondsSinceEpoch,
          candidateTag: 'v2.9.0',
          isMandatory: false,
          now: now,
        ),
        isFalse,
      );
    });

    test('mandatory update kabhi nahi chhupta', () {
      expect(
        isDismissedUpdateStillHidden(
          dismissedTag: 'v2.9.0',
          dismissedAtMs: now.millisecondsSinceEpoch,
          candidateTag: 'v2.9.0',
          isMandatory: true,
          now: now,
        ),
        isFalse,
      );
    });

    test('dismissed tag settings mein persist hota hai', () async {
      SharedPreferences.setMockInitialValues({});
      // flutter_secure_storage channel mock (PAT padhne ke liye).
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async => null,
          );
      final controller = SettingsController();
      await controller.init();
      await controller.updateSettings(
        dismissedSelfUpdateTag: () => 'v2.9.0',
        dismissedSelfUpdateAtMs: 123456789,
        autoCheckSelfUpdates: false,
        wifiOnlyDownloads: true,
      );
      final reloaded = SettingsController();
      await reloaded.init();
      expect(reloaded.state.dismissedSelfUpdateTag, 'v2.9.0');
      expect(reloaded.state.dismissedSelfUpdateAtMs, 123456789);
      expect(reloaded.state.autoCheckSelfUpdates, isFalse);
      expect(reloaded.state.wifiOnlyDownloads, isTrue);
    });
  });

  group('Storage + notification id', () {
    test('storage percent asal number se, total 0 par null', () {
      expect(
        storageUsedFraction(totalBytes: 100, freeBytes: 25),
        closeTo(0.75, 0.001),
      );
      expect(storageUsedFraction(totalBytes: 0, freeBytes: 0), isNull);
    });

    test('java hashCode native service se mel khata hai', () {
      // Java ke pakke mulya: "hello".hashCode() = 99162322, "a" = 97.
      expect(javaStringHashCode('hello'), 99162322);
      expect(javaStringHashCode('a'), 97);
      expect(javaStringHashCode(''), 0);
      final id = downloadNotificationId('alpha_123456');
      expect(id, inInclusiveRange(1000, 90999));
      expect(downloadNotificationId('alpha_123456'), id);
    });
  });

  group('Download state visual', () {
    Widget wrap(Widget child) {
      const cfg = ThemeStudioConfig();
      return MaterialApp(
        theme: buildKadakTheme(cfg, platformBrightness: Brightness.dark),
        home: Scaffold(body: Center(child: child)),
      );
    }

    testWidgets('downloading mein asal percent dikhta hai', (tester) async {
      await tester.pumpWidget(
        wrap(
          const KadakDownloadStateVisual(
            status: DownloadStatus.downloading,
            progress: 0.42,
          ),
        ),
      );
      expect(find.text('42%'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('preparing mein percent nahi, ghadi/waiting icon hai', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const KadakDownloadStateVisual(
            status: DownloadStatus.queued,
            waitingForWifi: true,
          ),
        ),
      );
      expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      await tester.pump(const Duration(milliseconds: 300));
    });

    testWidgets('completed par tick visual, paused par pause icon', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          const KadakDownloadStateVisual(
            status: DownloadStatus.completed,
            progress: 1,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byType(CustomPaint), findsWidgets);

      await tester.pumpWidget(
        wrap(
          const KadakDownloadStateVisual(
            status: DownloadStatus.paused,
            progress: 0.5,
          ),
        ),
      );
      expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    });
  });
  group('My Downloads screen', () {
    testWidgets('5 tab asal count ke saath, tab badalne par sahi list', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final tasks = [
        task(
          't1',
          'alpha',
          'Alpha Player',
          DownloadStatus.downloading,
          total: 10000,
          downloaded: 4200,
        ),
        task('t2', 'beta', 'Beta Notes', DownloadStatus.completed),
      ];
      final catalogApps = [
        app('alpha', 'Alpha Player', packageName: 'com.alpha'),
        app(
          'beta',
          'Beta Notes',
          packageName: 'com.beta',
          latestVersion: '2.0.0',
        ),
        app(
          'zeta',
          'Zeta Tool',
          packageName: 'com.zeta',
          latestVersion: '1.0.0',
        ),
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localDbProvider.overrideWithValue(_FakeLocalDb()),
            catalogProvider.overrideWith(
              (ref) => _FakeCatalog(
                ref,
                CatalogState(
                  catalogApps: catalogApps,
                  installedPackages: const {
                    'com.beta': InstalledPackageInfo(
                      packageName: 'com.beta',
                      versionName: '1.0.0',
                      versionCode: 1,
                    ),
                    'com.zeta': InstalledPackageInfo(
                      packageName: 'com.zeta',
                      versionName: '1.0.0',
                      versionCode: 1,
                    ),
                  },
                  loading: false,
                ),
              ),
            ),
            downloadManagerProvider.overrideWith(
              (ref) => _FakeDownloads(ref, tasks),
            ),
          ],
          child: MaterialApp(
            theme: buildKadakTheme(
              const ThemeStudioConfig(),
              platformBrightness: Brightness.dark,
            ),
            home: const Scaffold(body: DownloadsScreen()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      // All = 2 task + 1 installed bina task (zeta). Beta dohra nahi.
      expect(find.text('All (3)'), findsOneWidget);
      expect(find.text('Downloaded (1)'), findsOneWidget);
      // Baaki pills horizontal scroll ke peeche hain (phone width).
      final tabScrollable = find.descendant(
        of: find.byType(ListView).first,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Installing (1)'),
        120,
        scrollable: tabScrollable,
      );
      expect(find.text('Installing (1)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Updates (1)'),
        120,
        scrollable: tabScrollable,
      );
      expect(find.text('Updates (1)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Installed (2)'),
        120,
        scrollable: tabScrollable,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Installed (2)'), findsOneWidget);
      expect(find.text('Alpha Player'), findsWidgets);
      expect(find.textContaining('42%'), findsWidgets);
      expect(find.text('Phone Storage'), findsOneWidget);

      await tester.tap(find.text('Updates (1)'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('1 update taiyaar hain'), findsOneWidget);
      expect(find.text('Beta Notes'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text('Downloaded (1)'),
        -120,
        scrollable: tabScrollable,
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Downloaded (1)'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('APK Rollback Vault (0)'), findsOneWidget);
    });
  });
}

// ---------------------------------------------------------------------
// My Downloads screen smoke test (fake controllers, asal logic)
// ---------------------------------------------------------------------

class _FakeLocalDb extends LocalDatabase {
  @override
  Future<List<Map<String, dynamic>>> listVaultBackups({String? appId}) async =>
      const [];

  @override
  Future<int> getApkStorageBytes() async => 2048;
}

class _FakeCatalog extends CatalogController {
  _FakeCatalog(Ref ref, CatalogState initial)
    : super(
        _FakeLocalDb(),
        GitHubApiService(readPat: () async => null),
        BackendApiService(SettingsController()),
        AndroidPlatformService(),
        AppCatalogService(),
        ref,
      ) {
    state = initial;
  }
}

class _FakeDownloads extends DownloadManagerController {
  _FakeDownloads(Ref ref, List<DownloadTaskItem> initial)
    : super(
        _FakeLocalDb(),
        AndroidPlatformService(),
        BackendApiService(SettingsController()),
        ref,
      ) {
    state = initial;
  }
}
