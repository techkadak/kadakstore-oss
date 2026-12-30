import 'dart:convert';

import '../config/app_config.dart';
import '../models/models.dart';
import 'featured_logic.dart';
import 'reel_logic.dart';

export 'reel_logic.dart';

/// Phase 2: website app-catalog (catalog/app-catalog.json) ko StoreApp
/// library mein badalna, snapshot/live apps ke saath duplicate-safe merge
/// karna, aur home feed rails banana. Sab pure functions hain taaki test
/// ho sakein. Nakli data kahin nahi banta: jo field catalog mein null hai
/// woh app mein bhi khaali rehta hai.

class AppCatalogData {
  final List<StoreApp> apps;
  final DateTime? generatedAt;
  final List<String> latestPostSlugs;
  final List<String> trendingSlugs;

  /// v3.15.0 daily trending crown: website catalog.json ka
  /// `trendingTop3` [{rank, slug, name}] rank order mein (max 3
  /// slugs). Field na ho toh khaali — arena purani ranking par
  /// rehta hai, nakli crown kabhi nahi.
  final List<String> trendingTop3Slugs;

  /// `trendingTop3` kis din ka hai (`trendingDate`, aam taur par
  /// `yyyy-MM-dd`). Crown sirf tab lagta hai jab ye aaj ki tareekh
  /// ho — purana top-3 "Aaj ka trending" bolkar nahi dikhta.
  final String? trendingDate;

  /// v3.15.0 featured/sponsored app (catalog `featured` field).
  /// untilDate guzarne par home par nahi dikhta.
  final FeaturedApp? featured;

  /// v3.15.0 custom headline (catalog `headline` field) —
  /// home ticker mein sabse pehle scrolling dikhta hai.
  final CatalogHeadline? headline;

  /// v3.19.0 "Aaj ki Reel": website catalog ka `reels` field,
  /// sabse nayi reel pehle. Roz reel post ke saath website data
  /// badalta hai, app update nahi karna padta.
  final List<CatalogReel> reels;

  const AppCatalogData({
    this.apps = const [],
    this.generatedAt,
    this.latestPostSlugs = const [],
    this.trendingSlugs = const [],
    this.trendingTop3Slugs = const [],
    this.trendingDate,
    this.featured,
    this.headline,
    this.reels = const [],
  });

  bool get isEmpty => apps.isEmpty;
}

/// Website category label -> app category slug (AppConfig.defaultCategories).
/// Asli label StoreApp.categoryLabel mein rehta hai, display/search ke liye.
const Map<String, String> catalogCategorySlugs = {
  'AI': 'ai',
  'AI Tools': 'ai',
  'Privacy': 'security',
  'Security': 'security',
  'Audio': 'music',
  'Music': 'music',
  'Video': 'video',
  'Media': 'video',
  'Notes': 'productivity',
  'Productivity': 'productivity',
  'Tasks': 'productivity',
  'Reading': 'productivity',
  'Books': 'productivity',
  'Documents': 'productivity',
  'PDF Tools': 'productivity',
  'Office': 'productivity',
  'Writing': 'productivity',
  'Calendar': 'productivity',
  'Finance': 'productivity',
  'Contacts': 'productivity',
  'Cloud': 'productivity',
  'Launcher': 'customization',
  'Customization': 'customization',
  'Keyboard': 'customization',
  'Wallpaper': 'customization',
  'Weather': 'customization',
  'Clock': 'customization',
  'Gallery': 'photography',
  'Photo': 'photography',
  'Photos': 'photography',
  'Camera': 'photography',
  'Photo Editor': 'photography',
  'Art': 'photography',
  'Scanner': 'photography',
  'Tools': 'tools',
  'Developer': 'tools',
  'Store': 'tools',
  'Root': 'tools',
  'Automation': 'tools',
  'Backup': 'tools',
  'Network': 'tools',
  'Accessibility': 'tools',
  'Creator Tools': 'tools',
  'Tech Kadak': 'tools',
  'Communication': 'communication',
  'Messaging': 'communication',
  'Email': 'communication',
  'Social': 'communication',
  'Sharing': 'communication',
  'File Sharing': 'communication',
  'Sync': 'communication',
  'Connectivity': 'communication',
  'Browser': 'internet',
  'Maps': 'internet',
  'News': 'internet',
  'Education': 'education',
  'Study': 'education',
  'Science': 'education',
  'Dictionary': 'education',
  'Translation': 'education',
  'Games': 'games',
  'Files': 'utilities',
  'File Manager': 'utilities',
  'Health': 'utilities',
  'Fitness': 'utilities',
  'Digital Wellbeing': 'utilities',
  'Wellbeing': 'utilities',
  'Notifications': 'utilities',
};

String catalogCategorySlug(String label) =>
    catalogCategorySlugs[label.trim()] ?? 'utilities';

String? _nonEmpty(Object? value) {
  final s = value?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

/// Link se source classify (build_app_catalog.mjs wala hi niyam).
/// Website catalog.json mein `source`/`repo`/`packageName` na bhi
/// hon toh link se asal pehchan ban jaati hai — guess nahi, URL
/// ka host/path hi saboot hai.
({String source, String? repo, String? packageName}) classifyCatalogLink(
  String? link,
) {
  final uri = link == null ? null : Uri.tryParse(link.trim());
  if (uri == null || uri.host.isEmpty) {
    return (source: 'none', repo: null, packageName: null);
  }
  final host = uri.host.replaceFirst(RegExp(r'^www\.'), '');
  final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (host == 'github.com') {
    if (parts.length >= 2) {
      return (
        source: 'github',
        repo: '${parts[0]}/${parts[1]}',
        packageName: null,
      );
    }
    return (source: 'web', repo: null, packageName: null);
  }
  if (host == 'f-droid.org') {
    final pkg = parts.isEmpty ? null : parts.last;
    if (pkg != null && pkg.contains('.')) {
      return (source: 'fdroid', repo: null, packageName: pkg);
    }
    return (source: 'web', repo: null, packageName: null);
  }
  if (host == 'play.google.com') {
    final pkg = uri.queryParameters['id'];
    return pkg != null && pkg.isNotEmpty
        ? (source: 'play', repo: null, packageName: pkg)
        : (source: 'web', repo: null, packageName: null);
  }
  return (source: 'web', repo: null, packageName: null);
}

/// Ek catalog entry -> StoreApp. Resolve na hua ho toh downloadAvailable
/// false rahega aur officialUrl + guide hi raasta hoga.
///
/// Website catalog.json ke field naam repo catalog wale hi hain
/// (category/description/iconUrl/dateAdded); phir bhi data.js wale
/// chhote naam (cat/desc/icon/date) fallback mein padhe jaate hain
/// taaki format ka chhota farq poora catalog khaali na kar de.
StoreApp storeAppFromCatalogEntry(Map<String, dynamic> entry) {
  final slug = _nonEmpty(entry['slug']) ?? '';
  final link = _nonEmpty(entry['link']);
  final classified = classifyCatalogLink(link);
  final source = _nonEmpty(entry['source']) ?? classified.source;
  final repo = _nonEmpty(entry['repo']) ?? classified.repo;
  final owner = repo?.split('/').firstOrNull ?? '';
  final repoName = (repo != null && repo.contains('/'))
      ? repo.split('/').last
      : '';
  final categoryLabel = _nonEmpty(entry['category']) ?? _nonEmpty(entry['cat']);
  final apkUrl = _nonEmpty(entry['apkUrl']);
  final version = _nonEmpty(entry['latestVersion']);
  final tag = _nonEmpty(entry['releaseTag']);
  final releaseDate = entry['releaseDate'] != null
      ? DateTime.tryParse(entry['releaseDate'].toString())
      : null;
  final changelog = _nonEmpty(entry['changelog']) ?? '';
  final assets =
      (entry['apkAssets'] as List?)
          ?.whereType<Map<String, dynamic>>()
          .map(
            (a) => ReleaseAsset(
              name: a['name']?.toString() ?? 'app.apk',
              downloadUrl: a['url']?.toString() ?? '',
              sizeBytes: (a['sizeBytes'] as num?)?.toInt() ?? 0,
              sha256: _nonEmpty(a['sha256']),
            ),
          )
          .where((a) => a.downloadUrl.isNotEmpty)
          .toList() ??
      const <ReleaseAsset>[];

  return StoreApp(
    id: slug,
    githubOwner: source == 'github' ? owner : '',
    githubRepo: source == 'github' ? repoName : '',
    fullName: source == 'github' ? (repo ?? '') : '',
    packageName: _nonEmpty(entry['packageName']) ?? classified.packageName,
    name: _nonEmpty(entry['name']) ?? slug,
    tagline: _nonEmpty(entry['tag']) ?? '',
    description:
        _nonEmpty(entry['description']) ?? _nonEmpty(entry['desc']) ?? '',
    category: catalogCategorySlug(categoryLabel ?? ''),
    developerName: source == 'github' ? owner : '',
    developerUrl: source == 'github' && owner.isNotEmpty
        ? 'https://github.com/$owner'
        : '',
    iconUrl: _nonEmpty(entry['iconUrl']) ?? _nonEmpty(entry['icon']),
    repoUrl: source == 'github' && repo != null
        ? 'https://github.com/$repo'
        : '',
    playStoreUrl: source == 'play' ? link : null,
    homepageUrl: source == 'web' ? link : null,
    latestVersion: version,
    latestTag: tag,
    releaseDate: releaseDate,
    apkDownloadUrl: apkUrl,
    apkFileName: _nonEmpty(entry['apkFileName']),
    apkSizeBytes: (entry['apkSizeBytes'] as num?)?.toInt() ?? 0,
    apkSha256: _nonEmpty(entry['sha256']),
    changelog: changelog,
    downloadAvailable: apkUrl != null,
    discoveryBucket: 'catalog',
    releases: assets.isEmpty
        ? const []
        : [
            AppRelease(
              tagName: tag ?? version ?? '',
              versionName: version ?? tag ?? '',
              releaseNotes: changelog,
              publishedAt: releaseDate,
              assets: assets,
            ),
          ],
    sourceType: source,
    officialUrl: link,
    categoryLabel: categoryLabel,
    guideSteps:
        (entry['guide'] as List?)?.map((e) => e.toString()).toList() ??
        const [],
    limitText: _nonEmpty(entry['limit']),
    emoji: _nonEmpty(entry['emoji']),
    dateAdded: (entry['dateAdded'] ?? entry['date']) != null
        ? DateTime.tryParse((entry['dateAdded'] ?? entry['date']).toString())
        : null,
  );
}

/// Website catalog ka `trendingTop3` [{rank, slug, name}] -> rank
/// order mein max 3 slugs. Rank na ho toh list ki position hi rank
/// hai; duplicate slug ek hi baar; plain string entry bhi slug
/// maan li jaati hai. Galat shape par khaali list (purani ranking),
/// crash kabhi nahi.
List<String> parseTrendingTop3Slugs(Object? raw) {
  if (raw is! List) return const [];
  final ranked = <({int rank, int index, String slug})>[];
  for (var i = 0; i < raw.length; i++) {
    final item = raw[i];
    String? slug;
    int? rank;
    if (item is Map) {
      slug = _nonEmpty(item['slug']);
      rank =
          (item['rank'] as num?)?.toInt() ??
          int.tryParse(item['rank']?.toString() ?? '');
    } else if (item is String) {
      slug = _nonEmpty(item);
    }
    if (slug == null) continue;
    ranked.add((rank: rank ?? i + 1, index: i, slug: slug));
  }
  ranked.sort((a, b) {
    final c = a.rank.compareTo(b.rank);
    return c != 0 ? c : a.index.compareTo(b.index);
  });
  final seen = <String>{};
  return [
    for (final r in ranked)
      if (seen.add(r.slug)) r.slug,
  ].take(3).toList();
}

/// Poora app-catalog.json parse. Galat/adhura JSON ho toh khaali data
/// (caller bundled/cache fallback par rahega), crash kabhi nahi.
AppCatalogData parseAppCatalog(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return const AppCatalogData();
    final entries =
        (decoded['apps'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .where((e) => _nonEmpty(e['slug']) != null)
            .toList() ??
        const <Map<String, dynamic>>[];
    final latest = decoded['latestPost'];
    return AppCatalogData(
      apps: entries.map(storeAppFromCatalogEntry).toList(),
      generatedAt: decoded['generatedAt'] != null
          ? DateTime.tryParse(decoded['generatedAt'].toString())
          : null,
      latestPostSlugs: latest is Map
          ? ((latest['apps'] as List?)?.map((e) => e.toString()).toList() ??
                const [])
          : const [],
      trendingSlugs: entries
          .where((e) => e['trending'] == true)
          .map((e) => e['slug'].toString())
          .toList(),
      trendingTop3Slugs: parseTrendingTop3Slugs(decoded['trendingTop3']),
      trendingDate: _nonEmpty(decoded['trendingDate']),
      featured: parseFeatured(decoded['featured']),
      headline: parseHeadline(decoded['headline']),
      reels: parseReels(decoded['reels']),
    );
  } catch (_) {
    return const AppCatalogData();
  }
}

/// Developer avatar ko app icon kabhi nahi banana (website par ye galti
/// ho chuki hai): iconUrl avatar ke barabar ho toh icon nahi hai.
String? realIconUrl(StoreApp app) {
  final icon = app.iconUrl?.trim();
  if (icon == null || icon.isEmpty) return null;
  if (app.developerAvatarUrl != null && icon == app.developerAvatarUrl) {
    return null;
  }
  return icon;
}

/// Do ek hi app ke records merge: [primary] ki pehchan/catalog jaankari
/// (real icon, Hinglish tag/desc/guide/limit) jeet-ti hai, [secondary]
/// sirf khaali jagah bharta hai (stars, screenshots, license...).
/// APK bundle (version/url/size/date) uska jeet-ta hai jiska release
/// naya ho, taaki detail screen par fresh GitHub release catalog ke
/// purane resolve ko peeche chhod sake.
StoreApp mergeStoreApps(StoreApp primary, StoreApp secondary) {
  final primaryDate = primary.releaseDate;
  final secondaryDate = secondary.releaseDate;
  final bool secondaryApkWins;
  if (secondary.downloadAvailable && !primary.downloadAvailable) {
    secondaryApkWins = true;
  } else if (primary.downloadAvailable && secondary.downloadAvailable) {
    secondaryApkWins =
        secondaryDate != null &&
        (primaryDate == null || secondaryDate.isAfter(primaryDate));
  } else {
    secondaryApkWins = false;
  }
  final apkSource = secondaryApkWins ? secondary : primary;
  final other = secondaryApkWins ? primary : secondary;

  String pick(String a, String b) => a.trim().isNotEmpty ? a : b;
  T? pickNullable<T>(T? a, T? b) => a ?? b;

  return StoreApp(
    id: primary.id,
    githubOwner: pick(primary.githubOwner, secondary.githubOwner),
    githubRepo: pick(primary.githubRepo, secondary.githubRepo),
    fullName: pick(primary.fullName, secondary.fullName),
    packageName: pickNullable(primary.packageName, secondary.packageName),
    name: pick(primary.name, secondary.name),
    tagline: pick(primary.tagline, secondary.tagline),
    description: pick(primary.description, secondary.description),
    category: primary.category,
    developerName: pick(primary.developerName, secondary.developerName),
    developerUrl: pick(primary.developerUrl, secondary.developerUrl),
    developerAvatarUrl: pickNullable(
      primary.developerAvatarUrl,
      secondary.developerAvatarUrl,
    ),
    iconUrl: realIconUrl(primary) ?? realIconUrl(secondary),
    screenshots: primary.screenshots.isNotEmpty
        ? primary.screenshots
        : secondary.screenshots,
    videoUrl: pickNullable(primary.videoUrl, secondary.videoUrl),
    license: pickNullable(primary.license, secondary.license),
    stars: primary.stars > secondary.stars ? primary.stars : secondary.stars,
    forks: primary.forks > secondary.forks ? primary.forks : secondary.forks,
    openIssues: primary.openIssues > secondary.openIssues
        ? primary.openIssues
        : secondary.openIssues,
    topics: {...primary.topics, ...secondary.topics}.toList(),
    homepageUrl: pickNullable(primary.homepageUrl, secondary.homepageUrl),
    playStoreUrl: pickNullable(primary.playStoreUrl, secondary.playStoreUrl),
    repoUrl: pick(primary.repoUrl, secondary.repoUrl),
    latestVersion: apkSource.latestVersion ?? other.latestVersion,
    latestTag: apkSource.latestTag ?? other.latestTag,
    releaseDate: apkSource.releaseDate ?? other.releaseDate,
    repoUpdatedAt: primary.repoUpdatedAt ?? secondary.repoUpdatedAt,
    apkDownloadUrl: apkSource.apkDownloadUrl,
    apkFileName: apkSource.apkFileName,
    apkSizeBytes: apkSource.apkSizeBytes,
    apkSha256: apkSource.apkSha256 ?? other.apkSha256,
    minSdk: primary.minSdk ?? secondary.minSdk,
    permissions: primary.permissions.isNotEmpty
        ? primary.permissions
        : secondary.permissions,
    changelog: apkSource.changelog.isNotEmpty
        ? apkSource.changelog
        : other.changelog,
    downloadAvailable: apkSource.downloadAvailable,
    isFeatured: primary.isFeatured || secondary.isFeatured,
    isHiddenGem: primary.isHiddenGem || secondary.isHiddenGem,
    isDevPick: primary.isDevPick || secondary.isDevPick,
    discoveryBucket: primary.discoveryBucket,
    avgRating: primary.avgRating > 0 ? primary.avgRating : secondary.avgRating,
    reviewCount: primary.reviewCount > 0
        ? primary.reviewCount
        : secondary.reviewCount,
    releases: apkSource.releases.isNotEmpty
        ? apkSource.releases
        : other.releases,
    similarApps: primary.similarApps.isNotEmpty
        ? primary.similarApps
        : secondary.similarApps,
    reviews: primary.reviews.isNotEmpty ? primary.reviews : secondary.reviews,
    sourceType: pickNullable(primary.sourceType, secondary.sourceType),
    officialUrl: pickNullable(primary.officialUrl, secondary.officialUrl),
    categoryLabel: pickNullable(primary.categoryLabel, secondary.categoryLabel),
    guideSteps: primary.guideSteps.isNotEmpty
        ? primary.guideSteps
        : secondary.guideSteps,
    limitText: pickNullable(primary.limitText, secondary.limitText),
    emoji: pickNullable(primary.emoji, secondary.emoji),
    dateAdded: primary.dateAdded ?? secondary.dateAdded,
  );
}

class MergedLibrary {
  final List<StoreApp> apps;

  /// Purana id -> merged id (favorites remap ke liye).
  final Map<String, String> idAliases;

  const MergedLibrary(this.apps, this.idAliases);
}

Iterable<String> _identityKeys(StoreApp app) sync* {
  final full = app.fullName.trim().toLowerCase();
  if (full.isNotEmpty) yield 'repo:$full';
  final pkg = app.packageName?.trim();
  if (pkg != null && pkg.isNotEmpty) yield 'pkg:$pkg';
  final id = app.id.trim().toLowerCase();
  if (id.isNotEmpty) yield 'id:$id';
}

/// Priority order mein lists merge karo (pehli list sabse upar, aam taur
/// par catalog). Ek hi app repo/package/id kisi se bhi mile toh ek hi
/// entry banti hai — catalog ka fdroid app aur snapshot ka wahi package
/// wala GitHub app duplicate nahi banta.
MergedLibrary mergeLibraryApps(List<List<StoreApp>> priorityLists) {
  final apps = <StoreApp>[];
  final indexByKey = <String, int>{};
  final aliases = <String, String>{};

  for (final list in priorityLists) {
    for (final app in list) {
      int? existingIndex;
      for (final key in _identityKeys(app)) {
        final hit = indexByKey[key];
        if (hit != null) {
          existingIndex = hit;
          break;
        }
      }
      if (existingIndex == null) {
        indexByKey.addEntries(
          _identityKeys(app).map((k) => MapEntry(k, apps.length)),
        );
        apps.add(app);
      } else {
        final existing = apps[existingIndex];
        final merged = mergeStoreApps(existing, app);
        apps[existingIndex] = merged;
        for (final key in [..._identityKeys(existing), ..._identityKeys(app)]) {
          indexByKey[key] = existingIndex;
        }
        if (app.id != merged.id) aliases[app.id] = merged.id;
        if (existing.id != merged.id) aliases[existing.id] = merged.id;
      }
    }
  }
  return MergedLibrary(List.unmodifiable(apps), aliases);
}

/// Home feed rails asal library se. Spotlight = latest post ke apps,
/// daily = naye dateAdded wale, trending = catalog trending flag +
/// starred downloadable, popular = asal stars wale hi (stars na ho toh
/// rail khaali, nakli popularity nahi).
DiscoverFeed buildCatalogFeed(
  List<StoreApp> apps, {
  List<String> latestPostSlugs = const [],
  List<String> trendingSlugs = const [],
}) {
  final byId = {for (final a in apps) a.id: a};
  List<StoreApp> bySlugs(List<String> slugs) =>
      slugs.map((s) => byId[s]).whereType<StoreApp>().toList();

  final byStars = [...apps]
    ..sort((a, b) {
      final c = b.stars.compareTo(a.stars);
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  DateTime epoch = DateTime(1970);
  final byAdded = [...apps]
    ..sort((a, b) {
      final c = (b.dateAdded ?? b.releaseDate ?? epoch).compareTo(
        a.dateAdded ?? a.releaseDate ?? epoch,
      );
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
  final byRelease = apps.where((a) => a.releaseDate != null).toList()
    ..sort((a, b) => b.releaseDate!.compareTo(a.releaseDate!));
  final byUpdated = [...apps]
    ..sort((a, b) {
      final c = (b.repoUpdatedAt ?? b.releaseDate ?? b.dateAdded ?? epoch)
          .compareTo(a.repoUpdatedAt ?? a.releaseDate ?? a.dateAdded ?? epoch);
      return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

  final latestApps = bySlugs(latestPostSlugs);
  final trendingApps = bySlugs(trendingSlugs);
  final daily = <StoreApp>[...latestApps];
  for (final app in byAdded) {
    if (daily.length >= 20) break;
    if (!daily.any((a) => a.id == app.id)) daily.add(app);
  }
  final trending = <StoreApp>[...trendingApps];
  for (final app in byStars) {
    if (trending.length >= 20) break;
    if ((app.downloadAvailable || app.playStoreUrl != null) &&
        !trending.any((a) => a.id == app.id)) {
      trending.add(app);
    }
  }
  final featured = byStars.where((a) => a.isFeatured).take(6).toList();

  return DiscoverFeed(
    spotlight: latestApps.isNotEmpty
        ? latestApps
        : (trendingApps.isNotEmpty
              ? trendingApps.take(6).toList()
              : (featured.isNotEmpty ? featured : byStars.take(6).toList())),
    dailyRadar: daily,
    recentlyReleased: byRelease.take(20).toList(),
    recentlyUpdated: byUpdated.take(20).toList(),
    trending: trending,
    popular: byStars.where((a) => a.stars > 0).take(25).toList(),
    hiddenGems: byStars.where((a) => a.isHiddenGem).take(15).toList(),
    devPicks: byStars.where((a) => a.isDevPick).take(15).toList(),
    categories: AppConfig.defaultCategories.map(AppCategory.fromJson).toList(),
  );
}
