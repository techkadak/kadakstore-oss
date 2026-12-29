// v3.8.0: iOS liquid glass nav default + saved pasand preserve,
// catalog 304 sync, ABI-safe updater asset chunav.
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/config/app_config.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/network/github_api_service.dart';
import 'package:kadakstore_oss/core/services/kadak_power_features.dart';
import 'package:kadakstore_oss/core/theme/premium_design.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';

ReleaseAsset _asset(String name) => ReleaseAsset(
  name: name,
  downloadUrl: 'https://example.com/$name',
  sizeBytes: 1024,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('R1 nav default', () {
    test('naya user: default Tab with Indicator', () {
      expect(const ThemeStudioConfig().navDesign, NavDesign.tabIndicator);
      expect(const ThemeStudioConfig().navDesignChosen, isFalse);
    });

    test('saved pasand preserve — floatingPill bhi nahi badlega', () {
      final saved = ThemeStudioConfig.fromJson(
        const ThemeStudioConfig(
          navDesign: NavDesign.gradientBold,
          navDesignChosen: true,
        ).toJson(),
      );
      expect(saved.navDesign, NavDesign.gradientBold);
      expect(saved.navDesignChosen, isTrue);
    });

    test('purana JSON bina navDesign ke: Tab with Indicator milega', () {
      final migrated = ThemeStudioConfig.fromJson(const {});
      expect(migrated.navDesign, NavDesign.tabIndicator);
    });

    test('har saved design round-trip mein wahi rahe', () {
      for (final design in NavDesign.values) {
        final back = ThemeStudioConfig.fromJson(
          ThemeStudioConfig(navDesign: design, navDesignChosen: true).toJson(),
        );
        expect(back.navDesign, design, reason: design.name);
      }
    });
  });

  group('R4 catalog 349 (v3.15.0 website sync)', () {
    test('bundled catalog 349 apps, slug unique, latest 2026-12-27', () async {
      final raw = await rootBundle.loadString('assets/app-catalog.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final apps = (data['apps'] as List).cast<Map<String, dynamic>>();
      expect(apps.length, 349);
      expect(data['totalApps'], 349);
      final slugs = apps.map((a) => a['slug'] as String).toSet();
      expect(slugs.length, 349, reason: 'koi slug do baar nahi');
      // 2026-12-24 reel ke 10 + baaki naye 16 sab maujood.
      for (final slug in [
        'homedroid',
        'maglev',
        'openphoneuse',
        'dd-remote',
        'jiumi',
        'emufii',
        'mineapp',
        'tiviate',
        'litecast',
        'omnishizuku',
        'aare',
        'alh-pro-mobile',
        'altvos',
        'anx-reader',
        'clean-your-tv',
        'droiddeck',
        'gamenative',
        'installerx-revived',
        'laya',
        'mohnish-island',
        'mp-manager',
        'teledrive',
        'telemetrycleaner',
        'trove',
        'v2rayng',
        'ytdlnis',
      ]) {
        expect(slugs, contains(slug), reason: slug);
      }
      final latest = data['latestPost'] as Map<String, dynamic>;
      expect(latest['date'], '2026-12-27');
      expect((latest['apps'] as List).length, 5);
      // Nakli download nahi: resolved ho toh asal url+size, warna null.
      for (final a in apps) {
        if (a['resolveStatus'] == 'resolved') {
          expect(a['apkUrl'], isNotNull, reason: '${a['slug']}');
          expect(
            (a['apkSizeBytes'] as num?) ?? 0,
            greaterThan(0),
            reason: '${a['slug']} size',
          );
        }
        if (a['source'] == 'web' || a['source'] == 'play') {
          expect(a['apkUrl'], isNull, reason: '${a['slug']} guide/link');
        }
      }
    });

    test('websiteUrl asal domain hai', () {
      expect(AppConfig.websiteUrl, 'https://techkadak.co.in/');
    });
  });

  group('R7 ABI-safe updater', () {
    final split = [
      _asset('KadakStore-OSS-v3.8.0-arm64-v8a.apk'),
      _asset('KadakStore-OSS-v3.8.0-armeabi-v7a.apk'),
      _asset('KadakStore-OSS-v3.8.0-x86_64.apk'),
      _asset('KadakStore-OSS-v3.8.0-universal.apk'),
    ];

    test('arm64 device ko arm64 APK', () {
      expect(
        GitHubApiService.pickAbiSafeAsset(split, ['arm64-v8a'])?.name,
        contains('arm64-v8a'),
      );
    });

    test('armeabi device ko armeabi, arm64 kabhi nahi', () {
      expect(
        GitHubApiService.pickAbiSafeAsset(split, ['armeabi-v7a'])?.name,
        contains('armeabi-v7a'),
      );
    });

    test('anjaan ABI ko universal fallback', () {
      expect(
        GitHubApiService.pickAbiSafeAsset(split, ['riscv64'])?.name,
        contains('universal'),
      );
    });

    test('sirf galat ABI ho toh null — install try hi nahi', () {
      expect(
        GitHubApiService.pickAbiSafeAsset(
          [_asset('app-arm64-v8a.apk')],
          ['x86_64'],
        ),
        isNull,
      );
      expect(
        pickBestAbiAsset([_asset('app-arm64-v8a.apk')], ['x86_64']),
        isNull,
      );
    });

    // CODEX QA: substring match ka bug — x86 ko x86_64 nahi milna
    // chahiye, aarch64/armeabi marker wala galat ABI universal
    // samajh kar nahi chuna jayega.
    test('x86 device ko x86_64 kabhi nahi', () {
      expect(
        GitHubApiService.pickAbiSafeAsset([_asset('app-x86_64.apk')], ['x86']),
        isNull,
      );
      expect(pickBestAbiAsset([_asset('app-x86_64.apk')], ['x86']), isNull);
      expect(
        GitHubApiService.pickAbiSafeAsset(
          [_asset('app-x86_64.apk'), _asset('app-x86.apk')],
          ['x86'],
        )?.name,
        'app-x86.apk',
      );
    });

    test('aarch64 arm64 device ko mile, armeabi ko nahi', () {
      expect(
        GitHubApiService.pickAbiSafeAsset(
          [_asset('app-aarch64.apk')],
          ['arm64-v8a'],
        )?.name,
        'app-aarch64.apk',
      );
      expect(
        GitHubApiService.pickAbiSafeAsset(
          [_asset('app-aarch64.apk')],
          ['armeabi-v7a'],
        ),
        isNull,
      );
      expect(pickBestAbiAsset([_asset('app-armeabi.apk')], ['x86_64']), isNull);
    });

    test('bina marker wala universal jaisa chale', () {
      expect(
        GitHubApiService.pickAbiSafeAsset(
          [_asset('KadakStore-OSS-v3.8.0.apk')],
          ['arm64-v8a'],
        )?.name,
        'KadakStore-OSS-v3.8.0.apk',
      );
    });
  });
}
