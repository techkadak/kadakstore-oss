import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../config/app_config.dart';
import '../models/models.dart';

class GitHubApiService {
  final Dio _dio;
  final Future<String?> Function() _readPat;
  final Map<String, ({String etag, dynamic data})> _etagCache = {};
  RateLimitInfo rateLimit = const RateLimitInfo();

  GitHubApiService({required Future<String?> Function() readPat, Dio? dio})
    : _readPat = readPat,
      _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: AppConfig.githubApiBase,
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 25),
            ),
          );

  Future<dynamic> _get(
    String path, {
    String accept = 'application/vnd.github+json',
  }) async {
    final pat = await _readPat();
    final headers = <String, dynamic>{
      'Accept': accept,
      'User-Agent': 'KadakStore-OSS/1.0 (Android)',
    };
    if (pat != null && pat.isNotEmpty) {
      headers['Authorization'] = 'Bearer $pat';
    }
    final cached = _etagCache[path];
    if (cached != null) {
      headers['If-None-Match'] = cached.etag;
    }

    final response = await _dio.get<dynamic>(
      path,
      options: Options(
        headers: headers,
        validateStatus: (status) =>
            status != null && (status < 400 || status == 304 || status == 404),
      ),
    );

    final rem = int.tryParse(
      response.headers.value('x-ratelimit-remaining') ?? '',
    );
    final lim = int.tryParse(response.headers.value('x-ratelimit-limit') ?? '');
    final resetSec = int.tryParse(
      response.headers.value('x-ratelimit-reset') ?? '',
    );
    if (rem != null) {
      rateLimit = RateLimitInfo(
        remaining: rem,
        limit: lim,
        resetAt: resetSec != null
            ? DateTime.fromMillisecondsSinceEpoch(resetSec * 1000)
            : null,
      );
    }

    if (response.statusCode == 304 && cached != null) return cached.data;
    if (response.statusCode == 404) return null;

    final etag = response.headers.value('etag');
    if (etag != null && response.data != null) {
      _etagCache[path] = (etag: etag, data: response.data);
    }
    return response.data;
  }

  static String? extractSha256FromNotes(String? body, String fileName) {
    if (body == null || body.isEmpty) return null;
    final escaped = RegExp.escape(fileName);
    final before = RegExp(
      '([a-fA-F0-9]{64})\\s+\\*?$escaped',
      caseSensitive: false,
    ).firstMatch(body);
    if (before != null) return before.group(1)!.toLowerCase();
    final after = RegExp(
      '$escaped[^\\n]*?([a-fA-F0-9]{64})',
      caseSensitive: false,
    ).firstMatch(body);
    if (after != null) return after.group(1)!.toLowerCase();
    final generic = RegExp(
      'sha-?256\\s*[:=]\\s*`?([a-fA-F0-9]{64})`?',
      caseSensitive: false,
    ).firstMatch(body);
    return generic?.group(1)?.toLowerCase();
  }

  static int _scoreApk(String name) {
    final lower = name.toLowerCase();
    if (!lower.endsWith('.apk')) return -1;
    var score = 10;
    if (lower.contains('arm64-v8a') || lower.contains('arm64')) {
      score += 50;
    } else if (lower.contains('universal')) {
      score += 45;
    } else if (lower.contains('armeabi-v7a')) {
      score += 20;
    } else if (lower.contains('x86')) {
      score -= 10;
    }
    if (lower.contains('release') || lower.contains('signed')) score += 15;
    if (lower.contains('debug') || lower.contains('unsigned')) score -= 30;
    return score;
  }

  static ({ReleaseAsset? primary, List<ReleaseAsset> allApks}) parseReleaseApks(
    Map<String, dynamic> rel,
  ) {
    final body = rel['body']?.toString() ?? '';
    final rawAssets =
        (rel['assets'] as List?)?.whereType<Map<String, dynamic>>() ?? const [];
    final scored = <({int score, ReleaseAsset asset})>[];

    for (final a in rawAssets) {
      final name = a['name']?.toString() ?? '';
      if (!name.toLowerCase().endsWith('.apk')) continue;
      final digestRaw = a['digest']?.toString() ?? '';
      final digestMatch = RegExp(
        r'^sha256:([a-fA-F0-9]{64})$',
        caseSensitive: false,
      ).firstMatch(digestRaw);
      final sha =
          digestMatch?.group(1)?.toLowerCase() ??
          extractSha256FromNotes(body, name);
      scored.add((
        score: _scoreApk(name),
        asset: ReleaseAsset(
          name: name,
          downloadUrl: a['browser_download_url']?.toString() ?? '',
          sizeBytes: (a['size'] as num?)?.toInt() ?? 0,
          sha256: sha,
        ),
      ));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    final list = scored.map((e) => e.asset).toList();
    return (primary: list.isNotEmpty ? list.first : null, allApks: list);
  }

  /// v3.8.0 split-per-ABI suraksha: device ke ABI wala APK pehle,
  /// phir universal / bina-ABI-marker wala. Galat ABI wala APK kabhi
  /// nahi chuna jayega (install fail = user atka) — na mile toh null.

  // CODEX QA v3.8.0: substring match khatarnak tha — 'x86' device ko
  // 'x86_64' APK mil sakta tha, aur 'aarch64'/'armeabi' marker na
  // hone se galat-ABI APK "universal" samajh kar chun liya jata.
  static bool _abiNameMatches(String name, String abi) {
    final n = name.toLowerCase();
    switch (abi.toLowerCase()) {
      case 'arm64-v8a':
        return n.contains('arm64') || n.contains('aarch64');
      case 'armeabi-v7a':
        return n.contains('armeabi-v7a') ||
            n.contains('armeabi_v7a') ||
            n.contains('arm-v7') ||
            n.contains('armv7');
      case 'armeabi':
        return n.contains('armeabi') && !n.contains('v7a');
      case 'x86_64':
        return n.contains('x86_64') ||
            n.contains('x86-64') ||
            n.contains('amd64');
      case 'x86':
        return n.contains('x86') &&
            !n.contains('x86_64') &&
            !n.contains('x86-64');
      default:
        return n.contains(abi.toLowerCase());
    }
  }

  static bool _hasAbiMarker(String name) {
    final n = name.toLowerCase();
    return n.contains('arm64') ||
        n.contains('aarch64') ||
        n.contains('armeabi') ||
        n.contains('arm-v7') ||
        n.contains('armv7') ||
        n.contains('x86') ||
        n.contains('amd64');
  }

  static ReleaseAsset? pickAbiSafeAsset(
    List<ReleaseAsset> assets,
    List<String> deviceAbis,
  ) {
    for (final abi in deviceAbis) {
      for (final a in assets) {
        if (_abiNameMatches(a.name, abi)) return a;
      }
    }
    for (final a in assets) {
      final n = a.name.toLowerCase();
      if (n.contains('universal') || !_hasAbiMarker(a.name)) return a;
    }
    return null;
  }

  static ({List<String> screenshots, String? videoUrl}) parseMedia(
    String? markdown,
    String owner,
    String repo,
    String branch,
  ) {
    if (markdown == null || markdown.isEmpty) {
      return (screenshots: const [], videoUrl: null);
    }
    final shots = <String>[];
    String? videoUrl;

    String resolve(String raw) {
      final t = raw.trim().replaceAll(RegExp(r'^<|>$'), '');
      if (t.startsWith('http://') || t.startsWith('https://')) {
        return t
            .replaceFirst('github.com/', 'raw.githubusercontent.com/')
            .replaceFirst('/blob/', '/');
      }
      final clean = t.replaceFirst(RegExp(r'^\.?/'), '');
      return 'https://raw.githubusercontent.com/$owner/$repo/$branch/$clean';
    }

    bool validImage(String url) {
      final l = url.toLowerCase();
      if (l.contains('shields.io') ||
          l.contains('badge') ||
          l.contains('actions/workflows') ||
          l.contains('ko-fi') ||
          l.contains('buymeacoffee') ||
          l.contains('star-history') ||
          l.endsWith('.svg')) {
        return false;
      }
      return RegExp(
            r'\.(png|jpe?g|webp|gif)(\?.*)?$',
            caseSensitive: false,
          ).hasMatch(l) ||
          l.contains('user-images.githubusercontent.com') ||
          l.contains('github.com/user-attachments/assets');
    }

    for (final regex in [
      RegExp(r'!\[[^\]]*\]\(([^)\s]+)(?:\s+"[^"]*")?\)'),
      RegExp(r'''<img[^>]+src=["']([^"']+)["']''', caseSensitive: false),
    ]) {
      for (final m in regex.allMatches(markdown)) {
        final url = resolve(m.group(1) ?? '');
        if (validImage(url) && !shots.contains(url)) {
          shots.add(url);
        }
        if (shots.length >= 8) break;
      }
    }

    final vidMatch = RegExp(
      r'''(https?://[^\s"'<>]+\.(?:mp4|webm))(?:\?[^\s"'<>]*)?''',
      caseSensitive: false,
    ).firstMatch(markdown);
    if (vidMatch != null) videoUrl = vidMatch.group(1);

    return (screenshots: shots, videoUrl: videoUrl);
  }

  static String classifyCategory(Map<String, dynamic> repo, [String? hint]) {
    if (hint != null && hint.isNotEmpty) return hint;
    final topics =
        (repo['topics'] as List?)?.map((e) => e.toString()).join(' ') ?? '';
    final haystack =
        '${repo['name'] ?? ''} ${repo['description'] ?? ''} $topics'
            .toLowerCase();
    const rules = <String, List<String>>{
      'ai': ['ai', 'llm', 'ollama', 'llama', 'whisper', 'gemini', 'neural'],
      'security': [
        'password',
        '2fa',
        'totp',
        'vpn',
        'firewall',
        'dns',
        'keepass',
        'aegis',
        'privacy',
      ],
      'music': [
        'music',
        'audio',
        'podcast',
        'mp3',
        'subsonic',
        'radio',
        'player',
      ],
      'photography': ['camera', 'photo', 'gallery', 'raw'],
      'education': ['flashcard', 'study', 'anki', 'learn', 'ebook'],
      'customization': [
        'launcher',
        'wallpaper',
        'theme',
        'weather',
        'island',
        'widget',
      ],
      'productivity': [
        'note',
        'pdf',
        'markdown',
        'reader',
        'todo',
        'localsend',
        'share',
      ],
      'tools': [
        'package',
        'installer',
        'apk',
        'terminal',
        'ssh',
        'git',
        'obtainium',
      ],
    };
    for (final entry in rules.entries) {
      if (entry.value.any(haystack.contains)) return entry.key;
    }
    return 'utilities';
  }

  Future<StoreApp?> fetchRepoFull(
    String fullName, {
    Map<String, dynamic>? hints,
  }) async {
    final parts = fullName.split('/');
    if (parts.length != 2) return null;
    final owner = parts[0];
    final repoName = parts[1];

    final repoRaw = await _get('/repos/$owner/$repoName');
    if (repoRaw is! Map<String, dynamic> || repoRaw['archived'] == true) {
      return null;
    }

    final results = await Future.wait([
      _get('/repos/$owner/$repoName/releases?per_page=8'),
      _get(
        '/repos/$owner/$repoName/readme',
        accept: 'application/vnd.github.raw+json',
      ).catchError((_) => null),
    ]);

    final releasesJson = results[0] is List
        ? (results[0] as List).whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];
    final readme = results[1]?.toString();

    final parsedReleases = <AppRelease>[];
    ReleaseAsset? primaryApk;
    String? latestVersion;
    String? latestTag;
    DateTime? latestReleaseDate;
    String changelog = '';

    for (final rel in releasesJson) {
      if (rel['draft'] == true) continue;
      final tag = rel['tag_name']?.toString() ?? '';
      final ver = tag.replaceFirst(
        RegExp(r'^v(?=\d)', caseSensitive: false),
        '',
      );
      final apks = parseReleaseApks(rel);
      final pubAt = rel['published_at'] != null
          ? DateTime.tryParse(rel['published_at'].toString())
          : null;
      parsedReleases.add(
        AppRelease(
          tagName: tag,
          versionName: ver.isEmpty ? tag : ver,
          releaseNotes: rel['body']?.toString() ?? '',
          publishedAt: pubAt,
          assets: apks.allApks,
        ),
      );
      if (primaryApk == null && apks.primary != null) {
        primaryApk = apks.primary;
        latestVersion = ver.isEmpty ? tag : ver;
        latestTag = tag;
        latestReleaseDate = pubAt;
        changelog = rel['body']?.toString() ?? '';
      }
    }

    if (latestVersion == null && parsedReleases.isNotEmpty) {
      latestVersion = parsedReleases.first.versionName;
      latestTag = parsedReleases.first.tagName;
      latestReleaseDate = parsedReleases.first.publishedAt;
      changelog = parsedReleases.first.releaseNotes;
    }

    final media = parseMedia(
      readme,
      owner,
      repoName,
      repoRaw['default_branch']?.toString() ?? 'main',
    );
    final ownerMap = repoRaw['owner'] as Map<String, dynamic>? ?? const {};
    final licenseMap = repoRaw['license'] as Map<String, dynamic>?;
    final spdx = licenseMap?['spdx_id']?.toString();
    final stars = (repoRaw['stargazers_count'] as num?)?.toInt() ?? 0;

    final combinedForPlay = '${repoRaw['homepage'] ?? ''}\n${readme ?? ''}';
    final playMatch = RegExp(
      r'https?://play\.google\.com/store/apps/details\?id=([a-zA-Z0-9._]+)',
      caseSensitive: false,
    ).firstMatch(combinedForPlay);
    final playPkg = hints?['playStoreId']?.toString() ?? playMatch?.group(1);
    final playUrl = playPkg != null
        ? 'https://play.google.com/store/apps/details?id=$playPkg'
        : null;

    return StoreApp(
      id: fullName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
      githubOwner: owner,
      githubRepo: repoName,
      fullName: repoRaw['full_name']?.toString() ?? fullName,
      packageName: playPkg,
      name: repoRaw['name']?.toString() ?? repoName,
      tagline: repoRaw['description']?.toString() ?? '',
      description: readme ?? repoRaw['description']?.toString() ?? '',
      category: classifyCategory(repoRaw, hints?['category']?.toString()),
      developerName: ownerMap['login']?.toString() ?? owner,
      developerUrl:
          ownerMap['html_url']?.toString() ?? 'https://github.com/$owner',
      developerAvatarUrl: ownerMap['avatar_url']?.toString(),
      // Developer avatar app icon nahi hai — real icon sirf catalog se.
      iconUrl: null,
      screenshots: media.screenshots,
      videoUrl: media.videoUrl,
      license: (spdx != null && spdx != 'NOASSERTION') ? spdx : null,
      stars: stars,
      forks: (repoRaw['forks_count'] as num?)?.toInt() ?? 0,
      openIssues: (repoRaw['open_issues_count'] as num?)?.toInt() ?? 0,
      topics:
          (repoRaw['topics'] as List?)?.map((e) => e.toString()).toList() ??
          const [],
      homepageUrl: repoRaw['homepage']?.toString(),
      playStoreUrl: playUrl,
      repoUrl:
          repoRaw['html_url']?.toString() ?? 'https://github.com/$fullName',
      latestVersion: latestVersion,
      latestTag: latestTag,
      releaseDate: latestReleaseDate,
      repoUpdatedAt: DateTime.tryParse(repoRaw['pushed_at']?.toString() ?? ''),
      apkDownloadUrl: primaryApk?.downloadUrl,
      apkFileName: primaryApk?.name,
      apkSizeBytes: primaryApk?.sizeBytes ?? 0,
      apkSha256: primaryApk?.sha256,
      changelog: changelog,
      downloadAvailable:
          primaryApk != null && primaryApk.downloadUrl.isNotEmpty,
      isFeatured: hints?['featured'] == true,
      isHiddenGem:
          hints?['hiddenGem'] == true ||
          (stars >= 25 && stars <= 450 && primaryApk != null),
      isDevPick: hints?['devPick'] == true,
      discoveryBucket: hints?['bucket']?.toString() ?? 'daily',
      releases: parsedReleases,
    );
  }

  /// Hydrates a lightweight StoreApp directly from a GitHub Search result + latest release check.
  Future<List<StoreApp>> searchLiveRepositories(
    String query, {
    int perPage = 12,
  }) async {
    final trimmed = query.trim();
    final q = trimmed.isEmpty
        ? 'topic:android-app archived:false fork:false stars:>=30'
        : '$trimmed topic:android archived:false fork:false';
    final res = await _get(
      '/search/repositories?q=${Uri.encodeQueryComponent(q)}&sort=updated&per_page=$perPage',
    );
    final items = (res is Map<String, dynamic> && res['items'] is List)
        ? (res['items'] as List).whereType<Map<String, dynamic>>().toList()
        : <Map<String, dynamic>>[];

    final out = <StoreApp>[];
    for (final repo in items) {
      final fullName = repo['full_name']?.toString();
      if (fullName == null) continue;
      final ownerMap = repo['owner'] as Map<String, dynamic>? ?? const {};
      final spdx = (repo['license'] as Map<String, dynamic>?)?['spdx_id']
          ?.toString();
      out.add(
        StoreApp(
          id: fullName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-'),
          githubOwner:
              ownerMap['login']?.toString() ?? fullName.split('/').first,
          githubRepo: repo['name']?.toString() ?? fullName.split('/').last,
          fullName: fullName,
          name: repo['name']?.toString() ?? fullName,
          tagline: repo['description']?.toString() ?? '',
          description: repo['description']?.toString() ?? '',
          category: classifyCategory(repo),
          developerName: ownerMap['login']?.toString() ?? '',
          developerUrl: ownerMap['html_url']?.toString() ?? '',
          developerAvatarUrl: ownerMap['avatar_url']?.toString(),
          // Developer avatar app icon nahi hai — real icon sirf catalog se.
          iconUrl: null,
          license: (spdx != null && spdx != 'NOASSERTION') ? spdx : null,
          stars: (repo['stargazers_count'] as num?)?.toInt() ?? 0,
          forks: (repo['forks_count'] as num?)?.toInt() ?? 0,
          topics:
              (repo['topics'] as List?)?.map((e) => e.toString()).toList() ??
              const [],
          repoUrl:
              repo['html_url']?.toString() ?? 'https://github.com/$fullName',
          repoUpdatedAt: DateTime.tryParse(repo['pushed_at']?.toString() ?? ''),
          discoveryBucket: 'daily',
        ),
      );
    }
    return out;
  }

  List<StoreApp> _parseSnapshotPayload(dynamic raw) {
    final decoded = raw is String ? jsonDecode(raw) : raw;
    if (decoded is Map<String, dynamic>) {
      return (decoded['apps'] as List?)?.whereType<Map<String, dynamic>>().map((
            json,
          ) {
            // Purane snapshot mein developer avatar hi iconUrl tha —
            // woh galat icon hai, hata do (real icon catalog se aayega).
            if (json['iconUrl'] != null &&
                json['iconUrl'] == json['developerAvatarUrl']) {
              json = {...json, 'iconUrl': null};
            }
            return StoreApp.fromJson(json);
          }).toList() ??
          [];
    }
    return [];
  }

  Future<List<StoreApp>> loadBundledSeedApps() async {
    try {
      final raw = await rootBundle.loadString('assets/daily-radar.json');
      return _parseSnapshotPayload(raw);
    } catch (_) {
      return [];
    }
  }

  Future<List<StoreApp>> fetchDailyRadarSnapshot() async {
    final client = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        responseType: ResponseType.plain,
      ),
    );
    for (final url in [
      AppConfig.dailyRadarCdnUrl,
      AppConfig.dailyRadarRawUrl,
    ]) {
      try {
        final res = await client.get<String>(url);
        final parsed = _parseSnapshotPayload(res.data);
        if (parsed.isNotEmpty) return parsed;
      } catch (_) {}
    }
    return loadBundledSeedApps();
  }

  Future<StoreApp?> refreshAppLatestRelease(StoreApp app) async {
    final rel = await _get(
      '/repos/${app.githubOwner}/${app.githubRepo}/releases/latest',
    );
    if (rel is! Map<String, dynamic>) return null;
    final tag = rel['tag_name']?.toString() ?? '';
    if (tag.isEmpty) return null;
    final ver = tag.replaceFirst(RegExp(r'^v(?=\d)', caseSensitive: false), '');
    final apks = parseReleaseApks(rel);
    final pubAt = rel['published_at'] != null
        ? DateTime.tryParse(rel['published_at'].toString())
        : null;
    final primary = apks.primary;
    final updatedJson = app.toJson()
      ..['latestVersion'] = ver.isEmpty ? tag : ver
      ..['latestTag'] = tag
      ..['releaseDate'] = pubAt?.toIso8601String()
      ..['changelog'] = rel['body']?.toString() ?? app.changelog
      ..['apkDownloadUrl'] = primary?.downloadUrl ?? app.apkDownloadUrl
      ..['apkFileName'] = primary?.name ?? app.apkFileName
      ..['apkSizeBytes'] = primary?.sizeBytes ?? app.apkSizeBytes
      ..['apkSha256'] = primary?.sha256 ?? app.apkSha256
      ..['downloadAvailable'] =
          primary != null && primary.downloadUrl.isNotEmpty;
    return StoreApp.fromJson(updatedJson);
  }

  Future<DiscoverFeed> buildDirectGithubFeed({
    int curatedCount = 8,
    int searchCount = 12,
  }) async {
    final fetched = <StoreApp>[];
    final seen = <String>{};

    // 1. Load automated daily GitHub Actions radar snapshot (zero API rate limit)
    final snapshotApps = await fetchDailyRadarSnapshot();
    for (final app in snapshotApps) {
      if (seen.add(app.fullName.toLowerCase())) {
        fetched.add(app);
      }
    }

    // 2. If snapshot empty (first run / offline), hydrate curated seeds directly
    if (fetched.isEmpty) {
      final seeds = AppConfig.curatedSeedRepos.take(curatedCount).toList();
      final batchResults = await Future.wait(
        seeds.map(
          (item) => fetchRepoFull(
            item['repo'] as String,
            hints: item,
          ).catchError((_) => null),
        ),
      );
      for (final app in batchResults) {
        if (app != null && seen.add(app.fullName.toLowerCase())) {
          fetched.add(app);
        }
      }
    }

    // 3. Live GitHub Search for brand-new / recently pushed OSS Android apps
    try {
      final since = DateTime.now()
          .subtract(const Duration(days: 14))
          .toIso8601String()
          .substring(0, 10);
      final res = await _get(
        '/search/repositories?q=${Uri.encodeQueryComponent('topic:android-app archived:false fork:false stars:>=15 pushed:>=$since')}&sort=updated&per_page=$searchCount',
      );
      final items = (res is Map<String, dynamic> && res['items'] is List)
          ? (res['items'] as List).whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];

      var hydratedLive = 0;
      for (final repo in items) {
        final fullName = repo['full_name']?.toString();
        if (fullName == null || seen.contains(fullName.toLowerCase())) continue;
        seen.add(fullName.toLowerCase());
        if (hydratedLive < 6) {
          hydratedLive += 1;
          final deep = await fetchRepoFull(
            fullName,
            hints: {'bucket': 'daily'},
          ).catchError((_) => null);
          if (deep != null) {
            fetched.insert(0, deep);
            continue;
          }
        }
      }
    } catch (_) {}

    final byStars = [...fetched]..sort((a, b) => b.stars.compareTo(a.stars));
    final byRelease = fetched.where((a) => a.releaseDate != null).toList()
      ..sort((a, b) => b.releaseDate!.compareTo(a.releaseDate!));
    final byUpdate = [...fetched]
      ..sort(
        (a, b) => (b.repoUpdatedAt ?? DateTime(2000)).compareTo(
          a.repoUpdatedAt ?? DateTime(2000),
        ),
      );
    final dailyFresh = [
      ...fetched.where((a) => a.discoveryBucket == 'daily'),
      ...byRelease,
      ...byUpdate,
    ];
    final dedupDaily = <String, StoreApp>{};
    for (final a in dailyFresh) {
      dedupDaily.putIfAbsent(a.id, () => a);
    }
    final featuredList = byStars.where((a) => a.isFeatured).take(6).toList();
    final spotlight = featuredList.isNotEmpty
        ? featuredList
        : byStars.take(6).toList();
    final trendingList = byStars
        .where((a) => a.downloadAvailable || a.playStoreUrl != null)
        .take(20)
        .toList();

    return DiscoverFeed(
      spotlight: spotlight,
      dailyRadar: dedupDaily.values.take(20).toList(),
      recentlyReleased: byRelease.take(20).toList(),
      recentlyUpdated: byUpdate.take(20).toList(),
      trending: trendingList.isNotEmpty
          ? trendingList
          : byStars.take(20).toList(),
      popular: byStars.take(25).toList(),
      hiddenGems: byStars.where((a) => a.isHiddenGem).take(15).toList(),
      devPicks: byStars.where((a) => a.isDevPick).take(15).toList(),
      categories: AppConfig.defaultCategories
          .map(AppCategory.fromJson)
          .toList(),
    );
  }

  Future<SelfUpdateInfo?> checkSelfRelease({
    String owner = AppConfig.githubOwner,
    String repo = AppConfig.githubRepo,
    List<String> deviceAbis = const ['arm64-v8a'],
  }) async {
    try {
      final rel = await _get('/repos/$owner/$repo/releases/latest');
      if (rel is Map<String, dynamic>) {
        final tag = rel['tag_name']?.toString() ?? '';
        if (tag.isNotEmpty) {
          final apks = parseReleaseApks(rel);
          final chosen = pickAbiSafeAsset(apks.allApks, deviceAbis);
          if (chosen != null && chosen.downloadUrl.isNotEmpty) {
            final notes = rel['body']?.toString() ?? '';
            final isMandatory =
                notes.toLowerCase().contains('[critical]') ||
                notes.toLowerCase().contains('mandatory: true');
            return SelfUpdateInfo(
              latestVersion: tag.replaceFirst(
                RegExp(r'^v(?=\d)', caseSensitive: false),
                '',
              ),
              tagName: tag,
              releaseNotes: notes,
              apkDownloadUrl: chosen.downloadUrl,
              apkSizeBytes: chosen.sizeBytes,
              apkSha256: chosen.sha256,
              isMandatory: isMandatory,
              publishedAt: rel['published_at'] != null
                  ? DateTime.tryParse(rel['published_at'].toString())
                  : null,
            );
          }
        }
      }
    } catch (_) {
      // Fall back to direct GitHub web redirect when api.github.com is rate-limited.
    }

    final webRes = await _dio.get<String>(
      'https://github.com/$owner/$repo/releases/latest',
      options: Options(followRedirects: true, responseType: ResponseType.plain),
    );
    final finalPath = webRes.realUri.path;
    final tagMatch = RegExp(r'/releases/tag/([^/?#]+)').firstMatch(finalPath);
    final tag = tagMatch?.group(1);
    if (tag == null || tag.isEmpty) return null;
    return SelfUpdateInfo(
      latestVersion: tag.replaceFirst(
        RegExp(r'^v(?=\d)', caseSensitive: false),
        '',
      ),
      tagName: tag,
      releaseNotes: 'Signed release $tag on GitHub.',
      apkDownloadUrl:
          'https://github.com/$owner/$repo/releases/download/$tag/KadakStore-OSS-$tag.apk',
      apkSizeBytes: 0,
      isMandatory: false,
    );
  }
}
