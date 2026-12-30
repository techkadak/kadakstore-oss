import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/features/assistant/assistant_catalog_logic.dart';

StoreApp app(
  String name, {
  String tagline = '',
  String desc = '',
  String category = 'tools',
  String? label,
  int stars = 0,
  bool download = true,
  int size = 10 * 1024 * 1024,
}) {
  return StoreApp(
    id: name.toLowerCase().replaceAll(' ', '-'),
    githubOwner: 'o',
    githubRepo: name,
    fullName: 'o/$name',
    name: name,
    tagline: tagline,
    description: desc,
    category: category,
    developerName: 'dev',
    developerUrl: '',
    repoUrl: '',
    apkDownloadUrl: download ? 'https://example.com/app.apk' : null,
    apkSizeBytes: size,
    downloadAvailable: download,
    categoryLabel: label,
    stars: stars,
  );
}

void main() {
  final catalog = [
    app(
      'Seal',
      tagline: 'YouTube video downloader, bina ad ke',
      category: 'video',
      label: 'Video',
      stars: 5000,
    ),
    app(
      'Open Camera',
      tagline: 'Camera app, manual controls',
      category: 'photography',
      label: 'Camera',
      stars: 3000,
    ),
    app(
      'Retro Music',
      tagline: 'Music player, offline gaane',
      category: 'music',
      label: 'Music',
    ),
    app(
      'FakeTube Mod',
      tagline: 'YouTube downloader mod apk premium unlocked',
      category: 'video',
    ),
  ];

  group('catalog intent', () {
    test('download saaf maanga to wantsDownload', () {
      final i = catalogIntent(
        'bata mujhko ek free YouTube video downloader download kar de',
      );
      expect(i, isNotNull);
      expect(i!.wantsDownload, isTrue);
    });

    test('sirf chahiye to suggest pehle, download nahi', () {
      final i = catalogIntent('mujhko ek badhiya sa camera ka app chahiye');
      expect(i, isNotNull);
      expect(i!.wantsDownload, isFalse);
    });

    test('fix command catalog nahi hai', () {
      expect(catalogIntent('browser kholo'), isNull);
      expect(catalogIntent('torch jalao'), isNull);
    });
  });

  group('catalog search', () {
    test('youtube downloader mein Seal pehle, mod bahar', () {
      final m = searchCatalog(catalog, 'youtube video downloader');
      expect(m.first.app.name, 'Seal');
      expect(m.any((x) => x.app.name.contains('Mod')), isFalse);
    });

    test('camera wala app Hinglish se milta hai', () {
      final m = searchCatalog(catalog, 'camera');
      expect(m.first.app.name, 'Open Camera');
    });

    test('music player milta hai', () {
      final m = searchCatalog(catalog, 'music');
      expect(m.first.app.name, 'Retro Music');
    });

    test('na mile to khaali, jhootha app nahi', () {
      final m = searchCatalog(catalog, 'spaceship simulator xyz');
      expect(m, isEmpty);
      expect(suggestionSpeech(m, download: false), contains('nahi mila'));
    });

    test('suggestion mein naam, size aur download sach hai', () {
      final m = searchCatalog(catalog, 'camera');
      final speech = suggestionSpeech(m, download: true);
      expect(speech, contains('Open Camera'));
      expect(speech, contains('10.0 MB'));
      expect(speech, contains('confirm'));
    });
  });
}
