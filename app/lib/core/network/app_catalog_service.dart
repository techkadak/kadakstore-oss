import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../logic/app_catalog_logic.dart';

/// Phase 2 catalog loader: bundled asset hamesha kaam karta hai (offline
/// bhi), remote copy (repo catalog/app-catalog.json, jsDelivr/raw) nayi ho
/// toh woh jeet-ti hai aur SharedPreferences mein cache ho jaati hai.
/// Remote abhi push na hua ho ya network na ho toh chup-chaap bundled/
/// cache par fallback — nakli update ka daava kabhi nahi.
class AppCatalogService {
  static const _cacheKey = 'app_catalog_json_cache_v1';
  static const _bundledAsset = 'assets/app-catalog.json';

  final Dio _dio;

  AppCatalogService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              responseType: ResponseType.plain,
            ),
          );

  Future<AppCatalogData> loadBundled() async {
    try {
      return parseAppCatalog(await rootBundle.loadString(_bundledAsset));
    } catch (_) {
      return const AppCatalogData();
    }
  }

  Future<AppCatalogData> _loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return const AppCatalogData();
      return parseAppCatalog(raw);
    } catch (_) {
      return const AppCatalogData();
    }
  }

  /// Bundled + cache mein se naya wala (network ke bina, turant).
  Future<AppCatalogData> loadLocal() async {
    final bundled = await loadBundled();
    final cached = await _loadCached();
    return _newer(bundled, cached);
  }

  /// Remote try karo; naya catalog mile toh cache karke wahi do,
  /// warna [current] hi wapas (koi badlaav nahi).
  Future<AppCatalogData> fetchRemoteIfNewer(AppCatalogData current) async {
    for (final url in [
      AppConfig.appCatalogCdnUrl,
      AppConfig.appCatalogRawUrl,
    ]) {
      try {
        final res = await _dio.get<String>(url);
        final raw = res.data;
        if (raw == null || raw.isEmpty) continue;
        final remote = parseAppCatalog(raw);
        if (remote.isEmpty) continue;
        final winner = _newer(current, remote);
        if (identical(winner, remote)) {
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(_cacheKey, raw);
          } catch (_) {}
          return remote;
        }
        return current;
      } catch (_) {
        // agla URL try karo; dono fail toh current hi sahi hai
      }
    }
    return current;
  }

  AppCatalogData _newer(AppCatalogData a, AppCatalogData b) {
    if (a.isEmpty) return b;
    if (b.isEmpty) return a;
    final aTime = a.generatedAt;
    final bTime = b.generatedAt;
    if (aTime != null && bTime != null) {
      return bTime.isAfter(aTime) ? b : a;
    }
    // generatedAt na ho toh zyada apps wala jeet-ta hai.
    return b.apps.length > a.apps.length ? b : a;
  }
}
