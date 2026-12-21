/// Miku Browser — pure-Dart core logic (search engines, smart address-bar
/// resolution, tracker/ad domain matching) plus the small data models the
/// browser persists. Kept free of Flutter imports so it is unit-testable.
library;

class SearchEngine {
  final String id;
  final String name;

  /// URL template containing `%s` where the encoded query goes.
  final String template;

  const SearchEngine(this.id, this.name, this.template);

  String searchUrl(String query) =>
      template.replaceAll('%s', Uri.encodeQueryComponent(query));
}

const List<SearchEngine> kSearchEngines = [
  SearchEngine('google', 'Google', 'https://www.google.com/search?q=%s'),
  SearchEngine('bing', 'Bing', 'https://www.bing.com/search?q=%s'),
  SearchEngine('duckduckgo', 'DuckDuckGo', 'https://duckduckgo.com/?q=%s'),
  SearchEngine('brave', 'Brave Search', 'https://search.brave.com/search?q=%s'),
  SearchEngine(
    'startpage',
    'Startpage',
    'https://www.startpage.com/sp/search?query=%s',
  ),
  SearchEngine('ecosia', 'Ecosia', 'https://www.ecosia.org/search?q=%s'),
  SearchEngine('yahoo', 'Yahoo', 'https://search.yahoo.com/search?p=%s'),
  SearchEngine('custom', 'Custom', ''),
];

SearchEngine searchEngineById(String id) => kSearchEngines.firstWhere(
  (e) => e.id == id,
  orElse: () => kSearchEngines.first,
);

final RegExp _domainLike = RegExp(
  r'^(localhost|(\d{1,3}\.){3}\d{1,3}|[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+)(:\d{1,5})?([/?#].*)?$',
  caseSensitive: false,
);

/// True when [input] looks like a host/URL rather than a search query.
bool looksLikeUrl(String input) {
  final s = input.trim();
  if (s.isEmpty || s.contains(' ')) return false;
  final lower = s.toLowerCase();
  if (lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      lower.startsWith('about:') ||
      lower.startsWith('data:')) {
    return true;
  }
  if (!_domainLike.hasMatch(s)) return false;
  // Require a plausible TLD (letters, 2+) unless it is localhost / an IP.
  final host = s.split(RegExp(r'[/?#:]')).first.toLowerCase();
  if (host == 'localhost') return true;
  if (RegExp(r'^(\d{1,3}\.){3}\d{1,3}$').hasMatch(host)) return true;
  final tld = host.split('.').last;
  return RegExp(r'^[a-z]{2,}$').hasMatch(tld);
}

/// Resolves address-bar [input] to the URL that should load: a real URL is
/// normalised (https added when missing), anything else becomes a search on
/// [engine] (or the user's [customTemplate] when the custom engine is picked
/// and a valid template with `%s` is configured).
String resolveAddressInput(
  String input, {
  SearchEngine engine = const SearchEngine(
    'google',
    'Google',
    'https://www.google.com/search?q=%s',
  ),
  String customTemplate = '',
}) {
  final s = input.trim();
  if (s.isEmpty) return 'about:blank';
  if (looksLikeUrl(s)) {
    final lower = s.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('about:') ||
        lower.startsWith('data:')) {
      return s;
    }
    return 'https://$s';
  }
  if (engine.id == 'custom' && customTemplate.contains('%s')) {
    return customTemplate.replaceAll('%s', Uri.encodeQueryComponent(s));
  }
  final effective = engine.id == 'custom' ? kSearchEngines.first : engine;
  return effective.searchUrl(s);
}

/// Suggestion (autocomplete) endpoint for [engineId], or null when the
/// engine has no known public suggest API in a parseable format — in that
/// case the browser must show history matches only, and must never send
/// the query to a different engine's suggest service (e.g. Google) behind
/// the user's back.
String? suggestionEndpointForEngine(String engineId, String query) {
  final q = Uri.encodeQueryComponent(query);
  switch (engineId) {
    case 'google':
      return 'https://suggestqueries.google.com/complete/search'
          '?client=firefox&q=$q';
    case 'bing':
      return 'https://api.bing.com/osjson.aspx?query=$q';
    case 'duckduckgo':
      return 'https://duckduckgo.com/ac/?q=$q&type=list';
    case 'brave':
      return 'https://search.brave.com/api/suggest?q=$q';
    default:
      // startpage / ecosia / yahoo / custom: no verified public endpoint
      // with a stable response shape, so history-only suggestions.
      return null;
  }
}

/// Parses an OpenSearch-style suggestion response: either
/// `["query", ["suggestion", ...]]` (Google/Bing/DuckDuckGo/Brave) or a
/// plain JSON list of strings. Anything else yields no suggestions.
List<String> parseSuggestionResponse(dynamic data) {
  if (data is List && data.length > 1 && data[1] is List) {
    return (data[1] as List).whereType<String>().take(6).toList();
  }
  if (data is List) {
    return data.whereType<String>().take(6).toList();
  }
  return const [];
}

/// True when [a] and [b] share scheme, host and effective port. Used to
/// decide whether WebView cookies / the page referer may be attached to a
/// download request: they are only ever sent same-origin, never to an
/// unrelated (e.g. CDN or redirected) host.
bool isSameOrigin(String a, String b) {
  final ua = Uri.tryParse(a);
  final ub = Uri.tryParse(b);
  if (ua == null || ub == null) return false;
  if (ua.scheme.isEmpty || ub.scheme.isEmpty) return false;
  int effectivePort(Uri u) =>
      u.hasPort ? u.port : (u.scheme == 'https' ? 443 : 80);
  return ua.scheme.toLowerCase() == ub.scheme.toLowerCase() &&
      ua.host.toLowerCase() == ub.host.toLowerCase() &&
      effectivePort(ua) == effectivePort(ub);
}

/// Well-known advertising / tracking domains blocked by Miku Browser's
/// built-in content blocker. This is a curated starter list, not a full
/// EasyList — first-party ads and unlisted trackers can still load, which
/// the browser settings screen states honestly.
const Set<String> kBlockedDomains = {
  'doubleclick.net',
  'googlesyndication.com',
  'googleadservices.com',
  'google-analytics.com',
  'googletagmanager.com',
  'adservice.google.com',
  'pagead2.googlesyndication.com',
  'connect.facebook.net',
  'graph.facebook.com',
  'analytics.twitter.com',
  'ads-twitter.com',
  'amazon-adsystem.com',
  'adnxs.com',
  'adsrvr.org',
  'criteo.com',
  'criteo.net',
  'taboola.com',
  'outbrain.com',
  'scorecardresearch.com',
  'quantserve.com',
  'hotjar.com',
  'fullstory.com',
  'mixpanel.com',
  'segment.io',
  'segment.com',
  'amplitude.com',
  'moatads.com',
  'rubiconproject.com',
  'pubmatic.com',
  'openx.net',
  'casalemedia.com',
  'smartadserver.com',
  'yieldmo.com',
  'sharethrough.com',
  'teads.tv',
  'adform.net',
  'bidswitch.net',
  '3lift.com',
  'gumgum.com',
  'indexww.com',
  'adsafeprotected.com',
  'doubleverify.com',
  'clarity.ms',
  'bat.bing.com',
  'ads.yahoo.com',
  'advertising.com',
  'zedo.com',
  'popads.net',
  'propellerads.com',
  'adsterra.com',
  'exoclick.com',
  'juicyads.com',
  'trafficjunky.net',
  'mgid.com',
  'revcontent.com',
  'zergnet.com',
  'infolinks.com',
  'vibrantmedia.com',
  'kontera.com',
  'skimresources.com',
  'viglink.com',
  'sovrn.com',
  'lijit.com',
  'sonobi.com',
  '33across.com',
  'triplelift.com',
  'districtm.io',
  'emxdgt.com',
  'media.net',
  'adroll.com',
  'mathtag.com',
  'bluekai.com',
  'krxd.net',
  'demdex.net',
  'everesttech.net',
  'rlcdn.com',
  'agkn.com',
  'eyeota.net',
  'tapad.com',
  'id5-sync.com',
  'adsymptotic.com',
  'srv.stackadapt.com',
  'stackadapt.com',
  'mountain.com',
  'cpx.to',
  'adcolony.com',
  'applovin.com',
  'unityads.unity3d.com',
  'vungle.com',
  'chartboost.com',
  'inmobi.com',
  'smaato.net',
  'mopub.com',
  'fyber.com',
  'tapjoy.com',
  'ironsrc.com',
  'supersonicads.com',
  'startappservice.com',
  'flurry.com',
  'appsflyer.com',
  'adjust.com',
  'branch.io',
  'kochava.com',
  'singular.net',
  'tenjin.io',
  'onesignal.com',
  'pushwoosh.com',
  'leanplum.com',
  'braze.com',
  'iterable.com',
  'customer.io',
  'intercom.io',
  'drift.com',
  'crisp.chat',
  'tawk.to',
  'zdassets.com',
  'newrelic.com',
  'nr-data.net',
  'sentry.io',
  'bugsnag.com',
  'loggly.com',
  'papertrailapp.com',
};

/// True when [host] is, or is a subdomain of, a blocked domain.
/// [allowlist] entries (exact host or parent domain) always win.
bool isBlockedHost(
  String host, {
  Set<String> extraBlocked = const {},
  Set<String> allowlist = const {},
}) {
  final h = host.toLowerCase();
  bool matches(Set<String> set) {
    if (set.contains(h)) return true;
    final parts = h.split('.');
    for (var i = 1; i < parts.length - 1; i++) {
      if (set.contains(parts.sublist(i).join('.'))) return true;
    }
    return false;
  }

  if (matches(allowlist)) return false;
  return matches(kBlockedDomains) || matches(extraBlocked);
}

class BrowserHistoryEntry {
  final String title;
  final String url;
  final int visitedAtMs;
  final int visitCount;

  const BrowserHistoryEntry({
    required this.title,
    required this.url,
    required this.visitedAtMs,
    this.visitCount = 1,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'url': url,
    'visitedAtMs': visitedAtMs,
    'visitCount': visitCount,
  };

  factory BrowserHistoryEntry.fromJson(Map<String, dynamic> j) =>
      BrowserHistoryEntry(
        title: (j['title'] as String?) ?? '',
        url: (j['url'] as String?) ?? '',
        visitedAtMs: (j['visitedAtMs'] as num?)?.toInt() ?? 0,
        visitCount: (j['visitCount'] as num?)?.toInt() ?? 1,
      );
}

class BrowserBookmark {
  final String title;
  final String url;
  final String folder;
  final int addedAtMs;

  const BrowserBookmark({
    required this.title,
    required this.url,
    this.folder = '',
    required this.addedAtMs,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'url': url,
    'folder': folder,
    'addedAtMs': addedAtMs,
  };

  factory BrowserBookmark.fromJson(Map<String, dynamic> j) => BrowserBookmark(
    title: (j['title'] as String?) ?? '',
    url: (j['url'] as String?) ?? '',
    folder: (j['folder'] as String?) ?? '',
    addedAtMs: (j['addedAtMs'] as num?)?.toInt() ?? 0,
  );
}

class BrowserShortcut {
  final String name;
  final String url;

  const BrowserShortcut({required this.name, required this.url});

  Map<String, dynamic> toJson() => {'name': name, 'url': url};

  factory BrowserShortcut.fromJson(Map<String, dynamic> j) => BrowserShortcut(
    name: (j['name'] as String?) ?? '',
    url: (j['url'] as String?) ?? '',
  );
}

const List<BrowserShortcut> kDefaultShortcuts = [
  BrowserShortcut(name: 'YouTube', url: 'https://www.youtube.com'),
  BrowserShortcut(name: 'GitHub', url: 'https://github.com'),
  BrowserShortcut(name: 'Wikipedia', url: 'https://en.wikipedia.org'),
  BrowserShortcut(name: 'Instagram', url: 'https://www.instagram.com'),
  BrowserShortcut(name: 'X', url: 'https://x.com'),
  BrowserShortcut(name: 'Reddit', url: 'https://www.reddit.com'),
  BrowserShortcut(name: 'ChatGPT', url: 'https://chatgpt.com'),
  BrowserShortcut(name: 'Tech Kadak', url: 'https://t.me/techkadak'),
];

enum BrowserDownloadStatus { downloading, paused, completed, failed, cancelled }

class BrowserDownload {
  final String id;
  final String fileName;
  final String url;
  final String savedPath;
  final int totalBytes;
  final int receivedBytes;
  final BrowserDownloadStatus status;
  final int startedAtMs;

  /// User agent the WebView used when the download started, preserved so
  /// resume/retry sends the same UA. Empty for downloads recorded before
  /// this field existed (migration-safe default).
  final String userAgent;

  /// MediaStore content URI once the finished file has been published to
  /// the user's public Downloads folder (Download/KadakStore). Empty while
  /// downloading (staging file at [savedPath]) and for legacy downloads
  /// that only exist in the app folder.
  final String publicUri;

  const BrowserDownload({
    required this.id,
    required this.fileName,
    required this.url,
    required this.savedPath,
    required this.totalBytes,
    required this.receivedBytes,
    required this.status,
    required this.startedAtMs,
    this.userAgent = '',
    this.publicUri = '',
  });

  bool get isInPublicDownloads => publicUri.startsWith('content://');

  /// Honest location shown in the downloads panel.
  String get locationLabel => isInPublicDownloads
      ? 'Downloads/KadakStore'
      : 'App folder (Downloads mein nahi gaya)';

  double get progress =>
      totalBytes <= 0 ? 0 : (receivedBytes / totalBytes).clamp(0.0, 1.0);

  String get category {
    final ext = fileName.split('.').last.toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'svg'].contains(ext)) {
      return 'Images';
    }
    if (['mp4', 'mkv', 'webm', 'mov', 'avi'].contains(ext)) return 'Videos';
    if ([
      'pdf',
      'doc',
      'docx',
      'xls',
      'xlsx',
      'ppt',
      'pptx',
      'txt',
    ].contains(ext)) {
      return 'Documents';
    }
    if (ext == 'apk') return 'APK';
    if (['zip', 'rar', '7z', 'tar', 'gz'].contains(ext)) return 'ZIP';
    if (['mp3', 'wav', 'ogg', 'm4a', 'flac'].contains(ext)) return 'Audio';
    return 'Other';
  }

  BrowserDownload copyWith({
    int? totalBytes,
    int? receivedBytes,
    BrowserDownloadStatus? status,
    String? savedPath,
    String? userAgent,
    String? publicUri,
  }) => BrowserDownload(
    id: id,
    fileName: fileName,
    url: url,
    savedPath: savedPath ?? this.savedPath,
    totalBytes: totalBytes ?? this.totalBytes,
    receivedBytes: receivedBytes ?? this.receivedBytes,
    status: status ?? this.status,
    startedAtMs: startedAtMs,
    userAgent: userAgent ?? this.userAgent,
    publicUri: publicUri ?? this.publicUri,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'fileName': fileName,
    'url': url,
    'savedPath': savedPath,
    'totalBytes': totalBytes,
    'receivedBytes': receivedBytes,
    'status': status.name,
    'startedAtMs': startedAtMs,
    'userAgent': userAgent,
    'publicUri': publicUri,
  };

  factory BrowserDownload.fromJson(Map<String, dynamic> j) => BrowserDownload(
    id: (j['id'] as String?) ?? '',
    fileName: (j['fileName'] as String?) ?? 'download',
    url: (j['url'] as String?) ?? '',
    savedPath: (j['savedPath'] as String?) ?? '',
    totalBytes: (j['totalBytes'] as num?)?.toInt() ?? 0,
    receivedBytes: (j['receivedBytes'] as num?)?.toInt() ?? 0,
    status: BrowserDownloadStatus.values.firstWhere(
      (s) => s.name == j['status'],
      orElse: () => BrowserDownloadStatus.failed,
    ),
    startedAtMs: (j['startedAtMs'] as num?)?.toInt() ?? 0,
    userAgent: (j['userAgent'] as String?) ?? '',
    publicUri: (j['publicUri'] as String?) ?? '',
  );
}

class BrowserSettings {
  final String searchEngineId;
  final String customSearchTemplate;
  final bool javaScriptEnabled;
  final bool thirdPartyCookies;
  final bool adBlockEnabled;
  final bool doNotTrack;
  final bool searchSuggestions;
  final bool desktopModeDefault;
  final bool restoreSession;
  final int textZoom;

  const BrowserSettings({
    this.searchEngineId = 'google',
    this.customSearchTemplate = '',
    this.javaScriptEnabled = true,
    this.thirdPartyCookies = false,
    this.adBlockEnabled = true,
    this.doNotTrack = true,
    this.searchSuggestions = true,
    this.desktopModeDefault = false,
    this.restoreSession = true,
    this.textZoom = 100,
  });

  SearchEngine get searchEngine => searchEngineById(searchEngineId);

  BrowserSettings copyWith({
    String? searchEngineId,
    String? customSearchTemplate,
    bool? javaScriptEnabled,
    bool? thirdPartyCookies,
    bool? adBlockEnabled,
    bool? doNotTrack,
    bool? searchSuggestions,
    bool? desktopModeDefault,
    bool? restoreSession,
    int? textZoom,
  }) => BrowserSettings(
    searchEngineId: searchEngineId ?? this.searchEngineId,
    customSearchTemplate: customSearchTemplate ?? this.customSearchTemplate,
    javaScriptEnabled: javaScriptEnabled ?? this.javaScriptEnabled,
    thirdPartyCookies: thirdPartyCookies ?? this.thirdPartyCookies,
    adBlockEnabled: adBlockEnabled ?? this.adBlockEnabled,
    doNotTrack: doNotTrack ?? this.doNotTrack,
    searchSuggestions: searchSuggestions ?? this.searchSuggestions,
    desktopModeDefault: desktopModeDefault ?? this.desktopModeDefault,
    restoreSession: restoreSession ?? this.restoreSession,
    textZoom: textZoom ?? this.textZoom,
  );

  Map<String, dynamic> toJson() => {
    'searchEngineId': searchEngineId,
    'customSearchTemplate': customSearchTemplate,
    'javaScriptEnabled': javaScriptEnabled,
    'thirdPartyCookies': thirdPartyCookies,
    'adBlockEnabled': adBlockEnabled,
    'doNotTrack': doNotTrack,
    'searchSuggestions': searchSuggestions,
    'desktopModeDefault': desktopModeDefault,
    'restoreSession': restoreSession,
    'textZoom': textZoom,
  };

  factory BrowserSettings.fromJson(Map<String, dynamic> j) => BrowserSettings(
    searchEngineId: (j['searchEngineId'] as String?) ?? 'google',
    customSearchTemplate: (j['customSearchTemplate'] as String?) ?? '',
    javaScriptEnabled: (j['javaScriptEnabled'] as bool?) ?? true,
    thirdPartyCookies: (j['thirdPartyCookies'] as bool?) ?? false,
    adBlockEnabled: (j['adBlockEnabled'] as bool?) ?? true,
    doNotTrack: (j['doNotTrack'] as bool?) ?? true,
    searchSuggestions: (j['searchSuggestions'] as bool?) ?? true,
    desktopModeDefault: (j['desktopModeDefault'] as bool?) ?? false,
    restoreSession: (j['restoreSession'] as bool?) ?? true,
    textZoom: ((j['textZoom'] as num?)?.toInt() ?? 100).clamp(50, 200),
  );
}

// ---------------------------------------------------------------------------
// Phase 5: privacy-safe favicons, adblock allowlist hosts, site permissions
// ---------------------------------------------------------------------------

/// Favicon URL fetched directly from the site itself
/// (`https://<host>/favicon.ico`) — never through a third-party favicon
/// service (the old Google s2 endpoint leaked every visited host to
/// Google). Returns null for hosts that are not plain web hosts
/// (localhost/IPs still work over http only when [allowInsecure] and the
/// page itself is http; we never downgrade an https page's favicon).
String? faviconUrlForHost(String host, {String pageScheme = 'https'}) {
  final h = host.trim().toLowerCase();
  if (h.isEmpty || h.contains('/') || h.contains(' ') || h.contains('@')) {
    return null;
  }
  if (!RegExp(r'^[a-z0-9.\-:]+$').hasMatch(h)) return null;
  final scheme = pageScheme.toLowerCase() == 'http' ? 'http' : 'https';
  return '$scheme://$h/favicon.ico';
}

/// Normalises user input for the adblock allowlist to a bare host
/// (`https://www.Example.com/path` -> `example.com`), or null when the
/// input is not a plausible domain. `www.` is stripped because
/// [isBlockedHost] already matches parent domains.
String? normalizeAllowlistHost(String input) {
  var s = input.trim().toLowerCase();
  if (s.isEmpty || s.contains(' ')) return null;
  s = s.replaceFirst(RegExp(r'^[a-z][a-z0-9+.-]*://'), '');
  s = s.split(RegExp(r'[/?#]')).first;
  s = s.split('@').last;
  s = s.split(':').first;
  if (s.startsWith('www.')) s = s.substring(4);
  if (s.startsWith('.') || s.endsWith('.') || s.contains('..')) return null;
  if (!RegExp(
    r'^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$',
  ).hasMatch(s)) {
    return null;
  }
  final tld = s.split('.').last;
  if (!RegExp(r'^[a-z]{2,}$').hasMatch(tld)) return null;
  return s;
}

/// A sensitive capability a website can ask for.
enum SitePermissionKind { camera, microphone, location }

extension SitePermissionKindLabel on SitePermissionKind {
  String get label => switch (this) {
    SitePermissionKind.camera => 'camera',
    SitePermissionKind.microphone => 'microphone',
    SitePermissionKind.location => 'location',
  };

  /// Android runtime permissions that must actually be granted to the app
  /// before the WebView may hand this capability to a site. Granting the
  /// site prompt alone is not enough on Android.
  List<String> get androidPermissions => switch (this) {
    SitePermissionKind.camera => const ['android.permission.CAMERA'],
    SitePermissionKind.microphone => const ['android.permission.RECORD_AUDIO'],
    SitePermissionKind.location => const [
      'android.permission.ACCESS_FINE_LOCATION',
      'android.permission.ACCESS_COARSE_LOCATION',
    ],
  };
}

/// The user's remembered answer for one site + capability. Only exact-host
/// rules are stored: allowing `example.com` never silently allows
/// `login.example.com` or any other subdomain.
class SitePermissionRule {
  final String host;
  final SitePermissionKind kind;
  final bool allowed;

  const SitePermissionRule({
    required this.host,
    required this.kind,
    required this.allowed,
  });

  Map<String, dynamic> toJson() => {
    'host': host,
    'kind': kind.name,
    'allowed': allowed,
  };

  factory SitePermissionRule.fromJson(Map<String, dynamic> j) =>
      SitePermissionRule(
        host: (j['host'] as String?)?.toLowerCase() ?? '',
        kind: SitePermissionKind.values.firstWhere(
          (k) => k.name == j['kind'],
          orElse: () => SitePermissionKind.camera,
        ),
        allowed: j['allowed'] == true,
      );

  @override
  bool operator ==(Object other) =>
      other is SitePermissionRule &&
      other.host == host &&
      other.kind == kind &&
      other.allowed == allowed;

  @override
  int get hashCode => Object.hash(host, kind, allowed);
}

/// Remembered decision for [host] + [kind], or null when the user has not
/// decided yet (the browser must ask). Exact host match only.
bool? rememberedSitePermission(
  List<SitePermissionRule> rules,
  String host,
  SitePermissionKind kind,
) {
  final h = host.trim().toLowerCase();
  for (final rule in rules) {
    if (rule.host == h && rule.kind == kind) return rule.allowed;
  }
  return null;
}

/// Returns [rules] with the decision for [host] + [kind] set (replacing any
/// previous decision for the same pair).
List<SitePermissionRule> upsertSitePermission(
  List<SitePermissionRule> rules,
  String host,
  SitePermissionKind kind,
  bool allowed,
) {
  final h = host.trim().toLowerCase();
  return [
    for (final rule in rules)
      if (!(rule.host == h && rule.kind == kind)) rule,
    SitePermissionRule(host: h, kind: kind, allowed: allowed),
  ];
}
