import 'package:dio/dio.dart';
import '../models/models.dart';
import '../storage/settings_controller.dart';
import '../theme/theme_models.dart';

class BackendApiService {
  final SettingsController _settings;
  final Dio _dio;

  BackendApiService(this._settings)
    : _dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 20),
        ),
      ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final base = _settings.currentBackendBaseUrl.trim().replaceAll(
            RegExp(r'/$'),
            '',
          );
          if (base.isEmpty) {
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.cancel,
                message: 'Backend URL not configured',
              ),
            );
          }
          options.baseUrl = base;
          final tokens = await _settings.readJwtTokens();
          if (tokens.access != null && tokens.access!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer ${tokens.access}';
          }
          handler.next(options);
        },
        onError: (err, handler) async {
          if (err.response?.statusCode == 401 &&
              !err.requestOptions.path.contains('/api/auth/refresh')) {
            final refreshed = await _tryRefresh();
            if (refreshed) {
              final tokens = await _settings.readJwtTokens();
              err.requestOptions.headers['Authorization'] =
                  'Bearer ${tokens.access}';
              try {
                final retry = await _dio.fetch<dynamic>(err.requestOptions);
                return handler.resolve(retry);
              } catch (_) {}
            }
          }
          handler.next(err);
        },
      ),
    );
  }

  bool get isConfigured => _settings.currentBackendBaseUrl.trim().isNotEmpty;

  Future<bool> _tryRefresh() async {
    final tokens = await _settings.readJwtTokens();
    if (tokens.refresh == null || tokens.refresh!.isEmpty) return false;
    try {
      final base = _settings.currentBackendBaseUrl.trim().replaceAll(
        RegExp(r'/$'),
        '',
      );
      final res = await Dio().post<Map<String, dynamic>>(
        '$base/api/auth/refresh',
        data: {'refreshToken': tokens.refresh},
      );
      final data = res.data;
      if (data != null &&
          data['accessToken'] != null &&
          data['refreshToken'] != null) {
        await _settings.saveJwtTokens(
          data['accessToken'].toString(),
          data['refreshToken'].toString(),
        );
        return true;
      }
    } catch (_) {
      await _settings.clearJwtTokens();
    }
    return false;
  }

  Future<DiscoverFeed> fetchFeed() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/apps/feed');
    return DiscoverFeed.fromJson(res.data ?? const {});
  }

  Future<({List<StoreApp> items, int total})> queryApps({
    String? q,
    String? category,
    String? license,
    double? maxSizeMb,
    int? minSdk,
    bool downloadableOnly = false,
    String sort = 'popular',
    int page = 1,
  }) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/apps',
      queryParameters: {
        if (q != null && q.isNotEmpty) 'q': q,
        if (category != null && category.isNotEmpty) 'category': category,
        if (license != null && license.isNotEmpty) 'license': license,
        if (maxSizeMb != null && maxSizeMb > 0) 'maxSizeMb': maxSizeMb,
        if (minSdk != null && minSdk > 0) 'minSdk': minSdk,
        if (downloadableOnly) 'downloadableOnly': 'true',
        'sort': sort,
        'page': page,
        'limit': 24,
      },
    );
    final data = res.data ?? const {};
    final items =
        (data['items'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(StoreApp.fromJson)
            .toList() ??
        [];
    return (
      items: items,
      total: (data['total'] as num?)?.toInt() ?? items.length,
    );
  }

  Future<StoreApp> getAppDetails(String idOrFullName) async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/apps/${Uri.encodeComponent(idOrFullName)}',
    );
    return StoreApp.fromJson(res.data ?? const {});
  }

  Future<StoreUser> register({
    required String email,
    required String password,
    required String username,
    required String displayName,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/register',
      data: {
        'email': email,
        'password': password,
        'username': username,
        'displayName': displayName,
      },
    );
    final data = res.data!;
    await _settings.saveJwtTokens(
      data['accessToken'].toString(),
      data['refreshToken'].toString(),
    );
    return StoreUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<StoreUser> login({
    required String email,
    required String password,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    );
    final data = res.data!;
    await _settings.saveJwtTokens(
      data['accessToken'].toString(),
      data['refreshToken'].toString(),
    );
    return StoreUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<String> getGithubAuthorizeUrl() async {
    final res = await _dio.get<Map<String, dynamic>>(
      '/api/auth/github/start',
      queryParameters: {'mode': 'json'},
    );
    return res.data!['authorizeUrl'].toString();
  }

  Future<StoreUser> exchangeGithubCode(String code) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/auth/github/exchange',
      data: {'code': code},
    );
    final data = res.data!;
    await _settings.saveJwtTokens(
      data['accessToken'].toString(),
      data['refreshToken'].toString(),
    );
    return StoreUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<StoreUser?> fetchMe() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/auth/me');
    final u = res.data?['user'];
    return u is Map<String, dynamic> ? StoreUser.fromJson(u) : null;
  }

  Future<void> logout() async {
    final tokens = await _settings.readJwtTokens();
    try {
      if (tokens.refresh != null) {
        await _dio.post(
          '/api/auth/logout',
          data: {'refreshToken': tokens.refresh},
        );
      }
    } catch (_) {}
    await _settings.clearJwtTokens();
  }

  Future<void> postReview({
    required String appId,
    required int rating,
    required String title,
    required String body,
    required String appVersion,
  }) async {
    await _dio.post(
      '/api/apps/${Uri.encodeComponent(appId)}/reviews',
      data: {
        'rating': rating,
        'title': title,
        'body': body,
        'appVersion': appVersion,
      },
    );
  }

  Future<List<StoreApp>> fetchFavorites() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/user/favorites');
    return (res.data?['favorites'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(StoreApp.fromJson)
            .toList() ??
        [];
  }

  Future<void> setFavorite(String appId, bool isFavorite) async {
    if (isFavorite) {
      await _dio.post('/api/user/favorites/${Uri.encodeComponent(appId)}');
    } else {
      await _dio.delete('/api/user/favorites/${Uri.encodeComponent(appId)}');
    }
  }

  Future<List<UserCollection>> fetchCollections() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/user/collections');
    return (res.data?['collections'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(UserCollection.fromJson)
            .toList() ??
        [];
  }

  Future<UserCollection> createCollection(
    String name, {
    String description = '',
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/user/collections',
      data: {'name': name, 'description': description},
    );
    return UserCollection.fromJson(
      res.data!['collection'] as Map<String, dynamic>,
    );
  }

  Future<void> addAppToCollection(String collectionId, String appId) async {
    await _dio.post(
      '/api/user/collections/$collectionId/items',
      data: {'appId': appId},
    );
  }

  Future<void> deleteCollection(String collectionId) async {
    await _dio.delete('/api/user/collections/$collectionId');
  }

  Future<void> syncThemePreferences(
    ThemeStudioConfig theme, {
    int? updatedAtMs,
  }) async {
    await _dio.put(
      '/api/user/preferences',
      data: {
        'theme': theme.toJson(),
        'updatedAtMs': updatedAtMs ?? DateTime.now().millisecondsSinceEpoch,
      },
    );
  }

  Future<({ThemeStudioConfig theme, int? updatedAtMs})?>
  fetchThemePreferences() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/user/preferences');
    final themeJson = res.data?['theme'];
    if (themeJson is Map<String, dynamic> && themeJson.isNotEmpty) {
      int? ms = (res.data?['updatedAtMs'] as num?)?.toInt();
      final raw = res.data?['updatedAt'];
      if (ms == null && raw is num) ms = raw.toInt();
      if (ms == null && raw is String) {
        ms = DateTime.tryParse(raw)?.millisecondsSinceEpoch;
      }
      return (theme: ThemeStudioConfig.fromJson(themeJson), updatedAtMs: ms);
    }
    return null;
  }

  Future<void> recordDownload(
    String appId,
    String version,
    bool sha256Verified,
  ) async {
    await _dio.post(
      '/api/user/downloads',
      data: {
        'appId': appId,
        'version': version,
        'sha256Verified': sha256Verified,
      },
    );
  }

  Future<Map<String, dynamic>> getAdminOverview() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/admin/overview');
    return res.data ?? {};
  }

  Future<Map<String, dynamic>> triggerAdminSync() async {
    final res = await _dio.post<Map<String, dynamic>>('/api/admin/sync');
    return res.data ?? {};
  }

  Future<StoreApp> adminSubmitRepo(
    String fullName, {
    String? category,
    bool featured = false,
    bool devPick = false,
  }) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/api/admin/apps',
      data: {
        'fullName': fullName,
        'category': ?category,
        'featured': featured,
        'devPick': devPick,
      },
    );
    return StoreApp.fromJson(res.data!['app'] as Map<String, dynamic>);
  }

  Future<StoreApp> adminPatchApp(String id, Map<String, dynamic> patch) async {
    final res = await _dio.patch<Map<String, dynamic>>(
      '/api/admin/apps/$id',
      data: patch,
    );
    return StoreApp.fromJson(res.data!['app'] as Map<String, dynamic>);
  }

  Future<void> adminUpsertCategory(Map<String, dynamic> payload) async {
    await _dio.post('/api/admin/categories', data: payload);
  }
}
