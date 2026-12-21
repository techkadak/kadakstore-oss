import '../models/models.dart';

/// Pure catalog logic for the v2.6 Home + Library redesign (Phase B):
/// crown ("new today") detection, duplicate-safe catalog merges, library
/// sorting, category counts and home-section derivations. Everything here
/// works on real catalog data only — no placeholder listings.

/// Phase 8 scroll performance: list mein har id ki pehli position.
/// Hero tag duplicate id par doosri baar nahi lag sakta; pehle ye
/// jaanch har card ke liye `list.take(index).any(...)` thi — poori
/// list par O(n^2). Ab ek baar O(n) mein set banta hai.
Set<int> firstOccurrenceIndexes(List<StoreApp> apps) {
  final seen = <String>{};
  final out = <int>{};
  for (var i = 0; i < apps.length; i++) {
    if (seen.add(apps[i].id)) out.add(i);
  }
  return out;
}

/// The date an app counts as "added" for crown purposes.
///
/// The catalog has no `createdAt`/`publishedAt` on [StoreApp] itself; the
/// daily sync adds apps whose newest GitHub release just landed, so the
/// freshest of [StoreApp.releaseDate] and the releases' `publishedAt`
/// timestamps is the honest signal. `repoUpdatedAt` is deliberately NOT
/// used — any push to an old repo would wrongly crown it.
DateTime? appFreshnessDate(StoreApp app) {
  // Catalog mein dateAdded hi "store mein kab aaya" ka asal signal hai.
  DateTime? freshest = app.dateAdded ?? app.releaseDate;
  if (app.dateAdded != null &&
      app.releaseDate != null &&
      app.releaseDate!.isAfter(freshest!)) {
    freshest = app.releaseDate;
  }
  for (final release in app.releases) {
    final published = release.publishedAt;
    if (published != null &&
        (freshest == null || published.isAfter(freshest))) {
      freshest = published;
    }
  }
  return freshest;
}

/// True when [app] was added/released today (local calendar day).
/// Future-dated entries (clock skew / pre-releases) are not crowned.
bool isNewToday(StoreApp app, {DateTime? now}) {
  final fresh = appFreshnessDate(app);
  if (fresh == null) return false;
  final today = now ?? DateTime.now();
  final local = fresh.toLocal();
  return local.year == today.year &&
      local.month == today.month &&
      local.day == today.day;
}

/// Apps added today, freshest first.
List<StoreApp> todaysNewApps(Iterable<StoreApp> apps, {DateTime? now}) {
  final list = apps.where((a) => isNewToday(a, now: now)).toList()
    ..sort((a, b) => appFreshnessDate(b)!.compareTo(appFreshnessDate(a)!));
  return list;
}

/// Identity key for duplicate prevention. The same repo can arrive with
/// different ids (backend vs direct-GitHub vs seed), so the normalized
/// `owner/repo` full name wins when present; id is the fallback.
String catalogIdentityKey(StoreApp app) {
  final full = app.fullName.trim().toLowerCase();
  if (full.isNotEmpty) return 'repo:$full';
  return 'id:${app.id.trim().toLowerCase()}';
}

/// Merges catalog lists into one duplicate-free list. Later entries win
/// (fresher source data), matching the previous merge behaviour, but
/// duplicates are now caught across differing ids via [catalogIdentityKey].
List<StoreApp> dedupeCatalogApps(Iterable<Iterable<StoreApp>> lists) {
  final byKey = <String, StoreApp>{};
  for (final list in lists) {
    for (final app in list) {
      byKey[catalogIdentityKey(app)] = app;
    }
  }
  return byKey.values.toList();
}

/// Permanent Library sort orders.
enum CatalogSort { popularity, newest, recentlyUpdated, rating, nameAZ }

/// Returns a sorted copy of [apps]; ties break by name so ordering is
/// stable and predictable in tests and UI alike.
List<StoreApp> sortCatalogApps(List<StoreApp> apps, CatalogSort sort) {
  final list = [...apps];
  int byName(StoreApp a, StoreApp b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());
  switch (sort) {
    case CatalogSort.popularity:
      list.sort((a, b) {
        final c = b.stars.compareTo(a.stars);
        if (c != 0) return c;
        // Stars barabar (catalog apps) toh naye pehle, phir naam.
        final d = (b.dateAdded ?? DateTime(1970)).compareTo(
          a.dateAdded ?? DateTime(1970),
        );
        return d != 0 ? d : byName(a, b);
      });
    case CatalogSort.newest:
      list.sort((a, b) {
        final c = (appFreshnessDate(b) ?? DateTime(1970)).compareTo(
          appFreshnessDate(a) ?? DateTime(1970),
        );
        return c != 0 ? c : byName(a, b);
      });
    case CatalogSort.recentlyUpdated:
      list.sort((a, b) {
        final c = (b.repoUpdatedAt ?? DateTime(1970)).compareTo(
          a.repoUpdatedAt ?? DateTime(1970),
        );
        return c != 0 ? c : byName(a, b);
      });
    case CatalogSort.rating:
      list.sort((a, b) {
        final c = b.avgRating.compareTo(a.avgRating);
        if (c != 0) return c;
        final r = b.reviewCount.compareTo(a.reviewCount);
        return r != 0 ? r : byName(a, b);
      });
    case CatalogSort.nameAZ:
      list.sort(byName);
  }
  return list;
}

/// Real per-category app counts from the catalog, keyed by category slug.
Map<String, int> categoryCounts(Iterable<StoreApp> apps) {
  final counts = <String, int>{};
  for (final app in apps) {
    counts[app.category] = (counts[app.category] ?? 0) + 1;
  }
  return counts;
}

/// "Recommended" rail: dev picks first, then hidden gems, de-duplicated.
/// Empty when the catalog carries neither flag (section hides).
List<StoreApp> recommendedApps(DiscoverFeed feed, {int limit = 15}) {
  final merged = dedupeCatalogApps([feed.devPicks, feed.hiddenGems]);
  return merged.take(limit).toList();
}

/// "Open Source Collection" rail: apps with a declared license, most
/// starred first. Empty when no app declares a license (section hides).
List<StoreApp> openSourceCollection(Iterable<StoreApp> apps, {int limit = 15}) {
  final licensed =
      apps.where((a) => (a.license ?? '').trim().isNotEmpty).toList()
        ..sort((a, b) => b.stars.compareTo(a.stars));
  return licensed.take(limit).toList();
}

/// "Permanent Library" rail: the whole known catalog, A–Z, capped for the
/// horizontal rail (full library lives in Search / All Apps).
List<StoreApp> permanentLibraryRail(Iterable<StoreApp> apps, {int limit = 15}) {
  return sortCatalogApps(
    apps.toList(),
    CatalogSort.nameAZ,
  ).take(limit).toList();
}

/// Editor's Picks ka asal source. Spotlight rail ka fallback (sabse
/// zyada starred) Editor's Pick NAHI hai — woh sirf tab dikhega jab
/// asal mein Tech Kadak ke latest post ke apps, dev-pick flag wale
/// apps, ya featured flag wale apps hon. Warna section chhupa rahega.
enum EditorsPicksSource { latestPost, devPicks, featured, none }

({List<StoreApp> apps, EditorsPicksSource source}) editorsPicks(
  DiscoverFeed feed, {
  List<String> latestPostSlugs = const [],
}) {
  final latestIds = latestPostSlugs.toSet();
  final latest = feed.spotlight.where((a) => latestIds.contains(a.id)).toList();
  if (latest.isNotEmpty) {
    return (apps: latest, source: EditorsPicksSource.latestPost);
  }
  if (feed.devPicks.isNotEmpty) {
    return (apps: feed.devPicks, source: EditorsPicksSource.devPicks);
  }
  final featured = feed.spotlight.where((a) => a.isFeatured).toList();
  if (featured.isNotEmpty) {
    return (apps: featured, source: EditorsPicksSource.featured);
  }
  return (apps: const [], source: EditorsPicksSource.none);
}

/// Home headline ticker ka text — sirf asal ginti/daave. Jo number
/// asal catalog se confirm nahi, woh headline mein aata hi nahi.
List<String> homeHeadlines({
  required int totalApps,
  required int newTodayCount,
  required int updatesCount,
}) {
  return [
    if (totalApps > 0) 'Library mein $totalApps apps',
    if (newTodayCount > 0)
      'Aaj $newTodayCount ${newTodayCount == 1 ? 'naya app' : 'naye apps'} aaye',
    if (updatesCount > 0)
      '$updatesCount app ${updatesCount == 1 ? 'update' : 'updates'} uplabdh',
    'Open Source apps, bina paise',
    'Kadak Store by Tech Kadak',
  ];
}
