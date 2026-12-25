import 'dart:convert';
import '../models/models.dart';

// ---------------------------------------------------------------------------
// #7: Essential Starter Packs (1-Tap Curated Bundles)
// ---------------------------------------------------------------------------
class StarterPack {
  final String id;
  final String title;
  final String subtitle;
  final String iconKey;
  final List<String> repoFullNames;

  const StarterPack({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconKey,
    required this.repoFullNames,
  });

  static const List<StarterPack> defaults = [
    StarterPack(
      id: 'privacy',
      title: 'Privacy Shield Pack',
      subtitle: 'Passwords, 2FA, firewall DNS & encrypted messaging',
      iconKey: 'shield',
      repoFullNames: [
        'bitwarden/android',
        'beemdevelopment/Aegis',
        'celzero/rethink-app',
        'mullvad/mullvadvpn-app',
      ],
    ),
    StarterPack(
      id: 'creator',
      title: 'Creator & Media Pack',
      subtitle: 'Video downloader, offline media, gallery & podcasts',
      iconKey: 'media',
      repoFullNames: [
        'JunkFood02/Seal',
        'videolan/vlc-android',
        'FossifyOrg/Gallery',
        'AntennaPod/AntennaPod',
      ],
    ),
    StarterPack(
      id: 'student',
      title: 'Student & Reading Pack',
      subtitle: 'Flashcards, e-book reader, offline maps & RSS news',
      iconKey: 'school',
      repoFullNames: [
        'ankidroid/Anki-Android',
        'koreader/koreader',
        'ReadYouApp/ReadYou',
        'organicmaps/organicmaps',
      ],
    ),
    StarterPack(
      id: 'dev',
      title: 'Dev Power Toolkit',
      subtitle: 'Direct GitHub updater, Linux terminal, LAN drop & AI',
      iconKey: 'terminal',
      repoFullNames: [
        'ImranR98/Obtainium',
        'termux/termux-app',
        'localsend/localsend',
        'a-ghorbani/pocketpal-ai',
      ],
    ),
  ];
}

// ---------------------------------------------------------------------------
// #11: Clean & Simple "What Changed?" Changelog Summarizer
// ---------------------------------------------------------------------------
class ChangelogSummary {
  final List<String> features;
  final List<String> fixes;
  final List<String> security;

  const ChangelogSummary({
    this.features = const [],
    this.fixes = const [],
    this.security = const [],
  });

  bool get isEmpty => features.isEmpty && fixes.isEmpty && security.isEmpty;
}

ChangelogSummary summarizeChangelog(String markdown) {
  final features = <String>[];
  final fixes = <String>[];
  final security = <String>[];

  final lines = markdown.split('\n');
  for (final raw in lines) {
    final line = raw
        .trim()
        .replaceFirst(RegExp(r'^[-*•]\s*'), '')
        .replaceAll(RegExp(r'\[([^\]]+)\]\([^\)]+\)'), r'$1')
        .replaceAll('**', '')
        .replaceAll('`', '')
        .trim();
    if (line.isEmpty || line.startsWith('#') || line.length < 6) continue;
    final lower = line.toLowerCase();
    if (lower.contains('sha256') && lower.length > 72) continue;

    if (lower.contains('secur') ||
        lower.contains('cve') ||
        lower.contains('encrypt') ||
        lower.contains('auth') ||
        lower.contains('perm') ||
        lower.contains('vuln')) {
      if (security.length < 4) security.add(line);
    } else if (lower.contains('fix') ||
        lower.contains('crash') ||
        lower.contains('bug') ||
        lower.contains('resolv') ||
        lower.contains('patch')) {
      if (fixes.length < 4) fixes.add(line);
    } else if (lower.contains('add') ||
        lower.contains('feat') ||
        lower.contains('new') ||
        lower.contains('support') ||
        lower.contains('improv') ||
        lower.contains('updat')) {
      if (features.length < 4) features.add(line);
    }
  }

  return ChangelogSummary(features: features, fixes: fixes, security: security);
}

// ---------------------------------------------------------------------------
// #6: Smart Need-Based Natural-Language Search Matcher
// ---------------------------------------------------------------------------
const Map<String, List<String>> _needSynonyms = {
  'no login': ['offline', 'local', 'foss', 'privacy', 'open-source'],
  'ad free': ['ad-free', 'youtube', 'podcast', 'player', 'dns', 'blocker'],
  'ad-free': ['youtube', 'podcast', 'player', 'dns', 'seal', 'vlc'],
  'youtube': ['video', 'downloader', 'yt-dlp', 'seal', 'media'],
  'music': ['audio', 'player', 'podcast', 'mp3', 'opus', 'vlc'],
  'notes': ['markdown', 'study', 'flashcard', 'todo', 'anki', 'reader'],
  'pdf': ['reader', 'ebook', 'koreader', 'epub', 'document'],
  'maps': ['navigation', 'gps', 'offline', 'osm', 'organic', 'osmand'],
  'privacy': ['vpn', 'password', '2fa', 'firewall', 'encrypted', 'dns'],
  'battery': ['lightweight', 'minimal', 'native', 'fast'],
  'file': ['manager', 'transfer', 'share', 'cloud', 'localsend'],
  'password': ['keepass', 'bitwarden', 'vault', 'totp', 'aegis', '2fa'],
};

int smartMatchScore(StoreApp app, String rawQuery) {
  final q = rawQuery.trim().toLowerCase();
  if (q.isEmpty) return 1;

  final haystack = [
    app.name,
    app.fullName,
    app.tagline,
    app.category,
    app.categoryLabel ?? '',
    app.developerName,
    app.license ?? '',
    // Chhoti Hinglish description search mein kaam aati hai; lamba
    // README haystack ko bhaari kar dega, woh nahi jodte.
    if (app.description.length <= 600) app.description,
    ...app.topics,
  ].join(' ').toLowerCase();

  var score = 0;
  if (app.name.toLowerCase().contains(q)) score += 100;
  if (haystack.contains(q)) score += 50;

  final tokens = q.split(RegExp(r'\s+')).where((t) => t.length >= 2).toList();
  for (final tok in tokens) {
    if (haystack.contains(tok)) score += 20;
  }

  for (final entry in _needSynonyms.entries) {
    if (q.contains(entry.key) || tokens.any((t) => entry.key.contains(t))) {
      for (final syn in entry.value) {
        if (haystack.contains(syn)) score += 12;
      }
    }
  }

  return score;
}

// ---------------------------------------------------------------------------
// #3: Smart Device Compatibility & Auto-ABI Picker
// ---------------------------------------------------------------------------

// CODEX QA v3.8.0: pickAbiSafeAsset wali hi suraksha — 'x86' ko
// 'x86_64' nahi, 'aarch64'/'armeabi' marker wala galat-ABI APK
// "universal" samajh kar kabhi nahi chuna jayega.
bool _abiNameMatches(String name, String abi) {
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

bool _hasAbiMarker(String name) {
  final n = name.toLowerCase();
  return n.contains('arm64') ||
      n.contains('aarch64') ||
      n.contains('armeabi') ||
      n.contains('arm-v7') ||
      n.contains('armv7') ||
      n.contains('x86') ||
      n.contains('amd64');
}

ReleaseAsset? pickBestAbiAsset(
  List<ReleaseAsset> assets,
  List<String> deviceAbis,
) {
  if (assets.isEmpty) return null;
  for (final abi in deviceAbis) {
    final matched = assets
        .where((a) => _abiNameMatches(a.name, abi))
        .firstOrNull;
    if (matched != null) return matched;
  }
  // Galat ABI kabhi nahi: sirf universal ya bina-ABI-marker wala.
  final universal = assets.where((a) {
    final n = a.name.toLowerCase();
    return n.contains('universal') || !_hasAbiMarker(a.name);
  }).firstOrNull;
  return universal;
}

// ---------------------------------------------------------------------------
// #10: Download Speed Booster & Mirror Selector
// ---------------------------------------------------------------------------
String applyDownloadMirror(String url, String mirror) {
  if (mirror == 'ghproxy' && url.startsWith('https://github.com/')) {
    return 'https://mirror.ghproxy.com/$url';
  }
  if (mirror == 'kkgithub' && url.startsWith('https://github.com/')) {
    return url.replaceFirst('https://github.com/', 'https://kkgithub.com/');
  }
  return url;
}

// ---------------------------------------------------------------------------
// #9: Export & Restore "My App Setup"
// ---------------------------------------------------------------------------
String encodeSetupBackup({
  required List<String> favoriteIds,
  required List<String> watchedRepos,
  required List<String> installedIds,
}) {
  final payload = {
    'version': 1,
    'app': 'KadakStore OSS',
    'exportedAt': DateTime.now().toIso8601String(),
    'favoriteIds': favoriteIds,
    'watchedRepos': watchedRepos,
    'installedIds': installedIds,
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

({
  List<String> favoriteIds,
  List<String> watchedRepos,
  List<String> installedIds,
})?
decodeSetupBackup(String raw) {
  try {
    final parsed = jsonDecode(raw.trim());
    if (parsed is! Map<String, dynamic>) return null;
    List<String> strList(String k) =>
        (parsed[k] as List?)
            ?.map((e) => e.toString())
            .where((s) => s.isNotEmpty)
            .toList() ??
        const [];
    return (
      favoriteIds: strList('favoriteIds'),
      watchedRepos: strList('watchedRepos'),
      installedIds: strList('installedIds'),
    );
  } catch (_) {
    return null;
  }
}

// ---------------------------------------------------------------------------
// #19: Paid/Commercial App -> Open-Source Replacement Finder
// ---------------------------------------------------------------------------
const Map<String, List<String>> proprietaryAlternatives = {
  'spotify': ['music', 'audio', 'streaming', 'tempus', 'vlc'],
  'youtube': ['seal', 'video', 'podcast', 'antennapod'],
  'truecaller': ['rethink', 'dns', 'privacy', 'firewall'],
  'camscanner': ['pdf', 'scan', 'document', 'koreader'],
  'google photos': ['gallery', 'fossify', 'nextcloud', 'photo'],
  'adobe': ['koreader', 'pdf', 'reader', 'ebook'],
  'lastpass': ['bitwarden', 'keepassdx', 'password', 'aegis'],
  '1password': ['bitwarden', 'keepassdx', 'password'],
  'google authenticator': ['aegis', 'monica', '2fa', 'totp'],
  'google maps': ['organic', 'osmand', 'streetcomplete', 'maps'],
  'whatsapp': ['signal', 'simplex', 'encrypted', 'chat'],
  'google drive': ['nextcloud', 'localsend', 'cloud'],
  'shareit': ['localsend', 'transfer', 'lan'],
  'airdroid': ['localsend', 'transfer'],
  'anki': ['ankidroid', 'flashcard', 'study'],
  'chatgpt': ['pocketpal', 'ai', 'llm', 'offline'],
  'torrents': ['libretorrent', 'torrent'],
  'weather': ['breezy', 'weathermaster', 'weather'],
};

List<StoreApp> findOpenSourceAlternatives(
  String query,
  List<StoreApp> catalog,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  final mappedTerms = <String>[];
  for (final entry in proprietaryAlternatives.entries) {
    if (q.contains(entry.key) || entry.key.contains(q)) {
      mappedTerms.addAll(entry.value);
    }
  }
  if (mappedTerms.isEmpty) return const [];
  final scored = <({StoreApp app, int score})>[];
  for (final app in catalog) {
    final hay =
        '${app.name} ${app.fullName} ${app.tagline} ${app.category} ${app.topics.join(' ')}'
            .toLowerCase();
    var hits = 0;
    for (final term in mappedTerms) {
      if (hay.contains(term)) hits++;
    }
    if (hits > 0) scored.add((app: app, score: hits));
  }
  scored.sort((a, b) => b.score.compareTo(a.score));
  return scored.map((e) => e.app).take(8).toList();
}

// ---------------------------------------------------------------------------
// #29: Sensitive Permission Diff Watch
// ---------------------------------------------------------------------------
List<String> extractSensitivePermissions(List<String> permissions) {
  const sensitiveKeys = [
    'CAMERA',
    'RECORD_AUDIO',
    'ACCESS_FINE_LOCATION',
    'ACCESS_BACKGROUND_LOCATION',
    'READ_CONTACTS',
    'READ_SMS',
    'SEND_SMS',
    'CALL_PHONE',
    'SYSTEM_ALERT_WINDOW',
  ];
  return permissions
      .where((p) => sensitiveKeys.any((k) => p.toUpperCase().contains(k)))
      .map((p) => p.replaceFirst('android.permission.', ''))
      .toList();
}

// ---------------------------------------------------------------------------
// #30: Repo Health & Activity Meter
// ---------------------------------------------------------------------------
({String label, String detail, int level}) evaluateRepoHealth(StoreApp app) {
  final refDate = app.releaseDate ?? app.repoUpdatedAt;
  if (refDate == null) {
    return (label: 'OSS Repo', detail: 'Active GitHub Repository', level: 1);
  }
  final days = DateTime.now().difference(refDate).inDays;
  if (days <= 30) {
    return (
      label: 'Very Active ✓',
      detail: 'Updated $days day(s) ago',
      level: 2,
    );
  }
  if (days <= 180) {
    return (
      label: 'Maintained ✓',
      detail: 'Updated ${(days / 30).floor()} mo ago',
      level: 1,
    );
  }
  return (
    label: 'Low Activity',
    detail: 'Last update ${days ~/ 30} mo ago',
    level: 0,
  );
}

// ---------------------------------------------------------------------------
// #34: Form-Factor Filter (Phone / Tablet / Android TV)
// ---------------------------------------------------------------------------
bool matchesFormFactor(StoreApp app, String formFactor) {
  if (formFactor == 'all') return true;
  final hay = '${app.name} ${app.tagline} ${app.topics.join(' ')}'
      .toLowerCase();
  if (formFactor == 'tv') {
    return hay.contains('tv') ||
        hay.contains('vlc') ||
        hay.contains('video') ||
        hay.contains('media') ||
        hay.contains('podcast') ||
        app.category == 'music';
  }
  if (formFactor == 'tablet') {
    return hay.contains('tablet') ||
        hay.contains('reader') ||
        hay.contains('pdf') ||
        hay.contains('maps') ||
        app.category == 'education' ||
        app.category == 'productivity';
  }
  return true;
}

// ---------------------------------------------------------------------------
// #27: Public Collection Share Code
// ---------------------------------------------------------------------------
String encodeCollectionShareCode(UserCollection col) {
  final payload = {
    'v': 1,
    'name': col.name,
    'description': col.description,
    'appIds': col.appIds,
  };
  return 'KADAKCOL:${base64UrlEncode(utf8.encode(jsonEncode(payload)))}';
}

UserCollection? decodeCollectionShareCode(String raw) {
  final cleaned = raw.trim();
  final payload = cleaned.startsWith('KADAKCOL:')
      ? cleaned.substring('KADAKCOL:'.length)
      : cleaned;
  try {
    final map = jsonDecode(utf8.decode(base64Url.decode(payload)));
    if (map is Map<String, dynamic>) {
      return UserCollection(
        id: 'imported_${DateTime.now().millisecondsSinceEpoch}',
        name: map['name']?.toString() ?? 'Shared Collection',
        description: map['description']?.toString() ?? '',
        appIds:
            (map['appIds'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
      );
    }
  } catch (_) {}
  return null;
}
