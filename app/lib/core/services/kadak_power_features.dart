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
    app.developerName,
    app.license ?? '',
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
ReleaseAsset? pickBestAbiAsset(List<ReleaseAsset> assets, List<String> deviceAbis) {
  if (assets.isEmpty) return null;
  for (final abi in deviceAbis) {
    final norm = abi.toLowerCase();
    final matched = assets.where((a) => a.name.toLowerCase().contains(norm)).firstOrNull;
    if (matched != null) return matched;
    if (norm == 'arm64-v8a') {
      final arm64 = assets.where((a) => a.name.toLowerCase().contains('arm64')).firstOrNull;
      if (arm64 != null) return arm64;
    }
  }
  final universal = assets.where((a) {
    final n = a.name.toLowerCase();
    return n.contains('universal') || n.contains('all') || (!n.contains('x86') && !n.contains('armeabi'));
  }).firstOrNull;
  return universal ?? assets.first;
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

({List<String> favoriteIds, List<String> watchedRepos, List<String> installedIds})? decodeSetupBackup(String raw) {
  try {
    final parsed = jsonDecode(raw.trim());
    if (parsed is! Map<String, dynamic>) return null;
    List<String> strList(String k) =>
        (parsed[k] as List?)?.map((e) => e.toString()).where((s) => s.isNotEmpty).toList() ?? const [];
    return (
      favoriteIds: strList('favoriteIds'),
      watchedRepos: strList('watchedRepos'),
      installedIds: strList('installedIds'),
    );
  } catch (_) {
    return null;
  }
}
