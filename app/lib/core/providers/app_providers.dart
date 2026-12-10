import 'dart:async';
import 'dart:io';
import 'package:app_links/app_links.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import '../config/app_config.dart';
import '../models/models.dart';
import '../network/backend_api_service.dart';
import '../network/github_api_service.dart';
import '../platform/android_platform_service.dart';
import '../storage/local_database.dart';
import '../storage/settings_controller.dart';
import '../theme/theme_models.dart';

final localDbProvider = Provider<LocalDatabase>((ref) => LocalDatabase());

final platformServiceProvider = Provider<AndroidPlatformService>((ref) => AndroidPlatformService());

final settingsProvider = StateNotifierProvider<SettingsController, AppPreferencesState>((ref) {
  return SettingsController();
});

final githubApiProvider = Provider<GitHubApiService>((ref) {
  final settings = ref.read(settingsProvider.notifier);
  return GitHubApiService(readPat: settings.readGithubPat);
});

final backendApiProvider = Provider<BackendApiService>((ref) {
  final settings = ref.read(settingsProvider.notifier);
  return BackendApiService(settings);
});

// ---------------------------------------------------------------------------
// Auth & User Cloud Sync Controller
// ---------------------------------------------------------------------------
class AuthState {
  final StoreUser? user;
  final bool loading;
  final String? error;

  const AuthState({this.user, this.loading = false, this.error});

  bool get isSignedIn => user != null;

  AuthState copyWith({
    StoreUser? Function()? user,
    bool? loading,
    String? Function()? error,
  }) =>
      AuthState(
        user: user != null ? user() : this.user,
        loading: loading ?? this.loading,
        error: error != null ? error() : this.error,
      );
}

class AuthController extends StateNotifier<AuthState> {
  final BackendApiService _backend;
  final SettingsController _settings;
  StreamSubscription<Uri>? _linkSub;

  AuthController(this._backend, this._settings) : super(const AuthState());

  Future<void> init() async {
    _listenDeepLinks();
    if (!_backend.isConfigured) return;
    final tokens = await _settings.readJwtTokens();
    if (tokens.access == null) return;
    try {
      final me = await _backend.fetchMe();
      if (me != null) {
        state = state.copyWith(user: () => me);
        final remoteTheme = await _backend.fetchThemePreferences().catchError((_) => null);
        if (remoteTheme != null) {
          await _settings.updateTheme(remoteTheme);
        }
      }
    } catch (_) {}
  }

  void _listenDeepLinks() {
    try {
      final appLinks = AppLinks();
      _linkSub = appLinks.uriLinkStream.listen((uri) {
        if (uri.scheme == 'kadakstore' && uri.host == 'auth') {
          final code = uri.queryParameters['code'];
          if (code != null && code.isNotEmpty) {
            completeGithubOAuth(code);
          }
        }
      });
    } catch (_) {}
  }

  Future<bool> login(String email, String password) async {
    if (!_backend.isConfigured) {
      state = state.copyWith(error: () => 'Configure Backend API URL in Settings first.');
      return false;
    }
    state = state.copyWith(loading: true, error: () => null);
    try {
      final user = await _backend.login(email: email, password: password);
      state = AuthState(user: user, loading: false);
      return true;
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? e.response!.data['error']?.toString() : e.message;
      state = state.copyWith(loading: false, error: () => msg ?? 'Login failed');
      return false;
    } catch (e) {
      state = state.copyWith(loading: false, error: () => e.toString());
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    if (!_backend.isConfigured) {
      state = state.copyWith(error: () => 'Configure Backend API URL in Settings first.');
      return false;
    }
    state = state.copyWith(loading: true, error: () => null);
    try {
      final user = await _backend.register(
        email: email,
        password: password,
        username: username,
        displayName: displayName,
      );
      state = AuthState(user: user, loading: false);
      return true;
    } on DioException catch (e) {
      final msg = e.response?.data is Map ? e.response!.data['error']?.toString() : e.message;
      state = state.copyWith(loading: false, error: () => msg ?? 'Registration failed');
      return false;
    } catch (e) {
      state = state.copyWith(loading: false, error: () => e.toString());
      return false;
    }
  }

  Future<bool> completeGithubOAuth(String exchangeCode) async {
    if (!_backend.isConfigured) return false;
    state = state.copyWith(loading: true, error: () => null);
    try {
      final user = await _backend.exchangeGithubCode(exchangeCode);
      state = AuthState(user: user, loading: false);
      return true;
    } catch (e) {
      state = state.copyWith(loading: false, error: () => 'GitHub OAuth failed: $e');
      return false;
    }
  }

  Future<void> syncThemeToCloud(ThemeStudioConfig theme) async {
    if (!_backend.isConfigured || !state.isSignedIn) return;
    try {
      await _backend.syncThemePreferences(theme);
    } catch (_) {}
  }

  Future<void> logout() async {
    await _backend.logout();
    state = const AuthState();
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.read(backendApiProvider), ref.read(settingsProvider.notifier));
});

// ---------------------------------------------------------------------------
// Catalog, Favorites, Collections & Installed Packages Controller
// ---------------------------------------------------------------------------
class CatalogState {
  final DiscoverFeed feed;
  final Set<String> favoriteIds;
  final List<UserCollection> collections;
  final Map<String, InstalledPackageInfo> installedPackages;
  final bool loading;
  final bool refreshing;
  final String? error;
  final String dataSource; // cache | github | backend
  final DateTime? lastSyncedAt;

  const CatalogState({
    this.feed = const DiscoverFeed(),
    this.favoriteIds = const {},
    this.collections = const [],
    this.installedPackages = const {},
    this.loading = true,
    this.refreshing = false,
    this.error,
    this.dataSource = 'cache',
    this.lastSyncedAt,
  });

  List<StoreApp> get appsWithUpdates {
    return allKnownApps.where((app) {
      if (app.packageName == null || app.latestVersion == null || !app.downloadAvailable) return false;
      final inst = installedPackages[app.packageName!];
      return inst != null && compareSemVer(app.latestVersion!, inst.versionName) > 0;
    }).toList();
  }

  List<StoreApp> get allKnownApps {
    final map = <String, StoreApp>{};
    for (final list in [
      feed.spotlight,
      feed.dailyRadar,
      feed.recentlyReleased,
      feed.recentlyUpdated,
      feed.trending,
      feed.popular,
      feed.hiddenGems,
      feed.devPicks,
    ]) {
      for (final a in list) {
        map[a.id] = a;
      }
    }
    return map.values.toList();
  }

  CatalogState copyWith({
    DiscoverFeed? feed,
    Set<String>? favoriteIds,
    List<UserCollection>? collections,
    Map<String, InstalledPackageInfo>? installedPackages,
    bool? loading,
    bool? refreshing,
    String? Function()? error,
    String? dataSource,
    DateTime? lastSyncedAt,
  }) =>
      CatalogState(
        feed: feed ?? this.feed,
        favoriteIds: favoriteIds ?? this.favoriteIds,
        collections: collections ?? this.collections,
        installedPackages: installedPackages ?? this.installedPackages,
        loading: loading ?? this.loading,
        refreshing: refreshing ?? this.refreshing,
        error: error != null ? error() : this.error,
        dataSource: dataSource ?? this.dataSource,
        lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      );
}

class CatalogController extends StateNotifier<CatalogState> {
  final LocalDatabase _db;
  final GitHubApiService _github;
  final BackendApiService _backend;
  final AndroidPlatformService _platform;
  final Ref _ref;

  CatalogController(this._db, this._github, this._backend, this._platform, this._ref)
      : super(const CatalogState());

  Future<void> init() async {
    final favs = await _db.getLocalFavorites();
    final cached = await _db.loadCachedApps();
    if (cached.isNotEmpty) {
      state = state.copyWith(
        feed: _feedFromList(cached),
        favoriteIds: favs,
        loading: false,
        dataSource: 'cache',
      );
    } else {
      state = state.copyWith(favoriteIds: favs);
    }
    await refreshInstalledPackages();
    await refreshFeed();
  }

  DiscoverFeed _feedFromList(List<StoreApp> apps) {
    final byStars = [...apps]..sort((a, b) => b.stars.compareTo(a.stars));
    final byRel = apps.where((a) => a.releaseDate != null).toList()
      ..sort((a, b) => b.releaseDate!.compareTo(a.releaseDate!));
    final byUpd = [...apps]
      ..sort((a, b) => (b.repoUpdatedAt ?? DateTime(2000)).compareTo(a.repoUpdatedAt ?? DateTime(2000)));
    return DiscoverFeed(
      spotlight: byStars.where((a) => a.isFeatured).take(6).toList(),
      dailyRadar: apps.take(15).toList(),
      recentlyReleased: byRel.take(15).toList(),
      recentlyUpdated: byUpd.take(15).toList(),
      trending: byStars.where((a) => a.downloadAvailable).take(15).toList(),
      popular: byStars.take(15).toList(),
      hiddenGems: byStars.where((a) => a.isHiddenGem).take(12).toList(),
      devPicks: byStars.where((a) => a.isDevPick).take(12).toList(),
      categories: AppConfig.defaultCategories.map(AppCategory.fromJson).toList(),
    );
  }

  Future<void> refreshInstalledPackages() async {
    final hints = state.allKnownApps.map((a) => a.packageName).whereType<String>().toList();
    final installed = await _platform.getInstalledPackages(hints: hints);
    state = state.copyWith(installedPackages: installed);
  }

  Future<void> refreshFeed() async {
    state = state.copyWith(refreshing: true, error: () => null);
    try {
      DiscoverFeed feed;
      String source;
      if (_backend.isConfigured) {
        try {
          feed = await _backend.fetchFeed();
          source = 'backend';
        } catch (_) {
          feed = await _github.buildDirectGithubFeed();
          source = 'github';
        }
      } else {
        feed = await _github.buildDirectGithubFeed();
        source = 'github';
      }

      final combined = <String, StoreApp>{};
      for (final list in [
        feed.spotlight,
        feed.dailyRadar,
        feed.recentlyReleased,
        feed.recentlyUpdated,
        feed.trending,
        feed.popular,
        feed.hiddenGems,
        feed.devPicks,
      ]) {
        for (final app in list) {
          combined[app.id] = app;
        }
      }
      await _db.cacheApps(combined.values.toList());

      state = state.copyWith(
        feed: feed,
        loading: false,
        refreshing: false,
        dataSource: source,
        lastSyncedAt: DateTime.now(),
      );
      await refreshInstalledPackages();
      await checkTrackedAppsForUpdates();
      await syncUserCloudData();
    } catch (e) {
      state = state.copyWith(
        loading: false,
        refreshing: false,
        error: () => 'Could not sync GitHub catalog: $e',
      );
    }
  }

  Future<void> checkTrackedAppsForUpdates() async {
    final tracked = state.allKnownApps.where((app) {
      final isInstalled = app.packageName != null && state.installedPackages.containsKey(app.packageName);
      final isFav = state.favoriteIds.contains(app.id);
      return isInstalled || isFav;
    }).take(10).toList();

    if (tracked.isEmpty) return;
    final refreshed = <StoreApp>[];
    for (final app in tracked) {
      try {
        final next = await _github.refreshAppLatestRelease(app);
        if (next != null) refreshed.add(next);
      } catch (_) {}
    }
    if (refreshed.isNotEmpty) {
      await _db.cacheApps(refreshed);
      final updates = state.appsWithUpdates;
      if (updates.isNotEmpty && _ref.read(settingsProvider).downloadNotifications) {
        await _platform.showDownloadNotification(
          id: 9500,
          title: '${updates.length} Open-Source App Update(s) Available',
          subtitle: updates.map((a) => '${a.name} v${a.latestVersion}').take(3).join(', '),
          progress: 100,
          ongoing: false,
        );
      }
    }
  }

  Future<void> syncUserCloudData() async {
    if (!_backend.isConfigured || !_ref.read(authProvider).isSignedIn) return;
    try {
      final [favs, cols] = await Future.wait([
        _backend.fetchFavorites(),
        _backend.fetchCollections(),
      ]);
      final mergedFavs = {...state.favoriteIds, ...(favs as List<StoreApp>).map((a) => a.id)};
      state = state.copyWith(
        favoriteIds: mergedFavs,
        collections: cols as List<UserCollection>,
      );
    } catch (_) {}
  }

  Future<void> toggleFavorite(String appId) async {
    final next = {...state.favoriteIds};
    final adding = !next.contains(appId);
    if (adding) {
      next.add(appId);
    } else {
      next.remove(appId);
    }
    state = state.copyWith(favoriteIds: next);
    await _db.setFavorite(appId, adding);

    if (_backend.isConfigured && _ref.read(authProvider).isSignedIn) {
      try {
        await _backend.setFavorite(appId, adding);
      } catch (_) {}
    }
  }

  Future<StoreApp?> loadFullAppDetails(StoreApp base) async {
    if (_backend.isConfigured) {
      try {
        final full = await _backend.getAppDetails(base.id);
        await _db.cacheApps([full]);
        return full;
      } catch (_) {}
    }
    try {
      final fresh = await _github.fetchRepoFull(base.fullName, hints: {
        'category': base.category,
        'featured': base.isFeatured,
        'hiddenGem': base.isHiddenGem,
        'devPick': base.isDevPick,
      });
      if (fresh != null) {
        await _db.cacheApps([fresh]);
        return fresh;
      }
    } catch (_) {}
    return base;
  }
}

final catalogProvider = StateNotifierProvider<CatalogController, CatalogState>((ref) {
  return CatalogController(
    ref.read(localDbProvider),
    ref.read(githubApiProvider),
    ref.read(backendApiProvider),
    ref.read(platformServiceProvider),
    ref,
  );
});

// ---------------------------------------------------------------------------
// Download Manager Controller (Queue, Pause/Resume, SHA-256, APK Install)
// ---------------------------------------------------------------------------
class DownloadManagerController extends StateNotifier<List<DownloadTaskItem>> {
  final LocalDatabase _db;
  final AndroidPlatformService _platform;
  final BackendApiService _backend;
  final Ref _ref;
  final Dio _dio = Dio();
  final Map<String, CancelToken> _cancelTokens = {};
  StreamSubscription<Map<String, String>>? _installSub;

  DownloadManagerController(this._db, this._platform, this._backend, this._ref) : super(const []);

  Future<void> init() async {
    final saved = await _db.loadDownloadTasks();
    state = saved;
    _installSub = _platform.installEventsStream.listen((event) {
      if (event['event'] == 'installed' || event['event'] == 'updated') {
        _ref.read(catalogProvider.notifier).refreshInstalledPackages();
      }
    });
  }

  void _updateTask(DownloadTaskItem updated) {
    final idx = state.indexWhere((t) => t.id == updated.id);
    if (idx == -1) {
      state = [updated, ...state];
    } else {
      final copy = [...state];
      copy[idx] = updated;
      state = copy;
    }
    _db.saveDownloadTask(updated);
  }

  Future<void> enqueueAppDownload(StoreApp app, {ReleaseAsset? assetOverride}) async {
    final url = assetOverride?.downloadUrl ?? app.apkDownloadUrl;
    final fileName = assetOverride?.name ?? app.apkFileName ?? '${app.name}.apk';
    final expectedSha = assetOverride?.sha256 ?? app.apkSha256;
    final totalBytes = assetOverride?.sizeBytes ?? app.apkSizeBytes;
    if (url == null || url.isEmpty) return;

    final dir = await _db.getDownloadsDir();
    final safeName = '${app.id}_${fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}';
    final destPath = p.join(dir.path, safeName);

    final task = DownloadTaskItem(
      id: '${app.id}_${DateTime.now().millisecondsSinceEpoch}',
      appId: app.id,
      appName: app.name,
      iconUrl: app.iconUrl,
      version: app.latestVersion ?? app.latestTag ?? 'latest',
      downloadUrl: url,
      fileName: fileName,
      localPath: destPath,
      totalBytes: totalBytes,
      expectedSha256: expectedSha,
      status: DownloadStatus.queued,
      updatedAt: DateTime.now(),
    );
    _updateTask(task);
    _pumpQueue();
  }

  void _pumpQueue() {
    final maxConcurrent = _ref.read(settingsProvider).maxConcurrentDownloads;
    final activeCount = state.where((t) => t.status == DownloadStatus.downloading).length;
    if (activeCount >= maxConcurrent) return;

    final nextQueued = state.where((t) => t.status == DownloadStatus.queued).toList();
    if (nextQueued.isEmpty) return;
    _startTask(nextQueued.last);
  }

  Future<void> _startTask(DownloadTaskItem initial) async {
    final cancelToken = CancelToken();
    _cancelTokens[initial.id] = cancelToken;
    final destPath = initial.localPath!;
    final file = File(destPath);
    var existingBytes = await file.exists() ? await file.length() : 0;

    var current = initial.copyWith(
      status: DownloadStatus.downloading,
      downloadedBytes: existingBytes,
      errorMessage: null,
    );
    _updateTask(current);

    final notifyEnabled = _ref.read(settingsProvider).downloadNotifications;
    final notifId = initial.id.hashCode.abs() % 90000 + 1000;

    try {
      final headers = <String, dynamic>{};
      if (existingBytes > 0) {
        headers['Range'] = 'bytes=$existingBytes-';
      }

      final response = await _dio.get<ResponseBody>(
        initial.downloadUrl,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: headers,
          followRedirects: true,
          validateStatus: (s) => s != null && (s == 200 || s == 206),
        ),
      );

      final isResuming = response.statusCode == 206 && existingBytes > 0;
      if (!isResuming && existingBytes > 0) {
        existingBytes = 0;
        if (await file.exists()) await file.delete();
      }

      final acceptRanges = (response.headers.value('accept-ranges') ?? '').toLowerCase() == 'bytes' || isResuming;
      final contentLength = int.tryParse(response.headers.value('content-length') ?? '') ?? 0;
      final totalBytes = isResuming
          ? existingBytes + contentLength
          : (contentLength > 0 ? contentLength : initial.totalBytes);

      final raf = await file.open(mode: isResuming ? FileMode.append : FileMode.write);
      var received = existingBytes;
      var windowBytes = 0;
      var windowStart = DateTime.now();
      var lastEmit = DateTime.now();

      try {
        await for (final chunk in response.data!.stream) {
          if (cancelToken.isCancelled) break;
          await raf.writeFrom(chunk);
          received += chunk.length;
          windowBytes += chunk.length;

          final now = DateTime.now();
          final elapsedMs = now.difference(windowStart).inMilliseconds;
          if (now.difference(lastEmit).inMilliseconds >= 250) {
            final speed = elapsedMs > 0 ? (windowBytes * 1000.0 / elapsedMs) : 0.0;
            current = current.copyWith(
              downloadedBytes: received,
              totalBytes: totalBytes,
              speedBytesPerSec: speed,
              supportsRange: acceptRanges,
              status: DownloadStatus.downloading,
            );
            _updateTask(current);
            if (notifyEnabled) {
              final pct = totalBytes > 0 ? ((received * 100) / totalBytes).round() : 0;
              _platform.showDownloadNotification(
                id: notifId,
                title: 'Downloading ${initial.appName}',
                subtitle: '$pct% • ${formatBytes(received)} / ${formatBytes(totalBytes)}',
                progress: pct,
                ongoing: true,
              );
            }
            lastEmit = now;
            if (elapsedMs > 2000) {
              windowBytes = 0;
              windowStart = now;
            }
          }
        }
      } finally {
        await raf.close();
      }

      if (cancelToken.isCancelled) return;

      current = current.copyWith(
        downloadedBytes: received,
        totalBytes: totalBytes > 0 ? totalBytes : received,
        speedBytesPerSec: 0,
        status: DownloadStatus.verifying,
      );
      _updateTask(current);

      final inspected = await _platform.inspectApk(
        destPath,
        expectedSha256: initial.expectedSha256,
      );

      if (inspected.isChecksumMismatch) {
        current = current.copyWith(
          status: DownloadStatus.failed,
          actualSha256: inspected.actualSha256,
          checksumStatus: 'mismatch',
          errorMessage: 'SHA-256 verification failed! File integrity mismatch.',
        );
        _updateTask(current);
        if (notifyEnabled) {
          await _platform.showDownloadNotification(
            id: notifId,
            title: '${initial.appName} verification failed',
            subtitle: 'SHA-256 checksum mismatch',
            progress: 0,
            ongoing: false,
          );
        }
        return;
      }

      current = current.copyWith(
        status: DownloadStatus.completed,
        actualSha256: inspected.actualSha256,
        checksumStatus: inspected.checksumStatus,
        detectedPackageName: inspected.packageName,
        detectedPermissions: inspected.permissions,
        signatureConflict: inspected.signatureConflict,
      );
      _updateTask(current);

      if (notifyEnabled) {
        await _platform.showDownloadNotification(
          id: notifId,
          title: '${initial.appName} ready to install',
          subtitle: inspected.isVerified ? 'SHA-256 verified' : 'Download complete',
          progress: 100,
          ongoing: false,
        );
      }

      if (_backend.isConfigured && _ref.read(authProvider).isSignedIn) {
        _backend.recordDownload(initial.appId, initial.version, inspected.isVerified).catchError((_) {});
      }
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        return;
      }
      current = current.copyWith(
        status: DownloadStatus.failed,
        speedBytesPerSec: 0,
        errorMessage: e.message ?? 'Network error',
      );
      _updateTask(current);
    } catch (e) {
      current = current.copyWith(
        status: DownloadStatus.failed,
        speedBytesPerSec: 0,
        errorMessage: e.toString(),
      );
      _updateTask(current);
    } finally {
      _cancelTokens.remove(initial.id);
      _pumpQueue();
    }
  }

  Future<void> pauseDownload(String id) async {
    final task = state.where((t) => t.id == id).firstOrNull;
    if (task == null) return;
    _cancelTokens[id]?.cancel('paused');
    _updateTask(task.copyWith(status: DownloadStatus.paused, speedBytesPerSec: 0));
    _pumpQueue();
  }

  Future<void> resumeDownload(String id) async {
    final task = state.where((t) => t.id == id).firstOrNull;
    if (task == null) return;
    _updateTask(task.copyWith(status: DownloadStatus.queued, errorMessage: null));
    _pumpQueue();
  }

  Future<void> cancelDownload(String id) async {
    final task = state.where((t) => t.id == id).firstOrNull;
    if (task == null) return;
    _cancelTokens[id]?.cancel('cancelled');
    if (task.localPath != null) {
      final f = File(task.localPath!);
      if (await f.exists()) await f.delete();
    }
    _updateTask(task.copyWith(status: DownloadStatus.cancelled, downloadedBytes: 0, speedBytesPerSec: 0));
    _pumpQueue();
  }

  Future<void> removeTask(String id) async {
    final task = state.where((t) => t.id == id).firstOrNull;
    if (task != null && task.localPath != null) {
      final f = File(task.localPath!);
      if (await f.exists()) await f.delete();
    }
    state = state.where((t) => t.id != id).toList();
    await _db.deleteDownloadTask(id);
  }

  Future<Map<String, dynamic>> installCompletedTask(DownloadTaskItem task) async {
    if (task.localPath == null) return {'started': false, 'reason': 'missing_file'};
    return _platform.installApk(task.localPath!);
  }

  @override
  void dispose() {
    _installSub?.cancel();
    for (final ct in _cancelTokens.values) {
      ct.cancel();
    }
    super.dispose();
  }
}

final downloadManagerProvider =
    StateNotifierProvider<DownloadManagerController, List<DownloadTaskItem>>((ref) {
  return DownloadManagerController(
    ref.read(localDbProvider),
    ref.read(platformServiceProvider),
    ref.read(backendApiProvider),
    ref,
  );
});

// ---------------------------------------------------------------------------
// GitHub-Based In-App Self-Updater Controller
// ---------------------------------------------------------------------------
class SelfUpdateState {
  final String currentVersion;
  final int currentBuildNumber;
  final bool isPlayStoreBuild;
  final bool checking;
  final SelfUpdateInfo? availableUpdate;
  final PlayUpdateStatus? playUpdate;
  final bool downloading;
  final double downloadProgress;
  final String? downloadedPath;
  final String? error;
  final bool dismissed;

  const SelfUpdateState({
    this.currentVersion = '1.0.0',
    this.currentBuildNumber = 1,
    this.isPlayStoreBuild = false,
    this.checking = false,
    this.availableUpdate,
    this.playUpdate,
    this.downloading = false,
    this.downloadProgress = 0,
    this.downloadedPath,
    this.error,
    this.dismissed = false,
  });

  bool get hasGithubUpdate =>
      availableUpdate != null && compareSemVer(availableUpdate!.latestVersion, currentVersion) > 0;

  SelfUpdateState copyWith({
    String? currentVersion,
    int? currentBuildNumber,
    bool? isPlayStoreBuild,
    bool? checking,
    SelfUpdateInfo? Function()? availableUpdate,
    PlayUpdateStatus? Function()? playUpdate,
    bool? downloading,
    double? downloadProgress,
    String? Function()? downloadedPath,
    String? Function()? error,
    bool? dismissed,
  }) =>
      SelfUpdateState(
        currentVersion: currentVersion ?? this.currentVersion,
        currentBuildNumber: currentBuildNumber ?? this.currentBuildNumber,
        isPlayStoreBuild: isPlayStoreBuild ?? this.isPlayStoreBuild,
        checking: checking ?? this.checking,
        availableUpdate: availableUpdate != null ? availableUpdate() : this.availableUpdate,
        playUpdate: playUpdate != null ? playUpdate() : this.playUpdate,
        downloading: downloading ?? this.downloading,
        downloadProgress: downloadProgress ?? this.downloadProgress,
        downloadedPath: downloadedPath != null ? downloadedPath() : this.downloadedPath,
        error: error != null ? error() : this.error,
        dismissed: dismissed ?? this.dismissed,
      );
}

class SelfUpdaterController extends StateNotifier<SelfUpdateState> {
  final GitHubApiService _github;
  final AndroidPlatformService _platform;
  final LocalDatabase _db;

  SelfUpdaterController(this._github, this._platform, this._db) : super(const SelfUpdateState());

  Future<void> initAndCheck({bool autoOnly = true}) async {
    final pkg = await PackageInfo.fromPlatform();
    final installInfo = await _platform.getSelfInstallInfo();
    final isPlay = installInfo['isPlayStoreInstall'] == true;

    state = state.copyWith(
      currentVersion: pkg.version,
      currentBuildNumber: int.tryParse(pkg.buildNumber) ?? 1,
      isPlayStoreBuild: isPlay,
    );
    await checkForUpdates(force: !autoOnly);
  }

  Future<void> checkForUpdates({bool force = false}) async {
    state = state.copyWith(checking: true, error: () => null, dismissed: force ? false : state.dismissed);
    try {
      if (state.isPlayStoreBuild) {
        final playStatus = await _platform.checkPlayUpdate();
        state = state.copyWith(checking: false, playUpdate: () => playStatus);
        if (playStatus.updateAvailable) return;
      }
      final rel = await _github.checkSelfRelease();
      state = state.copyWith(checking: false, availableUpdate: () => rel);
    } catch (e) {
      state = state.copyWith(checking: false, error: () => e.toString());
    }
  }

  Future<void> downloadAndInstallGithubUpdate() async {
    final update = state.availableUpdate;
    if (update == null) return;
    state = state.copyWith(downloading: true, downloadProgress: 0, error: () => null);
    try {
      final dir = await _db.getDownloadsDir();
      final outPath = p.join(dir.path, 'KadakStore-OSS-${update.tagName}.apk');
      await Dio().download(
        update.apkDownloadUrl,
        outPath,
        onReceiveProgress: (rec, total) {
          if (total > 0) {
            state = state.copyWith(downloadProgress: (rec / total).clamp(0.0, 1.0));
          }
        },
      );

      final inspected = await _platform.inspectApk(outPath, expectedSha256: update.apkSha256);
      if (inspected.isChecksumMismatch) {
        state = state.copyWith(
          downloading: false,
          error: () => 'Self-update APK failed SHA-256 integrity verification.',
        );
        return;
      }
      if (inspected.signatureConflict) {
        state = state.copyWith(
          downloading: false,
          error: () => 'Update APK signing key does not match the installed app signature.',
        );
        return;
      }

      state = state.copyWith(downloading: false, downloadProgress: 1.0, downloadedPath: () => outPath);
      await _platform.installApk(outPath);
    } catch (e) {
      state = state.copyWith(downloading: false, error: () => 'Update download failed: $e');
    }
  }

  void dismissDialog() {
    if (state.availableUpdate?.isMandatory == true) return;
    state = state.copyWith(dismissed: true);
  }
}

final selfUpdaterProvider = StateNotifierProvider<SelfUpdaterController, SelfUpdateState>((ref) {
  return SelfUpdaterController(
    ref.read(githubApiProvider),
    ref.read(platformServiceProvider),
    ref.read(localDbProvider),
  );
});
