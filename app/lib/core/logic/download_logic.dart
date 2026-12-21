import '../models/models.dart';

/// Phase 3 (2026-12-21) — My Downloads + background download ke shudh
/// (pure) faisle. UI/controller yahi use karte hain taaki count, tab,
/// search/sort/filter aur Wi-Fi/retry ke niyam test ho sakein aur
/// screen par dikhne wala har number asal list se aaye.

/// My Downloads ke 5 tab (ui-ref-16).
enum DownloadsTab { all, downloaded, installing, updates, installed }

extension DownloadsTabLabel on DownloadsTab {
  String get label => switch (this) {
    DownloadsTab.all => 'All',
    DownloadsTab.downloaded => 'Downloaded',
    DownloadsTab.installing => 'Installing',
    DownloadsTab.updates => 'Updates',
    DownloadsTab.installed => 'Installed',
  };
}

/// Task abhi chal raha hai (queue se install tak ka pipeline).
bool isActiveDownloadStatus(DownloadStatus status) => switch (status) {
  DownloadStatus.queued ||
  DownloadStatus.downloading ||
  DownloadStatus.paused ||
  DownloadStatus.verifying ||
  DownloadStatus.installing => true,
  DownloadStatus.completed ||
  DownloadStatus.failed ||
  DownloadStatus.cancelled => false,
};

/// APK file phone par taiyaar hai (install dabane layak).
bool isDownloadedStatus(DownloadStatus status) =>
    status == DownloadStatus.completed;

/// Clear All se hatne layak purani entries.
bool isFinishedDownloadStatus(DownloadStatus status) => switch (status) {
  DownloadStatus.completed ||
  DownloadStatus.failed ||
  DownloadStatus.cancelled => true,
  _ => false,
};

/// Ek catalog app jo phone par installed hai (asal package data ke saath).
class InstalledCatalogApp {
  final StoreApp app;
  final InstalledPackageInfo installed;
  final bool hasUpdate;

  const InstalledCatalogApp({
    required this.app,
    required this.installed,
    required this.hasUpdate,
  });
}

/// Catalog + installed packages se asal installed/updates list.
/// Update tabhi jab latest version asal mein bada ho aur APK download
/// uplabdh ho (guide-only app ko update ka jhootha vaada nahi).
List<InstalledCatalogApp> installedCatalogApps(
  List<StoreApp> apps,
  Map<String, InstalledPackageInfo> installedPackages,
) {
  final result = <InstalledCatalogApp>[];
  for (final app in apps) {
    final pkg = app.packageName;
    if (pkg == null) continue;
    final inst = installedPackages[pkg];
    if (inst == null) continue;
    final hasUpdate =
        app.downloadAvailable &&
        app.latestVersion != null &&
        compareSemVer(app.latestVersion!, inst.versionName) > 0;
    result.add(
      InstalledCatalogApp(app: app, installed: inst, hasUpdate: hasUpdate),
    );
  }
  return result;
}

/// Har tab ka asal count — wahi list jo screen dikhati hai.
/// All = saare download task + woh installed apps jinka koi task nahi
/// (ek app do baar nahi gina jata).
Map<DownloadsTab, int> downloadsTabCounts({
  required List<DownloadTaskItem> tasks,
  required List<InstalledCatalogApp> installed,
}) {
  final taskAppIds = tasks.map((t) => t.appId).toSet();
  final installedWithoutTask = installed
      .where((e) => !taskAppIds.contains(e.app.id))
      .length;
  return {
    DownloadsTab.all: tasks.length + installedWithoutTask,
    DownloadsTab.downloaded: tasks
        .where((t) => isDownloadedStatus(t.status))
        .length,
    DownloadsTab.installing: tasks
        .where((t) => isActiveDownloadStatus(t.status))
        .length,
    DownloadsTab.updates: installed.where((e) => e.hasUpdate).length,
    DownloadsTab.installed: installed.length,
  };
}

enum DownloadsSort { recent, nameAz, sizeDesc }

extension DownloadsSortLabel on DownloadsSort {
  String get label => switch (this) {
    DownloadsSort.recent => 'Recent pehle',
    DownloadsSort.nameAz => 'Naam A–Z',
    DownloadsSort.sizeDesc => 'Size bada pehle',
  };
}

/// Task-status filter chips (All/Installing/Downloaded par laagu).
enum DownloadsFilter { all, active, downloaded, paused, failed }

extension DownloadsFilterLabel on DownloadsFilter {
  String get label => switch (this) {
    DownloadsFilter.all => 'Sab',
    DownloadsFilter.active => 'Chal raha hai',
    DownloadsFilter.downloaded => 'Downloaded',
    DownloadsFilter.paused => 'Paused',
    DownloadsFilter.failed => 'Failed',
  };

  bool matches(DownloadTaskItem task) => switch (this) {
    DownloadsFilter.all => true,
    DownloadsFilter.active => isActiveDownloadStatus(task.status),
    DownloadsFilter.downloaded => isDownloadedStatus(task.status),
    DownloadsFilter.paused => task.status == DownloadStatus.paused,
    DownloadsFilter.failed => task.status == DownloadStatus.failed,
  };
}

bool _matchesQuery(String name, String query) =>
    query.trim().isEmpty ||
    name.toLowerCase().contains(query.trim().toLowerCase());

/// Search + filter + sort ke baad ki task list (nayi list, asal data).
List<DownloadTaskItem> visibleDownloadTasks(
  List<DownloadTaskItem> tasks, {
  String query = '',
  DownloadsFilter filter = DownloadsFilter.all,
  DownloadsSort sort = DownloadsSort.recent,
}) {
  final result = tasks
      .where((t) => _matchesQuery(t.appName, query) && filter.matches(t))
      .toList();
  switch (sort) {
    case DownloadsSort.recent:
      result.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    case DownloadsSort.nameAz:
      result.sort(
        (a, b) => a.appName.toLowerCase().compareTo(b.appName.toLowerCase()),
      );
    case DownloadsSort.sizeDesc:
      result.sort((a, b) => b.totalBytes.compareTo(a.totalBytes));
  }
  return result;
}

/// Search + sort ke baad ki installed/updates list.
List<InstalledCatalogApp> visibleInstalledApps(
  List<InstalledCatalogApp> installed, {
  String query = '',
  DownloadsSort sort = DownloadsSort.recent,
  bool updatesOnly = false,
}) {
  final result = installed
      .where(
        (e) =>
            _matchesQuery(e.app.name, query) && (!updatesOnly || e.hasUpdate),
      )
      .toList();
  switch (sort) {
    case DownloadsSort.recent:
      // Installed ke paas asal install-time nahi hai; updates pehle,
      // phir naam — nakli "recent" kram nahi banate.
      result.sort((a, b) {
        if (a.hasUpdate != b.hasUpdate) return a.hasUpdate ? -1 : 1;
        return a.app.name.toLowerCase().compareTo(b.app.name.toLowerCase());
      });
    case DownloadsSort.nameAz:
      result.sort(
        (a, b) => a.app.name.toLowerCase().compareTo(b.app.name.toLowerCase()),
      );
    case DownloadsSort.sizeDesc:
      result.sort((a, b) => b.app.apkSizeBytes.compareTo(a.app.apkSizeBytes));
  }
  return result;
}

/// Network ki asal haalat (native ConnectivityManager se).
enum KadakNetworkType { wifi, ethernet, cellular, other, none, unknown }

KadakNetworkType kadakNetworkTypeFromName(String? name) => switch (name) {
  'wifi' => KadakNetworkType.wifi,
  'ethernet' => KadakNetworkType.ethernet,
  'cellular' => KadakNetworkType.cellular,
  'other' => KadakNetworkType.other,
  'none' => KadakNetworkType.none,
  _ => KadakNetworkType.unknown,
};

/// Wi-Fi-only ON ho toh download sirf Wi-Fi/Ethernet par chalega.
/// Unknown (native jawab na mile) par rok nahi lagate — galat rok se
/// download atka rahe, usse behtar hai koshish ho aur asal error dikhe.
bool shouldWaitForWifi({
  required bool wifiOnly,
  required KadakNetworkType network,
}) {
  if (!wifiOnly) return false;
  return network == KadakNetworkType.cellular ||
      network == KadakNetworkType.other ||
      network == KadakNetworkType.none;
}

/// Network girne par khud dobara koshish: sirf asal network/5xx galti
/// par, zyada se zyada 2 baar. 404 jaisi pakki galti par retry nahi.
const int maxAutoDownloadRetries = 2;

bool shouldAutoRetryDownload({
  required bool retryable,
  required int retriesSoFar,
}) => retryable && retriesSoFar < maxAutoDownloadRetries;

Duration autoRetryDelay(int retriesSoFar) =>
    Duration(seconds: retriesSoFar == 0 ? 5 : 15);

/// Update pop-up par "Baad Mein" dabane ke baad wahi version 24 ghante
/// tak dobara nahi dikhega; naya version aate hi phir dikhega.
/// Mandatory update kabhi chhupta nahi.
bool isDismissedUpdateStillHidden({
  required String? dismissedTag,
  required int dismissedAtMs,
  required String candidateTag,
  required bool isMandatory,
  required DateTime now,
}) {
  if (isMandatory) return false;
  if (dismissedTag == null || dismissedTag != candidateTag) return false;
  if (dismissedAtMs <= 0) return false;
  final dismissedAt = DateTime.fromMillisecondsSinceEpoch(dismissedAtMs);
  return now.difference(dismissedAt) < const Duration(hours: 24);
}

/// Java String.hashCode — native service notification id isi se banati
/// hai, Dart ko wahi id chahiye taaki verify ke baad ki notification
/// native wali ko replace kare, dusri na bane.
int javaStringHashCode(String value) {
  var hash = 0;
  for (final unit in value.codeUnits) {
    hash = (31 * hash + unit) & 0xFFFFFFFF;
  }
  return hash >= 0x80000000 ? hash - 0x100000000 : hash;
}

/// KadakDownloadService.notificationIdFor ka Dart jodidaar.
int downloadNotificationId(String taskId) =>
    (javaStringHashCode(taskId) & 0x7fffffff) % 90000 + 1000;

/// Storage card ka asal percent (total 0 ho toh null — nakli % nahi).
double? storageUsedFraction({required int totalBytes, required int freeBytes}) {
  if (totalBytes <= 0) return null;
  final used = totalBytes - freeBytes;
  if (used < 0) return null;
  return (used / totalBytes).clamp(0.0, 1.0);
}
