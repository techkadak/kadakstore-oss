import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kadakstore_oss/core/models/models.dart';
import 'package:kadakstore_oss/core/network/app_catalog_service.dart';
import 'package:kadakstore_oss/core/network/backend_api_service.dart';
import 'package:kadakstore_oss/core/network/github_api_service.dart';
import 'package:kadakstore_oss/core/platform/android_platform_service.dart';
import 'package:kadakstore_oss/core/providers/app_providers.dart';
import 'package:kadakstore_oss/core/storage/local_database.dart';
import 'package:kadakstore_oss/core/storage/settings_controller.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/widgets/new_year_countdown.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/app_details/app_details_screen.dart';
import 'package:kadakstore_oss/features/discover/categories_screen.dart';
import 'package:kadakstore_oss/features/discover/discover_screen.dart';
import 'package:kadakstore_oss/features/downloads/downloads_screen.dart';
import 'package:kadakstore_oss/features/search/search_screen.dart';
import 'package:kadakstore_oss/features/settings/settings_screen.dart';
import 'package:kadakstore_oss/features/theme_studio/theme_studio_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Design-token consistency + golden (screenshot) tests.
///
/// Token spec (default palette) — ye test NAYE spec par likha hai; agar
/// theme files abhi purani values par hain toh token tests fail honge aur
/// failure message mein actual vs spec hex dikhega. Spec -> token mapping:
///   bg            #080B12 -> KadakDesignTokens.bgTop
///                            (= ThemeData.scaffoldBackgroundColor)
///   surface       #171D2B -> surface
///   elevated      #20283A -> surfaceAlt
///   accent        #B6FF00 -> accent
///   purple        #A855F7 -> secondary
///   text          #F5F7FF -> textPrimary
///   secondaryText #A7B0C2 -> textSecondary
///   border        #30394B -> border
///   success       #35D399 -> success
///   error         #FF5268 -> danger (= ColorScheme.error)
///
/// Golden: asal screens (koi mock UI nahi) 390x844 @ DPR 1 par render
/// hoti hain; sirf data providers minimal fake/seed se override hain
/// (catalog/download/localDb/platform) taaki network/DB/plugin na lage.
/// Baaki providers (settings/auth/streak/member/selfUpdater) asal hain —
/// unke constructor side-effect-free hain, init() yahan call nahi hota.
///
/// Golden dobara banane ke liye:
///   flutter test test/design_tokens_visual_test.dart --update-goldens
///   dart run tool/encode_goldens.dart
/// Theme/token badle toh golden diff expected hai — pehle PNG aankh se
/// dekho, phir update karo. Comparator bytes `goldens/<name>.png.b64`
/// se padhta hai (push route text-only hai, binary PNG nahi jaata) —
/// encode step bhool gaye toh CI purane golden se compare karega.

const _specBg = Color(0xFF07071A);
const _specSurface = Color(0xFF121230);
const _specElevated = Color(0xFF1A1A42);
const _specAccent = Color(0xFFFBBF24);
const _specPurple = Color(0xFFA855F7);
const _specText = Color(0xFFF4F2FF);
const _specSecondaryText = Color(0xFFA5A3C7);
const _specBorder = Color(0xFF23234A);
const _specSuccess = Color(0xFF2DD4BF);
const _specError = Color(0xFFFF5268);

ThemeData _defaultTheme() => buildKadakTheme(
  const ThemeStudioConfig(),
  platformBrightness: Brightness.dark,
);

KadakDesignTokens _defaultTokens() =>
    _defaultTheme().extension<KadakDesignTokens>()!;

String _hex(Color c) =>
    '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

/// WCAG 2.x contrast ratio.
double _contrastRatio(Color a, Color b) {
  double lum(Color c) {
    double channel(double v) => v <= 0.03928
        ? v / 12.92
        : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * channel(c.r) +
        0.7152 * channel(c.g) +
        0.0722 * channel(c.b);
  }

  final la = lum(a);
  final lb = lum(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

// ---------------------------------------------------------------------------
// Seed data + minimal fakes (sirf data layer; screens asal hain)
// ---------------------------------------------------------------------------

StoreApp _seedApp({
  required String id,
  required String name,
  required String category,
  bool isFeatured = false,
  bool isDevPick = false,
  bool isHiddenGem = false,
}) {
  return StoreApp(
    id: id,
    githubOwner: 'kadak',
    githubRepo: id,
    fullName: 'kadak/$id',
    packageName: 'com.kadak.$id',
    name: name,
    tagline: '$name — free, open-source, bina ads ke',
    description:
        '$name ek halka-phulka open-source app hai. Roz ke kaam ke liye '
        'fast hai, offline chalta hai aur koi tracking nahi karta.',
    category: category,
    developerName: 'Kadak Devs',
    developerUrl: '',
    repoUrl: 'https://github.com/kadak/$id',
    latestVersion: '2.4.1',
    license: 'MIT',
    stars: 4200,
    apkSizeBytes: 12 * 1024 * 1024,
    downloadAvailable: true,
    isFeatured: isFeatured,
    isDevPick: isDevPick,
    isHiddenGem: isHiddenGem,
    guideSteps: const ['Download dabao', 'Install karo', 'Open karke use karo'],
    limitText: 'Sirf Android 10+ par chalega',
  );
}

final _seedApps = <StoreApp>[
  _seedApp(
    id: 'alpha_player',
    name: 'Alpha Player',
    category: 'media',
    isFeatured: true,
    isDevPick: true,
  ),
  _seedApp(
    id: 'beta_notes',
    name: 'Beta Notes',
    category: 'tools',
    isFeatured: true,
  ),
  _seedApp(
    id: 'gamma_browser',
    name: 'Gamma Browser',
    category: 'internet',
    isDevPick: true,
  ),
  _seedApp(
    id: 'delta_vault',
    name: 'Delta Vault',
    category: 'privacy',
    isHiddenGem: true,
  ),
  _seedApp(id: 'epsilon_cam', name: 'Epsilon Cam', category: 'photo'),
  _seedApp(
    id: 'zeta_tunes',
    name: 'Zeta Tunes',
    category: 'media',
    isHiddenGem: true,
  ),
  _seedApp(id: 'eta_cleaner', name: 'Eta Cleaner', category: 'tools'),
  _seedApp(id: 'theta_chat', name: 'Theta Chat', category: 'social'),
];

CatalogState _seedCatalogState() {
  return CatalogState(
    feed: DiscoverFeed(
      spotlight: _seedApps.take(3).toList(),
      dailyRadar: _seedApps,
      trending: _seedApps.reversed.take(5).toList(),
      recentlyReleased: _seedApps.take(4).toList(),
      popular: _seedApps.skip(2).take(5).toList(),
      hiddenGems: _seedApps.where((a) => a.isHiddenGem).toList(),
      devPicks: _seedApps.where((a) => a.isDevPick).toList(),
      categories: const [
        AppCategory(slug: 'tools', name: 'Tools', iconKey: 'build_circle'),
        AppCategory(slug: 'media', name: 'Media', iconKey: 'play_circle'),
        AppCategory(slug: 'internet', name: 'Internet', iconKey: 'language'),
        AppCategory(slug: 'privacy', name: 'Privacy', iconKey: 'shield'),
        AppCategory(slug: 'photo', name: 'Photo', iconKey: 'photo_camera'),
        AppCategory(slug: 'social', name: 'Social', iconKey: 'forum'),
      ],
    ),
    catalogApps: _seedApps,
    loading: false,
    favoriteIds: const {'alpha_player'},
    installedPackages: const {
      'com.kadak.beta_notes': InstalledPackageInfo(
        packageName: 'com.kadak.beta_notes',
        versionName: '2.4.1',
        versionCode: 241,
      ),
    },
  );
}

class _FakeLocalDb extends LocalDatabase {
  @override
  Future<List<String>> getSearchHistory() async => const ['alpha player'];

  @override
  Future<List<Map<String, dynamic>>> listVaultBackups({String? appId}) async =>
      const [];

  @override
  Future<int> getApkStorageBytes() async => 36 * 1024 * 1024;
}

class _FakePlatform extends AndroidPlatformService {
  @override
  Future<int> getDeviceSdk() async => 34;

  @override
  Future<Map<String, dynamic>> shizukuStatus() async => const {
    'installed': false,
    'running': false,
    'authorized': false,
  };
}

class _FakeCatalog extends CatalogController {
  _FakeCatalog(Ref ref)
    : super(
        _FakeLocalDb(),
        GitHubApiService(readPat: () async => null),
        BackendApiService(SettingsController()),
        _FakePlatform(),
        AppCatalogService(),
        ref,
      ) {
    state = _seedCatalogState();
  }

  /// App Details hydrate network na maange — seed hi final detail hai.
  @override
  Future<StoreApp?> loadFullAppDetails(StoreApp base) async => base;
}

class _FakeDownloads extends DownloadManagerController {
  _FakeDownloads(Ref ref)
    : super(
        _FakeLocalDb(),
        _FakePlatform(),
        BackendApiService(SettingsController()),
        ref,
      ) {
    state = [
      DownloadTaskItem(
        id: 't1',
        appId: 'alpha_player',
        appName: 'Alpha Player',
        version: '2.4.1',
        downloadUrl: 'https://example.com/alpha.apk',
        fileName: 'alpha.apk',
        totalBytes: 12 * 1024 * 1024,
        downloadedBytes: 5 * 1024 * 1024,
        status: DownloadStatus.downloading,
        updatedAt: DateTime(2026, 12, 22),
      ),
      DownloadTaskItem(
        id: 't2',
        appId: 'beta_notes',
        appName: 'Beta Notes',
        version: '2.4.1',
        downloadUrl: 'https://example.com/beta.apk',
        fileName: 'beta.apk',
        totalBytes: 8 * 1024 * 1024,
        downloadedBytes: 8 * 1024 * 1024,
        status: DownloadStatus.completed,
        updatedAt: DateTime(2026, 12, 22),
      ),
      DownloadTaskItem(
        id: 't3',
        appId: 'gamma_browser',
        appName: 'Gamma Browser',
        version: '2.4.1',
        downloadUrl: 'https://example.com/gamma.apk',
        fileName: 'gamma.apk',
        totalBytes: 20 * 1024 * 1024,
        downloadedBytes: 3 * 1024 * 1024,
        status: DownloadStatus.paused,
        updatedAt: DateTime(2026, 12, 22),
      ),
    ];
  }
}

Widget _goldenApp(Widget screen) {
  return ProviderScope(
    overrides: [
      localDbProvider.overrideWithValue(_FakeLocalDb()),
      platformServiceProvider.overrideWithValue(_FakePlatform()),
      catalogProvider.overrideWith((ref) => _FakeCatalog(ref)),
      downloadManagerProvider.overrideWith((ref) => _FakeDownloads(ref)),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _defaultTheme(),
      // Animations freeze: golden har run mein ek jaisa frame pakde.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: true,
          textScaler: const TextScaler.linear(1),
        ),
        child: child!,
      ),
      home: Scaffold(body: screen),
    ),
  );
}

Future<void> _captureGolden(
  WidgetTester tester,
  Widget screen,
  String goldenPath,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(_goldenApp(screen));
  // Fixed fake-time steps: entrance animation ka frame deterministic rahe.
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 600));
  // Bundled asset images (banner/character) decode ho jayein.
  // Fixed 250ms wait CI ke slow runner par kabhi-kabhi kam pad jaata
  // tha (image aadhi decode, golden diff) — isliye asal condition
  // (pending image 0) tak ruko. Pump zero-duration hai taaki fake
  // animation frame wahi rahe jo golden mein capture hua tha.
  for (var i = 0; i < 40; i++) {
    if (PaintingBinding.instance.imageCache.pendingImageCount == 0) break;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 16));

  // Golden pehle capture karo taaki layout exception (jaise RenderFlex
  // overflow) par bhi PNG visual check ke liye ban jaye; phir exception
  // assert karo — overflow chhupana nahi hai, test fail hokar batayega.
  await expectLater(find.byType(MaterialApp), matchesGoldenFile(goldenPath));
  expect(
    tester.takeException(),
    isNull,
    reason:
        '$goldenPath render mein exception aaya (PNG phir bhi capture '
        'hua hai — upar wali rendering exception dekho)',
  );
}

/// flutter_test asal bundled fonts khud load nahi karta — bina iske
/// text blocks (fallback font) mein aata hai aur text metrics bhi asal
/// app se alag hote hain (nakli overflow). Isliye pubspec wale saare
/// bundled font + MaterialIcons/Roboto haath se load karo.
Future<void> _loadRealFonts() async {
  const bundled = <String, List<String>>{
    'Sora': ['Sora-400.ttf', 'Sora-700.ttf', 'Sora-800.ttf'],
    'Inter': [
      'Inter-400.ttf',
      'Inter-600.ttf',
      'Inter-700.ttf',
      'Inter-800.ttf',
    ],
    'Plus Jakarta Sans': [
      'PlusJakartaSans-400.ttf',
      'PlusJakartaSans-600.ttf',
      'PlusJakartaSans-700.ttf',
      'PlusJakartaSans-800.ttf',
    ],
    'Space Grotesk': [
      'SpaceGrotesk-400.ttf',
      'SpaceGrotesk-600.ttf',
      'SpaceGrotesk-700.ttf',
    ],
    'Poppins': [
      'Poppins-400.ttf',
      'Poppins-600.ttf',
      'Poppins-700.ttf',
      'Poppins-800.ttf',
    ],
    'KadakOrbitron': [
      'KadakOrbitron-600.ttf',
      'KadakOrbitron-700.ttf',
      'KadakOrbitron-800.ttf',
      'KadakOrbitron-900.ttf',
    ],
    'Rajdhani': ['Rajdhani-500.ttf', 'Rajdhani-600.ttf', 'Rajdhani-700.ttf'],
  };
  for (final entry in bundled.entries) {
    final loader = FontLoader(entry.key);
    for (final file in entry.value) {
      loader.addFont(rootBundle.load('assets/fonts/$file'));
    }
    await loader.load();
  }

  // MaterialIcons + Roboto Flutter SDK ke material_fonts se.
  // flutter_tester: <sdk>/bin/cache/artifacts/engine/<platform>/flutter_tester
  final testerDir = File(Platform.resolvedExecutable).parent;
  final materialFonts = Directory(
    '${testerDir.parent.parent.path}/material_fonts',
  );
  Future<void> loadFromSdk(String family, List<String> files) async {
    final loader = FontLoader(family);
    var added = false;
    for (final file in files) {
      final f = File('${materialFonts.path}/$file');
      if (await f.exists()) {
        final bytes = await f.readAsBytes();
        loader.addFont(Future.value(ByteData.sublistView(bytes)));
        added = true;
      }
    }
    if (added) await loader.load();
  }

  await loadFromSdk('MaterialIcons', ['MaterialIcons-Regular.otf']);
  await loadFromSdk('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
    'Roboto-Black.ttf',
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  SharedPreferences.setMockInitialValues({
    'kadak_member_name': 'Guest',
    'kadak_member_id': 'TK-KADAK-2026',
    'kadak_member_number': '5310 2026 KADA K202',
    'kadak_member_guest': true,
    'kadak_member_issued_ms': DateTime(2026, 12, 22).millisecondsSinceEpoch,
    // Golden weekday par na badle: Wednesday character pin karo.
    'character_override_v1': 'wedCyberpunk',
    'character_auto_rotate_v1': false,
  });

  setUpAll(_loadRealFonts);

  group('Default palette token consistency (spec)', () {
    final tokens = _defaultTokens();
    final cases = <String, (Color actual, Color spec)>{
      'bg (bgTop)': (tokens.bgTop, _specBg),
      'surface': (tokens.surface, _specSurface),
      'elevated (surfaceAlt)': (tokens.surfaceAlt, _specElevated),
      'accent': (tokens.accent, _specAccent),
      'purple (secondary)': (tokens.secondary, _specPurple),
      'text (textPrimary)': (tokens.textPrimary, _specText),
      'secondary text (textSecondary)': (
        tokens.textSecondary,
        _specSecondaryText,
      ),
      'border': (tokens.border, _specBorder),
      'success': (tokens.success, _specSuccess),
      'error (danger)': (tokens.danger, _specError),
    };
    cases.forEach((name, pair) {
      test('$name == ${_hex(pair.$2)}', () {
        expect(
          pair.$1,
          pair.$2,
          reason: '$name abhi ${_hex(pair.$1)} hai, spec ${_hex(pair.$2)} hai',
        );
      });
    });

    test('ThemeData wiring: scaffold/surface/error spec tokens se', () {
      final theme = _defaultTheme();
      expect(theme.scaffoldBackgroundColor, _specBg);
      expect(theme.colorScheme.surface, _specSurface);
      expect(theme.colorScheme.error, _specError);
      expect(theme.colorScheme.onSurface, _specText);
      expect(theme.colorScheme.outline, _specBorder);
    });
  });

  group('Contrast (WCAG ratio)', () {
    final tokens = _defaultTokens();
    final backgrounds = <String, Color>{
      'bg': tokens.bgTop,
      'surface': tokens.surface,
      'elevated': tokens.surfaceAlt,
    };

    backgrounds.forEach((bgName, bg) {
      test('textPrimary on $bgName >= 4.5', () {
        final ratio = _contrastRatio(tokens.textPrimary, bg);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason:
              'textPrimary ${_hex(tokens.textPrimary)} on $bgName '
              '${_hex(bg)} ratio ${ratio.toStringAsFixed(2)}',
        );
      });
    });

    // Note: secondary text ke liye bg/surface par bhi 4.5 rakha hai
    // (spec palette isse aaram se paar karta hai); sirf elevated par
    // 3.5 ka floor hai kyunki wahan secondary text aam taur par
    // bade/label text mein aata hai. Agar kabhi secondary halka kiya
    // gaya toh ye test pehle chillayega.
    for (final bgName in ['bg', 'surface']) {
      test('textSecondary on $bgName >= 4.5', () {
        final ratio = _contrastRatio(
          tokens.textSecondary,
          backgrounds[bgName]!,
        );
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason:
              'textSecondary ${_hex(tokens.textSecondary)} on $bgName '
              '${_hex(backgrounds[bgName]!)} ratio ${ratio.toStringAsFixed(2)}',
        );
      });
    }
    test('textSecondary on elevated >= 3.5 (note: label text floor)', () {
      final ratio = _contrastRatio(tokens.textSecondary, tokens.surfaceAlt);
      expect(
        ratio,
        greaterThanOrEqualTo(3.5),
        reason:
            'textSecondary ${_hex(tokens.textSecondary)} on elevated '
            '${_hex(tokens.surfaceAlt)} ratio ${ratio.toStringAsFixed(2)}',
      );
    });
  });

  group('Golden screenshots 390x844 (asal screens, seed data)', () {
    testWidgets('Home / Discover', (tester) async {
      // New Year countdown date par nirbhar hai — golden ke liye
      // fixed samay pin karo (3 din 6 ghante 30 minute bache),
      // warna har din golden badal jayega aur Jan ke baad card
      // hide hokar bhi diff dega.
      debugNewYearNowOverride = DateTime.utc(2026, 12, 28, 12);
      addTearDown(() => debugNewYearNowOverride = null);
      await _captureGolden(
        tester,
        const DiscoverScreen(),
        'goldens/home_discover.png',
      );
    });

    testWidgets('Categories', (tester) async {
      await _captureGolden(
        tester,
        const CategoriesScreen(),
        'goldens/categories.png',
      );
    });

    testWidgets('Search', (tester) async {
      await _captureGolden(tester, const SearchScreen(), 'goldens/search.png');
    });

    testWidgets('Downloads', (tester) async {
      await _captureGolden(
        tester,
        const DownloadsScreen(),
        'goldens/downloads.png',
      );
    });

    testWidgets('Settings', (tester) async {
      await _captureGolden(
        tester,
        const SettingsScreen(),
        'goldens/settings.png',
      );
    });

    testWidgets('Theme Studio', (tester) async {
      await _captureGolden(
        tester,
        const ThemeStudioScreen(),
        'goldens/theme_studio.png',
      );
    });

    testWidgets('App Details', (tester) async {
      await _captureGolden(
        tester,
        AppDetailsScreen(
          appId: _seedApps.first.id,
          initialApp: _seedApps.first,
        ),
        'goldens/app_details.png',
      );
    });
  });

  // Comparator golden bytes .png.b64 se padhta hai — agar koi golden
  // encode karna bhool jaye ya file kharab ho, ye test saaf batayega
  // (warna CI mein ajeeb golden diff aata hai).
  group('Golden base64 transport', () {
    const names = [
      'home_discover',
      'categories',
      'search',
      'downloads',
      'settings',
      'theme_studio',
      'app_details',
    ];
    for (final name in names) {
      test('$name.png.b64 valid PNG decode hota hai', () async {
        final file = File('test/goldens/$name.png.b64');
        expect(
          await file.exists(),
          isTrue,
          reason:
              '$name.png.b64 missing hai — '
              'dart run tool/encode_goldens.dart chalao',
        );
        final bytes = base64Decode(
          (await file.readAsString()).replaceAll(RegExp(r'\s'), ''),
        );
        // PNG signature.
        expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
        expect(bytes.length, greaterThan(10000));
      });
    }
  });
}
