import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/models.dart';

class LocalDatabase {
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getApplicationSupportDirectory();
    final dbPath = p.join(dir.path, 'kadakstore_v1.db');
    _db = await openDatabase(
      dbPath,
      version: 6,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE cached_apps (
            id TEXT PRIMARY KEY,
            full_name TEXT UNIQUE NOT NULL,
            payload_json TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE search_history (
            query TEXT PRIMARY KEY,
            searched_at INTEGER NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE local_favorites (
            app_id TEXT PRIMARY KEY,
            created_at INTEGER NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE watched_repos (
            full_name TEXT PRIMARY KEY,
            added_at INTEGER NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE download_tasks (
            id TEXT PRIMARY KEY,
            app_id TEXT NOT NULL,
            app_name TEXT NOT NULL,
            icon_url TEXT,
            version TEXT NOT NULL,
            download_url TEXT NOT NULL,
            file_name TEXT NOT NULL,
            local_path TEXT,
            downloaded_bytes INTEGER NOT NULL DEFAULT 0,
            total_bytes INTEGER NOT NULL DEFAULT 0,
            supports_range INTEGER NOT NULL DEFAULT 1,
            expected_sha256 TEXT,
            actual_sha256 TEXT,
            checksum_status TEXT NOT NULL DEFAULT 'pending',
            detected_package_name TEXT,
            detected_permissions_json TEXT NOT NULL DEFAULT '[]',
            signature_conflict INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'queued',
            error_message TEXT,
            updated_at INTEGER NOT NULL,
            waiting_for_wifi INTEGER NOT NULL DEFAULT 0,
            install_started_at INTEGER
          )
        ''');
        await database.execute('''
          CREATE TABLE cleaner_history (
            id TEXT PRIMARY KEY,
            action_type TEXT NOT NULL,
            title TEXT NOT NULL,
            items_affected INTEGER NOT NULL DEFAULT 0,
            bytes_freed INTEGER NOT NULL DEFAULT 0,
            scanned_count INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE storage_history (
            id TEXT PRIMARY KEY,
            total_bytes INTEGER NOT NULL,
            used_bytes INTEGER NOT NULL,
            free_bytes INTEGER NOT NULL,
            recorded_at INTEGER NOT NULL
          )
        ''');
        await _createStreakTables(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS watched_repos (
              full_name TEXT PRIMARY KEY,
              added_at INTEGER NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS cleaner_history (
              id TEXT PRIMARY KEY,
              action_type TEXT NOT NULL,
              title TEXT NOT NULL,
              items_affected INTEGER NOT NULL DEFAULT 0,
              bytes_freed INTEGER NOT NULL DEFAULT 0,
              scanned_count INTEGER NOT NULL DEFAULT 0,
              created_at INTEGER NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE IF NOT EXISTS storage_history (
              id TEXT PRIMARY KEY,
              total_bytes INTEGER NOT NULL,
              used_bytes INTEGER NOT NULL,
              free_bytes INTEGER NOT NULL,
              recorded_at INTEGER NOT NULL
            )
          ''');
        }
        if (oldVersion < 6) {
          // Phase 3: Wi-Fi intezaar + installing haalat persist.
          final cols = await database.rawQuery(
            "PRAGMA table_info(download_tasks)",
          );
          final names = cols.map((c) => c['name']?.toString()).toSet();
          if (!names.contains('waiting_for_wifi')) {
            await database.execute(
              'ALTER TABLE download_tasks ADD COLUMN waiting_for_wifi INTEGER NOT NULL DEFAULT 0',
            );
          }
          if (!names.contains('install_started_at')) {
            await database.execute(
              'ALTER TABLE download_tasks ADD COLUMN install_started_at INTEGER',
            );
          }
        }
        if (oldVersion < 5) {
          await database.execute('DROP TABLE IF EXISTS ai_messages');
          await database.execute('DROP TABLE IF EXISTS ai_conversations');
          await database.execute('DROP TABLE IF EXISTS ai_memories');
          await database.execute('DROP TABLE IF EXISTS ai_action_history');
          await _createStreakTables(database);
        }
      },
    );
    return _db!;
  }

  Future<void> cacheApps(List<StoreApp> apps) async {
    if (apps.isEmpty) return;
    final database = await db;
    final batch = database.batch();
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final app in apps) {
      batch.insert('cached_apps', {
        'id': app.id,
        'full_name': app.fullName,
        'payload_json': jsonEncode(app.toJson()),
        'updated_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<List<StoreApp>> loadCachedApps() async {
    final database = await db;
    final rows = await database.query(
      'cached_apps',
      orderBy: 'updated_at DESC',
      limit: 600,
    );
    return rows
        .map(
          (r) => StoreApp.fromJson(
            jsonDecode(r['payload_json'] as String) as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  Future<void> clearCachedApps() async {
    final database = await db;
    await database.delete('cached_apps');
  }

  Future<List<String>> getSearchHistory() async {
    final database = await db;
    final rows = await database.query(
      'search_history',
      orderBy: 'searched_at DESC',
      limit: 20,
    );
    return rows.map((r) => r['query'] as String).toList();
  }

  Future<void> addSearchQuery(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final database = await db;
    await database.insert('search_history', {
      'query': trimmed,
      'searched_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearSearchHistory() async {
    final database = await db;
    await database.delete('search_history');
  }

  Future<Set<String>> getLocalFavorites() async {
    final database = await db;
    final rows = await database.query('local_favorites');
    return rows.map((r) => r['app_id'] as String).toSet();
  }

  Future<void> setFavorite(String appId, bool isFav) async {
    final database = await db;
    if (isFav) {
      await database.insert('local_favorites', {
        'app_id': appId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await database.delete(
        'local_favorites',
        where: 'app_id = ?',
        whereArgs: [appId],
      );
    }
  }

  Future<List<DownloadTaskItem>> loadDownloadTasks() async {
    final database = await db;
    final rows = await database.query(
      'download_tasks',
      orderBy: 'updated_at DESC',
    );
    return rows.map((r) {
      final statusStr = r['status'] as String? ?? 'queued';
      final status = DownloadStatus.values.firstWhere(
        (s) => s.name == statusStr,
        orElse: () => DownloadStatus.queued,
      );
      return DownloadTaskItem(
        id: r['id'] as String,
        appId: r['app_id'] as String,
        appName: r['app_name'] as String,
        iconUrl: r['icon_url'] as String?,
        version: r['version'] as String,
        downloadUrl: r['download_url'] as String,
        fileName: r['file_name'] as String,
        localPath: r['local_path'] as String?,
        downloadedBytes: (r['downloaded_bytes'] as num?)?.toInt() ?? 0,
        totalBytes: (r['total_bytes'] as num?)?.toInt() ?? 0,
        supportsRange: (r['supports_range'] as num?)?.toInt() == 1,
        expectedSha256: r['expected_sha256'] as String?,
        actualSha256: r['actual_sha256'] as String?,
        checksumStatus: r['checksum_status'] as String? ?? 'pending',
        detectedPackageName: r['detected_package_name'] as String?,
        detectedPermissions:
            (jsonDecode(r['detected_permissions_json'] as String? ?? '[]')
                    as List)
                .map((e) => e.toString())
                .toList(),
        signatureConflict: (r['signature_conflict'] as num?)?.toInt() == 1,
        status: status,
        waitingForWifi: (r['waiting_for_wifi'] as num?)?.toInt() == 1,
        installStartedAt: (r['install_started_at'] as num?) != null
            ? DateTime.fromMillisecondsSinceEpoch(
                (r['install_started_at'] as num).toInt(),
              )
            : null,
        errorMessage: r['error_message'] as String?,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          (r['updated_at'] as num?)?.toInt() ?? 0,
        ),
      );
    }).toList();
  }

  Future<void> saveDownloadTask(DownloadTaskItem task) async {
    final database = await db;
    await database.insert('download_tasks', {
      'id': task.id,
      'app_id': task.appId,
      'app_name': task.appName,
      'icon_url': task.iconUrl,
      'version': task.version,
      'download_url': task.downloadUrl,
      'file_name': task.fileName,
      'local_path': task.localPath,
      'downloaded_bytes': task.downloadedBytes,
      'total_bytes': task.totalBytes,
      'supports_range': task.supportsRange ? 1 : 0,
      'expected_sha256': task.expectedSha256,
      'actual_sha256': task.actualSha256,
      'checksum_status': task.checksumStatus,
      'detected_package_name': task.detectedPackageName,
      'detected_permissions_json': jsonEncode(task.detectedPermissions),
      'signature_conflict': task.signatureConflict ? 1 : 0,
      'status': task.status.name,
      'waiting_for_wifi': task.waitingForWifi ? 1 : 0,
      'install_started_at': task.installStartedAt?.millisecondsSinceEpoch,
      'error_message': task.errorMessage,
      'updated_at': task.updatedAt.millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteDownloadTask(String id) async {
    final database = await db;
    await database.delete('download_tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<Directory> getDownloadsDir() async {
    final base =
        await getExternalStorageDirectory() ??
        await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'apks'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<int> getApkStorageBytes() async {
    final dir = await getDownloadsDir();
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final entity in dir.list()) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  Future<void> clearDownloadedApks() async {
    final dir = await getDownloadsDir();
    if (await dir.exists()) {
      await for (final entity in dir.list()) {
        if (entity is File) {
          await entity.delete();
        }
      }
    }
  }

  // #8 Track Any GitHub Repo
  Future<List<String>> getWatchedRepos() async {
    final database = await db;
    final rows = await database.query(
      'watched_repos',
      orderBy: 'added_at DESC',
    );
    return rows.map((r) => r['full_name'] as String).toList();
  }

  Future<void> addWatchedRepo(String fullName) async {
    final database = await db;
    await database.insert('watched_repos', {
      'full_name': fullName.trim(),
      'added_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> removeWatchedRepo(String fullName) async {
    final database = await db;
    await database.delete(
      'watched_repos',
      where: 'full_name = ?',
      whereArgs: [fullName.trim()],
    );
  }

  // #1 APK Rollback Vault
  Future<Directory> getVaultDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'rollback_vault'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File?> saveToRollbackVault({
    required String appId,
    required String version,
    required String sourcePath,
  }) async {
    final src = File(sourcePath);
    if (!await src.exists()) return null;
    final dir = await getVaultDir();
    final safeVer = version.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final dest = File(p.join(dir.path, '${appId}__v$safeVer.apk'));
    return src.copy(dest.path);
  }

  Future<List<Map<String, dynamic>>> listVaultBackups({String? appId}) async {
    final dir = await getVaultDir();
    if (!await dir.exists()) return const [];
    final out = <Map<String, dynamic>>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.apk')) {
        final base = p.basenameWithoutExtension(entity.path);
        final parts = base.split('__v');
        final itemAppId = parts.isNotEmpty ? parts[0] : base;
        final ver = parts.length > 1 ? parts[1] : 'backup';
        if (appId != null && itemAppId != appId) continue;
        final stat = await entity.stat();
        out.add({
          'appId': itemAppId,
          'version': ver,
          'path': entity.path,
          'sizeBytes': stat.size,
          'modifiedAt': stat.modified,
        });
      }
    }
    out.sort(
      (a, b) =>
          (b['modifiedAt'] as DateTime).compareTo(a['modifiedAt'] as DateTime),
    );
    return out;
  }

  Future<void> deleteVaultBackup(String path) async {
    final f = File(path);
    if (await f.exists()) await f.delete();
  }

  // Phone Cleaner History & Storage Trend Snapshots
  Future<void> insertCleanerHistory({
    required String id,
    required String actionType,
    required String title,
    required int itemsAffected,
    required int bytesFreed,
    required int scannedCount,
    int? createdAtMillis,
  }) async {
    final database = await db;
    await database.insert('cleaner_history', {
      'id': id,
      'action_type': actionType,
      'title': title,
      'items_affected': itemsAffected,
      'bytes_freed': bytesFreed,
      'scanned_count': scannedCount,
      'created_at': createdAtMillis ?? DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> loadCleanerHistory({
    int limit = 60,
  }) async {
    final database = await db;
    return database.query(
      'cleaner_history',
      orderBy: 'created_at DESC',
      limit: limit,
    );
  }

  Future<void> clearCleanerHistory() async {
    final database = await db;
    await database.delete('cleaner_history');
  }

  Future<void> recordStorageSnapshot({
    required int totalBytes,
    required int usedBytes,
    required int freeBytes,
  }) async {
    if (totalBytes <= 0) return;
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;
    // Keep at most one snapshot per 15 minutes unless forced by cleanup
    final recent = await database.query(
      'storage_history',
      orderBy: 'recorded_at DESC',
      limit: 1,
    );
    if (recent.isNotEmpty) {
      final lastTs = (recent.first['recorded_at'] as num?)?.toInt() ?? 0;
      final lastUsed = (recent.first['used_bytes'] as num?)?.toInt() ?? 0;
      if ((now - lastTs) < 15 * 60 * 1000 &&
          (lastUsed - usedBytes).abs() < 512 * 1024) {
        return;
      }
    }
    await database.insert('storage_history', {
      'id': 'snap_$now',
      'total_bytes': totalBytes,
      'used_bytes': usedBytes,
      'free_bytes': freeBytes,
      'recorded_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> loadStorageHistory({
    int limit = 20,
  }) async {
    final database = await db;
    final rows = await database.query(
      'storage_history',
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
    return rows.reversed.toList();
  }

  static Future<void> _createStreakTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS streak_state (
        key TEXT PRIMARY KEY,
        payload_json TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS streak_history (
        date_ymd TEXT PRIMARY KEY,
        completed INTEGER NOT NULL DEFAULT 1,
        frozen INTEGER NOT NULL DEFAULT 0,
        activity_type TEXT NOT NULL,
        activity_id TEXT NOT NULL DEFAULT '',
        earned_xp INTEGER NOT NULL DEFAULT 0,
        completed_at INTEGER NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS streak_learning_log (
        id TEXT PRIMARY KEY,
        activity_id TEXT NOT NULL,
        activity_type TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        earned_xp INTEGER NOT NULL DEFAULT 0,
        quiz_score INTEGER,
        quiz_total INTEGER,
        date_ymd TEXT NOT NULL,
        completed_at INTEGER NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS streak_freeze_history (
        id TEXT PRIMARY KEY,
        action TEXT NOT NULL,
        date_ymd TEXT NOT NULL,
        note TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  Future<void> saveStreakSnapshot(String jsonPayload) async {
    final database = await db;
    await database.insert('streak_state', {
      'key': 'profile_v1',
      'payload_json': jsonPayload,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String?> loadStreakSnapshot() async {
    final database = await db;
    final rows = await database.query(
      'streak_state',
      where: 'key = ?',
      whereArgs: ['profile_v1'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['payload_json'] as String?;
  }

  Future<void> upsertStreakDayRow(Map<String, dynamic> row) async {
    final database = await db;
    await database.insert(
      'streak_history',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> loadStreakDayRows() async {
    final database = await db;
    return database.query(
      'streak_history',
      orderBy: 'date_ymd DESC',
      limit: 400,
    );
  }

  Future<List<Map<String, dynamic>>> loadUnsyncedStreakDayRows() async {
    final database = await db;
    return database.query(
      'streak_history',
      where: 'synced = 0',
      orderBy: 'date_ymd ASC',
    );
  }

  Future<void> markStreakDaySynced(String dateYmd) async {
    final database = await db;
    await database.update(
      'streak_history',
      {'synced': 1},
      where: 'date_ymd = ?',
      whereArgs: [dateYmd],
    );
  }

  Future<void> insertLearningLogRow(Map<String, dynamic> row) async {
    final database = await db;
    await database.insert(
      'streak_learning_log',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> loadLearningLogRows({
    int limit = 200,
  }) async {
    final database = await db;
    return database.query(
      'streak_learning_log',
      orderBy: 'completed_at DESC',
      limit: limit,
    );
  }

  Future<void> insertFreezeHistoryRow(Map<String, dynamic> row) async {
    final database = await db;
    await database.insert(
      'streak_freeze_history',
      row,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> loadFreezeHistoryRows() async {
    final database = await db;
    return database.query(
      'streak_freeze_history',
      orderBy: 'created_at DESC',
      limit: 60,
    );
  }

  Future<void> clearAllStreakLocalData() async {
    final database = await db;
    await database.delete('streak_state');
    await database.delete('streak_history');
    await database.delete('streak_learning_log');
    await database.delete('streak_freeze_history');
  }
}
