import '../../core/models/models.dart';

/// Assistant ki KadakStore catalog power: user chat/voice mein bole
/// "ek free YouTube video downloader download kar de" ya "badhiya sa
/// camera app chahiye" — catalog mein se open-source app dhundho,
/// suggest karo, aur saaf "download kar de" par download laga do.
/// Catalog mein na mile toh sach bolo, jhootha app kabhi nahi.
/// Mod/cracked kabhi suggest nahi hota.
class CatalogIntent {
  final String query;
  final bool wantsDownload;
  const CatalogIntent(this.query, this.wantsDownload);
}

class CatalogMatch {
  final StoreApp app;
  final int score;
  const CatalogMatch(this.app, this.score);
}

const _downloadWords = [
  'download kar',
  'download kardo',
  'download kar do',
  'download laga',
  'install kar',
  'install kardo',
  'laga de',
  'laga do',
  'download',
  'install',
];

const _suggestWords = [
  'chahiye',
  'suggest',
  'dhund',
  'dhoondh',
  'batao koi',
  'koi badhiya',
  'koi accha',
  'koi achha',
  'best app',
  'app bata',
];

/// Hinglish shabd -> catalog mein milne wale English keywords.
const Map<String, List<String>> _synonyms = {
  'camera': ['camera', 'photo', 'photography'],
  'photo': ['photo', 'camera', 'gallery', 'image'],
  'tasveer': ['photo', 'camera', 'gallery'],
  'video downloader': ['youtube', 'downloader', 'video', 'download'],
  'youtube downloader': ['youtube', 'downloader', 'video'],
  'downloader': ['downloader', 'download', 'youtube'],
  'music': ['music', 'audio', 'player', 'song'],
  'gaana': ['music', 'audio', 'player'],
  'gana': ['music', 'audio', 'player'],
  'video player': ['video', 'player', 'media'],
  'browser': ['browser', 'web', 'internet'],
  'file manager': ['file', 'manager', 'files'],
  'notes': ['notes', 'note', 'writing'],
  'wallpaper': ['wallpaper', 'background'],
  'launcher': ['launcher', 'home', 'screen'],
  'keyboard': ['keyboard', 'typing'],
  'gallery': ['gallery', 'photo', 'image'],
  'pdf': ['pdf', 'document', 'reader'],
  'scanner': ['scanner', 'scan', 'document'],
  'vpn': ['vpn', 'proxy', 'privacy'],
  'chat': ['chat', 'messaging', 'message'],
  'call': ['call', 'dialer', 'phone'],
  'dialer': ['dialer', 'call', 'phone'],
  'photo editor': ['photo', 'editor', 'image', 'edit'],
  'editor': ['editor', 'edit'],
  'cleaner': ['cleaner', 'clean', 'storage'],
  'weather': ['weather', 'mausam'],
  'mausam': ['weather'],
  'map': ['maps', 'navigation', 'offline'],
  'navigation': ['navigation', 'maps', 'gps'],
  'password': ['password', 'vault', 'security'],
  'calculator': ['calculator', 'calc'],
  'clock': ['clock', 'alarm', 'timer'],
  'alarm': ['alarm', 'clock'],
  'game': ['game', 'puzzle'],
  'puzzle': ['puzzle', 'game'],
  'book': ['book', 'reading', 'ebook'],
  'news': ['news', 'rss', 'reader'],
  'email': ['email', 'mail'],
  'mail': ['email', 'mail'],
  'store': ['store', 'app store', 'fdroid'],
  'ai': ['ai', 'chatbot', 'assistant'],
};

const _filler = [
  'mujhe',
  'mujhko',
  'mere ko',
  'ek',
  'koi',
  'badhiya sa',
  'badhiya',
  'accha sa',
  'achha sa',
  'accha',
  'achha',
  'best',
  'free',
  'wala',
  'wali',
  'app',
  'apps',
  'chahiye',
  'suggest karo',
  'suggest kar',
  'dhund ke do',
  'dhund do',
  'dhoondh do',
  'batao',
  'bata',
  'download',
  'kar de',
  'kardo',
  'kar do',
  'install',
  'laga de',
  'laga do',
  'please',
  'na',
  'toh',
  'de do',
  'dedo',
  'kadak store mein se',
  'kadakstore mein se',
  'store mein se',
  'open source',
];

bool _isModOrCracked(StoreApp app) {
  final t = '${app.name} ${app.tagline} ${app.description}'.toLowerCase();
  return t.contains('mod apk') ||
      t.contains('cracked') ||
      t.contains('premium unlocked') ||
      t.contains('pro unlocked') ||
      t.contains('paid free');
}

/// User ki baat catalog wali hai ya nahi, aur download saaf maanga
/// hai ya sirf suggest. Fix commands (torch/alarm/browser kholo)
/// yahan nahi aate.
CatalogIntent? catalogIntent(String raw) {
  final t = raw.toLowerCase().trim();
  if (t.isEmpty) return null;
  final wantsDownload = _downloadWords.any(t.contains);
  final wantsSuggest = _suggestWords.any(t.contains);
  final mentionsApp =
      t.contains('app') || _synonyms.keys.any((k) => t.contains(k));
  if (!mentionsApp) return null;
  if (!wantsDownload && !wantsSuggest) return null;
  // "browser kholo" type fix command catalog nahi hai.
  if (t.contains('kholo') && !wantsDownload) return null;

  var q = ' $t ';
  for (final f in _filler) {
    q = q.replaceAll(' $f ', ' ');
  }
  q = q.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (q.isEmpty) q = t;
  return CatalogIntent(q, wantsDownload);
}

List<String> _keywordsFor(String query) {
  final out = <String>{};
  _synonyms.forEach((hinglish, english) {
    if (query.contains(hinglish)) out.addAll(english);
  });
  for (final w in query.split(RegExp(r'[^a-z0-9]+'))) {
    if (w.length >= 3) out.add(w);
  }
  return out.toList();
}

/// Catalog mein best match pehle. Score: naam > category/topics >
/// tagline > description. Download ho sakne wale aur zyada stars
/// wale ko thoda upar rakho. Mod/cracked hamesha bahar.
List<CatalogMatch> searchCatalog(
  List<StoreApp> apps,
  String query, {
  int limit = 3,
}) {
  final keywords = _keywordsFor(query.toLowerCase());
  if (keywords.isEmpty) return const [];
  final matches = <CatalogMatch>[];
  for (final app in apps) {
    if (_isModOrCracked(app)) continue;
    var score = 0;
    final name = app.name.toLowerCase();
    final category = '${app.category} ${app.categoryLabel ?? ''}'.toLowerCase();
    final topics = app.topics.join(' ').toLowerCase();
    final tagline = app.tagline.toLowerCase();
    final desc = app.description.toLowerCase();
    for (final k in keywords) {
      if (name.contains(k)) score += 40;
      if (category.contains(k)) score += 25;
      if (topics.contains(k)) score += 20;
      if (tagline.contains(k)) score += 15;
      if (desc.contains(k)) score += 6;
    }
    if (score == 0) continue;
    if (app.downloadAvailable || (app.apkDownloadUrl?.isNotEmpty ?? false)) {
      score += 10;
    }
    if (app.stars > 1000) score += 5;
    if (app.stars > 10000) score += 5;
    matches.add(CatalogMatch(app, score));
  }
  matches.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    return b.app.stars.compareTo(a.app.stars);
  });
  return matches.take(limit).toList();
}

String formatAppSize(int bytes) {
  if (bytes <= 0) return 'size catalog mein nahi diya';
  final mb = bytes / (1024 * 1024);
  if (mb < 1) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB';
}

/// Bolne wala suggestion — naam, kaam, size, limit sach ke saath.
String suggestionSpeech(List<CatalogMatch> matches, {required bool download}) {
  if (matches.isEmpty) {
    return 'Aaku, ye wala app KadakStore catalog mein nahi mila. '
        'Jhootha naam nahi bolungi. Kuch aur dhundhun?';
  }
  final best = matches.first.app;
  final kaam = best.tagline.isNotEmpty ? best.tagline : best.description;
  final limit = (best.limitText?.isNotEmpty ?? false)
      ? ' Ek baat dhyaan rakhna: ${best.limitText}'
      : '';
  final others = matches.length > 1
      ? ' Doosre options bhi hain: '
            '${matches.skip(1).map((m) => m.app.name).join(', ')}.'
      : '';
  if (download) {
    return 'Mil gaya Aaku! ${best.name} — $kaam '
        'Size ${formatAppSize(best.apkSizeBytes)} hai.$limit$others '
        'Download laga rahi hoon, install par phone khud confirm '
        'maangega, woh dabana padega.';
  }
  return 'Aaku, ${best.name} badhiya rahega — $kaam '
      'Size ${formatAppSize(best.apkSizeBytes)} hai.$limit$others '
      'Bol do "download kar do" toh abhi laga dungi.';
}
