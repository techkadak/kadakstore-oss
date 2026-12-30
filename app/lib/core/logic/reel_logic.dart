/// "Aaj ki Reel" section ka data (v3.19.0, Rohit ka order
/// 2026-12-30): ek side 9:16 reel, doosri side us reel ke apps,
/// wahi se click karke download.
///
/// Data website catalog.json ke `reels` field se aata hai
/// (website par reels.json se banta hai) — roz nayi reel post
/// hone par sirf website data badalta hai, app update nahi
/// karna padta.
///
/// catalog.json format:
///   "reels": [{"title": "...", "date": "2026-12-30",
///              "url": "https://www.instagram.com/reel/.../",
///              "cover": "https://.../cover.jpg",
///              "apps": ["slug1", "slug2"]}]
/// Sabse pehla entry sabse nayi reel. url/apps na ho toh entry
/// skip — aadha section kabhi nahi, crash kabhi nahi.
class CatalogReel {
  final String title;
  final String? date;
  final String url;
  final String? coverUrl;
  final List<String> appSlugs;

  const CatalogReel({
    required this.title,
    this.date,
    required this.url,
    this.coverUrl,
    required this.appSlugs,
  });
}

String? _nonEmpty(Object? value) {
  final s = value?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

List<CatalogReel> parseReels(Object? raw) {
  if (raw is! List) return const [];
  final reels = <CatalogReel>[];
  for (final entry in raw) {
    if (entry is! Map) continue;
    final url = _nonEmpty(entry['url']) ?? _nonEmpty(entry['link']);
    final apps = (entry['apps'] as List?)
        ?.map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (url == null || apps == null || apps.isEmpty) continue;
    reels.add(
      CatalogReel(
        title: _nonEmpty(entry['title']) ?? 'Tech Kadak Reel',
        date: _nonEmpty(entry['date']),
        url: url,
        coverUrl: _nonEmpty(entry['cover']) ?? _nonEmpty(entry['coverUrl']),
        appSlugs: apps,
      ),
    );
  }
  return reels;
}
