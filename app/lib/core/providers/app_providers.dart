import 'dart:async';
import 'dart:io';
import 'package:app_links/app_links.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import '../logic/app_catalog_logic.dart';
import '../logic/catalog_logic.dart';
import '../logic/download_logic.dart';
import '../logic/download_resolve_logic.dart';
import '../logic/featured_logic.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/models.dart';
import '../network/app_catalog_service.dart';
import '../network/backend_api_service.dart';
import '../network/catalog_download_resolver.dart';
import '../network/firebase_service.dart';
import '../network/github_api_service.dart';
import '../platform/android_platform_service.dart';
import '../services/kadak_power_features.dart';
import '../storage/local_database.dart';
import '../storage/settings_controller.dart';
import '../theme/theme_models.dart';

final localDbProvider = Provider<LocalDatabase>((ref) => LocalDatabase());

final platformServiceProvider = Provider<AndroidPlatformService>(
  (ref) => AndroidPlatformService(),
);

final settingsProvider =
    StateNotifierProvider<SettingsController, AppPreferencesState>((ref) {
      return SettingsController();
    });

final githubApiProvider = Provider<GitHubApiService>((ref) {
  final settings = ref.read(settingsProvider.notifier);
  return GitHubApiService(readPat: settings.readGithubPat);
});

final appCatalogServiceProvider = Provider<AppCatalogService>(
  (ref) => AppCatalogService(),
);

/// Catalog app ka APK resolve (GitHub releases / F-Droid) taaki
/// download app ke andar hi ho — v3.15.0.
final catalogDownloadResolverProvider = Provider<CatalogDownloadResolver>(
  (ref) => CatalogDownloadResolver(ref.read(githubApiProvider)),
);

final firebaseServiceProvider = Provider<FirebaseService>(
  (ref) => FirebaseService(),
);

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
  }) => AuthState(
    user: user != null ? user() : this.user,
    loading: loading ?? this.loading,
    error: error != null ? error() : this.error,
  );
}

class AuthController extends StateNotifier<AuthState> {
  final BackendApiService _backend;
  final FirebaseService _firebase;
  final SettingsController _settings;
  StreamSubscription<Uri>? _linkSub;
  Timer? _syncDebounce;
  int _syncSeq = 0;

  /// Sabse bada theme ts jo sync ke liye queue ho chuka hai. Persist
  /// completion order ulta ho jaye toh purana hook baad mein aakar
  /// cloud ko purana nahi kar sakta.
  int _highestQueuedSyncTs = 0;
  Future<void> _syncChain = Future<void>.value();

  AuthController(this._backend, this._firebase, this._settings)
    : super(const AuthState()) {
    // Ek hi jagah se cloud sync: har local theme change (Settings,
    // Effects, Theme Studio, font, kahin se bhi) yahin se debounced
    // sync hota hai. Caller ko sync yaad rakhna nahi padta — pehle
    // aadhe callers sync bhoolte the aur restart par stale cloud
    // unki pasand kuchal deta tha.
    _settings.onThemeChanged = _scheduleCloudSync;
  }

  void _scheduleCloudSync(ThemeStudioConfig theme, int updatedAtMs) {
    final uid = state.user?.id;
    if (uid == null) return; // login par reconcile push karega
    if (updatedAtMs < _highestQueuedSyncTs) return; // purana hook, ignore
    _highestQueuedSyncTs = updatedAtMs;
    final seq = ++_syncSeq;
    _syncDebounce?.cancel();
    _syncDebounce = Timer(const Duration(milliseconds: 800), () {
      if (seq != _syncSeq) return; // latest-wins
      _enqueueSync(theme, updatedAtMs, uid: uid);
    });
  }

  /// Syncs ek ke baad ek chalte hain — purana sync baad mein land
  /// karke cloud ko purana nahi kar sakta.
  Future<void> _enqueueSync(
    ThemeStudioConfig theme,
    int? updatedAtMs, {
    String? uid,
  }) {
    if (updatedAtMs != null && updatedAtMs > _highestQueuedSyncTs) {
      _highestQueuedSyncTs = updatedAtMs;
    }
    // uid enqueue ke samay ka: account badal jaye toh pichhle user ki
    // pasand naye account par push nahi hogi.
    final owner = uid ?? state.user?.id;
    _syncChain = _syncChain.then(
      (_) => _pushTheme(theme, updatedAtMs, uid: owner),
    );
    return _syncChain;
  }

  Future<void> _pushTheme(
    ThemeStudioConfig theme,
    int? updatedAtMs, {
    String? uid,
  }) async {
    final user = state.user;
    if (user == null || (uid != null && uid != user.id)) return;
    if (_firebase.isReady) {
      try {
        await _firebase.saveThemePreferences(
          user.id,
          theme,
          updatedAtMs: updatedAtMs,
        );
      } catch (e) {
        // Chup nahi: local timestamp cloud se naya rahega, isliye
        // agle launch ka reconcile ise dobara push kar dega.
        debugPrint('KadakStore: theme cloud sync (Firebase) fail: $e');
      }
    }
    if (_backend.isConfigured) {
      try {
        await _backend.syncThemePreferences(theme, updatedAtMs: updatedAtMs);
      } catch (e) {
        debugPrint('KadakStore: theme cloud sync (backend) fail: $e');
      }
    }
  }

  /// Startup/login merge: remote sirf tab laagu jab sach mein naya
  /// ho; local naya ho (ya remote ho hi na) toh local cloud par push.
  Future<void> _reconcileTheme({
    required Future<({ThemeStudioConfig theme, int? updatedAtMs})?> Function()
    fetchRemote,
  }) async {
    ({ThemeStudioConfig theme, int? updatedAtMs})? remote;
    try {
      remote = await fetchRemote();
    } catch (e) {
      debugPrint('KadakStore: remote theme fetch fail: $e');
      return;
    }
    if (remote != null) {
      final applied = await _settings.applyRemoteThemeIfNewer(
        remote.theme,
        remote.updatedAtMs,
      );
      if (applied) return;
    }
    final local = _settings.current;
    if (local.themeUpdatedAtMs > 0) {
      await _enqueueSync(local.theme, local.themeUpdatedAtMs);
    }
  }

  Future<void> init() async {
    _listenDeepLinks();
    final fbReady = await _firebase.ensureInitialized();
    if (fbReady) {
      final fbUser = _firebase.currentStoreUser();
      if (fbUser != null) {
        state = state.copyWith(user: () => fbUser);
        await _reconcileTheme(
          fetchRemote: () => _firebase.fetchThemePreferences(fbUser.id),
        );
        return;
      }
    }
    if (!_backend.isConfigured) return;
    final tokens = await _settings.readJwtTokens();
    if (tokens.access == null) return;
    try {
      final me = await _backend.fetchMe();
      if (me != null) {
        state = state.copyWith(user: () => me);
        await _reconcileTheme(fetchRemote: _backend.fetchThemePreferences);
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

  String _friendlyAuthError(Object e) {
    if (e is FirebaseAuthException) {
      final msg = e.message ?? '';
      if (msg.contains('CONFIGURATION_NOT_FOUND')) {
        return 'Firebase Authentication is not enabled in Firebase Console (audiogatha) yet. Open Firebase Console → Authentication → Get Started → Enable Email/Password.';
      }
      switch (e.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Invalid email or password.';
        case 'email-already-in-use':
          return 'An account already exists for this email.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'operation-not-allowed':
          return 'Enable this sign-in method in Firebase Console → Authentication.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again in a moment.';
        default:
          return msg.isNotEmpty ? msg : 'Authentication failed (${e.code}).';
      }
    }
    if (e.toString().contains('CONFIGURATION_NOT_FOUND')) {
      return 'Firebase Authentication is not enabled in Firebase Console (audiogatha) yet. Open Firebase Console → Authentication → Get Started → Enable Email/Password.';
    }
    if (e is DioException) {
      final msg = e.response?.data is Map
          ? e.response!.data['error']?.toString()
          : e.message;
      return msg ?? 'Network request failed.';
    }
    return e.toString();
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(loading: true, error: () => null);
    try {
      final fbReady = await _firebase.ensureInitialized();
      if (fbReady) {
        final user = await _firebase.signInWithEmail(
          email: email,
          password: password,
        );
        state = AuthState(user: user, loading: false);
        unawaited(
          _reconcileTheme(
            fetchRemote: () => _firebase.isReady
                ? _firebase.fetchThemePreferences(user.id)
                : _backend.fetchThemePreferences(),
          ),
        );
        return true;
      }
      if (!_backend.isConfigured) {
        state = state.copyWith(
          loading: false,
          error: () => 'Firebase is not initialized yet.',
        );
        return false;
      }
      final user = await _backend.login(email: email, password: password);
      state = AuthState(user: user, loading: false);
      unawaited(
        _reconcileTheme(
          fetchRemote: () => _firebase.isReady
              ? _firebase.fetchThemePreferences(user.id)
              : _backend.fetchThemePreferences(),
        ),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: () => _friendlyAuthError(e),
      );
      return false;
    }
  }

  Future<bool> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    state = state.copyWith(loading: true, error: () => null);
    try {
      final fbReady = await _firebase.ensureInitialized();
      if (fbReady) {
        final user = await _firebase.signUpWithEmail(
          fullName: displayName.isNotEmpty ? displayName : username,
          email: email,
          password: password,
        );
        state = AuthState(user: user, loading: false);
        unawaited(
          _reconcileTheme(
            fetchRemote: () => _firebase.isReady
                ? _firebase.fetchThemePreferences(user.id)
                : _backend.fetchThemePreferences(),
          ),
        );
        return true;
      }
      if (!_backend.isConfigured) {
        state = state.copyWith(
          loading: false,
          error: () => 'Firebase is not initialized yet.',
        );
        return false;
      }
      final user = await _backend.register(
        email: email,
        password: password,
        username: username,
        displayName: displayName,
      );
      state = AuthState(user: user, loading: false);
      unawaited(
        _reconcileTheme(
          fetchRemote: () => _firebase.isReady
              ? _firebase.fetchThemePreferences(user.id)
              : _backend.fetchThemePreferences(),
        ),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: () => _friendlyAuthError(e),
      );
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(loading: true, error: () => null);
    try {
      final fbReady = await _firebase.ensureInitialized();
      if (!fbReady) {
        state = state.copyWith(
          loading: false,
          error: () => 'Firebase unavailable on this build.',
        );
        return false;
      }
      final user = await _firebase.signInWithGoogle();
      state = AuthState(user: user, loading: false);
      unawaited(
        _reconcileTheme(
          fetchRemote: () => _firebase.isReady
              ? _firebase.fetchThemePreferences(user.id)
              : _backend.fetchThemePreferences(),
        ),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: () => _friendlyAuthError(e),
      );
      return false;
    }
  }

  Future<bool> signInWithGithub() async {
    state = state.copyWith(loading: true, error: () => null);
    try {
      final fbReady = await _firebase.ensureInitialized();
      if (fbReady) {
        final user = await _firebase.signInWithGithub();
        state = AuthState(user: user, loading: false);
        unawaited(
          _reconcileTheme(
            fetchRemote: () => _firebase.isReady
                ? _firebase.fetchThemePreferences(user.id)
                : _backend.fetchThemePreferences(),
          ),
        );
        return true;
      }
      state = state.copyWith(
        loading: false,
        error: () => 'GitHub Sign-In requires Firebase Auth or Backend OAuth.',
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: () => _friendlyAuthError(e),
      );
      return false;
    }
  }

  Future<String?> sendPasswordReset(String email) async {
    try {
      final fbReady = await _firebase.ensureInitialized();
      if (!fbReady) return 'Password reset requires Firebase Auth.';
      await _firebase.sendPasswordReset(email);
      return null;
    } catch (e) {
      return _friendlyAuthError(e);
    }
  }

  Future<bool> completeGithubOAuth(String exchangeCode) async {
    if (!_backend.isConfigured) return false;
    state = state.copyWith(loading: true, error: () => null);
    try {
      final user = await _backend.exchangeGithubCode(exchangeCode);
      state = AuthState(user: user, loading: false);
      unawaited(
        _reconcileTheme(
          fetchRemote: () => _firebase.isReady
              ? _firebase.fetchThemePreferences(user.id)
              : _backend.fetchThemePreferences(),
        ),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: () => 'GitHub OAuth failed: $e',
      );
      return false;
    }
  }

  /// Manual/explicit sync (Auth screen button). Aam theme changes
  /// ko ye bulana nahi padta — SettingsController hook khud karta hai.
  Future<void> syncThemeToCloud(ThemeStudioConfig theme) async {
    _syncDebounce?.cancel();
    _syncSeq++;
    await _enqueueSync(theme, _settings.current.themeUpdatedAtMs);
  }

  Future<void> logout() async {
    // Pending debounced sync naye account par na jaaye.
    _syncDebounce?.cancel();
    _syncSeq++;
    await _firebase.signOut();
    await _backend.logout();
    state = const AuthState();
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    _syncDebounce?.cancel();
    if (_settings.onThemeChanged == _scheduleCloudSync) {
      _settings.onThemeChanged = null;
    }
    super.dispose();
  }
}

final authProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(
    ref.read(backendApiProvider),
    ref.read(firebaseServiceProvider),
    ref.read(settingsProvider.notifier),
  );
});

// ---------------------------------------------------------------------------
// Catalog, Favorites, Collections & Installed Packages Controller
// ---------------------------------------------------------------------------
class CatalogState {
  final DiscoverFeed feed;

  /// Poori merged library (website catalog 278 + snapshot/live apps).
  /// Feed rails iske chhote hisse hain; browse/search isi se chalta hai
  /// taaki koi catalog app rail cap ki wajah se gayab na ho.
  final List<StoreApp> catalogApps;
  final List<String> latestPostSlugs;
  final List<String> trendingSlugs;

  /// v3.15.0 daily trending crown: website catalog ka aaj ka
  /// top-3 (rank order) + uski tareekh. Arena Today podium isi se.
  final List<String> trendingTop3Slugs;
  final String? trendingDate;

  /// v3.15.0 catalog featured/headline (untilDate expiry build
  /// par check hoti hai; na ho toh home bilkul pehle jaisa).
  final FeaturedApp? featured;
  final CatalogHeadline? headline;
  final List<CatalogReel> reels;
  final Set<String> favoriteIds;
  final List<UserCollection> collections;
  final Map<String, InstalledPackageInfo> installedPackages;
  final List<String> watchedRepos;
  final int deviceSdk;
  final List<String> deviceAbis;
  final bool loading;
  final bool refreshing;
  final String? error;
  final String dataSource; // cache | github | backend
  final DateTime? lastSyncedAt;

  CatalogState({
    this.feed = const DiscoverFeed(),
    this.catalogApps = const [],
    this.latestPostSlugs = const [],
    this.trendingSlugs = const [],
    this.trendingTop3Slugs = const [],
    this.trendingDate,
    this.featured,
    this.headline,
    this.reels = const [],
    this.favoriteIds = const {},
    this.collections = const [],
    this.installedPackages = const {},
    this.watchedRepos = const [],
    this.deviceSdk = 34,
    this.deviceAbis = const ['arm64-v8a'],
    this.loading = true,
    this.refreshing = false,
    this.error,
    this.dataSource = 'cache',
    this.lastSyncedAt,
    List<StoreApp>? allKnownAppsCache,
    List<StoreApp>? appsWithUpdatesCache,
  }) : _allKnownAppsCache = allKnownAppsCache,
       _appsWithUpdatesCache = appsWithUpdatesCache;

  // Derived-list caches. Identity-stable while [feed]/[installedPackages]
  // are unchanged, so Riverpod `.select()` on these getters does not
  // rebuild watchers on unrelated state ticks (loading, favorites, ...).
  // [copyWith] only carries a cache forward when its inputs are identical.
  List<StoreApp>? _allKnownAppsCache;
  List<StoreApp>? _appsWithUpdatesCache;

  List<StoreApp> get appsWithUpdates {
    final cached = _appsWithUpdatesCache;
    if (cached != null) return cached;
    final result = List<StoreApp>.unmodifiable(
      allKnownApps.where((app) {
        if (app.packageName == null ||
            app.latestVersion == null ||
            !app.downloadAvailable) {
          return false;
        }
        final inst = installedPackages[app.packageName!];
        return inst != null &&
            compareSemVer(app.latestVersion!, inst.versionName) > 0;
      }),
    );
    _appsWithUpdatesCache = result;
    return result;
  }

  List<StoreApp> get allKnownApps {
    final cached = _allKnownAppsCache;
    if (cached != null) return cached;
    // Poori library pehle (catalog ke saare apps), phir feed rails —
    // tracked/backend apps jo sirf rail mein hain woh bhi aa jayein.
    // Duplicate-safe merge: same repo/package under different ids
    // collapses to one entry, catalog wali pehchan jeet-ti hai.
    final result = List<StoreApp>.unmodifiable(
      mergeLibraryApps([
        catalogApps,
        feed.spotlight,
        feed.dailyRadar,
        feed.recentlyReleased,
        feed.recentlyUpdated,
        feed.trending,
        feed.popular,
        feed.hiddenGems,
        feed.devPicks,
      ]).apps,
    );
    _allKnownAppsCache = result;
    return result;
  }

  CatalogState copyWith({
    DiscoverFeed? feed,
    List<StoreApp>? catalogApps,
    List<String>? latestPostSlugs,
    List<String>? trendingSlugs,
    List<String>? trendingTop3Slugs,
    String? Function()? trendingDate,
    FeaturedApp? Function()? featured,
    CatalogHeadline? Function()? headline,
    List<CatalogReel>? reels,
    Set<String>? favoriteIds,
    List<UserCollection>? collections,
    Map<String, InstalledPackageInfo>? installedPackages,
    List<String>? watchedRepos,
    int? deviceSdk,
    List<String>? deviceAbis,
    bool? loading,
    bool? refreshing,
    String? Function()? error,
    String? dataSource,
    DateTime? lastSyncedAt,
  }) => CatalogState(
    feed: feed ?? this.feed,
    catalogApps: catalogApps ?? this.catalogApps,
    latestPostSlugs: latestPostSlugs ?? this.latestPostSlugs,
    trendingSlugs: trendingSlugs ?? this.trendingSlugs,
    trendingTop3Slugs: trendingTop3Slugs ?? this.trendingTop3Slugs,
    trendingDate: trendingDate != null ? trendingDate() : this.trendingDate,
    featured: featured != null ? featured() : this.featured,
    headline: headline != null ? headline() : this.headline,
    reels: reels ?? this.reels,
    favoriteIds: favoriteIds ?? this.favoriteIds,
    collections: collections ?? this.collections,
    installedPackages: installedPackages ?? this.installedPackages,
    watchedRepos: watchedRepos ?? this.watchedRepos,
    deviceSdk: deviceSdk ?? this.deviceSdk,
    deviceAbis: deviceAbis ?? this.deviceAbis,
    loading: loading ?? this.loading,
    refreshing: refreshing ?? this.refreshing,
    error: error != null ? error() : this.error,
    dataSource: dataSource ?? this.dataSource,
    lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    // Invalidate derived caches exactly when their inputs change.
    allKnownAppsCache:
        identical(feed ?? this.feed, this.feed) &&
            identical(catalogApps ?? this.catalogApps, this.catalogApps)
        ? _allKnownAppsCache
        : null,
    appsWithUpdatesCache:
        identical(feed ?? this.feed, this.feed) &&
            identical(catalogApps ?? this.catalogApps, this.catalogApps) &&
            identical(
              installedPackages ?? this.installedPackages,
              this.installedPackages,
            )
        ? _appsWithUpdatesCache
        : null,
  );
}

class CatalogController extends StateNotifier<CatalogState> {
  final LocalDatabase _db;
  final GitHubApiService _github;
  final BackendApiService _backend;
  final AndroidPlatformService _platform;
  final AppCatalogService _catalogService;
  final Ref _ref;

  /// Abhi ka website catalog (bundled/cache/remote, jo naya ho).
  AppCatalogData _catalogData = const AppCatalogData();

  CatalogController(
    this._db,
    this._github,
    this._backend,
    this._platform,
    this._catalogService,
    this._ref,
  ) : super(CatalogState());

  /// Catalog + baaki sources ko ek library mein merge karke state mein
  /// lagao. Catalog sabse upar: real icon, Hinglish guide/limit aur
  /// resolved APK wahi se aata hai; snapshot/live sirf khaali jagah
  /// bharta hai (stars, screenshots, license).
  Future<void> _applyLibrary(
    List<List<StoreApp>> priorityLists, {
    required String dataSource,
    bool refreshing = false,
  }) async {
    final merged = mergeLibraryApps(priorityLists);
    // Purane snapshot-id wale favorites catalog slug par remap karo,
    // taaki user ke bookmark merge ke baad gayab na hon.
    var favs = state.favoriteIds;
    if (merged.idAliases.isNotEmpty) {
      final remapped = <String>{};
      for (final id in favs) {
        final next = merged.idAliases[id] ?? id;
        remapped.add(next);
        if (next != id) {
          await _db.setFavorite(next, true);
          await _db.setFavorite(id, false);
        }
      }
      favs = remapped;
    }
    state = state.copyWith(
      feed: buildCatalogFeed(
        merged.apps,
        latestPostSlugs: _catalogData.latestPostSlugs,
        trendingSlugs: _catalogData.trendingSlugs,
      ),
      catalogApps: merged.apps,
      latestPostSlugs: _catalogData.latestPostSlugs,
      trendingSlugs: _catalogData.trendingSlugs,
      trendingTop3Slugs: _catalogData.trendingTop3Slugs,
      trendingDate: () => _catalogData.trendingDate,
      featured: () => _catalogData.featured,
      headline: () => _catalogData.headline,
      reels: _catalogData.reels,
      favoriteIds: favs,
      loading: false,
      refreshing: refreshing,
      dataSource: dataSource,
      lastSyncedAt: DateTime.now(),
    );
  }

  Future<void> init() async {
    final favs = await _db.getLocalFavorites();
    final watched = await _db.getWatchedRepos();
    final devInfo = await _platform.getDeviceInfo();
    final sdk = (devInfo['sdkInt'] as num?)?.toInt() ?? 34;
    final abis =
        (devInfo['supportedAbis'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        const ['arm64-v8a'];

    // Website catalog pehle: bundled asset/cache se turant, bina network.
    _catalogData = await _catalogService.loadLocal();

    var cached = await _db.loadCachedApps();
    if (cached.isEmpty) {
      cached = await _github.loadBundledSeedApps();
      if (cached.isNotEmpty) {
        await _db.cacheApps(cached);
      }
    }
    state = state.copyWith(
      favoriteIds: favs,
      watchedRepos: watched,
      deviceSdk: sdk,
      deviceAbis: abis,
    );
    if (_catalogData.apps.isNotEmpty || cached.isNotEmpty) {
      await _applyLibrary([
        _catalogData.apps,
        cached,
      ], dataSource: _catalogData.apps.isNotEmpty ? 'catalog' : 'seed');
    }
    await refreshInstalledPackages();
    await refreshFeed();
  }

  // #8: Track Any GitHub Repo
  Future<StoreApp?> trackGithubRepo(String rawInput) async {
    var cleaned = rawInput.trim();
    cleaned = cleaned.replaceFirst(
      RegExp(r'^https?://github\.com/', caseSensitive: false),
      '',
    );
    cleaned = cleaned
        .replaceAll(RegExp(r'\.git$'), '')
        .replaceAll(RegExp(r'/+$'), '');
    final parts = cleaned.split('/').where((s) => s.isNotEmpty).toList();
    if (parts.length < 2) return null;
    final fullName = '${parts[0]}/${parts[1]}';
    final app = await _github.fetchRepoFull(fullName);
    if (app == null) return null;
    await _db.addWatchedRepo(app.fullName);
    await _db.cacheApps([app]);
    state = state.copyWith(
      watchedRepos: {app.fullName, ...state.watchedRepos}.toList(),
    );
    // Library mein merge: repo catalog mein pehle se ho toh catalog wali
    // pehchan (slug, real icon, guide) banti hai, duplicate nahi.
    await _applyLibrary([
      _catalogData.apps,
      [app],
      state.catalogApps,
    ], dataSource: state.dataSource);
    return state.allKnownApps
            .where(
              (a) => a.fullName.toLowerCase() == app.fullName.toLowerCase(),
            )
            .firstOrNull ??
        app;
  }

  Future<void> removeWatchedRepo(String fullName) async {
    await _db.removeWatchedRepo(fullName);
    state = state.copyWith(
      watchedRepos: state.watchedRepos
          .where((r) => r.toLowerCase() != fullName.toLowerCase())
          .toList(),
    );
  }

  // #9: Export & Restore "My App Setup"
  String exportSetupBackup() {
    final installedIds = state.allKnownApps
        .where(
          (a) =>
              a.packageName != null &&
              state.installedPackages.containsKey(a.packageName),
        )
        .map((a) => a.id)
        .toList();
    return encodeSetupBackup(
      favoriteIds: state.favoriteIds.toList(),
      watchedRepos: state.watchedRepos,
      installedIds: installedIds,
    );
  }

  Future<int> restoreSetupBackup(String rawJson) async {
    final parsed = decodeSetupBackup(rawJson);
    if (parsed == null) return -1;
    var restoredCount = 0;
    for (final favId in parsed.favoriteIds) {
      if (!state.favoriteIds.contains(favId)) {
        await toggleFavorite(favId);
        restoredCount++;
      }
    }
    for (final repo in parsed.watchedRepos) {
      final fetched = await trackGithubRepo(repo);
      if (fetched != null) restoredCount++;
    }
    return restoredCount;
  }

  Future<void> refreshInstalledPackages() async {
    final hints = state.allKnownApps
        .map((a) => a.packageName)
        .whereType<String>()
        .toList();
    final installed = await _platform.getInstalledPackages(hints: hints);
    state = state.copyWith(installedPackages: installed);
  }

  Future<void> refreshFeed() async {
    state = state.copyWith(refreshing: true, error: () => null);
    try {
      // Remote catalog naya ho toh woh; warna bundled/cache wala hi.
      _catalogData = await _catalogService.fetchRemoteIfNewer(_catalogData);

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

      final snapshotApps = dedupeCatalogApps([
        feed.spotlight,
        feed.dailyRadar,
        feed.recentlyReleased,
        feed.recentlyUpdated,
        feed.trending,
        feed.popular,
        feed.hiddenGems,
        feed.devPicks,
      ]);
      // User ke tracked repo refresh ke baad bhi library mein rahein.
      final watchedLower = state.watchedRepos
          .map((r) => r.toLowerCase())
          .toSet();
      final trackedApps = state.catalogApps
          .where((a) => watchedLower.contains(a.fullName.toLowerCase()))
          .toList();

      if (_catalogData.apps.isNotEmpty || snapshotApps.isNotEmpty) {
        await _applyLibrary(
          [_catalogData.apps, snapshotApps, trackedApps],
          dataSource: _catalogData.apps.isNotEmpty ? 'catalog+$source' : source,
        );
        await _db.cacheApps(state.catalogApps);
      } else {
        state = state.copyWith(loading: false, refreshing: false);
      }
      await refreshInstalledPackages();
      await checkTrackedAppsForUpdates();
      await syncUserCloudData();
    } catch (e) {
      state = state.copyWith(
        loading: false,
        refreshing: false,
        // Catalog pehle se load hai toh library chalti rahegi; error
        // sirf tab dikhao jab dikhane ko kuch hai hi nahi.
        error: () => state.catalogApps.isEmpty
            ? 'Catalog sync nahi ho paya — internet check karke phir try karo. ($e)'
            : null,
      );
    }
  }

  Future<void> checkTrackedAppsForUpdates() async {
    final tracked = state.allKnownApps
        .where((app) {
          if (app.fullName.isEmpty) {
            return false; // sirf GitHub repo refresh hota hai
          }
          final isInstalled =
              app.packageName != null &&
              state.installedPackages.containsKey(app.packageName);
          final isFav = state.favoriteIds.contains(app.id);
          return isInstalled || isFav;
        })
        .take(10)
        .toList();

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
      // Naya release library mein bhi dikhe (catalog pehchan bani rahe,
      // APK bundle naya release jeet-ta hai).
      await _applyLibrary([
        state.catalogApps,
        refreshed,
      ], dataSource: state.dataSource);
      final updates = state.appsWithUpdates;
      if (updates.isNotEmpty &&
          _ref.read(settingsProvider).downloadNotifications) {
        await _platform.showDownloadNotification(
          id: 9500,
          title: '${updates.length} Open-Source App Update(s) Available',
          subtitle: updates
              .map((a) => '${a.name} v${a.latestVersion}')
              .take(3)
              .join(', '),
          progress: 100,
          ongoing: false,
        );
      }
    }
  }

  Future<void> syncUserCloudData() async {
    final user = _ref.read(authProvider).user;
    if (user == null) return;
    final fb = _ref.read(firebaseServiceProvider);
    if (fb.isReady) {
      try {
        final favs = await fb.fetchFavoriteIds(user.id);
        final cols = await fb.fetchCollections(user.id);
        state = state.copyWith(
          favoriteIds: {...state.favoriteIds, ...favs},
          collections: cols,
        );
      } catch (_) {}
    }
    if (_backend.isConfigured) {
      try {
        final [favs, cols] = await Future.wait([
          _backend.fetchFavorites(),
          _backend.fetchCollections(),
        ]);
        final mergedFavs = {
          ...state.favoriteIds,
          ...(favs as List<StoreApp>).map((a) => a.id),
        };
        state = state.copyWith(
          favoriteIds: mergedFavs,
          collections: cols as List<UserCollection>,
        );
      } catch (_) {}
    }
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

    final user = _ref.read(authProvider).user;
    if (user == null) return;
    final fb = _ref.read(firebaseServiceProvider);
    if (fb.isReady) {
      fb.setFavorite(user.id, appId, adding).catchError((_) {});
    }
    if (_backend.isConfigured) {
      _backend.setFavorite(appId, adding).catchError((_) {});
    }
  }

  Future<UserCollection?> createUserCollection(String name) async {
    final user = _ref.read(authProvider).user;
    if (user == null) return null;
    final fb = _ref.read(firebaseServiceProvider);
    UserCollection? created;
    if (fb.isReady) {
      created = await fb.createCollection(user.id, name);
    } else if (_backend.isConfigured) {
      created = await _backend.createCollection(name);
    }
    await syncUserCloudData();
    return created;
  }

  Future<void> addAppToUserCollection(String collectionId, String appId) async {
    final user = _ref.read(authProvider).user;
    if (user == null) return;
    final fb = _ref.read(firebaseServiceProvider);
    if (fb.isReady) {
      await fb.addAppToCollection(user.id, collectionId, appId);
    } else if (_backend.isConfigured) {
      await _backend.addAppToCollection(collectionId, appId);
    }
    await syncUserCloudData();
  }

  Future<void> deleteUserCollection(String collectionId) async {
    final user = _ref.read(authProvider).user;
    if (user == null) return;
    final fb = _ref.read(firebaseServiceProvider);
    if (fb.isReady) {
      await fb.deleteCollection(user.id, collectionId);
    } else if (_backend.isConfigured) {
      await _backend.deleteCollection(collectionId);
    }
    await syncUserCloudData();
  }

  Future<void> postAppReview({
    required String appId,
    required int rating,
    required String title,
    required String body,
    required String appVersion,
  }) async {
    final user = _ref.read(authProvider).user;
    if (user == null) return;
    final fb = _ref.read(firebaseServiceProvider);
    if (fb.isReady) {
      await fb.postAppReview(
        appId: appId,
        user: user,
        rating: rating,
        title: title,
        body: body,
        appVersion: appVersion,
      );
    }
    if (_backend.isConfigured) {
      await _backend.postReview(
        appId: appId,
        rating: rating,
        title: title,
        body: body,
        appVersion: appVersion,
      );
    }
  }

  Future<StoreApp?> loadFullAppDetails(StoreApp base) async {
    StoreApp resolved = base;
    if (_backend.isConfigured) {
      try {
        resolved = await _backend.getAppDetails(base.id);
      } catch (_) {}
    } else if (classifyCatalogDownload(base) ==
        CatalogDownloadKind.resolvableFdroid) {
      // F-Droid catalog app: package se asal APK resolve karo
      // taaki Download button app ke andar hi chale.
      try {
        final resolvedFdroid = await _ref
            .read(catalogDownloadResolverProvider)
            .resolve(base);
        if (resolvedFdroid != null) resolved = resolvedFdroid;
      } catch (_) {}
    } else if (base.fullName.isNotEmpty) {
      try {
        final fresh = await _github.fetchRepoFull(
          base.fullName,
          hints: {
            'category': base.category,
            'featured': base.isFeatured,
            'hiddenGem': base.isHiddenGem,
            'devPick': base.isDevPick,
          },
        );
        if (fresh != null) resolved = fresh;
      } catch (_) {}
    }

    // Catalog pehchan (slug, real icon, Hinglish guide/limit, official
    // link) fresh GitHub/backend data se mitni nahi chahiye: base upar,
    // fresh sirf khaali jagah + naya release bharta hai.
    if (!identical(resolved, base)) {
      resolved = mergeStoreApps(base, resolved);
    }

    final fb = _ref.read(firebaseServiceProvider);
    if (fb.isReady) {
      try {
        final fbReviews = await fb.fetchAppReviews(resolved.id);
        if (fbReviews.isNotEmpty) {
          final merged = [...fbReviews, ...resolved.reviews];
          final avg =
              merged.fold<int>(0, (s, r) => s + r.rating) / merged.length;
          resolved = resolved.copyWith(
            avgRating: avg,
            reviewCount: merged.length,
            reviews: merged,
          );
        }
      } catch (_) {}
    }
    await _db.cacheApps([resolved]);
    return resolved;
  }

  /// Catalog app ka APK resolve karke state mein bhi bhar do —
  /// phir home/search/card se bhi seedha in-app download hoga.
  /// Resolve na ho toh null (UI official link saaf label se).
  Future<StoreApp?> resolveCatalogApp(StoreApp app) async {
    if (app.downloadAvailable) return app;
    if (!canResolveInApp(app)) return null;
    final resolved = await _ref
        .read(catalogDownloadResolverProvider)
        .resolve(app);
    if (resolved == null || !resolved.downloadAvailable) return null;
    applyResolvedApp(resolved);
    await _db.cacheApps([resolved]);
    return resolved;
  }

  void applyResolvedApp(StoreApp resolved) {
    List<StoreApp> swap(List<StoreApp> list) => [
      for (final a in list) a.id == resolved.id ? mergeStoreApps(a, resolved) : a,
    ];
    final feed = state.feed;
    state = state.copyWith(
      catalogApps: swap(state.catalogApps),
      feed: DiscoverFeed(
        spotlight: swap(feed.spotlight),
        dailyRadar: swap(feed.dailyRadar),
        recentlyReleased: swap(feed.recentlyReleased),
        recentlyUpdated: swap(feed.recentlyUpdated),
        trending: swap(feed.trending),
        popular: swap(feed.popular),
        hiddenGems: swap(feed.hiddenGems),
        devPicks: swap(feed.devPicks),
        categories: feed.categories,
      ),
    );
  }
}

/// Owner ka local featured/headline (admin screen se save kiya).
/// Sach: ye SIRF is phone par dikhta hai — sab users ke liye
/// website catalog.json mein featured/headline daalna padega
/// (admin screen se export/share hota hai). Catalog wala promo
/// active ho toh wahi jeet-ta hai, local uske peeche rehta hai.
class OwnerPromoState {
  final FeaturedApp? featured;
  final CatalogHeadline? headline;
  const OwnerPromoState({this.featured, this.headline});
}

class OwnerPromoController extends StateNotifier<OwnerPromoState> {
  static const featuredKey = 'owner_featured_json_v1';
  static const headlineKey = 'owner_headline_json_v1';

  OwnerPromoController() : super(const OwnerPromoState()) {
    load();
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final featuredRaw = prefs.getString(featuredKey);
      final headlineRaw = prefs.getString(headlineKey);
      state = OwnerPromoState(
        featured: featuredRaw == null
            ? null
            : parseFeatured(jsonDecode(featuredRaw)),
        headline: headlineRaw == null
            ? null
            : parseHeadline(jsonDecode(headlineRaw)),
      );
    } catch (_) {
      // Kharab local data par promo khaali — home pehle jaisa.
    }
  }

  Future<void> saveFeatured(FeaturedApp? featured) async {
    final prefs = await SharedPreferences.getInstance();
    if (featured == null) {
      await prefs.remove(featuredKey);
    } else {
      await prefs.setString(featuredKey, jsonEncode(featured.toCatalogJson()));
    }
    state = OwnerPromoState(featured: featured, headline: state.headline);
  }

  Future<void> saveHeadline(CatalogHeadline? headline) async {
    final prefs = await SharedPreferences.getInstance();
    if (headline == null) {
      await prefs.remove(headlineKey);
    } else {
      await prefs.setString(headlineKey, jsonEncode(headline.toCatalogJson()));
    }
    state = OwnerPromoState(featured: state.featured, headline: headline);
  }
}

final ownerPromoProvider =
    StateNotifierProvider<OwnerPromoController, OwnerPromoState>(
      (ref) => OwnerPromoController(),
    );

final catalogProvider = StateNotifierProvider<CatalogController, CatalogState>((
  ref,
) {
  return CatalogController(
    ref.read(localDbProvider),
    ref.read(githubApiProvider),
    ref.read(backendApiProvider),
    ref.read(platformServiceProvider),
    ref.read(appCatalogServiceProvider),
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
  StreamSubscription<BackgroundDownloadEvent>? _downloadSub;

  /// Task jo native foreground service ke paas hai (background mein
  /// asal download wahi karti hai).
  final Set<String> _handedToNative = {};
  final Set<String> _starting = {};
  final Map<String, int> _retryCounts = {};
  final Set<String> _retryPending = {};
  final Map<String, Timer> _timers = {};
  final Map<String, DateTime> _lastDbSave = {};

  DownloadManagerController(this._db, this._platform, this._backend, this._ref)
    : super(const []);

  Future<void> init() async {
    final saved = await _db.loadDownloadTasks();
    state = saved;
    _installSub = _platform.installEventsStream.listen((event) {
      if (event['event'] == 'installed' || event['event'] == 'updated') {
        _ref.read(catalogProvider.notifier).refreshInstalledPackages();
        // Installer se wapas: matching installing task ab completed hai
        // (app asal mein installed ho gaya, Open button catalog se aayega).
        final pkg = event['packageName'] ?? '';
        for (final task in state) {
          if (task.status == DownloadStatus.installing &&
              task.detectedPackageName == pkg) {
            _timers.remove('install-${task.id}')?.cancel();
            _updateTask(
              task.copyWith(
                status: DownloadStatus.completed,
                installStartedAt: () => null,
              ),
            );
            // Auto-Clean: asal install ho gaya, tabhi APK hatao.
            // Rollback Vault copy pehle hi save hai.
            if (_ref.read(settingsProvider).autoCleanInstallerApks &&
                task.localPath != null) {
              final f = File(task.localPath!);
              unawaited(
                f.exists().then((exists) async {
                  if (exists) await f.delete().catchError((_) => f);
                }),
              );
            }
          }
        }
      }
    });
    _downloadSub = _platform.downloadEventsStream.listen(
      _onBackgroundEvent,
      onError: (_) {},
    );
    await _reconcileWithNative();
    _recheckInstallingTasks();
    _pumpQueue();
  }

  /// App band hone ke dauraan native service ne jo kiya, woh DB wali
  /// haalat se mila lo: chal raha hai toh downloading, poora ho gaya
  /// toh verify, ruk gaya toh paused/failed sach ke saath.
  Future<void> _reconcileWithNative() async {
    List<Map<String, dynamic>> native;
    try {
      native = await _platform.getBackgroundDownloadState();
    } catch (_) {
      native = const [];
    }
    final byId = {for (final e in native) e['taskId']?.toString() ?? '': e};
    for (final task in [...state]) {
      final entry = byId[task.id];
      if (entry == null) {
        if (task.status == DownloadStatus.downloading ||
            task.status == DownloadStatus.verifying) {
          _updateTask(
            task.copyWith(
              status: DownloadStatus.paused,
              speedBytesPerSec: 0,
              waitingForWifi: false,
              errorMessage:
                  'App band hone se download ruk gaya tha — Resume dabao, wahi se aage badhega.',
            ),
          );
        } else if (task.waitingForWifi) {
          // Native registry mein nahi hai; pump dobara bhejega.
          _updateTask(task.copyWith(waitingForWifi: false));
        }
        continue;
      }
      final nativeStatus = entry['status']?.toString() ?? '';
      final nativeBytes =
          (entry['downloadedBytes'] as num?)?.toInt() ?? task.downloadedBytes;
      final nativeTotal =
          (entry['totalBytes'] as num?)?.toInt() ?? task.totalBytes;
      switch (nativeStatus) {
        case 'downloading':
          _handedToNative.add(task.id);
          _updateTask(
            task.copyWith(
              status: DownloadStatus.downloading,
              downloadedBytes: nativeBytes,
              totalBytes: nativeTotal > 0 ? nativeTotal : task.totalBytes,
              waitingForWifi: false,
              errorMessage: null,
            ),
          );
        case 'waiting_wifi':
          _handedToNative.add(task.id);
          _updateTask(
            task.copyWith(
              status: DownloadStatus.queued,
              downloadedBytes: nativeBytes,
              waitingForWifi: true,
              errorMessage: null,
            ),
          );
        case 'paused':
          if (task.status != DownloadStatus.completed &&
              task.status != DownloadStatus.installing) {
            _updateTask(
              task.copyWith(
                status: DownloadStatus.paused,
                downloadedBytes: nativeBytes,
                speedBytesPerSec: 0,
                waitingForWifi: false,
                errorMessage: entry['error']?.toString(),
              ),
            );
          }
        case 'completed':
          if (task.status == DownloadStatus.completed ||
              task.status == DownloadStatus.installing) {
            await _platform.ackBackgroundDownload(task.id);
          } else {
            // App band tha, download poora ho gaya — ab verify karo.
            final done = task.copyWith(
              downloadedBytes: nativeBytes,
              totalBytes: nativeTotal > 0 ? nativeTotal : nativeBytes,
              waitingForWifi: false,
            );
            _updateTask(done);
            unawaited(_verifyAndComplete(done));
          }
        case 'failed':
          if (isActiveDownloadStatus(task.status)) {
            _updateTask(
              task.copyWith(
                status: DownloadStatus.failed,
                downloadedBytes: nativeBytes,
                speedBytesPerSec: 0,
                waitingForWifi: false,
                errorMessage:
                    entry['error']?.toString() ?? 'Download fail ho gaya',
              ),
            );
          }
          await _platform.ackBackgroundDownload(task.id);
        case 'cancelled':
          if (task.status != DownloadStatus.cancelled) {
            _updateTask(
              task.copyWith(
                status: DownloadStatus.cancelled,
                downloadedBytes: 0,
                speedBytesPerSec: 0,
                waitingForWifi: false,
              ),
            );
          }
          await _platform.ackBackgroundDownload(task.id);
      }
    }
  }

  /// Installing haalat hamesha ke liye atakni nahi chahiye: package
  /// installed mil gaya ya samay nikal gaya toh wapas completed
  /// (Install phir dab sakta hai).
  void _recheckInstallingTasks() {
    for (final task in [...state]) {
      if (task.status != DownloadStatus.installing) continue;
      final started = task.installStartedAt;
      final age = started == null
          ? const Duration(days: 1)
          : DateTime.now().difference(started);
      if (age > const Duration(seconds: 150)) {
        _updateTask(
          task.copyWith(
            status: DownloadStatus.completed,
            installStartedAt: () => null,
          ),
        );
      } else {
        _scheduleInstallRecheck(task.id, const Duration(seconds: 150) - age);
      }
    }
  }

  void _scheduleInstallRecheck(String taskId, Duration delay) {
    _timers.remove('install-$taskId')?.cancel();
    _timers['install-$taskId'] = Timer(delay, () {
      final task = state.where((t) => t.id == taskId).firstOrNull;
      if (task == null || task.status != DownloadStatus.installing) return;
      _ref.read(catalogProvider.notifier).refreshInstalledPackages();
      _updateTask(
        task.copyWith(
          status: DownloadStatus.completed,
          installStartedAt: () => null,
        ),
      );
    });
  }

  void _updateTask(DownloadTaskItem updated, {bool saveToDb = true}) {
    final idx = state.indexWhere((t) => t.id == updated.id);
    if (idx == -1) {
      state = [updated, ...state];
    } else {
      final copy = [...state];
      copy[idx] = updated;
      state = copy;
    }
    if (saveToDb) {
      _lastDbSave[updated.id] = DateTime.now();
      _db.saveDownloadTask(updated);
    }
  }

  DownloadTaskItem? _taskById(String id) =>
      state.where((t) => t.id == id).firstOrNull;

  /// Native service ke asal events — progress hamesha asal bytes se.
  void _onBackgroundEvent(BackgroundDownloadEvent event) {
    final task = _taskById(event.taskId);
    if (task == null) return;
    switch (event.event) {
      case 'started':
        _handedToNative.add(task.id);
        _updateTask(
          task.copyWith(
            status: DownloadStatus.downloading,
            waitingForWifi: false,
            errorMessage: null,
          ),
        );
      case 'waiting_wifi':
        _handedToNative.add(task.id);
        _updateTask(
          task.copyWith(
            status: DownloadStatus.queued,
            downloadedBytes: event.downloadedBytes,
            waitingForWifi: true,
            speedBytesPerSec: 0,
            errorMessage: null,
          ),
        );
      case 'progress':
        final lastSave = _lastDbSave[task.id];
        final saveDue =
            lastSave == null ||
            DateTime.now().difference(lastSave) > const Duration(seconds: 2);
        _updateTask(
          task.copyWith(
            status: DownloadStatus.downloading,
            downloadedBytes: event.downloadedBytes,
            totalBytes: event.totalBytes > 0
                ? event.totalBytes
                : task.totalBytes,
            speedBytesPerSec: event.speedBytesPerSec,
            supportsRange: event.supportsRange,
            waitingForWifi: false,
            errorMessage: null,
          ),
          saveToDb: saveDue,
        );
      case 'paused':
        _handedToNative.remove(task.id);
        _updateTask(
          task.copyWith(
            status: DownloadStatus.paused,
            downloadedBytes: event.downloadedBytes,
            speedBytesPerSec: 0,
            waitingForWifi: false,
            errorMessage: event.error,
          ),
        );
        _pumpQueue();
      case 'completed':
        _handedToNative.remove(task.id);
        _retryCounts.remove(task.id);
        final done = task.copyWith(
          downloadedBytes: event.downloadedBytes,
          totalBytes: event.totalBytes > 0
              ? event.totalBytes
              : event.downloadedBytes,
          speedBytesPerSec: 0,
          waitingForWifi: false,
          errorMessage: null,
        );
        _updateTask(done);
        unawaited(_verifyAndComplete(done));
        _pumpQueue();
      case 'failed':
        _handedToNative.remove(task.id);
        final retries = _retryCounts[task.id] ?? 0;
        if (shouldAutoRetryDownload(
          retryable: event.retryable,
          retriesSoFar: retries,
        )) {
          _retryCounts[task.id] = retries + 1;
          final delay = autoRetryDelay(retries);
          _retryPending.add(task.id);
          _updateTask(
            task.copyWith(
              status: DownloadStatus.queued,
              downloadedBytes: event.downloadedBytes,
              speedBytesPerSec: 0,
              waitingForWifi: false,
              errorMessage:
                  'Network dikkat — ${delay.inSeconds} second mein khud phir try hoga (koshish ${retries + 2}/${maxAutoDownloadRetries + 1})',
            ),
          );
          _timers['retry-${task.id}']?.cancel();
          _timers['retry-${task.id}'] = Timer(delay, () {
            _retryPending.remove(task.id);
            final current = _taskById(task.id);
            if (current != null &&
                current.status == DownloadStatus.queued &&
                !current.waitingForWifi) {
              _pumpQueue();
            }
          });
        } else {
          _retryCounts.remove(task.id);
          _updateTask(
            task.copyWith(
              status: DownloadStatus.failed,
              downloadedBytes: event.downloadedBytes,
              speedBytesPerSec: 0,
              waitingForWifi: false,
              errorMessage: event.error ?? 'Download fail ho gaya',
            ),
          );
          unawaited(_platform.ackBackgroundDownload(task.id));
        }
        _pumpQueue();
      case 'cancelled':
        _handedToNative.remove(task.id);
        _retryCounts.remove(task.id);
        _updateTask(
          task.copyWith(
            status: DownloadStatus.cancelled,
            downloadedBytes: 0,
            speedBytesPerSec: 0,
            waitingForWifi: false,
            errorMessage: null,
          ),
        );
        unawaited(_platform.ackBackgroundDownload(task.id));
        _pumpQueue();
    }
  }

  /// Download queue mein daalo. Catalog app ke paas APK URL na ho
  /// toh pehle resolve karo (GitHub/F-Droid) — silent dead button
  /// nahi. Wapas: queue hua ya nahi (UI sach wala message de).
  Future<bool> enqueueAppDownload(
    StoreApp app, {
    ReleaseAsset? assetOverride,
  }) async {
    if ((app.apkDownloadUrl?.isEmpty ?? true) && assetOverride == null) {
      final resolved = await _ref
          .read(catalogProvider.notifier)
          .resolveCatalogApp(app);
      if (resolved != null) app = resolved;
    }
    final deviceAbis = _ref.read(catalogProvider).deviceAbis;
    final smartAsset =
        assetOverride ??
        (app.releases.isNotEmpty && app.releases.first.assets.isNotEmpty
            ? pickBestAbiAsset(app.releases.first.assets, deviceAbis)
            : null);
    final rawUrl = smartAsset?.downloadUrl ?? app.apkDownloadUrl;
    final fileName = smartAsset?.name ?? app.apkFileName ?? '${app.name}.apk';
    final expectedSha = smartAsset?.sha256 ?? app.apkSha256;
    final totalBytes = smartAsset?.sizeBytes ?? app.apkSizeBytes;
    if (rawUrl == null || rawUrl.isEmpty) return false;

    final mirror = _ref.read(settingsProvider).downloadMirror;
    final url = applyDownloadMirror(rawUrl, mirror);

    final dir = await _db.getDownloadsDir();
    final safeName =
        '${app.id}_${fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')}';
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
    return true;
  }

  // #4 & #7: 1-Tap Update All or Bundle Install
  Future<int> enqueueManyApps(List<StoreApp> apps) async {
    var count = 0;
    for (final app in apps) {
      if (!app.downloadAvailable &&
          (app.apkDownloadUrl == null || app.apkDownloadUrl!.isEmpty)) {
        continue;
      }
      final alreadyQueued = state.any(
        (t) =>
            t.appId == app.id &&
            (t.status == DownloadStatus.queued ||
                t.status == DownloadStatus.downloading),
      );
      if (alreadyQueued) continue;
      if (await enqueueAppDownload(app)) count++;
    }
    return count;
  }

  void _pumpQueue() {
    final maxConcurrent = _ref.read(settingsProvider).maxConcurrentDownloads;
    var activeCount = state
        .where(
          (t) =>
              t.status == DownloadStatus.downloading ||
              t.status == DownloadStatus.verifying,
        )
        .length;
    if (activeCount >= maxConcurrent) return;

    final nextQueued = state
        .where(
          (t) =>
              t.status == DownloadStatus.queued &&
              !t.waitingForWifi &&
              !_retryPending.contains(t.id) &&
              !_starting.contains(t.id),
        )
        .toList()
        .reversed;
    for (final task in nextQueued) {
      if (activeCount >= maxConcurrent) break;
      activeCount++;
      unawaited(_startTask(task));
    }
  }

  /// Asal raasta: native foreground service (app band ho tab bhi
  /// chalega). Service na mile (test/desktop) toh Dio fallback —
  /// woh sirf app khula rehne tak chalta hai.
  Future<void> _startTask(
    DownloadTaskItem initial, {
    bool? wifiOnlyOverride,
  }) async {
    if (_starting.contains(initial.id)) return;
    _starting.add(initial.id);
    try {
      final prefs = _ref.read(settingsProvider);
      final res = await _platform.startBackgroundDownload(
        taskId: initial.id,
        appName: initial.appName,
        url: initial.downloadUrl,
        destPath: initial.localPath ?? '',
        totalBytes: initial.totalBytes,
        wifiOnly: wifiOnlyOverride ?? prefs.wifiOnlyDownloads,
        notifyEnabled: prefs.downloadNotifications,
      );
      if (res['started'] == true) {
        _handedToNative.add(initial.id);
        final current = _taskById(initial.id) ?? initial;
        if (res['waitingForWifi'] == true) {
          _updateTask(
            current.copyWith(
              status: DownloadStatus.queued,
              waitingForWifi: true,
              speedBytesPerSec: 0,
              errorMessage: null,
            ),
          );
        } else if (current.status == DownloadStatus.queued) {
          _updateTask(
            current.copyWith(
              status: DownloadStatus.downloading,
              waitingForWifi: false,
              errorMessage: null,
            ),
          );
        }
        return;
      }
      // Native service nahi mili — in-process fallback.
      await _startTaskWithDio(initial);
    } finally {
      _starting.remove(initial.id);
      _pumpQueue();
    }
  }

  /// Download poora hone ke baad SHA-256 + APK jaanch. Verify hamesha
  /// hota hai jab upstream checksum mile; na mile toh haalat saaf
  /// 'no_upstream_checksum' rehti hai, nakli verified nahi.
  Future<void> _verifyAndComplete(DownloadTaskItem task) async {
    final destPath = task.localPath;
    if (destPath == null) return;
    var current = task.copyWith(
      status: DownloadStatus.verifying,
      speedBytesPerSec: 0,
    );
    _updateTask(current);
    final notifyEnabled = _ref.read(settingsProvider).downloadNotifications;
    final notifId = downloadNotificationId(task.id);

    final inspected = await _platform.inspectApk(
      destPath,
      expectedSha256: task.expectedSha256,
    );

    if (inspected.isChecksumMismatch) {
      current = current.copyWith(
        status: DownloadStatus.failed,
        actualSha256: inspected.actualSha256,
        checksumStatus: 'mismatch',
        errorMessage:
            'SHA-256 verification fail! File asal se mel nahi khati — install nahi hoga.',
      );
      _updateTask(current);
      if (notifyEnabled) {
        await _platform.showDownloadNotification(
          id: notifId,
          title: '${task.appName} verification fail',
          subtitle: 'SHA-256 checksum mel nahi khaya',
          progress: 0,
          ongoing: false,
        );
      }
      await _platform.ackBackgroundDownload(task.id);
      _pumpQueue();
      return;
    }

    current = current.copyWith(
      status: DownloadStatus.completed,
      actualSha256: inspected.actualSha256,
      checksumStatus: inspected.checksumStatus,
      detectedPackageName: inspected.packageName,
      detectedPermissions: inspected.permissions,
      signatureConflict: inspected.signatureConflict,
      bundledAbis: inspected.bundledAbis,
      detectedTrackers: inspected.detectedTrackers,
      isDebuggable: inspected.isDebuggable,
    );
    _updateTask(current);

    if (notifyEnabled) {
      await _platform.showDownloadNotification(
        id: notifId,
        title: '${task.appName} ready to install',
        subtitle: inspected.isVerified
            ? 'SHA-256 verified'
            : 'Download complete',
        progress: 100,
        ongoing: false,
      );
    }
    await _platform.ackBackgroundDownload(task.id);

    final authUser = _ref.read(authProvider).user;
    if (authUser != null) {
      final fb = _ref.read(firebaseServiceProvider);
      if (fb.isReady) {
        fb
            .recordDownload(
              authUser.id,
              task.appId,
              task.version,
              inspected.isVerified,
            )
            .catchError((_) {});
      }
      if (_backend.isConfigured) {
        _backend
            .recordDownload(task.appId, task.version, inspected.isVerified)
            .catchError((_) {});
      }
    }
    _pumpQueue();
  }

  /// In-process fallback (native service na mile tabhi). Wi-Fi-only
  /// yahan bhi laagu hai: Wi-Fi na ho toh intezaar + dobara jaanch.
  Future<void> _startTaskWithDio(DownloadTaskItem initial) async {
    final prefs = _ref.read(settingsProvider);
    if (prefs.wifiOnlyDownloads) {
      final info = await _platform.getNetworkInfo();
      final network = kadakNetworkTypeFromName(info['type']?.toString());
      if (shouldWaitForWifi(wifiOnly: true, network: network)) {
        _updateTask(
          initial.copyWith(
            status: DownloadStatus.queued,
            waitingForWifi: true,
            speedBytesPerSec: 0,
            errorMessage: null,
          ),
        );
        _timers['wifi-${initial.id}']?.cancel();
        _timers['wifi-${initial.id}'] = Timer(const Duration(seconds: 15), () {
          final current = _taskById(initial.id);
          if (current != null && current.waitingForWifi) {
            _updateTask(current.copyWith(waitingForWifi: false));
            _pumpQueue();
          }
        });
        return;
      }
    }

    final cancelToken = CancelToken();
    _cancelTokens[initial.id] = cancelToken;
    final destPath = initial.localPath!;
    final file = File(destPath);
    var existingBytes = await file.exists() ? await file.length() : 0;

    var current = initial.copyWith(
      status: DownloadStatus.downloading,
      downloadedBytes: existingBytes,
      waitingForWifi: false,
      errorMessage: null,
    );
    _updateTask(current);

    final notifyEnabled = prefs.downloadNotifications;
    final notifId = downloadNotificationId(initial.id);

    try {
      final freeBytes = await _platform.getAvailableStorageBytes();
      if (initial.totalBytes > 0 &&
          freeBytes < initial.totalBytes + (32 * 1024 * 1024)) {
        current = current.copyWith(
          status: DownloadStatus.failed,
          speedBytesPerSec: 0,
          errorMessage:
              'Insufficient storage (${formatBytes(freeBytes)} free). Free up space and retry.',
        );
        _updateTask(current);
        return;
      }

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

      final acceptRanges =
          (response.headers.value('accept-ranges') ?? '').toLowerCase() ==
              'bytes' ||
          isResuming;
      final contentLength =
          int.tryParse(response.headers.value('content-length') ?? '') ?? 0;
      final totalBytes = isResuming
          ? existingBytes + contentLength
          : (contentLength > 0 ? contentLength : initial.totalBytes);

      final raf = await file.open(
        mode: isResuming ? FileMode.append : FileMode.write,
      );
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
            final speed = elapsedMs > 0
                ? (windowBytes * 1000.0 / elapsedMs)
                : 0.0;
            current = current.copyWith(
              downloadedBytes: received,
              totalBytes: totalBytes,
              speedBytesPerSec: speed,
              supportsRange: acceptRanges,
              status: DownloadStatus.downloading,
            );
            _updateTask(current);
            if (notifyEnabled) {
              final pct = totalBytes > 0
                  ? ((received * 100) / totalBytes).round()
                  : 0;
              _platform.showDownloadNotification(
                id: notifId,
                title: 'Downloading ${initial.appName}',
                subtitle:
                    '$pct% • ${formatBytes(received)} / ${formatBytes(totalBytes)}',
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
      );
      _updateTask(current);
      await _verifyAndComplete(current);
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
    final task = _taskById(id);
    if (task == null) return;
    _timers['retry-$id']?.cancel();
    _retryPending.remove(id);
    _cancelTokens[id]?.cancel('paused');
    if (_handedToNative.contains(id) || task.waitingForWifi) {
      await _platform.pauseBackgroundDownload(id);
    }
    _updateTask(
      task.copyWith(
        status: DownloadStatus.paused,
        speedBytesPerSec: 0,
        waitingForWifi: false,
      ),
    );
    _pumpQueue();
  }

  Future<void> resumeDownload(String id) async {
    final task = _taskById(id);
    if (task == null) return;
    _retryCounts.remove(id);
    _retryPending.remove(id);
    _updateTask(
      task.copyWith(
        status: DownloadStatus.queued,
        waitingForWifi: false,
        errorMessage: null,
      ),
    );
    _pumpQueue();
  }

  /// Wi-Fi intezaar tod kar abhi chalao (user ka saaf faisla, sirf
  /// is download ke liye — setting waisi ki waisi rehti hai).
  Future<void> forceStartDownload(String id) async {
    final task = _taskById(id);
    if (task == null) return;
    _retryCounts.remove(id);
    final queued = task.copyWith(
      status: DownloadStatus.queued,
      waitingForWifi: false,
      errorMessage: null,
    );
    _updateTask(queued);
    await _startTask(queued, wifiOnlyOverride: false);
  }

  Future<void> cancelDownload(String id) async {
    final task = _taskById(id);
    if (task == null) return;
    _timers['retry-$id']?.cancel();
    _retryPending.remove(id);
    _retryCounts.remove(id);
    _cancelTokens[id]?.cancel('cancelled');
    final wasNative = _handedToNative.contains(id) || task.waitingForWifi;
    if (wasNative) {
      // Native thread file mita kar cancelled event bhejegi.
      await _platform.cancelBackgroundDownload(id);
    } else if (task.localPath != null) {
      final f = File(task.localPath!);
      if (await f.exists()) await f.delete();
    }
    _updateTask(
      task.copyWith(
        status: DownloadStatus.cancelled,
        downloadedBytes: 0,
        speedBytesPerSec: 0,
        waitingForWifi: false,
        errorMessage: null,
      ),
    );
    _pumpQueue();
  }

  Future<void> removeTask(String id) async {
    final task = _taskById(id);
    if (task != null) {
      _timers['retry-$id']?.cancel();
      _retryPending.remove(id);
      _cancelTokens[id]?.cancel('removed');
      if (_handedToNative.contains(id) || task.waitingForWifi) {
        await _platform.cancelBackgroundDownload(id);
        _handedToNative.remove(id);
      }
      await _platform.ackBackgroundDownload(id);
      if (task.localPath != null) {
        final f = File(task.localPath!);
        if (await f.exists()) await f.delete();
      }
    }
    state = state.where((t) => t.id != id).toList();
    await _db.deleteDownloadTask(id);
    _pumpQueue();
  }

  /// Clear All: poori ho chuki / fail / cancelled entries aur unki
  /// APK files hatao. Chal raha download nahi chhuta.
  Future<int> clearFinishedDownloads() async {
    final finished = state
        .where((t) => isFinishedDownloadStatus(t.status))
        .toList();
    for (final task in finished) {
      await removeTask(task.id);
    }
    return finished.length;
  }

  Future<Map<String, dynamic>> installCompletedTask(
    DownloadTaskItem task, {
    bool saveToVault = true,
  }) async {
    if (task.localPath == null) {
      return {'started': false, 'reason': 'missing_file'};
    }
    if (saveToVault) {
      await _db
          .saveToRollbackVault(
            appId: task.appId,
            version: task.version,
            sourcePath: task.localPath!,
          )
          .catchError((_) => null);
    }
    final res = await _platform.installApk(task.localPath!);
    if (res['started'] == true) {
      // Installer khul gaya — asal installing haalat dikhao. Install
      // event ya samay nikalne par wapas completed ho jayega.
      final current = _taskById(task.id) ?? task;
      _updateTask(
        current.copyWith(
          status: DownloadStatus.installing,
          installStartedAt: () => DateTime.now(),
        ),
      );
      _scheduleInstallRecheck(task.id, const Duration(seconds: 150));
      // Phase 9 QA: pehle 25 second baad APK mit jata tha — user
      // installer cancel kare ya slow phone par install chale toh
      // file gayab. Ab auto-clean sirf asal install event par hota
      // hai (init ke install listener mein).
    }
    return res;
  }

  Future<Map<String, dynamic>> installVaultApk(String path) =>
      _platform.installApk(path);

  @override
  void dispose() {
    _installSub?.cancel();
    _downloadSub?.cancel();
    for (final timer in _timers.values) {
      timer.cancel();
    }
    // Background download native service ke paas hai — controller
    // band hone se woh nahi rukta. Sirf in-process fallback rukta hai.
    for (final ct in _cancelTokens.values) {
      ct.cancel();
    }
    super.dispose();
  }
}

final downloadManagerProvider =
    StateNotifierProvider<DownloadManagerController, List<DownloadTaskItem>>((
      ref,
    ) {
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
      availableUpdate != null &&
      compareSemVer(availableUpdate!.latestVersion, currentVersion) > 0;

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
  }) => SelfUpdateState(
    currentVersion: currentVersion ?? this.currentVersion,
    currentBuildNumber: currentBuildNumber ?? this.currentBuildNumber,
    isPlayStoreBuild: isPlayStoreBuild ?? this.isPlayStoreBuild,
    checking: checking ?? this.checking,
    availableUpdate: availableUpdate != null
        ? availableUpdate()
        : this.availableUpdate,
    playUpdate: playUpdate != null ? playUpdate() : this.playUpdate,
    downloading: downloading ?? this.downloading,
    downloadProgress: downloadProgress ?? this.downloadProgress,
    downloadedPath: downloadedPath != null
        ? downloadedPath()
        : this.downloadedPath,
    error: error != null ? error() : this.error,
    dismissed: dismissed ?? this.dismissed,
  );
}

class SelfUpdaterController extends StateNotifier<SelfUpdateState> {
  final GitHubApiService _github;
  final AndroidPlatformService _platform;
  final LocalDatabase _db;
  final Ref _ref;

  SelfUpdaterController(this._github, this._platform, this._db, this._ref)
    : super(const SelfUpdateState());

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
    state = state.copyWith(
      checking: true,
      error: () => null,
      dismissed: force ? false : state.dismissed,
    );
    try {
      if (state.isPlayStoreBuild) {
        final playStatus = await _platform.checkPlayUpdate();
        state = state.copyWith(checking: false, playUpdate: () => playStatus);
        if (playStatus.updateAvailable) return;
      }
      final rel = await _github.checkSelfRelease(
        deviceAbis: _ref.read(catalogProvider).deviceAbis,
      );
      // "Baad Mein" persist: wahi version 24 ghante tak pop-up nahi
      // dikhayega (manual/force check par hamesha dikhega).
      var dismissed = false;
      if (!force && rel != null) {
        final prefs = _ref.read(settingsProvider);
        dismissed = isDismissedUpdateStillHidden(
          dismissedTag: prefs.dismissedSelfUpdateTag,
          dismissedAtMs: prefs.dismissedSelfUpdateAtMs,
          candidateTag: rel.tagName,
          isMandatory: rel.isMandatory,
          now: DateTime.now(),
        );
      }
      state = state.copyWith(
        checking: false,
        availableUpdate: () => rel,
        dismissed: dismissed,
        // Release hi na mile toh "latest version hai" jhooth nahi
        // bolte — wajah + recovery (Phir Try) screen par dikhta hai.
        error: () => rel == null
            ? 'GitHub par KadakStore ka release nahi mila. Internet '
                  'check karke phir try karo; release page par asal '
                  'jaankari milegi.'
            : null,
      );
    } catch (e) {
      state = state.copyWith(
        checking: false,
        error: () =>
            'Update check nahi ho paya — internet check karke phir '
            'try karo. ($e)',
      );
    }
  }

  Future<void> downloadAndInstallGithubUpdate() async {
    final update = state.availableUpdate;
    if (update == null) return;
    state = state.copyWith(
      downloading: true,
      downloadProgress: 0,
      error: () => null,
    );
    try {
      final dir = await _db.getDownloadsDir();
      final outPath = p.join(dir.path, 'KadakStore-OSS-${update.tagName}.apk');
      await Dio().download(
        update.apkDownloadUrl,
        outPath,
        onReceiveProgress: (rec, total) {
          if (total > 0) {
            state = state.copyWith(
              downloadProgress: (rec / total).clamp(0.0, 1.0),
            );
          }
        },
      );

      final inspected = await _platform.inspectApk(
        outPath,
        expectedSha256: update.apkSha256,
      );
      if (inspected.isChecksumMismatch) {
        state = state.copyWith(
          downloading: false,
          error: () =>
              'Update APK ka SHA-256 match nahi hua — suraksha ke liye '
              'install roka gaya. Phir download karke dekho.',
        );
        return;
      }
      if (inspected.signatureConflict) {
        state = state.copyWith(
          downloading: false,
          error: () =>
              'Update APK signing key does not match the installed app signature.',
        );
        return;
      }

      state = state.copyWith(
        downloading: false,
        downloadProgress: 1.0,
        downloadedPath: () => outPath,
      );
      final installRes = await _platform.installApk(outPath);
      if (installRes['reason'] == 'permission_required') {
        state = state.copyWith(
          error: () =>
              'Android Settings mein "Install unknown apps" allow karo, '
              'phir Abhi Install Karo dabao.',
        );
      } else if (installRes['started'] != true) {
        state = state.copyWith(
          error: () =>
              'Installer nahi khul paya (${installRes['reason'] ?? 'unknown'}). '
              'Phir try karo.',
        );
      }
    } catch (e) {
      state = state.copyWith(
        downloading: false,
        error: () =>
            'Update download fail ho gaya — internet check karke '
            'phir try karo. ($e)',
      );
    }
  }

  void dismissDialog() {
    final update = state.availableUpdate;
    if (update?.isMandatory == true) return;
    state = state.copyWith(dismissed: true);
    if (update != null) {
      // Persist: app band karke kholne par bhi wahi pop-up 24 ghante
      // tak dobara nahi aayega; naya version aate hi phir dikhega.
      unawaited(
        _ref
            .read(settingsProvider.notifier)
            .updateSettings(
              dismissedSelfUpdateTag: () => update.tagName,
              dismissedSelfUpdateAtMs: DateTime.now().millisecondsSinceEpoch,
            ),
      );
    }
  }
}

final selfUpdaterProvider =
    StateNotifierProvider<SelfUpdaterController, SelfUpdateState>((ref) {
      return SelfUpdaterController(
        ref.read(githubApiProvider),
        ref.read(platformServiceProvider),
        ref.read(localDbProvider),
        ref,
      );
    });
