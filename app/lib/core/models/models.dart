class ReleaseAsset {
  final String name;
  final String downloadUrl;
  final int sizeBytes;
  final String? sha256;

  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
    this.sha256,
  });

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) => ReleaseAsset(
    name: json['name']?.toString() ?? 'app.apk',
    downloadUrl: json['downloadUrl']?.toString() ?? '',
    sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
    sha256: json['sha256']?.toString(),
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'downloadUrl': downloadUrl,
    'sizeBytes': sizeBytes,
    'sha256': sha256,
  };
}

class AppRelease {
  final String tagName;
  final String versionName;
  final String releaseNotes;
  final DateTime? publishedAt;
  final List<ReleaseAsset> assets;

  const AppRelease({
    required this.tagName,
    required this.versionName,
    required this.releaseNotes,
    this.publishedAt,
    this.assets = const [],
  });

  factory AppRelease.fromJson(Map<String, dynamic> json) => AppRelease(
    tagName: json['tagName']?.toString() ?? '',
    versionName: json['versionName']?.toString() ?? '',
    releaseNotes: json['releaseNotes']?.toString() ?? '',
    publishedAt: json['publishedAt'] != null
        ? DateTime.tryParse(json['publishedAt'].toString())
        : null,
    assets:
        (json['assets'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(ReleaseAsset.fromJson)
            .toList() ??
        const [],
  );

  Map<String, dynamic> toJson() => {
    'tagName': tagName,
    'versionName': versionName,
    'releaseNotes': releaseNotes,
    'publishedAt': publishedAt?.toIso8601String(),
    'assets': assets.map((a) => a.toJson()).toList(),
  };
}

class AppCategory {
  final String slug;
  final String name;
  final String iconKey;
  final String description;

  const AppCategory({
    required this.slug,
    required this.name,
    required this.iconKey,
    this.description = '',
  });

  factory AppCategory.fromJson(Map<String, dynamic> json) => AppCategory(
    slug: json['slug']?.toString() ?? 'utilities',
    name: json['name']?.toString() ?? 'Utilities',
    iconKey: json['iconKey']?.toString() ?? 'widgets',
    description: json['description']?.toString() ?? '',
  );
}

class AppReview {
  final String id;
  final String userId;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final int rating;
  final String title;
  final String body;
  final String appVersion;
  final DateTime? createdAt;

  const AppReview({
    required this.id,
    required this.userId,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    required this.rating,
    required this.title,
    required this.body,
    required this.appVersion,
    this.createdAt,
  });

  factory AppReview.fromJson(Map<String, dynamic> json) => AppReview(
    id: json['id']?.toString() ?? '',
    userId: json['userId']?.toString() ?? '',
    username: json['username']?.toString() ?? 'user',
    displayName: json['displayName']?.toString() ?? 'User',
    avatarUrl: json['avatarUrl']?.toString(),
    rating: (json['rating'] as num?)?.toInt() ?? 5,
    title: json['title']?.toString() ?? '',
    body: json['body']?.toString() ?? '',
    appVersion: json['appVersion']?.toString() ?? '',
    createdAt: json['createdAt'] != null
        ? DateTime.tryParse(json['createdAt'].toString())
        : null,
  );
}

class StoreApp {
  final String id;
  final String githubOwner;
  final String githubRepo;
  final String fullName;
  final String? packageName;
  final String name;
  final String tagline;
  final String description;
  final String category;
  final String developerName;
  final String developerUrl;
  final String? developerAvatarUrl;
  final String? iconUrl;
  final List<String> screenshots;
  final String? videoUrl;
  final String? license;
  final int stars;
  final int forks;
  final int openIssues;
  final List<String> topics;
  final String? homepageUrl;
  final String? playStoreUrl;
  final String repoUrl;
  final String? latestVersion;
  final String? latestTag;
  final DateTime? releaseDate;
  final DateTime? repoUpdatedAt;
  final String? apkDownloadUrl;
  final String? apkFileName;
  final int apkSizeBytes;
  final String? apkSha256;
  final int? minSdk;
  final List<String> permissions;
  final String changelog;
  final bool downloadAvailable;
  final bool isFeatured;
  final bool isHiddenGem;
  final bool isDevPick;
  final String discoveryBucket;
  final double avgRating;
  final int reviewCount;
  final List<AppRelease> releases;
  final List<StoreApp> similarApps;
  final List<AppReview> reviews;
  // Phase 2 app-catalog fields (website catalog se). sourceType:
  // github | fdroid | play | web | none; null = purana snapshot/backend app.
  final String? sourceType;
  final String? officialUrl;
  final String? categoryLabel;
  final List<String> guideSteps;
  final String? limitText;
  final String? emoji;
  final DateTime? dateAdded;

  const StoreApp({
    required this.id,
    required this.githubOwner,
    required this.githubRepo,
    required this.fullName,
    this.packageName,
    required this.name,
    required this.tagline,
    required this.description,
    required this.category,
    required this.developerName,
    required this.developerUrl,
    this.developerAvatarUrl,
    this.iconUrl,
    this.screenshots = const [],
    this.videoUrl,
    this.license,
    this.stars = 0,
    this.forks = 0,
    this.openIssues = 0,
    this.topics = const [],
    this.homepageUrl,
    this.playStoreUrl,
    required this.repoUrl,
    this.latestVersion,
    this.latestTag,
    this.releaseDate,
    this.repoUpdatedAt,
    this.apkDownloadUrl,
    this.apkFileName,
    this.apkSizeBytes = 0,
    this.apkSha256,
    this.minSdk,
    this.permissions = const [],
    this.changelog = '',
    this.downloadAvailable = false,
    this.isFeatured = false,
    this.isHiddenGem = false,
    this.isDevPick = false,
    this.discoveryBucket = 'curated',
    this.avgRating = 0,
    this.reviewCount = 0,
    this.releases = const [],
    this.similarApps = const [],
    this.reviews = const [],
    this.sourceType,
    this.officialUrl,
    this.categoryLabel,
    this.guideSteps = const [],
    this.limitText,
    this.emoji,
    this.dateAdded,
  });

  StoreApp copyWith({
    String? packageName,
    String? name,
    String? tagline,
    String? description,
    String? category,
    String? developerName,
    String? developerUrl,
    String? developerAvatarUrl,
    String? iconUrl,
    List<String>? screenshots,
    String? videoUrl,
    String? license,
    int? stars,
    int? forks,
    int? openIssues,
    List<String>? topics,
    String? homepageUrl,
    String? playStoreUrl,
    String? repoUrl,
    String? latestVersion,
    String? latestTag,
    DateTime? releaseDate,
    DateTime? repoUpdatedAt,
    String? apkDownloadUrl,
    String? apkFileName,
    int? apkSizeBytes,
    String? apkSha256,
    int? minSdk,
    List<String>? permissions,
    String? changelog,
    bool? downloadAvailable,
    bool? isFeatured,
    bool? isHiddenGem,
    bool? isDevPick,
    String? discoveryBucket,
    double? avgRating,
    int? reviewCount,
    List<AppRelease>? releases,
    List<StoreApp>? similarApps,
    List<AppReview>? reviews,
    String? sourceType,
    String? officialUrl,
    String? categoryLabel,
    List<String>? guideSteps,
    String? limitText,
    String? emoji,
    DateTime? dateAdded,
  }) => StoreApp(
    id: id,
    githubOwner: githubOwner,
    githubRepo: githubRepo,
    fullName: fullName,
    packageName: packageName ?? this.packageName,
    name: name ?? this.name,
    tagline: tagline ?? this.tagline,
    description: description ?? this.description,
    category: category ?? this.category,
    developerName: developerName ?? this.developerName,
    developerUrl: developerUrl ?? this.developerUrl,
    developerAvatarUrl: developerAvatarUrl ?? this.developerAvatarUrl,
    iconUrl: iconUrl ?? this.iconUrl,
    screenshots: screenshots ?? this.screenshots,
    videoUrl: videoUrl ?? this.videoUrl,
    license: license ?? this.license,
    stars: stars ?? this.stars,
    forks: forks ?? this.forks,
    openIssues: openIssues ?? this.openIssues,
    topics: topics ?? this.topics,
    homepageUrl: homepageUrl ?? this.homepageUrl,
    playStoreUrl: playStoreUrl ?? this.playStoreUrl,
    repoUrl: repoUrl ?? this.repoUrl,
    latestVersion: latestVersion ?? this.latestVersion,
    latestTag: latestTag ?? this.latestTag,
    releaseDate: releaseDate ?? this.releaseDate,
    repoUpdatedAt: repoUpdatedAt ?? this.repoUpdatedAt,
    apkDownloadUrl: apkDownloadUrl ?? this.apkDownloadUrl,
    apkFileName: apkFileName ?? this.apkFileName,
    apkSizeBytes: apkSizeBytes ?? this.apkSizeBytes,
    apkSha256: apkSha256 ?? this.apkSha256,
    minSdk: minSdk ?? this.minSdk,
    permissions: permissions ?? this.permissions,
    changelog: changelog ?? this.changelog,
    downloadAvailable: downloadAvailable ?? this.downloadAvailable,
    isFeatured: isFeatured ?? this.isFeatured,
    isHiddenGem: isHiddenGem ?? this.isHiddenGem,
    isDevPick: isDevPick ?? this.isDevPick,
    discoveryBucket: discoveryBucket ?? this.discoveryBucket,
    avgRating: avgRating ?? this.avgRating,
    reviewCount: reviewCount ?? this.reviewCount,
    releases: releases ?? this.releases,
    similarApps: similarApps ?? this.similarApps,
    reviews: reviews ?? this.reviews,
    sourceType: sourceType ?? this.sourceType,
    officialUrl: officialUrl ?? this.officialUrl,
    categoryLabel: categoryLabel ?? this.categoryLabel,
    guideSteps: guideSteps ?? this.guideSteps,
    limitText: limitText ?? this.limitText,
    emoji: emoji ?? this.emoji,
    dateAdded: dateAdded ?? this.dateAdded,
  );

  factory StoreApp.fromJson(Map<String, dynamic> json) => StoreApp(
    id:
        json['id']?.toString() ??
        (json['fullName']?.toString().toLowerCase().replaceAll(
              RegExp(r'[^a-z0-9]+'),
              '-',
            ) ??
            ''),
    githubOwner: json['githubOwner']?.toString() ?? '',
    githubRepo: json['githubRepo']?.toString() ?? '',
    fullName: json['fullName']?.toString() ?? '',
    packageName: json['packageName']?.toString(),
    name: json['name']?.toString() ?? '',
    tagline: json['tagline']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    category: json['category']?.toString() ?? 'utilities',
    developerName: json['developerName']?.toString() ?? '',
    developerUrl: json['developerUrl']?.toString() ?? '',
    developerAvatarUrl: json['developerAvatarUrl']?.toString(),
    iconUrl: json['iconUrl']?.toString(),
    screenshots:
        (json['screenshots'] as List?)?.map((e) => e.toString()).toList() ??
        const [],
    videoUrl: json['videoUrl']?.toString(),
    license: json['license']?.toString(),
    stars: (json['stars'] as num?)?.toInt() ?? 0,
    forks: (json['forks'] as num?)?.toInt() ?? 0,
    openIssues: (json['openIssues'] as num?)?.toInt() ?? 0,
    topics:
        (json['topics'] as List?)?.map((e) => e.toString()).toList() ??
        const [],
    homepageUrl: json['homepageUrl']?.toString(),
    playStoreUrl: json['playStoreUrl']?.toString(),
    repoUrl: json['repoUrl']?.toString() ?? '',
    latestVersion: json['latestVersion']?.toString(),
    latestTag: json['latestTag']?.toString(),
    releaseDate: json['releaseDate'] != null
        ? DateTime.tryParse(json['releaseDate'].toString())
        : null,
    repoUpdatedAt: json['repoUpdatedAt'] != null
        ? DateTime.tryParse(json['repoUpdatedAt'].toString())
        : null,
    apkDownloadUrl: json['apkDownloadUrl']?.toString(),
    apkFileName: json['apkFileName']?.toString(),
    apkSizeBytes: (json['apkSizeBytes'] as num?)?.toInt() ?? 0,
    apkSha256: json['apkSha256']?.toString(),
    minSdk: (json['minSdk'] as num?)?.toInt(),
    permissions:
        (json['permissions'] as List?)?.map((e) => e.toString()).toList() ??
        const [],
    changelog: json['changelog']?.toString() ?? '',
    downloadAvailable: json['downloadAvailable'] == true,
    isFeatured: json['isFeatured'] == true,
    isHiddenGem: json['isHiddenGem'] == true,
    isDevPick: json['isDevPick'] == true,
    discoveryBucket: json['discoveryBucket']?.toString() ?? 'curated',
    avgRating: (json['avgRating'] as num?)?.toDouble() ?? 0.0,
    reviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
    releases:
        (json['releases'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(AppRelease.fromJson)
            .toList() ??
        const [],
    similarApps:
        (json['similarApps'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(StoreApp.fromJson)
            .toList() ??
        const [],
    reviews:
        (json['reviews'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(AppReview.fromJson)
            .toList() ??
        const [],
    sourceType: json['sourceType']?.toString(),
    officialUrl: json['officialUrl']?.toString(),
    categoryLabel: json['categoryLabel']?.toString(),
    guideSteps:
        (json['guideSteps'] as List?)?.map((e) => e.toString()).toList() ??
        const [],
    limitText: json['limitText']?.toString(),
    emoji: json['emoji']?.toString(),
    dateAdded: json['dateAdded'] != null
        ? DateTime.tryParse(json['dateAdded'].toString())
        : null,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'githubOwner': githubOwner,
    'githubRepo': githubRepo,
    'fullName': fullName,
    'packageName': packageName,
    'name': name,
    'tagline': tagline,
    'description': description,
    'category': category,
    'developerName': developerName,
    'developerUrl': developerUrl,
    'developerAvatarUrl': developerAvatarUrl,
    'iconUrl': iconUrl,
    'screenshots': screenshots,
    'videoUrl': videoUrl,
    'license': license,
    'stars': stars,
    'forks': forks,
    'openIssues': openIssues,
    'topics': topics,
    'homepageUrl': homepageUrl,
    'playStoreUrl': playStoreUrl,
    'repoUrl': repoUrl,
    'latestVersion': latestVersion,
    'latestTag': latestTag,
    'releaseDate': releaseDate?.toIso8601String(),
    'repoUpdatedAt': repoUpdatedAt?.toIso8601String(),
    'apkDownloadUrl': apkDownloadUrl,
    'apkFileName': apkFileName,
    'apkSizeBytes': apkSizeBytes,
    'apkSha256': apkSha256,
    'minSdk': minSdk,
    'permissions': permissions,
    'changelog': changelog,
    'downloadAvailable': downloadAvailable,
    'isFeatured': isFeatured,
    'isHiddenGem': isHiddenGem,
    'isDevPick': isDevPick,
    'discoveryBucket': discoveryBucket,
    'avgRating': avgRating,
    'reviewCount': reviewCount,
    'releases': releases.map((r) => r.toJson()).toList(),
    'sourceType': sourceType,
    'officialUrl': officialUrl,
    'categoryLabel': categoryLabel,
    'guideSteps': guideSteps,
    'limitText': limitText,
    'emoji': emoji,
    'dateAdded': dateAdded?.toIso8601String(),
  };
}

class DiscoverFeed {
  final List<StoreApp> spotlight;
  final List<StoreApp> dailyRadar;
  final List<StoreApp> recentlyReleased;
  final List<StoreApp> recentlyUpdated;
  final List<StoreApp> trending;
  final List<StoreApp> popular;
  final List<StoreApp> hiddenGems;
  final List<StoreApp> devPicks;
  final List<AppCategory> categories;

  const DiscoverFeed({
    this.spotlight = const [],
    this.dailyRadar = const [],
    this.recentlyReleased = const [],
    this.recentlyUpdated = const [],
    this.trending = const [],
    this.popular = const [],
    this.hiddenGems = const [],
    this.devPicks = const [],
    this.categories = const [],
  });

  factory DiscoverFeed.fromJson(Map<String, dynamic> json) {
    List<StoreApp> parseList(String key) =>
        (json[key] as List?)
            ?.whereType<Map<String, dynamic>>()
            .map(StoreApp.fromJson)
            .toList() ??
        const [];
    return DiscoverFeed(
      spotlight: parseList('spotlight'),
      dailyRadar: parseList('dailyRadar'),
      recentlyReleased: parseList('recentlyReleased'),
      recentlyUpdated: parseList('recentlyUpdated'),
      trending: parseList('trending'),
      popular: parseList('popular'),
      hiddenGems: parseList('hiddenGems'),
      devPicks: parseList('devPicks'),
      categories:
          (json['categories'] as List?)
              ?.whereType<Map<String, dynamic>>()
              .map(AppCategory.fromJson)
              .toList() ??
          const [],
    );
  }
}

class StoreUser {
  final String id;
  final String? email;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String role;
  final String? githubUsername;

  const StoreUser({
    required this.id,
    this.email,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.role = 'user',
    this.githubUsername,
  });

  bool get isAdmin => role == 'admin';

  factory StoreUser.fromJson(Map<String, dynamic> json) => StoreUser(
    id: json['id']?.toString() ?? '',
    email: json['email']?.toString(),
    username: json['username']?.toString() ?? '',
    displayName:
        json['displayName']?.toString() ?? json['username']?.toString() ?? '',
    avatarUrl: json['avatarUrl']?.toString(),
    role: json['role']?.toString() ?? 'user',
    githubUsername: json['githubUsername']?.toString(),
  );
}

class UserCollection {
  final String id;
  final String name;
  final String description;
  final List<String> appIds;

  const UserCollection({
    required this.id,
    required this.name,
    this.description = '',
    this.appIds = const [],
  });

  factory UserCollection.fromJson(Map<String, dynamic> json) => UserCollection(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    appIds:
        (json['appIds'] as List?)?.map((e) => e.toString()).toList() ??
        const [],
  );
}

enum DownloadStatus {
  queued,
  downloading,
  paused,
  verifying,
  completed,

  /// Installer khula hai (user Android installer mein hai). Install
  /// event aane ya samay nikalne par wapas completed ho jata hai.
  installing,
  failed,
  cancelled,
}

class DownloadTaskItem {
  final String id;
  final String appId;
  final String appName;
  final String? iconUrl;
  final String version;
  final String downloadUrl;
  final String fileName;
  final String? localPath;
  final int downloadedBytes;
  final int totalBytes;
  final double speedBytesPerSec;
  final bool supportsRange;
  final String? expectedSha256;
  final String? actualSha256;
  final String
  checksumStatus; // pending | verified | mismatch | no_upstream_checksum
  final String? detectedPackageName;
  final List<String> detectedPermissions;
  final bool signatureConflict;
  final DownloadStatus status;
  final String? errorMessage;
  final DateTime updatedAt;
  final List<String> bundledAbis;
  final List<String> detectedTrackers;
  final bool isDebuggable;

  /// Wi-Fi-only ON hai aur abhi Wi-Fi nahi hai — background service
  /// Wi-Fi milte hi khud shuru karegi. Status queued rehta hai.
  final bool waitingForWifi;

  /// Installer kab khola gaya (installing status ke saath).
  final DateTime? installStartedAt;

  const DownloadTaskItem({
    required this.id,
    required this.appId,
    required this.appName,
    this.iconUrl,
    required this.version,
    required this.downloadUrl,
    required this.fileName,
    this.localPath,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.speedBytesPerSec = 0,
    this.supportsRange = true,
    this.expectedSha256,
    this.actualSha256,
    this.checksumStatus = 'pending',
    this.detectedPackageName,
    this.detectedPermissions = const [],
    this.signatureConflict = false,
    this.status = DownloadStatus.queued,
    this.errorMessage,
    required this.updatedAt,
    this.bundledAbis = const [],
    this.detectedTrackers = const [],
    this.isDebuggable = false,
    this.waitingForWifi = false,
    this.installStartedAt,
  });

  double get progress =>
      totalBytes > 0 ? (downloadedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;

  DownloadTaskItem copyWith({
    String? localPath,
    int? downloadedBytes,
    int? totalBytes,
    double? speedBytesPerSec,
    bool? supportsRange,
    String? actualSha256,
    String? checksumStatus,
    String? detectedPackageName,
    List<String>? detectedPermissions,
    bool? signatureConflict,
    DownloadStatus? status,
    String? errorMessage,
    DateTime? updatedAt,
    List<String>? bundledAbis,
    List<String>? detectedTrackers,
    bool? isDebuggable,
    bool? waitingForWifi,
    DateTime? Function()? installStartedAt,
  }) => DownloadTaskItem(
    id: id,
    appId: appId,
    appName: appName,
    iconUrl: iconUrl,
    version: version,
    downloadUrl: downloadUrl,
    fileName: fileName,
    localPath: localPath ?? this.localPath,
    downloadedBytes: downloadedBytes ?? this.downloadedBytes,
    totalBytes: totalBytes ?? this.totalBytes,
    speedBytesPerSec: speedBytesPerSec ?? this.speedBytesPerSec,
    supportsRange: supportsRange ?? this.supportsRange,
    expectedSha256: expectedSha256,
    actualSha256: actualSha256 ?? this.actualSha256,
    checksumStatus: checksumStatus ?? this.checksumStatus,
    detectedPackageName: detectedPackageName ?? this.detectedPackageName,
    detectedPermissions: detectedPermissions ?? this.detectedPermissions,
    signatureConflict: signatureConflict ?? this.signatureConflict,
    status: status ?? this.status,
    errorMessage: errorMessage,
    updatedAt: updatedAt ?? DateTime.now(),
    bundledAbis: bundledAbis ?? this.bundledAbis,
    detectedTrackers: detectedTrackers ?? this.detectedTrackers,
    isDebuggable: isDebuggable ?? this.isDebuggable,
    waitingForWifi: waitingForWifi ?? this.waitingForWifi,
    installStartedAt: installStartedAt != null
        ? installStartedAt()
        : this.installStartedAt,
  );
}

class InstalledPackageInfo {
  final String packageName;
  final String versionName;
  final int versionCode;
  final String? signingCertSha256;

  const InstalledPackageInfo({
    required this.packageName,
    required this.versionName,
    required this.versionCode,
    this.signingCertSha256,
  });
}

class SelfUpdateInfo {
  final String latestVersion;
  final String tagName;
  final String releaseNotes;
  final String apkDownloadUrl;
  final int apkSizeBytes;
  final String? apkSha256;
  final bool isMandatory;
  final DateTime? publishedAt;

  const SelfUpdateInfo({
    required this.latestVersion,
    required this.tagName,
    required this.releaseNotes,
    required this.apkDownloadUrl,
    required this.apkSizeBytes,
    this.apkSha256,
    this.isMandatory = false,
    this.publishedAt,
  });
}

class RateLimitInfo {
  final int? remaining;
  final int? limit;
  final DateTime? resetAt;

  const RateLimitInfo({this.remaining, this.limit, this.resetAt});
}

/// Compares semantic versions (e.g. "v1.2.10" vs "1.2.2"). Returns >0 if a > b.
int compareSemVer(String a, String b) {
  List<int> parse(String v) => v
      .trim()
      .replaceFirst(RegExp(r'^v', caseSensitive: false), '')
      .split(RegExp(r'[-+]'))
      .first
      .split('.')
      .map((part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
      .toList();

  final pa = parse(a);
  final pb = parse(b);
  final len = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < len; i++) {
    final av = i < pa.length ? pa[i] : 0;
    final bv = i < pb.length ? pb[i] : 0;
    if (av != bv) return av.compareTo(bv);
  }
  return 0;
}

String formatBytes(int bytes) {
  if (bytes <= 0) return 'Unknown';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String formatCompactCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}k';
  return n.toString();
}
