import 'dart:convert';

/// Featured/sponsored app + custom headline (v3.15.0).
///
/// Sach ye hai: owner-admin backend deploy nahi hua, isliye ye
/// bina backend wala flow hai — catalog.json ke `featured` /
/// `headline` field se sab users ko dikhta hai (website catalog
/// update hote hi), aur admin screen se Rohit link daal kar
/// preview + local save + catalog-format export/share kar sakta
/// hai. Backend aane par wahi format server se aayega, app side
/// badalna nahi padega.
///
/// catalog.json format:
///   "featured": {"slug": "...", "name": "...", "iconUrl": "...",
///                "link": "https://...", "tagline": "...",
///                "untilDate": "2027-01-04"}
///   "headline": "text"  ya  {"text": "...", "untilDate": "..."}
///
/// untilDate guzar jaye toh featured/headline apne aap hat
/// jaata hai — purana layout/ticker wapas, koi manual safai nahi.

class FeaturedApp {
  final String? slug;
  final String name;
  final String? iconUrl;
  final String link;
  final String? tagline;
  final String? untilDate;

  const FeaturedApp({
    this.slug,
    required this.name,
    this.iconUrl,
    required this.link,
    this.tagline,
    this.untilDate,
  });

  Map<String, dynamic> toCatalogJson() => {
    if (slug != null && slug!.isNotEmpty) 'slug': slug,
    'name': name,
    if (iconUrl != null && iconUrl!.isNotEmpty) 'iconUrl': iconUrl,
    'link': link,
    if (tagline != null && tagline!.isNotEmpty) 'tagline': tagline,
    if (untilDate != null && untilDate!.isNotEmpty) 'untilDate': untilDate,
  };
}

class CatalogHeadline {
  final String text;
  final String? untilDate;

  const CatalogHeadline({required this.text, this.untilDate});

  Map<String, dynamic> toCatalogJson() => {
    'text': text,
    if (untilDate != null && untilDate!.isNotEmpty) 'untilDate': untilDate,
  };
}

String? _nonEmpty(Object? value) {
  final s = value?.toString().trim();
  return (s == null || s.isEmpty) ? null : s;
}

/// catalog `featured` field parse. Naam/link na ho toh null
/// (aadha featured card kabhi nahi), crash kabhi nahi.
FeaturedApp? parseFeatured(Object? raw) {
  if (raw is! Map) return null;
  final name = _nonEmpty(raw['name']);
  final link = _nonEmpty(raw['link']) ?? _nonEmpty(raw['url']);
  if (name == null || link == null) return null;
  return FeaturedApp(
    slug: _nonEmpty(raw['slug']),
    name: name,
    iconUrl: _nonEmpty(raw['iconUrl']) ?? _nonEmpty(raw['icon']),
    link: link,
    tagline: _nonEmpty(raw['tagline']) ?? _nonEmpty(raw['tag']),
    untilDate: _nonEmpty(raw['untilDate']) ?? _nonEmpty(raw['until']),
  );
}

/// catalog `headline` field parse: string ya {text, untilDate}.
CatalogHeadline? parseHeadline(Object? raw) {
  if (raw is String) {
    final text = _nonEmpty(raw);
    return text == null ? null : CatalogHeadline(text: text);
  }
  if (raw is Map) {
    final text = _nonEmpty(raw['text']) ?? _nonEmpty(raw['headline']);
    if (text == null) return null;
    return CatalogHeadline(
      text: text,
      untilDate: _nonEmpty(raw['untilDate']) ?? _nonEmpty(raw['until']),
    );
  }
  return null;
}

/// untilDate abhi baaki hai kya. `yyyy-MM-dd` ka matlab us din
/// ke aakhir tak; poora datetime ho toh wahi pal. untilDate na
/// ho toh expiry nahi (hamesha active), galat tareekh ho toh
/// active nahi — purani/galat cheez top par atki nahi rehti.
bool isUntilDateActive(String? untilDate, DateTime now) {
  final raw = untilDate?.trim();
  if (raw == null || raw.isEmpty) return true;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return false;
  final isDateOnly = !raw.contains('T') && !raw.contains(' ');
  if (isDateOnly) {
    final today = DateTime(now.year, now.month, now.day);
    final until = DateTime(parsed.year, parsed.month, parsed.day);
    return !until.isBefore(today);
  }
  return parsed.toLocal().isAfter(now);
}

bool isFeaturedActive(FeaturedApp? featured, DateTime now) =>
    featured != null && isUntilDateActive(featured.untilDate, now);

bool isHeadlineActive(CatalogHeadline? headline, DateTime now) =>
    headline != null &&
    headline.text.trim().isNotEmpty &&
    isUntilDateActive(headline.untilDate, now);

/// "Kitne din top par" -> untilDate (aaj samet [days] din).
String untilDateForDays(DateTime now, int days) {
  final until = DateTime(
    now.year,
    now.month,
    now.day,
  ).add(Duration(days: (days < 1 ? 1 : days) - 1));
  return '${until.year}-${until.month.toString().padLeft(2, '0')}-'
      '${until.day.toString().padLeft(2, '0')}';
}

/// Admin link ki pehchan (bina network): GitHub repo / Play
/// package / website. Naam ka andaaza slug/package se — asal
/// naam OG scrape se aata hai, ye sirf pehla draft hai.
class AdminLinkInfo {
  final String kind; // github | play | web
  final String nameGuess;
  final String? slugGuess;
  final String? repo;
  final String? packageName;

  const AdminLinkInfo({
    required this.kind,
    required this.nameGuess,
    this.slugGuess,
    this.repo,
    this.packageName,
  });
}

String _prettify(String raw) {
  final words = raw
      .replaceAll(RegExp(r'[-_.]+'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}');
  return words.join(' ');
}

AdminLinkInfo parseAdminLink(String rawLink) {
  final link = rawLink.trim();
  final uri = Uri.tryParse(link.startsWith('http') ? link : 'https://$link');
  if (uri == null || uri.host.isEmpty) {
    return const AdminLinkInfo(kind: 'web', nameGuess: '');
  }
  final host = uri.host.replaceFirst(RegExp(r'^www\.'), '');
  final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (host == 'github.com' && parts.length >= 2) {
    final repo = '${parts[0]}/${parts[1]}';
    return AdminLinkInfo(
      kind: 'github',
      nameGuess: _prettify(parts[1]),
      slugGuess: parts[1].toLowerCase(),
      repo: repo,
    );
  }
  if (host == 'play.google.com') {
    final pkg = uri.queryParameters['id'];
    if (pkg != null && pkg.isNotEmpty) {
      return AdminLinkInfo(
        kind: 'play',
        nameGuess: _prettify(pkg.split('.').last),
        slugGuess: pkg.split('.').last.toLowerCase(),
        packageName: pkg,
      );
    }
  }
  return AdminLinkInfo(
    kind: 'web',
    nameGuess: _prettify(host.split('.').first),
    slugGuess: host.split('.').first.toLowerCase(),
  );
}

/// Page HTML se og:title / og:image / og:description (na mile
/// toh <title>). Asal detail wahi jo page khud bolta hai —
/// guess nahi. Relative icon URL [baseUrl] se poora banta hai.
({String? title, String? imageUrl, String? description}) parseOpenGraph(
  String html, {
  String? baseUrl,
}) {
  String? meta(String property) {
    final patterns = [
      RegExp(
        '<meta[^>]+(?:property|name)=["\']$property["\'][^>]+content=["\']([^"\']*)["\']',
        caseSensitive: false,
      ),
      RegExp(
        '<meta[^>]+content=["\']([^"\']*)["\'][^>]+(?:property|name)=["\']$property["\']',
        caseSensitive: false,
      ),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(html);
      if (match != null) return _decodeEntities(match.group(1)!);
    }
    return null;
  }

  var title = meta('og:title');
  if (title == null) {
    final match = RegExp(
      r'<title[^>]*>([^<]*)</title>',
      caseSensitive: false,
    ).firstMatch(html);
    if (match != null) title = _decodeEntities(match.group(1)!);
  }
  var image = meta('og:image');
  if (image != null && baseUrl != null) {
    image = Uri.tryParse(baseUrl)?.resolve(image).toString() ?? image;
  }
  return (
    title: _nonEmpty(title),
    imageUrl: _nonEmpty(image),
    description: _nonEmpty(meta('og:description')),
  );
}

String _decodeEntities(String raw) => raw
    .replaceAll('&amp;', '&')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .trim();

/// Website catalog.json mein daalne layak export snippet —
/// admin share/copy karke catalog update kar sakta hai.
String promoCatalogExportJson({
  FeaturedApp? featured,
  CatalogHeadline? headline,
}) {
  return const JsonEncoder.withIndent('  ').convert({
    if (featured != null) 'featured': featured.toCatalogJson(),
    if (headline != null) 'headline': headline.toCatalogJson(),
  });
}
