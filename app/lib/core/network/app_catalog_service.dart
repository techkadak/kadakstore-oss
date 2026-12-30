import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../logic/app_catalog_logic.dart';

/// Catalog loader: bundled asset hamesha kaam karta hai (offline
/// bhi), remote copy nayi ho toh woh jeet-ti hai aur
/// SharedPreferences mein cache ho jaati hai.
///
/// v3.15.0 fetch order: website (techkadak.co.in/catalog.json)
/// pehle — website par naya app / aaj ka trendingTop3 aate hi app
/// mein bhi — phir purane repo CDN/raw fallback. Koi bhi URL fail
/// ho (404, network, galat JSON) toh agla try hota hai; sab fail
/// toh bundled/cache hi chalta hai. Crash/stuck kabhi nahi, nakli
/// update ka daava kabhi nahi.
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
  /// Jeetne wale ki list/crown rehti hai, par resolved APK bundle
  /// haarne wale se bhar jata hai (website catalog mein apkUrl
  /// hota hi nahi — bina merge ke download gayab ho jata).
  Future<AppCatalogData> loadLocal() async {
    final bundled = await loadBundled();
    final cached = await _loadCached();
    final winner = _newer(bundled, cached);
    final loser = identical(winner, bundled) ? cached : bundled;
    return mergeCatalogData(winner, loser);
  }

  /// [primary] ki app list + trending crown jeet-ti hai;
  /// [secondary] sirf khaali jagah bharta hai (resolved APK,
  /// version, size) unhi apps ke liye jo primary mein hain.
  /// Primary se hata app wapas nahi aata.
  static AppCatalogData mergeCatalogData(
    AppCatalogData primary,
    AppCatalogData secondary,
  ) {
    if (primary.isEmpty || secondary.isEmpty) return primary;
    final byId = {for (final a in secondary.apps) a.id: a};
    final byRepo = {
      for (final a in secondary.apps)
        if (a.fullName.isNotEmpty) a.fullName.toLowerCase(): a,
    };
    final byPackage = {
      for (final a in secondary.apps)
        if (a.packageName != null) a.packageName!: a,
    };
    return AppCatalogData(
      apps: [
        for (final app in primary.apps)
          mergeStoreApps(
            app,
            byId[app.id] ??
                (app.fullName.isNotEmpty
                    ? byRepo[app.fullName.toLowerCase()]
                    : null) ??
                (app.packageName != null
                    ? byPackage[app.packageName!]
                    : null) ??
                app,
          ),
      ],
      generatedAt: primary.generatedAt,
      latestPostSlugs: primary.latestPostSlugs,
      trendingSlugs: primary.trendingSlugs,
      trendingTop3Slugs: primary.trendingTop3Slugs,
      trendingDate: primary.trendingDate,
      featured: primary.featured,
      headline: primary.headline,
      reels: primary.reels,
    );
  }

  /// Remote try karo (website -> CDN -> raw); sabse naya catalog
  /// mile toh cache karke wahi do, warna [current] hi wapas
  /// (koi badlaav nahi). Ek URL ka purana/khaali jawab baaki
  /// URLon ko rokta nahi.
  Future<AppCatalogData> fetchRemoteIfNewer(AppCatalogData current) async {
    var best = current;
    String? bestRaw;
    for (final url in AppConfig.appCatalogUrls) {
      try {
        final res = await _dio.get<String>(url);
        final raw = res.data;
        if (raw == null || raw.isEmpty) continue;
        final remote = parseAppCatalog(raw);
        if (remote.isEmpty) continue;
        if (_isNewer(remote, best)) {
          best = remote;
          bestRaw = raw;
        }
      } catch (_) {
        // agla URL try karo; sab fail toh current hi sahi hai
      }
    }
    if (bestRaw != null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, bestRaw);
      } catch (_) {}
      // Website list/crown jeeta, par resolved APK bundle current
      // (bundled/cache) se bhar do — download kabhi peeche nahi.
      return mergeCatalogData(best, current);
    }
    return best;
  }

  AppCatalogData _newer(AppCatalogData a, AppCatalogData b) =>
      _isNewer(b, a) ? b : a;

  /// [candidate] [current] se naya hai kya. Niyam:
  /// 1. Nayi trendingDate wala catalog jeet-ta hai (roz ka crown).
  /// 2. Sirf ek ke paas trendingTop3 ho aur uske apps kam na hon
  ///    toh wahi jeet-ta hai — website ka aaj ka crown bundled
  ///    (bina crown) se haare nahi, chahe bundled ka generatedAt
  ///    ghanton naya hi kyun na ho.
  /// 3. Warna generatedAt naya wala; woh na ho/barabar ho toh
  ///    zyada apps wala.
  bool _isNewer(AppCatalogData candidate, AppCatalogData current) {
    if (candidate.isEmpty) return false;
    if (current.isEmpty) return true;
    final candidateTrend = DateTime.tryParse(candidate.trendingDate ?? '');
    final currentTrend = DateTime.tryParse(current.trendingDate ?? '');
    if (candidateTrend != null && currentTrend != null) {
      if (candidateTrend.isAfter(currentTrend)) return true;
      if (currentTrend.isAfter(candidateTrend)) return false;
    }
    final candidateHasCrown = candidate.trendingTop3Slugs.isNotEmpty;
    final currentHasCrown = current.trendingTop3Slugs.isNotEmpty;
    if (candidateHasCrown != currentHasCrown) {
      final crowned = candidateHasCrown ? candidate : current;
      final other = candidateHasCrown ? current : candidate;
      if (crowned.apps.length >= other.apps.length) {
        return candidateHasCrown;
      }
    }
    final candidateTime = candidate.generatedAt;
    final currentTime = current.generatedAt;
    if (candidateTime != null && currentTime != null) {
      if (candidateTime.isAfter(currentTime)) return true;
      if (currentTime.isAfter(candidateTime)) return false;
      // generatedAt barabar: featured/headline badla ho toh
      // candidate naya hai (admin ne promo lagaya/hataya hoga).
      if (_promoSignature(candidate) != _promoSignature(current)) {
        return true;
      }
    }
    return candidate.apps.length > current.apps.length;
  }

  String _promoSignature(AppCatalogData data) =>
      '${data.featured?.name}|${data.featured?.link}|'
      '${data.featured?.untilDate}|${data.headline?.text}|'
      '${data.headline?.untilDate}|'
      '${data.reels.isEmpty ? '' : data.reels.first.url}';
}
