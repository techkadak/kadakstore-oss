import '../models/models.dart';

/// v3.15.0 — catalog app ka download raasta.
///
/// Rohit ka rule: website catalog se auto aaye naye apps KadakStore
/// ke andar se hi download hon (progress + install prompt), sirf
/// browser par bhejkar na chhodo. Jahan APK resolve ho sake
/// (GitHub releases / F-Droid package) wahan in-app flow, jahan
/// na ho (Play Store / web page) wahan official link — lekin
/// button par saaf likha ho, dead/silent button bilkul nahi.
enum CatalogDownloadKind {
  /// APK URL pehle se hai — seedha in-app download.
  inApp,

  /// GitHub repo hai, latest release se APK resolve ho sakta hai.
  resolvableGithub,

  /// F-Droid package hai, F-Droid repo se APK resolve ho sakta hai.
  resolvableFdroid,

  /// Play Store / web page hi hai — official link khulega.
  officialLinkOnly,
}

CatalogDownloadKind classifyCatalogDownload(StoreApp app) {
  if (app.downloadAvailable &&
      (app.apkDownloadUrl?.isNotEmpty ?? false)) {
    return CatalogDownloadKind.inApp;
  }
  if (app.fullName.isNotEmpty || app.sourceType == 'github') {
    return app.fullName.isNotEmpty
        ? CatalogDownloadKind.resolvableGithub
        : CatalogDownloadKind.officialLinkOnly;
  }
  if (app.sourceType == 'fdroid' &&
      (app.packageName?.isNotEmpty ?? false)) {
    return CatalogDownloadKind.resolvableFdroid;
  }
  return CatalogDownloadKind.officialLinkOnly;
}

bool canResolveInApp(StoreApp app) {
  final kind = classifyCatalogDownload(app);
  return kind == CatalogDownloadKind.resolvableGithub ||
      kind == CatalogDownloadKind.resolvableFdroid;
}

/// Primary button ka sach wala label — user ko pehle se pata ho
/// tap par kya hoga: app ke andar download, ya official page.
String catalogDownloadButtonLabel(
  StoreApp app, {
  bool resolving = false,
  bool resolveFailed = false,
}) {
  if (resolving) return 'APK Dhoondh Rahe Hain…';
  switch (classifyCatalogDownload(app)) {
    case CatalogDownloadKind.inApp:
      return 'Download APK';
    case CatalogDownloadKind.resolvableGithub:
    case CatalogDownloadKind.resolvableFdroid:
      // Resolve try ho chuka aur APK nahi mila: official page ka
      // raasta saaf shabdon mein.
      return resolveFailed
          ? (app.sourceType == 'fdroid'
                ? 'F-Droid Page se Download'
                : 'GitHub Releases se Download')
          : 'Download APK';
    case CatalogDownloadKind.officialLinkOnly:
      if (app.playStoreUrl != null || app.sourceType == 'play') {
        return 'Get on Play Store';
      }
      return switch (app.sourceType) {
        'fdroid' => 'F-Droid se Download',
        'web' => 'Official Page se Download',
        _ => 'Official Page Kholo',
      };
  }
}

/// F-Droid API v1 package jawab se APK bundle.
/// `https://f-droid.org/api/v1/packages/<packageName>` deta hai:
/// {suggestedVersionCode, packages:[{versionName, versionCode,
/// apkName, size, hash}]} — APK URL `https://f-droid.org/repo/<apkName>`.
class FdroidApkInfo {
  final String apkUrl;
  final String apkFileName;
  final String? versionName;
  final int sizeBytes;
  final String? sha256;

  const FdroidApkInfo({
    required this.apkUrl,
    required this.apkFileName,
    this.versionName,
    this.sizeBytes = 0,
    this.sha256,
  });
}

FdroidApkInfo? parseFdroidPackage(dynamic json) {
  if (json is! Map) return null;
  final packages = json['packages'];
  if (packages is! List || packages.isEmpty) return null;
  final suggested = (json['suggestedVersionCode'] as num?)?.toInt();

  Map<dynamic, dynamic>? chosen;
  var bestCode = -1;
  for (final raw in packages) {
    if (raw is! Map) continue;
    final apkName = raw['apkName']?.toString() ?? '';
    if (!apkName.toLowerCase().endsWith('.apk')) continue;
    final code = (raw['versionCode'] as num?)?.toInt() ?? 0;
    if (suggested != null && code == suggested) {
      chosen = raw;
      break;
    }
    if (code > bestCode) {
      bestCode = code;
      chosen = raw;
    }
  }
  if (chosen == null) return null;
  final apkName = chosen['apkName'].toString();
  final hash = chosen['hash']?.toString();
  return FdroidApkInfo(
    apkUrl: 'https://f-droid.org/repo/$apkName',
    apkFileName: apkName,
    versionName: chosen['versionName']?.toString(),
    sizeBytes: (chosen['size'] as num?)?.toInt() ?? 0,
    sha256: (hash != null && hash.length == 64) ? hash : null,
  );
}
