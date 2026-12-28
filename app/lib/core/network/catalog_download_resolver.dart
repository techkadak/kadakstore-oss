import 'package:dio/dio.dart';

import '../logic/app_catalog_logic.dart';
import '../logic/download_resolve_logic.dart';
import '../models/models.dart';
import 'github_api_service.dart';

/// v3.15.0 — catalog app ke liye asal APK resolve karo taaki
/// download KadakStore ke andar hi ho (progress + install prompt
/// existing download system se), browser par na bhejna pade.
///
/// - GitHub: existing [GitHubApiService] reuse — pehle latest
///   release, wahan APK na ho toh fetchRepoFull (pichle releases).
/// - F-Droid: official F-Droid API se package ka APK.
/// - Play/web: resolve nahi hota — null, UI official link dikhata
///   hai saaf label ke saath.
///
/// Fail par null, crash kabhi nahi.
class CatalogDownloadResolver {
  final GitHubApiService _github;
  final Dio _dio;

  CatalogDownloadResolver(this._github, {Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: const {'User-Agent': 'KadakStore-OSS'},
            ),
          );

  /// Resolve ho jaye toh downloadAvailable wala merged app,
  /// warna null. Catalog pehchan (slug/icon/guide) hamesha bachi
  /// rehti hai — mergeStoreApps base ko upar rakhta hai.
  Future<StoreApp?> resolve(StoreApp app) async {
    try {
      switch (classifyCatalogDownload(app)) {
        case CatalogDownloadKind.inApp:
          return app;
        case CatalogDownloadKind.resolvableGithub:
          return await _resolveGithub(app);
        case CatalogDownloadKind.resolvableFdroid:
          return await _resolveFdroid(app);
        case CatalogDownloadKind.officialLinkOnly:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  Future<StoreApp?> _resolveGithub(StoreApp app) async {
    // Pehle halka raasta: sirf latest release (1 API call).
    try {
      final latest = await _github.refreshAppLatestRelease(app);
      if (latest != null && latest.downloadAvailable) {
        return mergeStoreApps(app, latest);
      }
    } catch (_) {}
    // Latest mein APK nahi (sirf source/tag) — pichle releases
    // bhi dekho, fetchRepoFull 8 releases scan karta hai.
    try {
      final full = await _github.fetchRepoFull(
        app.fullName,
        hints: {'category': app.category},
      );
      if (full != null && full.downloadAvailable) {
        return mergeStoreApps(app, full);
      }
    } catch (_) {}
    return null;
  }

  Future<StoreApp?> _resolveFdroid(StoreApp app) async {
    final pkg = app.packageName;
    if (pkg == null || pkg.isEmpty) return null;
    final res = await _dio.get<dynamic>(
      'https://f-droid.org/api/v1/packages/$pkg',
    );
    final info = parseFdroidPackage(res.data);
    if (info == null) return null;
    return app.copyWith(
      latestVersion: info.versionName ?? app.latestVersion,
      apkDownloadUrl: info.apkUrl,
      apkFileName: info.apkFileName,
      apkSizeBytes: info.sizeBytes,
      apkSha256: info.sha256,
      downloadAvailable: true,
    );
  }
}
