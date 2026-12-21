import 'dart:math' as math;

enum MascotState {
  idle,
  welcome,
  scanning,
  searching,
  thinking,
  cleaning,
  success,
  warning,
  permission,
}

enum CleanerToolkitType {
  emptyFolders,
  oldDownloads,
  screenshots,
  blurryPhotos,
  unusedMedia,
  apkFinder,
}

enum LargeFileSort { largestFirst, smallestFirst, newestFirst, oldestFirst }

String formatCleanerBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  final idx = (math.log(bytes) / math.log(1024)).floor().clamp(
    0,
    units.length - 1,
  );
  final value = bytes / math.pow(1024, idx);
  final digits = idx <= 1 ? 0 : (value >= 100 ? 0 : (value >= 10 ? 1 : 2));
  return '${value.toStringAsFixed(digits)} ${units[idx]}';
}

String formatCleanerDate(int millis) {
  if (millis <= 0) return 'Unknown date';
  final dt = DateTime.fromMillisecondsSinceEpoch(millis);
  final diff = DateTime.now().difference(dt);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 30) return '${diff.inDays}d ago';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
}

class StorageOverview {
  final int totalBytes;
  final int usedBytes;
  final int freeBytes;
  final int imagesBytes;
  final int imagesCount;
  final int videosBytes;
  final int videosCount;
  final int audioBytes;
  final int audioCount;
  final int downloadsBytes;
  final int downloadsCount;
  final int appTempBytes;
  final int systemAndOtherBytes;
  final int safFolderCount;
  final int sdkInt;

  const StorageOverview({
    this.totalBytes = 0,
    this.usedBytes = 0,
    this.freeBytes = 0,
    this.imagesBytes = 0,
    this.imagesCount = 0,
    this.videosBytes = 0,
    this.videosCount = 0,
    this.audioBytes = 0,
    this.audioCount = 0,
    this.downloadsBytes = 0,
    this.downloadsCount = 0,
    this.appTempBytes = 0,
    this.systemAndOtherBytes = 0,
    this.safFolderCount = 0,
    this.sdkInt = 34,
  });

  double get usedRatio =>
      totalBytes > 0 ? (usedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;

  int get usedPercent => (usedRatio * 100).round();

  factory StorageOverview.fromMap(Map<String, dynamic> m) {
    int i(String k) => (m[k] as num?)?.toInt() ?? 0;
    return StorageOverview(
      totalBytes: i('totalBytes'),
      usedBytes: i('usedBytes'),
      freeBytes: i('freeBytes'),
      imagesBytes: i('imagesBytes'),
      imagesCount: i('imagesCount'),
      videosBytes: i('videosBytes'),
      videosCount: i('videosCount'),
      audioBytes: i('audioBytes'),
      audioCount: i('audioCount'),
      downloadsBytes: i('downloadsBytes'),
      downloadsCount: i('downloadsCount'),
      appTempBytes: i('appTempBytes'),
      systemAndOtherBytes: i('systemAndOtherBytes'),
      safFolderCount: i('safFolderCount'),
      sdkInt: i('sdkInt') == 0 ? 34 : i('sdkInt'),
    );
  }
}

class SafFolderGrant {
  final String uri;
  final String name;
  final bool canWrite;
  final int persistedTime;

  const SafFolderGrant({
    required this.uri,
    required this.name,
    this.canWrite = true,
    this.persistedTime = 0,
  });

  factory SafFolderGrant.fromMap(Map<String, dynamic> m) => SafFolderGrant(
    uri: m['uri']?.toString() ?? '',
    name: m['name']?.toString() ?? 'Folder',
    canWrite: m['canWrite'] != false,
    persistedTime: (m['persistedTime'] as num?)?.toInt() ?? 0,
  );
}

class CleanerPermissionStatus {
  final int sdkInt;
  final bool imagesGranted;
  final bool videosGranted;
  final bool audioGranted;
  final bool visualPartial;
  final List<SafFolderGrant> safFolders;
  final String androidLimitationNote;

  const CleanerPermissionStatus({
    this.sdkInt = 34,
    this.imagesGranted = false,
    this.videosGranted = false,
    this.audioGranted = false,
    this.visualPartial = false,
    this.safFolders = const [],
    this.androidLimitationNote =
        'Android restricts access to other apps private cache directories. KadakStore safely analyzes MediaStore media, Downloads, app staging, and user-selected SAF folders.',
  });

  bool get anyMediaGranted => imagesGranted || videosGranted || audioGranted;
  bool get allMediaGranted => imagesGranted && videosGranted && audioGranted;

  factory CleanerPermissionStatus.fromMap(Map<String, dynamic> m) {
    final rawFolders = (m['safFolders'] as List?) ?? const [];
    return CleanerPermissionStatus(
      sdkInt: (m['sdkInt'] as num?)?.toInt() ?? 34,
      imagesGranted: m['imagesGranted'] == true,
      videosGranted: m['videosGranted'] == true,
      audioGranted: m['audioGranted'] == true,
      visualPartial: m['visualPartial'] == true,
      safFolders: rawFolders
          .whereType<Map>()
          .map((e) => SafFolderGrant.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      androidLimitationNote:
          m['androidLimitationNote']?.toString() ??
          'Android 11–16 isolates other apps private caches.',
    );
  }
}

class CleanerFileItem {
  final String id;
  final String uri;
  final String? path;
  final String name;
  final int sizeBytes;
  final int modifiedMillis;
  final String
  category; // image | video | audio | document | download | apk | junk | folder
  final String bucketName;
  final String mimeType;
  final String source; // media | saf | app_file
  final int width;
  final int height;
  final String? hash;
  final double? blurScore;
  final String? tag;

  const CleanerFileItem({
    required this.id,
    required this.uri,
    this.path,
    required this.name,
    required this.sizeBytes,
    required this.modifiedMillis,
    required this.category,
    this.bucketName = '',
    this.mimeType = '*/*',
    this.source = 'media',
    this.width = 0,
    this.height = 0,
    this.hash,
    this.blurScore,
    this.tag,
  });

  bool get isVisualMedia => category == 'image' || category == 'video';
  bool get isFolder => category == 'folder';

  String get extension =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  /// True only for KadakStore's own temp/cache staging files that are
  /// safe to pre-select for cleanup. User files are NEVER auto-selected:
  /// APK installers, .bak/.old backups, anything from MediaStore or a
  /// SAF folder, folders, and duplicate copies all need the user's own
  /// tap. (Phase 5: APK/.bak files used to ride along in junk and got
  /// pre-selected.)
  bool get isSafeAutoSelectJunk {
    if (source != 'app_file' || category != 'junk' || isFolder) return false;
    const neverAuto = {'apk', 'apks', 'xapk', 'apkm', 'bak', 'old'};
    if (neverAuto.contains(extension)) return false;
    const safeExt = {'tmp', 'temp', 'cache', 'part', 'dmp', 'log'};
    // App-cache files with no/unknown extension are still our own
    // staging; anything recognisably a user document is not.
    const userExt = {
      'pdf',
      'doc',
      'docx',
      'xls',
      'xlsx',
      'ppt',
      'pptx',
      'txt',
      'zip',
      'rar',
      '7z',
      'jpg',
      'jpeg',
      'png',
      'mp4',
      'mp3',
    };
    if (userExt.contains(extension)) return false;
    return safeExt.contains(extension) || extension.isEmpty;
  }

  /// Can this item go to the Android system trash (API 30+ MediaStore)?
  bool get isTrashable => source == 'media' && !isFolder;

  String get resolutionLabel =>
      (width > 0 && height > 0) ? '$width×$height' : '';

  Map<String, dynamic> toDeletePayload() => {
    'id': id,
    'uri': uri,
    'path': path,
    'source': source,
    'sizeBytes': sizeBytes,
    'category': category,
  };

  factory CleanerFileItem.fromMap(Map<String, dynamic> m) => CleanerFileItem(
    id: m['id']?.toString() ?? '',
    uri: m['uri']?.toString() ?? '',
    path: m['path']?.toString(),
    name: m['name']?.toString() ?? 'Unknown file',
    sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
    modifiedMillis: (m['modifiedMillis'] as num?)?.toInt() ?? 0,
    category: m['category']?.toString() ?? 'junk',
    bucketName: m['bucketName']?.toString() ?? '',
    mimeType: m['mimeType']?.toString() ?? '*/*',
    source: m['source']?.toString() ?? 'media',
    width: (m['width'] as num?)?.toInt() ?? 0,
    height: (m['height'] as num?)?.toInt() ?? 0,
    hash: m['hash']?.toString(),
    blurScore: (m['blurScore'] as num?)?.toDouble(),
    tag: m['tag']?.toString(),
  );
}

class DuplicateGroup {
  final String groupId;
  final String kind; // exact | similar
  final String category;
  final String hash;
  final int reclaimableBytes;
  final List<CleanerFileItem> items;

  const DuplicateGroup({
    required this.groupId,
    required this.kind,
    required this.category,
    required this.hash,
    required this.reclaimableBytes,
    required this.items,
  });

  factory DuplicateGroup.fromMap(Map<String, dynamic> m) {
    final rawItems = (m['items'] as List?) ?? const [];
    return DuplicateGroup(
      groupId: m['groupId']?.toString() ?? '',
      kind: m['kind']?.toString() ?? 'exact',
      category: m['category']?.toString() ?? 'image',
      hash: m['hash']?.toString() ?? '',
      reclaimableBytes: (m['reclaimableBytes'] as num?)?.toInt() ?? 0,
      items: rawItems
          .whereType<Map>()
          .map((e) => CleanerFileItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class FolderUsageItem {
  final String name;
  final int sizeBytes;

  const FolderUsageItem({required this.name, required this.sizeBytes});

  factory FolderUsageItem.fromMap(Map<String, dynamic> m) => FolderUsageItem(
    name: m['name']?.toString() ?? 'Folder',
    sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
  );
}

class CleanerScanProgress {
  final int stepIndex;
  final int totalSteps;
  final String categoryKey;
  final String label;
  final double progress;
  final int scannedCount;
  final String currentPath;

  const CleanerScanProgress({
    this.stepIndex = 0,
    this.totalSteps = 8,
    this.categoryKey = 'junk',
    this.label = 'Preparing scanner...',
    this.progress = 0.0,
    this.scannedCount = 0,
    this.currentPath = '',
  });

  factory CleanerScanProgress.fromMap(Map<String, dynamic> m) =>
      CleanerScanProgress(
        stepIndex: (m['stepIndex'] as num?)?.toInt() ?? 0,
        totalSteps: (m['totalSteps'] as num?)?.toInt() ?? 8,
        categoryKey: m['categoryKey']?.toString() ?? 'junk',
        label: m['label']?.toString() ?? 'Scanning...',
        progress: ((m['progress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 1.0),
        scannedCount: (m['scannedCount'] as num?)?.toInt() ?? 0,
        currentPath: m['currentPath']?.toString() ?? '',
      );
}

class CleanerScanResult {
  final DateTime scannedAt;
  final int scannedTotalFiles;
  final StorageOverview storageOverview;
  final List<CleanerFileItem> junkItems;
  final List<CleanerFileItem> emptyFolders;
  final List<DuplicateGroup> exactDuplicatePhotoGroups;
  final List<DuplicateGroup> similarPhotoGroups;
  final List<CleanerFileItem> blurryPhotos;
  final List<DuplicateGroup> duplicateFileGroups;
  final List<CleanerFileItem> largeFiles;
  final List<CleanerFileItem> oldDownloads;
  final List<CleanerFileItem> screenshots;
  final List<CleanerFileItem> unusedMedia;
  final List<CleanerFileItem> apkFiles;
  final List<FolderUsageItem> topFolders;

  const CleanerScanResult({
    required this.scannedAt,
    this.scannedTotalFiles = 0,
    this.storageOverview = const StorageOverview(),
    this.junkItems = const [],
    this.emptyFolders = const [],
    this.exactDuplicatePhotoGroups = const [],
    this.similarPhotoGroups = const [],
    this.blurryPhotos = const [],
    this.duplicateFileGroups = const [],
    this.largeFiles = const [],
    this.oldDownloads = const [],
    this.screenshots = const [],
    this.unusedMedia = const [],
    this.apkFiles = const [],
    this.topFolders = const [],
  });

  /// Unique-by-id sum helper: the same file can appear in several
  /// modules (junk + APK finder, exact + similar photos, ...). Every
  /// headline number must count it once.
  static int _uniqueBytes(Iterable<CleanerFileItem> items) {
    final seen = <String>{};
    var total = 0;
    for (final item in items) {
      if (seen.add(item.id)) total += item.sizeBytes;
    }
    return total;
  }

  static List<CleanerFileItem> _uniqueItems(Iterable<CleanerFileItem> items) {
    final seen = <String>{};
    return [
      for (final item in items)
        if (seen.add(item.id)) item,
    ];
  }

  /// Junk list as shown for review (includes .bak/.log user files found
  /// in authorised folders — review only, never pre-selected).
  List<CleanerFileItem> get uniqueJunkItems => _uniqueItems(junkItems);

  int get junkTotalBytes => _uniqueBytes(junkItems);

  /// Only KadakStore's own temp/cache files: the sole pre-selected set.
  List<CleanerFileItem> get safeJunkItems =>
      uniqueJunkItems.where((e) => e.isSafeAutoSelectJunk).toList();

  int get safeJunkBytes => _uniqueBytes(safeJunkItems);

  Set<String> get safeAutoSelectIds => safeJunkItems.map((e) => e.id).toSet();

  /// Extra copies of exact duplicate photos (first/newest copy kept).
  List<CleanerFileItem> get exactDuplicateCopies => _uniqueItems([
    for (final g in exactDuplicatePhotoGroups) ...g.items.skip(1),
  ]);

  int get exactDupPhotoReclaimBytes => _uniqueBytes(exactDuplicateCopies);

  /// Similar-photo copies, excluding anything already counted as an
  /// exact-duplicate copy (the two lists overlap).
  List<CleanerFileItem> get similarPhotoCopies {
    final exactIds = exactDuplicateCopies.map((e) => e.id).toSet();
    return _uniqueItems([
      for (final g in similarPhotoGroups) ...g.items.skip(1),
    ]).where((e) => !exactIds.contains(e.id)).toList();
  }

  int get similarPhotoReclaimBytes => _uniqueBytes(similarPhotoCopies);

  /// Exact + similar photo reclaim, each file counted once.
  int get photoDuplicateReclaimBytes =>
      exactDupPhotoReclaimBytes + similarPhotoReclaimBytes;

  /// Duplicate video/audio/document copies. Exact photo groups used to
  /// be included here as well, double-counting them; they are excluded
  /// by id even if an older native payload still sends them.
  List<CleanerFileItem> get duplicateFileCopies {
    final photoIds = <String>{
      for (final g in exactDuplicatePhotoGroups)
        for (final item in g.items) item.id,
    };
    return _uniqueItems([
      for (final g in duplicateFileGroups) ...g.items.skip(1),
    ]).where((e) => !photoIds.contains(e.id)).toList();
  }

  int get duplicateFilesReclaimBytes => _uniqueBytes(duplicateFileCopies);

  /// Duplicate-file groups with photo groups removed (for counts/lists).
  List<DuplicateGroup> get nonPhotoDuplicateFileGroups {
    final photoGroupIds = exactDuplicatePhotoGroups
        .map((g) => g.groupId)
        .toSet();
    return duplicateFileGroups
        .where((g) => !photoGroupIds.contains(g.groupId))
        .toList();
  }

  int get largeFilesTotalBytes => _uniqueBytes(largeFiles);

  int get oldDownloadsBytes => _uniqueBytes(oldDownloads);

  int get apkFilesBytes => _uniqueBytes(apkFiles);

  int get screenshotsBytes => _uniqueBytes(screenshots);

  /// Honest reclaimable total: safe junk + exact duplicate copies
  /// (photos and files), each file counted once. Similar photos,
  /// APKs, backups and large files are review-only and not included.
  int get totalReclaimableBytes => _uniqueBytes([
    ...safeJunkItems,
    ...exactDuplicateCopies,
    ...duplicateFileCopies,
  ]);

  List<CleanerFileItem> allDiscoveredUniqueItems() {
    final map = <String, CleanerFileItem>{};
    void putAll(Iterable<CleanerFileItem> list) {
      for (final f in list) {
        map[f.id] = f;
      }
    }

    putAll(junkItems);
    putAll(emptyFolders);
    for (final g in exactDuplicatePhotoGroups) {
      putAll(g.items);
    }
    for (final g in similarPhotoGroups) {
      putAll(g.items);
    }
    putAll(blurryPhotos);
    for (final g in duplicateFileGroups) {
      putAll(g.items);
    }
    putAll(largeFiles);
    putAll(oldDownloads);
    putAll(screenshots);
    putAll(unusedMedia);
    putAll(apkFiles);
    return map.values.toList();
  }

  CleanerScanResult withoutDeletedIds(Set<String> deletedIds) {
    if (deletedIds.isEmpty) return this;
    List<CleanerFileItem> filterItems(List<CleanerFileItem> src) =>
        src.where((e) => !deletedIds.contains(e.id)).toList();

    List<DuplicateGroup> filterGroups(List<DuplicateGroup> src) {
      final out = <DuplicateGroup>[];
      for (final g in src) {
        final rem = g.items.where((e) => !deletedIds.contains(e.id)).toList();
        if (rem.length >= 2) {
          out.add(
            DuplicateGroup(
              groupId: g.groupId,
              kind: g.kind,
              category: g.category,
              hash: g.hash,
              reclaimableBytes: rem
                  .skip(1)
                  .fold<int>(0, (s, e) => s + e.sizeBytes),
              items: rem,
            ),
          );
        }
      }
      return out;
    }

    return CleanerScanResult(
      scannedAt: scannedAt,
      scannedTotalFiles: scannedTotalFiles,
      storageOverview: storageOverview,
      junkItems: filterItems(junkItems),
      emptyFolders: filterItems(emptyFolders),
      exactDuplicatePhotoGroups: filterGroups(exactDuplicatePhotoGroups),
      similarPhotoGroups: filterGroups(similarPhotoGroups),
      blurryPhotos: filterItems(blurryPhotos),
      duplicateFileGroups: filterGroups(duplicateFileGroups),
      largeFiles: filterItems(largeFiles),
      oldDownloads: filterItems(oldDownloads),
      screenshots: filterItems(screenshots),
      unusedMedia: filterItems(unusedMedia),
      apkFiles: filterItems(apkFiles),
      topFolders: topFolders,
    );
  }

  factory CleanerScanResult.fromMap(Map<String, dynamic> m) {
    List<CleanerFileItem> parseItems(String k) {
      final raw = (m[k] as List?) ?? const [];
      return raw
          .whereType<Map>()
          .map((e) => CleanerFileItem.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }

    List<DuplicateGroup> parseGroups(String k) {
      final raw = (m[k] as List?) ?? const [];
      return raw
          .whereType<Map>()
          .map((e) => DuplicateGroup.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }

    final rawFolders = (m['topFolders'] as List?) ?? const [];
    final rawOverview = m['storageOverview'] as Map?;

    return CleanerScanResult(
      scannedAt: DateTime.fromMillisecondsSinceEpoch(
        (m['scannedAtMillis'] as num?)?.toInt() ??
            DateTime.now().millisecondsSinceEpoch,
      ),
      scannedTotalFiles: (m['scannedTotalFiles'] as num?)?.toInt() ?? 0,
      storageOverview: rawOverview != null
          ? StorageOverview.fromMap(Map<String, dynamic>.from(rawOverview))
          : const StorageOverview(),
      junkItems: parseItems('junkItems'),
      emptyFolders: parseItems('emptyFolders'),
      exactDuplicatePhotoGroups: parseGroups('exactDuplicatePhotoGroups'),
      similarPhotoGroups: parseGroups('similarPhotoGroups'),
      blurryPhotos: parseItems('blurryPhotos'),
      duplicateFileGroups: parseGroups('duplicateFileGroups'),
      largeFiles: parseItems('largeFiles'),
      oldDownloads: parseItems('oldDownloads'),
      screenshots: parseItems('screenshots'),
      unusedMedia: parseItems('unusedMedia'),
      apkFiles: parseItems('apkFiles'),
      topFolders: rawFolders
          .whereType<Map>()
          .map((e) => FolderUsageItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class CleanExecutionResult {
  final List<String> deletedIds;
  final List<String> failedIds;
  final int freedBytes;
  final bool cancelled;

  /// True when items went to the Android system trash instead of being
  /// permanently deleted (space frees only when the trash empties).
  final bool trashed;
  final int beforeUsedBytes;
  final int afterUsedBytes;
  final int afterFreeBytes;
  final String cleanedTitle;

  const CleanExecutionResult({
    this.deletedIds = const [],
    this.failedIds = const [],
    this.freedBytes = 0,
    this.cancelled = false,
    this.trashed = false,
    this.beforeUsedBytes = 0,
    this.afterUsedBytes = 0,
    this.afterFreeBytes = 0,
    this.cleanedTitle = 'Cleanup',
  });
}

class CleanerHistoryEntry {
  final String id;
  final String actionType; // scan | clean
  final String title;
  final int itemsAffected;
  final int bytesFreed;
  final int scannedCount;
  final DateTime createdAt;

  const CleanerHistoryEntry({
    required this.id,
    required this.actionType,
    required this.title,
    required this.itemsAffected,
    required this.bytesFreed,
    required this.scannedCount,
    required this.createdAt,
  });

  factory CleanerHistoryEntry.fromRow(Map<String, dynamic> r) =>
      CleanerHistoryEntry(
        id: r['id']?.toString() ?? '',
        actionType: r['action_type']?.toString() ?? 'scan',
        title: r['title']?.toString() ?? 'Activity',
        itemsAffected: (r['items_affected'] as num?)?.toInt() ?? 0,
        bytesFreed: (r['bytes_freed'] as num?)?.toInt() ?? 0,
        scannedCount: (r['scanned_count'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          (r['created_at'] as num?)?.toInt() ?? 0,
        ),
      );
}

class StorageHistoryPoint {
  final int totalBytes;
  final int usedBytes;
  final int freeBytes;
  final DateTime recordedAt;

  const StorageHistoryPoint({
    required this.totalBytes,
    required this.usedBytes,
    required this.freeBytes,
    required this.recordedAt,
  });

  double get usedGb => usedBytes / (1024 * 1024 * 1024);

  factory StorageHistoryPoint.fromRow(Map<String, dynamic> r) =>
      StorageHistoryPoint(
        totalBytes: (r['total_bytes'] as num?)?.toInt() ?? 0,
        usedBytes: (r['used_bytes'] as num?)?.toInt() ?? 0,
        freeBytes: (r['free_bytes'] as num?)?.toInt() ?? 0,
        recordedAt: DateTime.fromMillisecondsSinceEpoch(
          (r['recorded_at'] as num?)?.toInt() ?? 0,
        ),
      );
}

List<CleanerFileItem> sortLargeFilesList(
  List<CleanerFileItem> items,
  LargeFileSort sort, {
  String categoryFilter = 'all',
}) {
  final filtered = items.where((item) {
    switch (categoryFilter) {
      case 'videos':
        return item.category == 'video';
      case 'images':
        return item.category == 'image';
      case 'documents':
        return item.category == 'document';
      case 'downloads':
        return item.category == 'download' ||
            item.bucketName.toLowerCase().contains('download');
      default:
        return true;
    }
  }).toList();

  filtered.sort((a, b) {
    switch (sort) {
      case LargeFileSort.largestFirst:
        return b.sizeBytes.compareTo(a.sizeBytes);
      case LargeFileSort.smallestFirst:
        return a.sizeBytes.compareTo(b.sizeBytes);
      case LargeFileSort.newestFirst:
        return b.modifiedMillis.compareTo(a.modifiedMillis);
      case LargeFileSort.oldestFirst:
        return a.modifiedMillis.compareTo(b.modifiedMillis);
    }
  });
  return filtered;
}
