import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/features/kadak2027/kadak2027_logic.dart';

StoreApp app(
  String name, {
  String tagline = '',
  String desc = '',
  String category = 'tools',
  String? label,
  int stars = 0,
  int size = 10 * 1024 * 1024,
  String? sourceType,
  String? license,
  List<String> permissions = const [],
  int? minSdk,
  String? packageName,
  String? latestVersion,
}) {
  return StoreApp(
    id: name.toLowerCase().replaceAll(' ', '-'),
    githubOwner: 'o',
    githubRepo: name,
    fullName: 'o/$name',
    packageName: packageName,
    name: name,
    tagline: tagline,
    description: desc,
    category: category,
    developerName: 'dev',
    developerUrl: '',
    iconUrl: 'https://example.com/icon.png',
    license: license,
    repoUrl: 'https://github.com/o/$name',
    apkDownloadUrl: 'https://example.com/app.apk',
    apkSizeBytes: size,
    downloadAvailable: true,
    categoryLabel: label,
    stars: stars,
    sourceType: sourceType,
    permissions: permissions,
    minSdk: minSdk,
    latestVersion: latestVersion,
  );
}

void main() {
  final catalog = [
    app(
      'Open Camera',
      tagline: 'Camera app, manual controls',
      category: 'photography',
      label: 'Camera',
      stars: 3000,
    ),
    app(
      'Seal',
      tagline: 'YouTube video downloader',
      category: 'video',
      label: 'Video',
      stars: 5000,
    ),
    app(
      'Retro Music',
      tagline: 'Music player, offline gaane',
      category: 'music',
      label: 'Music',
    ),
    for (var i = 0; i < 12; i++)
      app('Tool App $i', tagline: 'Chhota tool number $i'),
  ];

  group('Hinglish AI search', () {
    test('camera wala app se camera app pehle aata hai', () {
      final results = hinglishSearch(catalog, 'camera wala app chahiye');
      expect(results, isNotEmpty);
      expect(results.first.name, 'Open Camera');
    });

    test('video downloader se downloader milta hai', () {
      final results = hinglishSearch(catalog, 'video downloader');
      expect(results.first.name, 'Seal');
    });

    test('khaali query par kuch nahi', () {
      expect(hinglishSearch(catalog, '  '), isEmpty);
    });
  });

  group('App of the Day + Roz ke 5', () {
    test('ek din wahi pack, 6 alag apps', () {
      final day = DateTime(2026, 12, 31);
      final a = dailyPack(catalog, now: day);
      final b = dailyPack(catalog, now: day);
      expect(a.length, 6);
      expect(a.map((e) => e.id).toList(), b.map((e) => e.id).toList());
      expect(a.map((e) => e.id).toSet().length, 6);
      expect(appOfTheDay(catalog, now: day)!.id, a.first.id);
      expect(rozKe5Apps(catalog, now: day).length, 5);
    });

    test('agle din pack badalta hai', () {
      final a = dailyPack(catalog, now: DateTime(2026, 12, 31));
      final b = dailyPack(catalog, now: DateTime(2027, 1, 1));
      expect(
        a.map((e) => e.id).join(','),
        isNot(b.map((e) => e.id).join(',')),
      );
    });
  });

  group('Collections + Share Card', () {
    test('chhote apps pack size se banta hai', () {
      final packs = kadakCollections(catalog);
      final chhote = packs.where((p) => p.id == 'chhote').firstOrNull;
      expect(chhote, isNotNull);
      expect(
        chhote!.apps.every((a) => a.apkSizeBytes <= 15 * 1024 * 1024),
        isTrue,
      );
    });

    test('share text mein website link aur 5 apps tak', () {
      final text = shareCardText('Meri 5 apps list', catalog);
      expect(text, contains('https://techkadak.co.in/'));
      expect(text, contains('1. Open Camera'));
      expect(text, isNot(contains('6.')));
    });
  });

  group('Safety label + Phone-Fit', () {
    test('fdroid + licence wala bharosa wala', () {
      final info = safetyInfo(
        app(
          'Safe App',
          sourceType: 'fdroid',
          license: 'MIT',
          permissions: const ['android.permission.INTERNET'],
        ),
      );
      expect(info.level, SafetyLevel.bharosa);
    });

    test('sensitive permission par dhyaan do', () {
      final info = safetyInfo(
        app(
          'Risky App',
          permissions: const [
            'android.permission.READ_SMS',
            'android.permission.READ_CONTACTS',
          ],
        ),
      );
      expect(info.level, SafetyLevel.dhyaanDo);
      expect(info.reasons.join(' '), contains('READ_SMS'));
    });

    test('phone-fit minSdk zyada ho toh nahi chalega', () {
      final fit = phoneFitInfo(app('New App', minSdk: 35), deviceSdk: 30);
      expect(fit.fits, isFalse);
    });

    test('phone-fit jagah kam ho toh chetaavni', () {
      final fit = phoneFitInfo(
        app('Bada App', size: 100 * 1024 * 1024, minSdk: 26),
        deviceSdk: 34,
        freeBytes: 50 * 1024 * 1024,
      );
      expect(fit.fits, isFalse);
    });
  });

  group('Wishlist', () {
    test('wishlist sirf pasand wale apps', () {
      final wish = wishlistApps(catalog, {'seal', 'retro-music'});
      expect(wish.map((a) => a.name), ['Seal', 'Retro Music']);
    });

    test('wishlist update khabar version badalne par', () {
      final apps = [
        app(
          'Seal',
          packageName: 'com.seal',
          latestVersion: '2.0',
        ),
      ];
      final out = wishlistWithUpdates(apps, {'seal'}, {'com.seal': '1.0'});
      expect(out.length, 1);
      final none = wishlistWithUpdates(apps, {'seal'}, {'com.seal': '2.0'});
      expect(none, isEmpty);
    });
  });
}
