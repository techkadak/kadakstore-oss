import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/features/browser/browser_models.dart';

void main() {
  group('Miku Browser address resolution', () {
    test('plain domains become https URLs', () {
      expect(resolveAddressInput('example.com'), 'https://example.com');
      expect(
        resolveAddressInput('en.wikipedia.org/wiki/Flutter'),
        'https://en.wikipedia.org/wiki/Flutter',
      );
      expect(resolveAddressInput('localhost:8080'), 'https://localhost:8080');
    });

    test('full URLs pass through untouched', () {
      expect(
        resolveAddressInput('http://example.com/a?b=1'),
        'http://example.com/a?b=1',
      );
      expect(resolveAddressInput('https://example.com'), 'https://example.com');
    });

    test('queries become searches on the selected engine', () {
      expect(
        resolveAddressInput('best free apps'),
        'https://www.google.com/search?q=best+free+apps',
      );
      expect(
        resolveAddressInput(
          'kadak store',
          engine: searchEngineById('duckduckgo'),
        ),
        'https://duckduckgo.com/?q=kadak+store',
      );
      expect(
        resolveAddressInput('hello', engine: searchEngineById('brave')),
        'https://search.brave.com/search?q=hello',
      );
    });

    test('single words and dotted non-domains are searches', () {
      expect(looksLikeUrl('flutter'), isFalse);
      expect(looksLikeUrl('version 2.4'), isFalse);
      expect(looksLikeUrl('file.txt'), isTrue); // .txt is a valid TLD shape
      expect(resolveAddressInput(''), 'about:blank');
    });

    test('custom engine template is honoured, invalid falls back', () {
      expect(
        resolveAddressInput(
          'test query',
          engine: searchEngineById('custom'),
          customTemplate: 'https://search.example.com/?q=%s',
        ),
        'https://search.example.com/?q=test+query',
      );
      expect(
        resolveAddressInput(
          'test',
          engine: searchEngineById('custom'),
          customTemplate: 'broken',
        ),
        'https://www.google.com/search?q=test',
      );
    });
  });

  group('Miku Browser ad/tracker blocking', () {
    test('known tracker domains and subdomains are blocked', () {
      expect(isBlockedHost('doubleclick.net'), isTrue);
      expect(isBlockedHost('googleads.g.doubleclick.net'), isTrue);
      expect(isBlockedHost('connect.facebook.net'), isTrue);
      expect(isBlockedHost('www.google-analytics.com'), isTrue);
    });

    test('normal sites are not blocked', () {
      expect(isBlockedHost('example.com'), isFalse);
      expect(isBlockedHost('en.wikipedia.org'), isFalse);
      expect(isBlockedHost('github.com'), isFalse);
      // Lookalike domains must not match.
      expect(isBlockedHost('notdoubleclick.net'), isFalse);
      expect(isBlockedHost('doubleclick.net.example.com'), isFalse);
    });

    test('allowlist wins over blocklist', () {
      expect(
        isBlockedHost('connect.facebook.net', allowlist: {'facebook.net'}),
        isFalse,
      );
    });
  });

  group('Miku Browser models', () {
    test('settings JSON round-trips', () {
      const settings = BrowserSettings(
        searchEngineId: 'brave',
        adBlockEnabled: false,
        textZoom: 130,
      );
      final restored = BrowserSettings.fromJson(settings.toJson());
      expect(restored.searchEngineId, 'brave');
      expect(restored.adBlockEnabled, isFalse);
      expect(restored.textZoom, 130);
      expect(restored.javaScriptEnabled, isTrue);
    });

    test('download category + progress', () {
      const apk = BrowserDownload(
        id: '1',
        fileName: 'app.apk',
        url: 'https://example.com/app.apk',
        savedPath: '/tmp/app.apk',
        totalBytes: 200,
        receivedBytes: 50,
        status: BrowserDownloadStatus.downloading,
        startedAtMs: 0,
      );
      expect(apk.category, 'APK');
      expect(apk.progress, 0.25);
      final restored = BrowserDownload.fromJson(apk.toJson());
      expect(restored.fileName, 'app.apk');
      expect(restored.status, BrowserDownloadStatus.downloading);
    });

    test('history and bookmark JSON round-trip', () {
      const h = BrowserHistoryEntry(
        title: 'T',
        url: 'https://example.com',
        visitedAtMs: 5,
        visitCount: 3,
      );
      expect(BrowserHistoryEntry.fromJson(h.toJson()).visitCount, 3);
      const b = BrowserBookmark(
        title: 'B',
        url: 'https://example.com',
        folder: 'Tech',
        addedAtMs: 7,
      );
      expect(BrowserBookmark.fromJson(b.toJson()).folder, 'Tech');
    });
  });
}
