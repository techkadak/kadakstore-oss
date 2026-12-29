import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/premium_design.dart';
import '../theme/theme_models.dart';

class AppPreferencesState {
  final ThemeStudioConfig theme;

  /// Theme aakhri baar kab badla (epoch ms, 0 = kabhi nahi / purana
  /// install). Cloud merge isi se tay karta hai ki local pasand nayi
  /// hai ya remote — bina iske stale cloud local ko kuchal deta tha.
  final int themeUpdatedAtMs;
  final bool onboardingCompleted;

  /// Phase 6: pehli baar wala permission setup dekha/nipta liya gaya.
  /// Maybe Later par bhi true — dobara zabardasti nahi dikhta,
  /// Settings se kabhi bhi khul sakta hai.
  final bool permissionSetupCompleted;

  /// Permission pehle maangi gayi thi ya nahi — permanent-deny
  /// pehchan ke liye (Android akela ye nahi batata).
  final bool askedNotificationPermission;
  final bool askedMediaPermission;
  final bool wifiOnlyDownloads;
  final int maxConcurrentDownloads;

  /// Deprecated (Phase 3): SHA-256 hamesha verify hota hai jab upstream
  /// checksum mile — switch hata diya gaya, field sirf purani pasand
  /// padhne ke liye rakha hai.
  final bool autoVerifySha256;
  final bool autoCheckSelfUpdates;
  final bool downloadNotifications;
  final bool hapticFeedback;
  final bool showIntroAnimation;
  final bool autoCleanInstallerApks;

  /// Deprecated (Phase 3): iska koi consumer kabhi bana hi nahi tha,
  /// isliye switch hata diya gaya. Field sirf purani pasand ke liye hai.
  final bool dailyDigestNotifications;
  final bool showStartupBanners;

  /// Deprecated (Phase 3): Shizuku se sirf status/permission check hota
  /// hai, unattended install nahi — switch ki jagah asal status tile hai.
  final bool shizukuPreferred;
  final KadakPerformanceMode performanceMode;
  final String downloadMirror; // direct | ghproxy | kkgithub
  final String backendBaseUrl;
  final String rememberedEmail;

  /// Update pop-up par "Baad Mein" dabaye gaye version ka tag + samay.
  /// Wahi version 24 ghante tak dobara nahi dikhta (download_logic).
  final String? dismissedSelfUpdateTag;
  final int dismissedSelfUpdateAtMs;

  /// v3.11.0 Frozen Winter one-time migration lag chuki hai ya nahi.
  /// Ek baar true ho jaaye toh user ki pasand kabhi force nahi hoti.
  final bool frozenWinterV311Applied;
  final bool hasGithubPat;
  final String? githubPatMasked;

  const AppPreferencesState({
    this.theme = const ThemeStudioConfig(),
    this.themeUpdatedAtMs = 0,
    this.onboardingCompleted = false,
    this.permissionSetupCompleted = false,
    this.askedNotificationPermission = false,
    this.askedMediaPermission = false,
    this.wifiOnlyDownloads = false,
    this.maxConcurrentDownloads = 2,
    this.autoVerifySha256 = true,
    this.autoCheckSelfUpdates = true,
    this.downloadNotifications = true,
    this.hapticFeedback = true,
    this.showIntroAnimation = true,
    this.autoCleanInstallerApks = false,
    this.dailyDigestNotifications = true,
    this.showStartupBanners = true,
    this.shizukuPreferred = false,
    this.performanceMode = KadakPerformanceMode.auto,
    this.downloadMirror = 'direct',
    this.backendBaseUrl = AppConfig.defaultBackendUrl,
    this.rememberedEmail = '',
    this.dismissedSelfUpdateTag,
    this.dismissedSelfUpdateAtMs = 0,
    this.frozenWinterV311Applied = false,
    this.hasGithubPat = false,
    this.githubPatMasked,
  });

  AppPreferencesState copyWith({
    ThemeStudioConfig? theme,
    int? themeUpdatedAtMs,
    bool? onboardingCompleted,
    bool? permissionSetupCompleted,
    bool? askedNotificationPermission,
    bool? askedMediaPermission,
    bool? wifiOnlyDownloads,
    int? maxConcurrentDownloads,
    bool? autoVerifySha256,
    bool? autoCheckSelfUpdates,
    bool? downloadNotifications,
    bool? hapticFeedback,
    bool? showIntroAnimation,
    bool? autoCleanInstallerApks,
    bool? dailyDigestNotifications,
    bool? showStartupBanners,
    bool? shizukuPreferred,
    KadakPerformanceMode? performanceMode,
    String? downloadMirror,
    String? backendBaseUrl,
    String? rememberedEmail,
    String? Function()? dismissedSelfUpdateTag,
    int? dismissedSelfUpdateAtMs,
    bool? frozenWinterV311Applied,
    bool? hasGithubPat,
    String? Function()? githubPatMasked,
  }) {
    return AppPreferencesState(
      theme: theme ?? this.theme,
      themeUpdatedAtMs: themeUpdatedAtMs ?? this.themeUpdatedAtMs,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      permissionSetupCompleted:
          permissionSetupCompleted ?? this.permissionSetupCompleted,
      askedNotificationPermission:
          askedNotificationPermission ?? this.askedNotificationPermission,
      askedMediaPermission: askedMediaPermission ?? this.askedMediaPermission,
      wifiOnlyDownloads: wifiOnlyDownloads ?? this.wifiOnlyDownloads,
      maxConcurrentDownloads:
          maxConcurrentDownloads ?? this.maxConcurrentDownloads,
      autoVerifySha256: autoVerifySha256 ?? this.autoVerifySha256,
      autoCheckSelfUpdates: autoCheckSelfUpdates ?? this.autoCheckSelfUpdates,
      downloadNotifications:
          downloadNotifications ?? this.downloadNotifications,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      showIntroAnimation: showIntroAnimation ?? this.showIntroAnimation,
      autoCleanInstallerApks:
          autoCleanInstallerApks ?? this.autoCleanInstallerApks,
      dailyDigestNotifications:
          dailyDigestNotifications ?? this.dailyDigestNotifications,
      showStartupBanners: showStartupBanners ?? this.showStartupBanners,
      shizukuPreferred: shizukuPreferred ?? this.shizukuPreferred,
      performanceMode: performanceMode ?? this.performanceMode,
      downloadMirror: downloadMirror ?? this.downloadMirror,
      backendBaseUrl: backendBaseUrl ?? this.backendBaseUrl,
      rememberedEmail: rememberedEmail ?? this.rememberedEmail,
      dismissedSelfUpdateTag: dismissedSelfUpdateTag != null
          ? dismissedSelfUpdateTag()
          : this.dismissedSelfUpdateTag,
      dismissedSelfUpdateAtMs:
          dismissedSelfUpdateAtMs ?? this.dismissedSelfUpdateAtMs,
      frozenWinterV311Applied:
          frozenWinterV311Applied ?? this.frozenWinterV311Applied,
      hasGithubPat: hasGithubPat ?? this.hasGithubPat,
      githubPatMasked: githubPatMasked != null
          ? githubPatMasked()
          : this.githubPatMasked,
    );
  }
}

class SettingsController extends StateNotifier<AppPreferencesState> {
  static const _themeKey = 'kadak_theme_studio_v1';
  static const _themeBackupKey = 'kadak_theme_studio_v1_backup';
  static const _prefsKey = 'kadak_app_prefs_v1';
  static const _patKey = 'kadak_github_pat';
  static const _jwtAccessKey = 'kadak_jwt_access';
  static const _jwtRefreshKey = 'kadak_jwt_refresh';

  /// Har local theme change par chalta hai (cloud sync hook).
  /// AuthController ise set karta hai; remote-apply par nahi chalta,
  /// warna sync loop ban jata. Naye updateTheme caller ko cloud sync
  /// alag se yaad rakhna nahi padta.
  void Function(ThemeStudioConfig theme, int updatedAtMs)? onThemeChanged;

  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  SharedPreferences? _sp;

  SettingsController() : super(const AppPreferencesState());

  String get currentBackendBaseUrl => state.backendBaseUrl;

  AppPreferencesState get current => state;

  /// Kabhi throw nahi karta (v3.7.0 stuck-fix): koi bhi storage
  /// galti ho toh defaults ke saath aage badho, app khulna sabse
  /// pehle hai. Secure-storage (Keystore) read alag se timeout +
  /// try/catch mein hai — woh atke/fail ho toh sirf PAT display
  /// band rahega, baaki pasand load ho jayegi.
  Future<void> init() async {
    try {
      await _initInternal();
    } catch (e) {
      debugPrint('KadakStore: settings init fail, defaults chalenge: $e');
    }
  }

  Future<void> _initInternal() async {
    _sp = await SharedPreferences.getInstance();
    ThemeStudioConfig theme = const ThemeStudioConfig();
    final themeRaw = _sp?.getString(_themeKey);
    if (themeRaw != null) {
      try {
        theme = ThemeStudioConfig.fromJson(
          jsonDecode(themeRaw) as Map<String, dynamic>,
        );
      } catch (e) {
        // Kharab JSON chup-chaap default se overwrite na ho: raw backup
        // key mein rakho taaki pasand kabhi recover ho sake.
        debugPrint('KadakStore: saved theme parse fail, backup rakha: $e');
        await _sp?.setString(_themeBackupKey, themeRaw);
      }
    }

    Map<String, dynamic> prefsMap = {};
    final prefsRaw = _sp?.getString(_prefsKey);
    if (prefsRaw != null) {
      try {
        prefsMap = jsonDecode(prefsRaw) as Map<String, dynamic>;
      } catch (e) {
        // Prefs kharab ho toh themeUpdatedAtMs kho jaata tha aur stale
        // cloud local pasand kuchal sakta tha — raw backup rakho.
        debugPrint('KadakStore: saved prefs parse fail, backup rakha: $e');
        await _sp?.setString('${_prefsKey}_backup', prefsRaw);
      }
    }

    String? pat;
    try {
      pat = await _secure
          .read(key: _patKey)
          .timeout(const Duration(milliseconds: 500));
    } catch (e) {
      debugPrint('KadakStore: secure storage read fail (PAT skip): $e');
      pat = null;
    }
    state = AppPreferencesState(
      theme: theme,
      themeUpdatedAtMs: (prefsMap['themeUpdatedAtMs'] as num?)?.toInt() ?? 0,
      onboardingCompleted: prefsMap['onboardingCompleted'] == true,
      permissionSetupCompleted: prefsMap['permissionSetupCompleted'] == true,
      askedNotificationPermission:
          prefsMap['askedNotificationPermission'] == true,
      askedMediaPermission: prefsMap['askedMediaPermission'] == true,
      wifiOnlyDownloads: prefsMap['wifiOnlyDownloads'] == true,
      // Phase 9 QA: kharab prefs (0/99) queue rok ya phaila sakte
      // the — asal seema 1–3 hi hai jo Settings deta hai.
      maxConcurrentDownloads:
          ((prefsMap['maxConcurrentDownloads'] as num?)?.toInt() ?? 2).clamp(
            1,
            3,
          ),
      autoVerifySha256: prefsMap['autoVerifySha256'] != false,
      autoCheckSelfUpdates: prefsMap['autoCheckSelfUpdates'] != false,
      downloadNotifications: prefsMap['downloadNotifications'] != false,
      hapticFeedback: prefsMap['hapticFeedback'] != false,
      showIntroAnimation: prefsMap['showIntroAnimation'] != false,
      autoCleanInstallerApks: prefsMap['autoCleanInstallerApks'] == true,
      dailyDigestNotifications: prefsMap['dailyDigestNotifications'] != false,
      showStartupBanners: prefsMap['showStartupBanners'] != false,
      shizukuPreferred: prefsMap['shizukuPreferred'] == true,
      performanceMode: KadakPerformanceMode.fromName(
        prefsMap['performanceMode']?.toString(),
      ),
      downloadMirror:
          const {
            'direct',
            'ghproxy',
            'kkgithub',
          }.contains(prefsMap['downloadMirror']?.toString())
          ? prefsMap['downloadMirror'].toString()
          : 'direct',
      backendBaseUrl:
          prefsMap['backendBaseUrl']?.toString() ?? AppConfig.defaultBackendUrl,
      rememberedEmail: prefsMap['rememberedEmail']?.toString() ?? '',
      dismissedSelfUpdateTag: prefsMap['dismissedSelfUpdateTag']?.toString(),
      dismissedSelfUpdateAtMs:
          (prefsMap['dismissedSelfUpdateAtMs'] as num?)?.toInt() ?? 0,
      frozenWinterV311Applied: prefsMap['frozenWinterV311Applied'] == true,
      hasGithubPat: pat != null && pat.isNotEmpty,
      githubPatMasked: (pat != null && pat.length > 8)
          ? '${pat.substring(0, 4)}••••${pat.substring(pat.length - 4)}'
          : null,
    );

    // v3.11.0 Frozen Winter: update/fresh-install par EK BAAR default
    // winter ON (Heavy Frost + Frozen Pill). Uske baad user jo chune
    // wahi rahega — flag set hone ke baad migration kabhi nahi chalti.
    if (!state.frozenWinterV311Applied) {
      final migrated = frozenWinterV311Theme(state.theme);
      final now = DateTime.now().millisecondsSinceEpoch;
      final ts = now > state.themeUpdatedAtMs
          ? now
          : state.themeUpdatedAtMs + 1;
      state = state.copyWith(
        theme: migrated,
        themeUpdatedAtMs: ts,
        frozenWinterV311Applied: true,
      );
      try {
        await _persistPrefs();
      } catch (e) {
        debugPrint('KadakStore: frozen winter migration persist fail: $e');
      }
      // Cloud sync hook (agar set ho) — stale cloud purani pasand
      // wapas na laaye, isliye timestamp bhi naya hai.
      onThemeChanged?.call(migrated, ts);
    }
  }

  Future<void> _persistPrefs() async {
    _sp ??= await SharedPreferences.getInstance();
    await _sp?.setString(_themeKey, jsonEncode(state.theme.toJson()));
    await _sp?.setString(
      _prefsKey,
      jsonEncode({
        'themeUpdatedAtMs': state.themeUpdatedAtMs,
        'onboardingCompleted': state.onboardingCompleted,
        'permissionSetupCompleted': state.permissionSetupCompleted,
        'askedNotificationPermission': state.askedNotificationPermission,
        'askedMediaPermission': state.askedMediaPermission,
        'wifiOnlyDownloads': state.wifiOnlyDownloads,
        'maxConcurrentDownloads': state.maxConcurrentDownloads,
        'autoVerifySha256': state.autoVerifySha256,
        'autoCheckSelfUpdates': state.autoCheckSelfUpdates,
        'downloadNotifications': state.downloadNotifications,
        'hapticFeedback': state.hapticFeedback,
        'showIntroAnimation': state.showIntroAnimation,
        'autoCleanInstallerApks': state.autoCleanInstallerApks,
        'dailyDigestNotifications': state.dailyDigestNotifications,
        'showStartupBanners': state.showStartupBanners,
        'shizukuPreferred': state.shizukuPreferred,
        'performanceMode': state.performanceMode.name,
        'downloadMirror': state.downloadMirror,
        'backendBaseUrl': state.backendBaseUrl,
        'rememberedEmail': state.rememberedEmail,
        'dismissedSelfUpdateTag': state.dismissedSelfUpdateTag,
        'dismissedSelfUpdateAtMs': state.dismissedSelfUpdateAtMs,
        'frozenWinterV311Applied': state.frozenWinterV311Applied,
      }),
    );
  }

  /// Remote theme tabhi laagu ho jab woh sach mein local se naya ho.
  /// Remote par timestamp na ho (purana cloud data) toh sirf tab
  /// laagu karo jab local kabhi badla hi na ho — warna stale cloud
  /// restart par nayi local pasand kuchal deta tha (asli persist bug).
  static bool shouldApplyRemoteTheme({
    required int localUpdatedAtMs,
    required int? remoteUpdatedAtMs,
  }) {
    if (remoteUpdatedAtMs == null || remoteUpdatedAtMs <= 0) {
      return localUpdatedAtMs <= 0;
    }
    return remoteUpdatedAtMs > localUpdatedAtMs;
  }

  Future<void> updateTheme(
    ThemeStudioConfig next, {
    int? updatedAtMs,
    bool fromRemote = false,
  }) async {
    // Monotonic timestamp: dusre device ki ghadi aage ho (future ts)
    // ya ek hi ms mein do change hon, toh bhi naya change purane se
    // bada ts lega — warna restart par purana remote jeet jaata tha.
    final now = DateTime.now().millisecondsSinceEpoch;
    final ts =
        updatedAtMs ??
        (now > state.themeUpdatedAtMs ? now : state.themeUpdatedAtMs + 1);
    state = state.copyWith(theme: next, themeUpdatedAtMs: ts);
    try {
      await _persistPrefs();
    } catch (e) {
      // Persist fail ho toh bhi cloud sync hook chale; state laagu hai
      // aur agla change dobara persist kar dega. Pehle exception
      // unawaited callers mein unhandled error banta tha.
      debugPrint('KadakStore: theme persist fail: $e');
    }
    if (!fromRemote) onThemeChanged?.call(next, ts);
  }

  /// Latest config par transform — build-time stale `config.copyWith`
  /// dusri pasand clobber kar sakta tha (cloud fetch/slider ke beech
  /// tap). Saare handlers isi se guzrein.
  Future<void> updateThemeTransform(
    ThemeStudioConfig Function(ThemeStudioConfig current) transform,
  ) => updateTheme(transform(state.theme));

  /// Startup/login merge: remote naya ho toh laagu, warna false
  /// (caller local pasand cloud par push karega).
  Future<bool> applyRemoteThemeIfNewer(
    ThemeStudioConfig remote,
    int? remoteUpdatedAtMs,
  ) async {
    if (!shouldApplyRemoteTheme(
      localUpdatedAtMs: state.themeUpdatedAtMs,
      remoteUpdatedAtMs: remoteUpdatedAtMs,
    )) {
      return false;
    }
    await updateTheme(
      remote,
      updatedAtMs: (remoteUpdatedAtMs != null && remoteUpdatedAtMs > 0)
          ? remoteUpdatedAtMs
          : state.themeUpdatedAtMs,
      fromRemote: true,
    );
    return true;
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingCompleted: true);
    await _persistPrefs();
  }

  Future<void> completePermissionSetup() async {
    state = state.copyWith(permissionSetupCompleted: true);
    await _persistPrefs();
  }

  Future<void> markPermissionAsked({
    bool notifications = false,
    bool media = false,
  }) async {
    state = state.copyWith(
      askedNotificationPermission: notifications
          ? true
          : state.askedNotificationPermission,
      askedMediaPermission: media ? true : state.askedMediaPermission,
    );
    await _persistPrefs();
  }

  Future<void> updateSettings({
    bool? wifiOnlyDownloads,
    int? maxConcurrentDownloads,
    bool? autoVerifySha256,
    bool? autoCheckSelfUpdates,
    bool? downloadNotifications,
    bool? hapticFeedback,
    bool? showIntroAnimation,
    bool? autoCleanInstallerApks,
    bool? dailyDigestNotifications,
    bool? showStartupBanners,
    bool? shizukuPreferred,
    KadakPerformanceMode? performanceMode,
    String? downloadMirror,
    String? backendBaseUrl,
    String? rememberedEmail,
    String? Function()? dismissedSelfUpdateTag,
    int? dismissedSelfUpdateAtMs,
  }) async {
    state = state.copyWith(
      wifiOnlyDownloads: wifiOnlyDownloads,
      maxConcurrentDownloads: maxConcurrentDownloads,
      autoVerifySha256: autoVerifySha256,
      autoCheckSelfUpdates: autoCheckSelfUpdates,
      downloadNotifications: downloadNotifications,
      hapticFeedback: hapticFeedback,
      showIntroAnimation: showIntroAnimation,
      autoCleanInstallerApks: autoCleanInstallerApks,
      dailyDigestNotifications: dailyDigestNotifications,
      showStartupBanners: showStartupBanners,
      shizukuPreferred: shizukuPreferred,
      performanceMode: performanceMode,
      downloadMirror: downloadMirror,
      backendBaseUrl: backendBaseUrl?.trim(),
      rememberedEmail: rememberedEmail?.trim(),
      dismissedSelfUpdateTag: dismissedSelfUpdateTag,
      dismissedSelfUpdateAtMs: dismissedSelfUpdateAtMs,
    );
    await _persistPrefs();
  }

  Future<void> setGithubPat(String? token) async {
    final trimmed = token?.trim() ?? '';
    if (trimmed.isEmpty) {
      await _secure.delete(key: _patKey);
      state = state.copyWith(hasGithubPat: false, githubPatMasked: () => null);
    } else {
      await _secure.write(key: _patKey, value: trimmed);
      final masked = trimmed.length > 8
          ? '${trimmed.substring(0, 4)}••••${trimmed.substring(trimmed.length - 4)}'
          : '••••';
      state = state.copyWith(hasGithubPat: true, githubPatMasked: () => masked);
    }
  }

  Future<String?> readGithubPat() => _secure.read(key: _patKey);

  Future<void> saveJwtTokens(String access, String refresh) async {
    await _secure.write(key: _jwtAccessKey, value: access);
    await _secure.write(key: _jwtRefreshKey, value: refresh);
  }

  Future<({String? access, String? refresh})> readJwtTokens() async {
    final a = await _secure.read(key: _jwtAccessKey);
    final r = await _secure.read(key: _jwtRefreshKey);
    return (access: a, refresh: r);
  }

  Future<void> clearJwtTokens() async {
    await _secure.delete(key: _jwtAccessKey);
    await _secure.delete(key: _jwtRefreshKey);
  }
}

/// v3.11.0 one-time migration ka theme transform (shudh function,
/// test hota hai). Character theme clear hota hai warna character
/// palette winter ko dhak deti aur look aadha frozen lagta — user
/// Settings se character kabhi bhi wapas chun sakta hai. Baaki saari
/// pasand (language, greeting, downloads, animation...) untouched.
ThemeStudioConfig frozenWinterV311Theme(ThemeStudioConfig current) =>
    current.copyWith(
      premiumColorTheme: PremiumColorTheme.liquidGlass,
      winterVariant: WinterVariant.heavyFrost,
      navDesign: NavDesign.floatingDetached,
      navDesignChosen: true,
      characterTheme: () => null,
    );
