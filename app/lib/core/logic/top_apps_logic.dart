// "Today's Top Apps" Award Arena ranking (v3.10.0) — poori tarah
// automatic, roz khud update, manually kuch nahi karna.
//
// Ranking SIRF asal signals se banti hai jo code mein maujood hain:
// GitHub stars/forks, featured/dev-pick/hidden-gem flags, catalog
// trending + daily-radar list mein position, app kab add/release
// hua (dateAdded/releaseDate), aur user ke apne bookmarks/installs.
// Download counts code mein hain hi nahi, isliye kabhi dikhaye bhi
// nahi jaate — jo metric label lagta hai woh asal hota hai.
//
// Date-seed rotation: har window ka ek deterministic seed hai
// (Today = aaj ki tareekh, Week = is hafte ka Monday, Month =
// saal-mahina, All-Time = fixed). Score mein seed se bana chhota
// jitter judta hai, isliye barabar ke contenders har din/hafte
// khud rotate ho jaate hain — par asal bade signals (stars,
// trending) hamesha jitter se bhaari rehte hain, ranking kabhi
// nakli random nahi banti. Same date = same ranking (deterministic).
import 'dart:math' as math;

import '../models/models.dart';
import 'catalog_logic.dart';

enum TopAppsWindow {
  today('Today'),
  week('Week'),
  month('Month'),
  allTime('All-Time');

  final String label;
  const TopAppsWindow(this.label);
}

class RankedTopApp {
  final StoreApp app;
  final int rank; // 1-based
  final double score;

  /// Asal metric ka sach label (stars / featured / aaj add hua...).
  /// Fake download count kabhi nahi.
  final String metricLabel;

  const RankedTopApp({
    required this.app,
    required this.rank,
    required this.score,
    required this.metricLabel,
  });
}

/// Window ka deterministic seed — date badli toh seed badla,
/// ranking khud rotate/update ho gayi.
String topAppsSeedFor(TopAppsWindow window, DateTime now) {
  final d = DateTime(now.year, now.month, now.day);
  String ymd(DateTime x) =>
      '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
  return switch (window) {
    TopAppsWindow.today => 'day:${ymd(d)}',
    // Hafte ka Monday — poora hafta ek hi weekly snapshot.
    TopAppsWindow.week =>
      'week:${ymd(d.subtract(Duration(days: d.weekday - 1)))}',
    TopAppsWindow.month =>
      'month:${d.year}-${d.month.toString().padLeft(2, '0')}',
    TopAppsWindow.allTime => 'all-time',
  };
}

/// FNV-1a hash -> 0..1 deterministic jitter (seed + app id se).
double _seededJitter(String seed, String appId) {
  var hash = 0x811c9dc5;
  final input = '$seed|$appId';
  for (var i = 0; i < input.length; i++) {
    hash ^= input.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash / 0xffffffff;
}

double _log10(num x) => math.log(x) / math.ln10;

String _formatStars(int stars) {
  if (stars >= 100000) return '${(stars / 1000).toStringAsFixed(0)}k';
  if (stars >= 1000) return '${(stars / 1000).toStringAsFixed(1)}k';
  return '$stars';
}

/// App ke liye sach metric label — jo signal asal mein hai wahi.
String topAppMetricLabel(StoreApp app, {DateTime? now}) {
  if (app.stars > 0) return '★ ${_formatStars(app.stars)} GitHub stars';
  if (isNewToday(app, now: now)) return 'Aaj add hua';
  if (app.isFeatured) return 'Featured pick';
  if (app.isDevPick) return 'Dev pick';
  if (app.isHiddenGem) return 'Hidden gem';
  return app.categoryLabel ?? app.category;
}

/// Website catalog ka `trendingDate` aaj ki tareekh hai kya.
/// `yyyy-MM-dd` aur poora ISO datetime dono chalte hain; tareekh
/// local din se milti hai. Galat/khaali tareekh = aaj ki nahi
/// (crown nahi lagega, purani ranking chalegi).
bool isTrendingDateToday(String? trendingDate, DateTime now) {
  final raw = trendingDate?.trim();
  if (raw == null || raw.isEmpty) return false;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return false;
  final local = parsed.toLocal();
  return local.year == now.year &&
      local.month == now.month &&
      local.day == now.day;
}

/// Automatic ranking. [trendingIds]/[dailyRadarIds] catalog feed ki
/// asal list order hai (position = signal), [favoriteIds] user ke
/// bookmarks, [installedIds] phone par installed apps.
///
/// v3.15.0 daily trending crown: Today window mein website catalog
/// ka [trendingTop3Slugs] (rank order) maujood ho aur [trendingDate]
/// aaj ki ho toh podium (#1/#2/#3) wahi apps usi order mein hote
/// hain, label sach wala "Aaj ka trending #N". Baaki ranks (#4+)
/// aur baaki windows purani asal-signal ranking par hi rehte hain.
/// Top-3 ke teeno apps library mein na milein ya tareekh purani ho
/// toh poora purana behaviour — aadha crown kabhi nahi.
List<RankedTopApp> rankTopApps({
  required Iterable<StoreApp> apps,
  required TopAppsWindow window,
  DateTime? now,
  List<String> trendingIds = const [],
  List<String> dailyRadarIds = const [],
  Set<String> favoriteIds = const {},
  Set<String> installedIds = const {},
  List<String> trendingTop3Slugs = const [],
  String? trendingDate,
  int limit = 10,
}) {
  final at = now ?? DateTime.now();
  final seed = topAppsSeedFor(window, at);
  // Rotation ki taakat: Today sabse zyada ghumta hai, All-Time bilkul
  // stable (wahan asal kul signals hi bolte hain).
  final jitterWeight = switch (window) {
    TopAppsWindow.today => 14.0,
    TopAppsWindow.week => 8.0,
    TopAppsWindow.month => 4.0,
    TopAppsWindow.allTime => 0.0,
  };

  double positionBonus(List<String> ids, String id, double max) {
    final idx = ids.indexOf(id);
    if (idx < 0 || ids.isEmpty) return 0;
    return max * (1 - idx / ids.length);
  }

  double freshnessBonus(StoreApp app) {
    final fresh = appFreshnessDate(app);
    if (fresh == null) return 0;
    final ageDays = at.difference(fresh.toLocal()).inHours / 24.0;
    if (ageDays < -1) return 0; // future-dated: koi bonus nahi
    final age = ageDays < 0 ? 0.0 : ageDays;
    return switch (window) {
      TopAppsWindow.today =>
        isNewToday(app, now: at) ? 26.0 : (age <= 2 ? 8.0 : 0.0),
      TopAppsWindow.week => age <= 7 ? 20.0 * (1 - age / 7) : 0.0,
      TopAppsWindow.month => age <= 30 ? 14.0 * (1 - age / 30) : 0.0,
      TopAppsWindow.allTime => age <= 365 ? 6.0 * (1 - age / 365) : 0.0,
    };
  }

  final deduped = dedupeCatalogApps([apps]);
  final scored = <({StoreApp app, double score})>[];
  for (final app in deduped) {
    var score = 0.0;
    score += _log10(1 + app.stars) * 30;
    score += _log10(1 + app.forks) * 8;
    if (app.isFeatured) score += 18;
    if (app.isDevPick) score += 14;
    if (app.isHiddenGem) score += 8;
    score += positionBonus(trendingIds, app.id, 22);
    score += positionBonus(dailyRadarIds, app.id, 10);
    if (favoriteIds.contains(app.id)) score += 12;
    if (installedIds.contains(app.id)) score += 6;
    score += freshnessBonus(app);
    score += _seededJitter(seed, app.id) * jitterWeight;
    scored.add((app: app, score: score));
  }
  scored.sort((a, b) {
    final c = b.score.compareTo(a.score);
    if (c != 0) return c;
    final s = b.app.stars.compareTo(a.app.stars);
    return s != 0
        ? s
        : a.app.name.toLowerCase().compareTo(b.app.name.toLowerCase());
  });
  final ranked = [
    for (var i = 0; i < scored.length; i++)
      RankedTopApp(
        app: scored[i].app,
        rank: i + 1,
        score: scored[i].score,
        metricLabel: topAppMetricLabel(scored[i].app, now: at),
      ),
  ];

  // Daily trending crown (sirf Today): website ka aaj ka top-3 hi
  // podium hai. Teeno apps library mein milne chahiye, warna purani
  // ranking hi sahi hai.
  if (window == TopAppsWindow.today &&
      trendingTop3Slugs.isNotEmpty &&
      isTrendingDateToday(trendingDate, at)) {
    final byId = {for (final a in deduped) a.id: a};
    final seen = <String>{};
    final podiumApps = <StoreApp>[];
    for (final slug in trendingTop3Slugs) {
      final app = byId[slug];
      if (app != null && seen.add(slug)) podiumApps.add(app);
      if (podiumApps.length == 3) break;
    }
    if (podiumApps.length == 3) {
      final podiumIds = podiumApps.map((a) => a.id).toSet();
      final scoreById = {for (final r in ranked) r.app.id: r.score};
      return [
        for (var i = 0; i < podiumApps.length && i < limit; i++)
          RankedTopApp(
            app: podiumApps[i],
            rank: i + 1,
            score: scoreById[podiumApps[i].id] ?? 0,
            metricLabel: 'Aaj ka trending #${i + 1}',
          ),
        ...[
              for (final r in ranked)
                if (!podiumIds.contains(r.app.id)) r,
            ]
            .take(limit > 3 ? limit - 3 : 0)
            .indexed
            .map(
              (e) => RankedTopApp(
                app: e.$2.app,
                rank: e.$1 + 4,
                score: e.$2.score,
                metricLabel: e.$2.metricLabel,
              ),
            ),
      ];
    }
  }
  return ranked.take(limit).toList();
}

/// App Details badge ke liye: app aaj ke top-3 mein hai toh rank,
/// warna null. Wahi automatic ranking jo home arena dikhata hai.
int? todaysWinnerRank(
  String appId, {
  required Iterable<StoreApp> apps,
  DateTime? now,
  List<String> trendingIds = const [],
  List<String> dailyRadarIds = const [],
  Set<String> favoriteIds = const {},
  // CODEX QA v3.10.0: arena installed signal (+6) bhi ginata hai;
  // badge wali ranking mein ye na ho toh home podium aur details
  // badge alag-alag rank dikha sakte the. Dono ek hi signals par.
  Set<String> installedIds = const {},
  // v3.15.0: daily trending crown bhi dono jagah ek jaisa —
  // website ka aaj ka top-3 podium par ho toh badge bhi wahi rank.
  List<String> trendingTop3Slugs = const [],
  String? trendingDate,
}) {
  final ranked = rankTopApps(
    apps: apps,
    window: TopAppsWindow.today,
    now: now,
    trendingIds: trendingIds,
    dailyRadarIds: dailyRadarIds,
    favoriteIds: favoriteIds,
    installedIds: installedIds,
    trendingTop3Slugs: trendingTop3Slugs,
    trendingDate: trendingDate,
    limit: 3,
  );
  for (final r in ranked) {
    if (r.app.id == appId) return r.rank;
  }
  return null;
}
