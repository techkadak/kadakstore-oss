import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/config/app_config.dart';
import 'package:kadakstore_oss/core/logic/app_catalog_logic.dart';
import 'package:kadakstore_oss/core/logic/catalog_logic.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/services/kadak_power_features.dart';

/// Phase 2: website app-catalog parse/merge/feed tests.
/// Fixture chhota hai; aakhri test asal bundled catalog par invariants
/// check karta hai (278 apps, real icon, resolved APK sach wala).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final fixture = jsonEncode({
    'generatedAt': '2026-12-21T16:00:00.000Z',
    'totalApps': 5,
    'latestPost': {
      'title': 'Latest reel',
      'apps': ['meetube', 'markor'],
    },
    'apps': [
      {
        'slug': 'meetube',
        'name': 'MeeTube',
        'category': 'Video',
        'tag': 'YouTube + Music ek app mein, ads ZERO',
        'description': 'Ads zero, background play free.',
        'limit': 'Official YouTube app nahi hai.',
        'guide': ['GitHub se APK download karo.', 'Install karo.'],
        'iconUrl': 'https://example.com/meetube.png',
        'emoji': '🎵',
        'dateAdded': '2026-12-21',
        'trending': true,
        'link': 'https://github.com/yashoncode/meetube/releases',
        'source': 'github',
        'repo': 'yashoncode/meetube',
        'packageName': null,
        'apkUrl':
            'https://github.com/yashoncode/meetube/releases/download/v3.8.3/MeeTube_3.8.3_arm64-v8a.apk',
        'apkFileName': 'MeeTube_3.8.3_arm64-v8a.apk',
        'apkSizeBytes': 38667764,
        'latestVersion': '3.8.3',
        'releaseTag': 'v3.8.3',
        'releaseDate': '2026-12-01T00:00:00Z',
        'changelog': 'Bug fixes',
        'sha256': 'a' * 64,
        'apkAssets': [
          {
            'name': 'MeeTube_3.8.3_arm64-v8a.apk',
            'url':
                'https://github.com/yashoncode/meetube/releases/download/v3.8.3/MeeTube_3.8.3_arm64-v8a.apk',
            'sizeBytes': 38667764,
            'sha256': 'a' * 64,
          },
        ],
        'resolveStatus': 'resolved',
      },
      {
        'slug': 'markor',
        'name': 'Markor',
        'category': 'Notes',
        'tag': 'Offline notes',
        'description': 'Markdown notes offline.',
        'limit': 'Sync nahi hai.',
        'guide': ['F-Droid se install karo.'],
        'iconUrl': 'https://example.com/markor.png',
        'emoji': '📝',
        'dateAdded': '2026-12-19',
        'trending': false,
        'link': 'https://f-droid.org/packages/net.gsantner.markor',
        'source': 'fdroid',
        'repo': null,
        'packageName': 'net.gsantner.markor',
        'apkUrl': 'https://f-droid.org/repo/net.gsantner.markor_164.apk',
        'apkFileName': 'net.gsantner.markor_164.apk',
        'apkSizeBytes': 11849016,
        'latestVersion': '2026.10.0',
        'releaseTag': null,
        'releaseDate': '2026-10-29T11:30:18Z',
        'changelog': null,
        'sha256': null,
        'apkAssets': [],
        'resolveStatus': 'resolved',
      },
      {
        'slug': 'pairdrop',
        'name': 'PairDrop',
        'category': 'File Sharing',
        'tag': 'Browser se file bhejo',
        'description': 'Web tool hai.',
        'limit': 'Internet chahiye.',
        'guide': ['pairdrop.net kholo.'],
        'iconUrl': null,
        'emoji': '📤',
        'dateAdded': '2026-12-20',
        'trending': false,
        'link': 'https://pairdrop.net/',
        'source': 'web',
        'repo': null,
        'packageName': null,
        'apkUrl': null,
        'apkSizeBytes': null,
        'latestVersion': null,
        'resolveStatus': 'not-applicable',
      },
      {
        'slug': 'ouisync',
        'name': 'Ouisync',
        'category': 'Sync',
        'tag': 'P2P sync',
        'description': 'Play Store par hai.',
        'limit': 'Play account chahiye.',
        'guide': ['Play Store se install karo.'],
        'iconUrl': 'https://example.com/ouisync.png',
        'emoji': '🔄',
        'dateAdded': '2026-12-18',
        'trending': false,
        'link':
            'https://play.google.com/store/apps/details?id=org.equalitie.ouisync',
        'source': 'play',
        'repo': null,
        'packageName': 'org.equalitie.ouisync',
        'apkUrl': null,
        'apkSizeBytes': null,
        'latestVersion': null,
        'resolveStatus': 'not-applicable',
      },
      {
        'slug': 'unresolved-gh',
        'name': 'NoApkApp',
        'category': 'Tools',
        'tag': 'Release mein APK nahi',
        'description': 'Sirf source hai.',
        'limit': 'APK nahi milta.',
        'guide': ['GitHub page dekho.'],
        'iconUrl': 'https://example.com/noapk.svg',
        'emoji': '🛠️',
        'dateAdded': '2026-12-17',
        'trending': false,
        'link': 'https://github.com/example/noapk/releases',
        'source': 'github',
        'repo': 'example/noapk',
        'packageName': null,
        'apkUrl': null,
        'apkSizeBytes': null,
        'latestVersion': '1.0.0',
        'releaseTag': 'v1.0.0',
        'releaseDate': '2026-11-01T00:00:00Z',
        'resolveStatus': 'unresolved',
        'resolveError': 'latest releases mein APK asset nahi',
      },
    ],
  });

  group('parseAppCatalog', () {
    final data = parseAppCatalog(fixture);

    test('saare apps, latest/trending slugs parse hote hain', () {
      expect(data.apps.length, 5);
      expect(data.latestPostSlugs, ['meetube', 'markor']);
      expect(data.trendingSlugs, ['meetube']);
      expect(data.generatedAt, isNotNull);
    });

    test('github resolved: asal APK/version/size/guide/icon', () {
      final app = data.apps.firstWhere((a) => a.id == 'meetube');
      expect(app.downloadAvailable, isTrue);
      expect(app.apkSizeBytes, 38667764);
      expect(app.latestVersion, '3.8.3');
      expect(app.category, 'video');
      expect(app.categoryLabel, 'Video');
      expect(app.guideSteps.length, 2);
      expect(app.limitText, contains('Official'));
      expect(app.iconUrl, 'https://example.com/meetube.png');
      expect(app.releases.single.assets.single.name, contains('arm64'));
      expect(app.fullName, 'yashoncode/meetube');
    });

    test('fdroid resolved: package + APK, repo khaali', () {
      final app = data.apps.firstWhere((a) => a.id == 'markor');
      expect(app.downloadAvailable, isTrue);
      expect(app.packageName, 'net.gsantner.markor');
      expect(app.fullName, '');
      expect(app.category, 'productivity');
      expect(app.officialUrl, contains('f-droid.org'));
    });

    test('web/play guide entry: nakli download nahi', () {
      final web = data.apps.firstWhere((a) => a.id == 'pairdrop');
      expect(web.downloadAvailable, isFalse);
      expect(web.apkDownloadUrl, isNull);
      expect(web.officialUrl, 'https://pairdrop.net/');
      expect(web.category, 'communication');

      final play = data.apps.firstWhere((a) => a.id == 'ouisync');
      expect(play.downloadAvailable, isFalse);
      expect(play.playStoreUrl, contains('play.google.com'));
      expect(play.packageName, 'org.equalitie.ouisync');
    });

    test(
      'unresolved github: version hai, download nahi, official link hai',
      () {
        final app = data.apps.firstWhere((a) => a.id == 'unresolved-gh');
        expect(app.downloadAvailable, isFalse);
        expect(app.latestVersion, '1.0.0');
        expect(app.officialUrl, contains('github.com/example/noapk'));
      },
    );

    test('galat JSON par crash nahi, khaali data', () {
      expect(parseAppCatalog('not json').isEmpty, isTrue);
      expect(parseAppCatalog('[]').isEmpty, isTrue);
      expect(parseAppCatalog('{}').isEmpty, isTrue);
    });
  });

  group('category mapping', () {
    test('har slug AppConfig categories mein hai', () {
      final slugs = AppConfig.defaultCategories
          .map((c) => c['slug'] as String)
          .toSet();
      for (final slug in catalogCategorySlugs.values) {
        expect(slugs, contains(slug), reason: slug);
      }
    });

    test('anjaan label utilities par girta hai', () {
      expect(catalogCategorySlug('Kuch Naya'), 'utilities');
      expect(catalogCategorySlug('AI Tools'), 'ai');
      expect(catalogCategorySlug('Browser'), 'internet');
    });
  });

  group('mergeLibraryApps', () {
    StoreApp snapshotApp() => const StoreApp(
      id: 'yashoncode-meetube',
      githubOwner: 'yashoncode',
      githubRepo: 'meetube',
      fullName: 'yashoncode/meetube',
      name: 'meetube',
      tagline: 'English tagline',
      description: 'Long README',
      category: 'music',
      developerName: 'yashoncode',
      developerUrl: 'https://github.com/yashoncode',
      developerAvatarUrl: 'https://avatars.githubusercontent.com/u/1',
      // Purana galat icon: developer avatar
      iconUrl: 'https://avatars.githubusercontent.com/u/1',
      screenshots: ['https://example.com/shot.png'],
      license: 'GPL-3.0',
      stars: 1234,
      forks: 56,
      repoUrl: 'https://github.com/yashoncode/meetube',
      discoveryBucket: 'daily',
    );

    test('catalog + snapshot ek entry: real icon/guide catalog se, '
        'stars/screenshots snapshot se', () {
      final catalog = parseAppCatalog(fixture).apps;
      final merged = mergeLibraryApps([
        catalog,
        [snapshotApp()],
      ]);
      expect(merged.apps.length, catalog.length);
      final app = merged.apps.firstWhere((a) => a.id == 'meetube');
      expect(app.iconUrl, 'https://example.com/meetube.png');
      expect(app.guideSteps, isNotEmpty);
      expect(app.tagline, contains('ads ZERO'));
      expect(app.stars, 1234);
      expect(app.screenshots, isNotEmpty);
      expect(app.license, 'GPL-3.0');
      expect(app.downloadAvailable, isTrue);
      // Purana favorite id slug par remap hoga
      expect(merged.idAliases['yashoncode-meetube'], 'meetube');
    });

    test('package se dedupe: fdroid catalog + snapshot wahi package', () {
      const snapshotMarkor = StoreApp(
        id: 'gsantner-markor',
        githubOwner: 'gsantner',
        githubRepo: 'markor',
        fullName: 'gsantner/markor',
        packageName: 'net.gsantner.markor',
        name: 'markor',
        tagline: '',
        description: '',
        category: 'productivity',
        developerName: 'gsantner',
        developerUrl: '',
        repoUrl: 'https://github.com/gsantner/markor',
        stars: 999,
      );
      final merged = mergeLibraryApps([
        parseAppCatalog(fixture).apps,
        [snapshotMarkor],
      ]);
      final markors = merged.apps.where(
        (a) => a.packageName == 'net.gsantner.markor',
      );
      expect(markors.length, 1);
      expect(markors.single.id, 'markor');
      expect(markors.single.stars, 999);
      expect(markors.single.fullName, 'gsantner/markor');
    });

    test('naya release APK bundle jeet-ta hai (detail refresh)', () {
      final base = parseAppCatalog(
        fixture,
      ).apps.firstWhere((a) => a.id == 'meetube');
      final fresh = base.copyWith(
        latestVersion: '3.9.0',
        releaseDate: DateTime(2026, 12, 20),
        apkDownloadUrl: 'https://example.com/meetube-3.9.0.apk',
        apkSizeBytes: 40000000,
        changelog: 'Naya version',
      );
      final merged = mergeStoreApps(base, fresh);
      expect(merged.latestVersion, '3.9.0');
      expect(merged.apkSizeBytes, 40000000);
      expect(merged.guideSteps, base.guideSteps);
      expect(merged.iconUrl, base.iconUrl);
    });
  });

  group('buildCatalogFeed', () {
    test(
      'spotlight latest post, daily naye pehle, popular sirf stars wale',
      () {
        final data = parseAppCatalog(fixture);
        final feed = buildCatalogFeed(
          data.apps,
          latestPostSlugs: data.latestPostSlugs,
          trendingSlugs: data.trendingSlugs,
        );
        expect(feed.spotlight.map((a) => a.id), ['meetube', 'markor']);
        expect(feed.dailyRadar.first.id, 'meetube');
        expect(feed.trending.first.id, 'meetube');
        // Kisi ke stars nahi hain -> popular khaali, nakli nahi
        expect(feed.popular, isEmpty);
        expect(feed.categories.length, AppConfig.defaultCategories.length);
      },
    );
  });

  group('search + freshness', () {
    test('Hinglish description/categoryLabel search mein milta hai', () {
      final apps = parseAppCatalog(fixture).apps;
      final meetube = apps.firstWhere((a) => a.id == 'meetube');
      expect(smartMatchScore(meetube, 'background play'), greaterThan(0));
      expect(smartMatchScore(meetube, 'video'), greaterThan(0));
    });

    test('dateAdded aaj ho toh crown (store mein naya)', () {
      final apps = parseAppCatalog(fixture).apps;
      final meetube = apps.firstWhere((a) => a.id == 'meetube');
      expect(isNewToday(meetube, now: DateTime(2026, 12, 21, 12)), isTrue);
    });

    test('category filter slug se asal apps milte hain', () {
      final apps = parseAppCatalog(fixture).apps;
      expect(apps.where((a) => a.category == 'video').length, 1);
      expect(apps.where((a) => a.category == 'communication').length, 2);
      final counts = categoryCounts(apps);
      expect(counts.values.fold<int>(0, (s, c) => s + c), apps.length);
    });
  });

  group('bundled asal catalog', () {
    test('assets/app-catalog.json invariants', () async {
      final raw = await rootBundle.loadString('assets/app-catalog.json');
      final data = parseAppCatalog(raw);
      // Website catalog ke saare apps (2026-12-21 par 278)
      expect(data.apps.length, greaterThanOrEqualTo(278));
      final ids = data.apps.map((a) => a.id).toSet();
      expect(ids.length, data.apps.length, reason: 'duplicate slug');

      final slugs = AppConfig.defaultCategories
          .map((c) => c['slug'] as String)
          .toSet();
      for (final app in data.apps) {
        expect(slugs, contains(app.category), reason: app.id);
        expect(app.guideSteps, isNotEmpty, reason: app.id);
        expect(app.limitText, isNotNull, reason: app.id);
        if (app.downloadAvailable) {
          expect(app.apkDownloadUrl, startsWith('https://'), reason: app.id);
          expect(app.latestVersion, isNotNull, reason: app.id);
        }
        // Developer avatar icon kabhi nahi
        if (app.iconUrl != null && app.developerAvatarUrl != null) {
          expect(app.iconUrl, isNot(app.developerAvatarUrl), reason: app.id);
        }
      }
      final withIcon = data.apps.where((a) => a.iconUrl != null).length;
      expect(withIcon, greaterThanOrEqualTo(270));
      final downloadable = data.apps.where((a) => a.downloadAvailable).length;
      expect(
        downloadable,
        greaterThan(100),
        reason: 'github+fdroid resolve se asal APK milne chahiye',
      );
      expect(data.latestPostSlugs, isNotEmpty);
    });
  });
}
