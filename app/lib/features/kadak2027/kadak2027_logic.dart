import '../../core/models/models.dart';
import '../assistant/assistant_catalog_logic.dart';

/// KadakStore 2027 top-5 features ka pure logic (Rohit ka order
/// 2026-12-30): Hinglish AI search, App of the Day + Roz ke 5,
/// Share Card + Collections, Safety label + Phone-Fit badge,
/// Wishlist + Update Manager (wishlist/update ka data pehle se
/// catalogProvider mein hai — favoriteIds / appsWithUpdates).
///
/// Sach ke niyam: koi fake score/count nahi. Safety label sirf
/// asal catalog data par hai (source, licence, permissions jo
/// catalog mein hain). Tracker ka pakka free source catalog mein
/// nahi hai, isliye tracking par jhootha daava nahi hota — jo
/// catalog description mein likha hai wahi "catalog mein likha
/// hai" bol kar dikhta hai.

// ---------------------------------------------------------------------------
// 1. Hinglish AI Search
// ---------------------------------------------------------------------------

/// Search screen ke upar dikhne wale Hinglish sujhav chips.
const hinglishSearchChips = <String>[
  'camera wala app',
  'video downloader',
  'gaana sunne wala',
  'photo editor',
  'notes wala app',
  'file manager',
  'wallpaper app',
  'pdf reader',
  'password wala',
  'mausam app',
];

/// Hinglish sawal ko catalog search mein badlo. Assistant wali
/// catalog power (synonyms + scoring) hi use hoti hai taaki chat
/// aur search ek jaise jawab dein. Local Qwen chat mein hai;
/// search mein tags/synonyms wala tez rasta hai taaki type karte
/// hi result aaye, model load ka wait na ho.
List<StoreApp> hinglishSearch(
  List<StoreApp> apps,
  String query, {
  int limit = 30,
}) {
  final q = query.trim();
  if (q.isEmpty) return const [];
  return searchCatalog(apps, q, limit: limit).map((m) => m.app).toList();
}

// ---------------------------------------------------------------------------
// 2. App of the Day + Roz ke 5 Apps
// ---------------------------------------------------------------------------

int _daySeed(DateTime day) =>
    day.year * 372 + day.month * 31 + day.day;

/// Roz ka pack: date-seed se deterministic chunaav, taaki ek din
/// sab users ko wahi App of the Day dikhe aur agle din badal
/// jaye. Sirf download ho sakne wale, icon wale asal apps.
/// Pehla = App of the Day, baaki Roz ke 5 mein aate hain
/// (kul 6 alag apps, dohraav nahi).
List<StoreApp> dailyPack(List<StoreApp> apps, {DateTime? now}) {
  final day = now ?? DateTime.now();
  final pool =
      apps
          .where(
            (a) =>
                (a.downloadAvailable ||
                    (a.apkDownloadUrl?.isNotEmpty ?? false)) &&
                (a.iconUrl?.isNotEmpty ?? false),
          )
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
  if (pool.isEmpty) return const [];
  final seed = _daySeed(day);
  final out = <StoreApp>[];
  final used = <String>{};
  // Alag-alag kadam (step) se ghumao taaki roz ka pack pichle
  // din se bilkul alag lage, phir bhi wahi din wahi pack.
  var index = seed % pool.length;
  var guard = 0;
  while (out.length < 6 && guard < pool.length * 2) {
    final app = pool[index % pool.length];
    if (used.add(app.id)) out.add(app);
    index += 37 + (seed % 13);
    guard++;
  }
  return out;
}

StoreApp? appOfTheDay(List<StoreApp> apps, {DateTime? now}) {
  final pack = dailyPack(apps, now: now);
  return pack.isEmpty ? null : pack.first;
}

/// Roz ke 5 = daily pack ke baaki paanch.
List<StoreApp> rozKe5Apps(List<StoreApp> apps, {DateTime? now}) {
  final pack = dailyPack(apps, now: now);
  return pack.length <= 1 ? const [] : pack.skip(1).take(5).toList();
}

// ---------------------------------------------------------------------------
// 3. Collections (Pack) + Share Card
// ---------------------------------------------------------------------------

class KadakCollection {
  final String id;
  final String title;
  final String subtitle;
  final List<StoreApp> apps;
  const KadakCollection({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.apps,
  });
}

bool _hasAny(StoreApp a, List<String> words) {
  final t =
      '${a.name} ${a.category} ${a.categoryLabel ?? ''} '
              '${a.topics.join(' ')} ${a.tagline}'
          .toLowerCase();
  return words.any(t.contains);
}

List<StoreApp> _packApps(
  List<StoreApp> apps,
  bool Function(StoreApp) test, {
  int limit = 10,
}) {
  final out = apps.where(test).toList()
    ..sort((a, b) => b.stars.compareTo(a.stars));
  return out.take(limit).toList();
}

/// Catalog data se bane asal packs. Jo pack khaali ho woh dikhta
/// hi nahi — jhoothi list nahi banti.
List<KadakCollection> kadakCollections(List<StoreApp> apps) {
  final packs = <KadakCollection>[
    KadakCollection(
      id: 'student',
      title: 'Student Pack',
      subtitle: 'Padhai, notes aur PDF ke kaam ke apps',
      apps: _packApps(
        apps,
        (a) => _hasAny(a, [
          'notes',
          'note',
          'pdf',
          'education',
          'study',
          'book',
          'reading',
          'calculator',
          'dictionary',
        ]),
      ),
    ),
    KadakCollection(
      id: 'creator',
      title: 'Creator Pack',
      subtitle: 'Video, photo aur reel banane wale apps',
      apps: _packApps(
        apps,
        (a) => _hasAny(a, [
          'video editor',
          'photo editor',
          'editor',
          'camera',
          'recorder',
          'music',
          'audio',
        ]),
      ),
    ),
    KadakCollection(
      id: 'privacy',
      title: 'Privacy Pack',
      subtitle: 'Password, VPN aur suraksha wale apps',
      apps: _packApps(
        apps,
        (a) => _hasAny(a, [
          'privacy',
          'password',
          'vpn',
          'security',
          'encryption',
          'vault',
          'authenticator',
        ]),
      ),
    ),
    KadakCollection(
      id: 'chhote',
      title: 'Chhote Apps Pack',
      subtitle: '15 MB se chhote, jagah kam gherne wale',
      apps: _packApps(
        apps,
        (a) => a.apkSizeBytes > 0 && a.apkSizeBytes <= 15 * 1024 * 1024,
      ),
    ),
    KadakCollection(
      id: 'purana-phone',
      title: 'Purane Phone Ke Liye',
      subtitle: 'Halke apps jo purane Android par bhi chalein',
      apps: _packApps(
        apps,
        (a) =>
            (a.minSdk == null || a.minSdk! <= 26) &&
            a.apkSizeBytes > 0 &&
            a.apkSizeBytes <= 25 * 1024 * 1024,
      ),
    ),
  ];
  return packs.where((p) => p.apps.length >= 3).toList();
}

/// Share card ke saath jaane wala text — website link hamesha
/// saath, taaki share se website traffic aaye.
String shareCardText(String title, List<StoreApp> apps) {
  final lines = <String>[
    '🔥 $title — KadakStore se meri pasand',
    '',
    for (var i = 0; i < apps.length && i < 5; i++)
      '${i + 1}. ${apps[i].name} — ${apps[i].tagline}',
    '',
    'Saare apps free aur open-source hain 👇',
    '🌐 https://techkadak.co.in/',
  ];
  return lines.join('\n');
}

// ---------------------------------------------------------------------------
// 4. Safety label + Phone-Fit badge
// ---------------------------------------------------------------------------

enum SafetyLevel { bharosa, dhyaanDo, jaankariKam }

class SafetyInfo {
  final SafetyLevel level;

  /// Badge par dikhne wala chhota Hinglish label.
  final String label;

  /// Kyun ye label mila — asal data wali wajahen.
  final List<String> reasons;
  const SafetyInfo(this.level, this.label, this.reasons);
}

const _sensitivePermissions = [
  'READ_CONTACTS',
  'READ_SMS',
  'SEND_SMS',
  'RECORD_AUDIO',
  'ACCESS_FINE_LOCATION',
  'READ_CALL_LOG',
  'CAMERA',
];

/// Safety label sirf asal catalog data par: source (F-Droid /
/// GitHub), licence, aur catalog mein di gayi permissions.
/// Tracker/ads ka pakka data catalog mein nahi hai, isliye woh
/// daava nahi hota; description mein "no ads / tracking nahi"
/// likha ho toh wohi baat "catalog mein likha hai" bol kar
/// wajah mein aati hai.
SafetyInfo safetyInfo(StoreApp app) {
  final reasons = <String>[];
  var points = 0;

  final source = (app.sourceType ?? '').toLowerCase();
  if (source == 'fdroid') {
    points += 2;
    reasons.add('F-Droid se aaya hai — wahan jaanch hoti hai');
  } else if (source == 'github' || app.repoUrl.isNotEmpty) {
    points += 2;
    reasons.add('Source code GitHub par khula hai');
  } else {
    reasons.add('Source catalog mein saaf nahi diya');
  }

  if ((app.license ?? '').trim().isNotEmpty) {
    points += 1;
    reasons.add('Licence: ${app.license}');
  } else {
    reasons.add('Licence catalog mein nahi diya');
  }

  final sensitive = app.permissions
      .where((p) => _sensitivePermissions.any(p.toUpperCase().contains))
      .toList();
  if (app.permissions.isEmpty) {
    reasons.add('Permissions ki list catalog mein nahi hai');
  } else if (sensitive.isEmpty) {
    points += 1;
    reasons.add('Koi khaas sensitive permission nahi maangta');
  } else {
    points -= 1;
    reasons.add(
      'Sensitive permission maangta hai: '
      '${sensitive.map((p) => p.split('.').last).join(', ')}',
    );
  }

  final text = '${app.description} ${app.limitText ?? ''}'.toLowerCase();
  if (text.contains('no ads') ||
      text.contains('ads nahi') ||
      text.contains('bina ads') ||
      text.contains('no tracking') ||
      text.contains('tracking nahi')) {
    reasons.add('Catalog mein likha hai: ads/tracking nahi');
  }

  if (points >= 3) {
    return SafetyInfo(SafetyLevel.bharosa, '🛡️ Bharosa wala', reasons);
  }
  if (sensitive.isNotEmpty || points <= 0) {
    return SafetyInfo(SafetyLevel.dhyaanDo, '⚠️ Dhyaan do', reasons);
  }
  return SafetyInfo(SafetyLevel.jaankariKam, 'ℹ️ Jaankari kam', reasons);
}

class PhoneFitInfo {
  final bool fits;
  final String label;
  final List<String> reasons;
  const PhoneFitInfo(this.fits, this.label, this.reasons);
}

/// Phone-Fit: Android version (minSdk vs phone ka SDK) aur size
/// vs khaali jagah. RAM ka pakka data catalog mein nahi hai,
/// isliye RAM par daava nahi hota.
PhoneFitInfo phoneFitInfo(
  StoreApp app, {
  required int deviceSdk,
  int? freeBytes,
}) {
  final reasons = <String>[];
  var fits = true;

  if (app.minSdk != null) {
    if (app.minSdk! <= deviceSdk) {
      reasons.add('Android version chalega (SDK ${app.minSdk} chahiye)');
    } else {
      fits = false;
      reasons.add(
        'Naya Android chahiye (SDK ${app.minSdk}), '
        'tere phone mein SDK $deviceSdk hai',
      );
    }
  } else {
    reasons.add('Android version ki jaankari catalog mein nahi');
  }

  if (app.apkSizeBytes > 0) {
    final mb = app.apkSizeBytes / (1024 * 1024);
    reasons.add('Size ${mb.toStringAsFixed(mb >= 100 ? 0 : 1)} MB hai');
    if (freeBytes != null && freeBytes > 0) {
      if (app.apkSizeBytes * 2 > freeBytes) {
        fits = false;
        reasons.add('Phone mein jagah kam pad sakti hai');
      } else {
        reasons.add('Phone mein jagah hai');
      }
    }
  } else {
    reasons.add('Size catalog mein nahi diya');
  }

  return PhoneFitInfo(
    fits,
    fits ? '✅ Tere phone par chalega' : '❌ Phone par dikkat ho sakti hai',
    reasons,
  );
}

// ---------------------------------------------------------------------------
// 5. Wishlist + Update Manager (data pehle se catalogProvider mein)
// ---------------------------------------------------------------------------

/// Wishlist = favoriteIds wale apps, catalog order mein.
List<StoreApp> wishlistApps(List<StoreApp> apps, Set<String> favoriteIds) =>
    apps.where((a) => favoriteIds.contains(a.id)).toList();

/// Wishlist wale apps jinka naya version catalog mein aa gaya —
/// "khabar" wala hissa. Installed apps ke update
/// catalogProvider.appsWithUpdates se aate hain.
List<StoreApp> wishlistWithUpdates(
  List<StoreApp> apps,
  Set<String> favoriteIds,
  Map<String, String> installedVersions,
) {
  return wishlistApps(apps, favoriteIds).where((a) {
    final pkg = a.packageName;
    if (pkg == null || a.latestVersion == null) return false;
    final installed = installedVersions[pkg];
    return installed != null && installed != a.latestVersion;
  }).toList();
}
