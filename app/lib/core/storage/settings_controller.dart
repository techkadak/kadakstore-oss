import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/theme_models.dart';

class AppPreferencesState {
  final ThemeStudioConfig theme;
  final bool onboardingCompleted;
  final bool wifiOnlyDownloads;
  final int maxConcurrentDownloads;
  final bool autoVerifySha256;
  final bool autoCheckSelfUpdates;
  final bool downloadNotifications;
  final bool hapticFeedback;
  final bool showIntroAnimation;
  final bool autoCleanInstallerApks;
  final bool dailyDigestNotifications;
  final bool showStartupBanners;
  final bool shizukuPreferred;
  final KadakPerformanceMode performanceMode;
  final String downloadMirror; // direct | ghproxy | kkgithub
  final String backendBaseUrl;
  final String rememberedEmail;
  final bool hasGithubPat;
  final String? githubPatMasked;

  const AppPreferencesState({
    this.theme = const ThemeStudioConfig(),
    this.onboardingCompleted = false,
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
    this.hasGithubPat = false,
    this.githubPatMasked,
  });

  AppPreferencesState copyWith({
    ThemeStudioConfig? theme,
    bool? onboardingCompleted,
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
    bool? hasGithubPat,
    String? Function()? githubPatMasked,
  }) {
    return AppPreferencesState(
      theme: theme ?? this.theme,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      wifiOnlyDownloads: wifiOnlyDownloads ?? this.wifiOnlyDownloads,
      maxConcurrentDownloads: maxConcurrentDownloads ?? this.maxConcurrentDownloads,
      autoVerifySha256: autoVerifySha256 ?? this.autoVerifySha256,
      autoCheckSelfUpdates: autoCheckSelfUpdates ?? this.autoCheckSelfUpdates,
      downloadNotifications: downloadNotifications ?? this.downloadNotifications,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      showIntroAnimation: showIntroAnimation ?? this.showIntroAnimation,
      autoCleanInstallerApks: autoCleanInstallerApks ?? this.autoCleanInstallerApks,
      dailyDigestNotifications: dailyDigestNotifications ?? this.dailyDigestNotifications,
      showStartupBanners: showStartupBanners ?? this.showStartupBanners,
      shizukuPreferred: shizukuPreferred ?? this.shizukuPreferred,
      performanceMode: performanceMode ?? this.performanceMode,
      downloadMirror: downloadMirror ?? this.downloadMirror,
      backendBaseUrl: backendBaseUrl ?? this.backendBaseUrl,
      rememberedEmail: rememberedEmail ?? this.rememberedEmail,
      hasGithubPat: hasGithubPat ?? this.hasGithubPat,
      githubPatMasked: githubPatMasked != null ? githubPatMasked() : this.githubPatMasked,
    );
  }
}

class SettingsController extends StateNotifier<AppPreferencesState> {
  static const _themeKey = 'kadak_theme_studio_v1';
  static const _prefsKey = 'kadak_app_prefs_v1';
  static const _patKey = 'kadak_github_pat';
  static const _jwtAccessKey = 'kadak_jwt_access';
  static const _jwtRefreshKey = 'kadak_jwt_refresh';

  final FlutterSecureStorage _secure = const FlutterSecureStorage();
  SharedPreferences? _sp;

  SettingsController() : super(const AppPreferencesState());

  String get currentBackendBaseUrl => state.backendBaseUrl;

  Future<void> init() async {
    _sp = await SharedPreferences.getInstance();
    ThemeStudioConfig theme = const ThemeStudioConfig();
    final themeRaw = _sp?.getString(_themeKey);
    if (themeRaw != null) {
      try {
        theme = ThemeStudioConfig.fromJson(jsonDecode(themeRaw) as Map<String, dynamic>);
      } catch (_) {}
    }

    Map<String, dynamic> prefsMap = {};
    final prefsRaw = _sp?.getString(_prefsKey);
    if (prefsRaw != null) {
      try {
        prefsMap = jsonDecode(prefsRaw) as Map<String, dynamic>;
      } catch (_) {}
    }

    final pat = await _secure.read(key: _patKey);
    state = AppPreferencesState(
      theme: theme,
      onboardingCompleted: prefsMap['onboardingCompleted'] == true,
      wifiOnlyDownloads: prefsMap['wifiOnlyDownloads'] == true,
      maxConcurrentDownloads: (prefsMap['maxConcurrentDownloads'] as num?)?.toInt() ?? 2,
      autoVerifySha256: prefsMap['autoVerifySha256'] != false,
      autoCheckSelfUpdates: prefsMap['autoCheckSelfUpdates'] != false,
      downloadNotifications: prefsMap['downloadNotifications'] != false,
      hapticFeedback: prefsMap['hapticFeedback'] != false,
      showIntroAnimation: prefsMap['showIntroAnimation'] != false,
      autoCleanInstallerApks: prefsMap['autoCleanInstallerApks'] == true,
      dailyDigestNotifications: prefsMap['dailyDigestNotifications'] != false,
      showStartupBanners: prefsMap['showStartupBanners'] != false,
      shizukuPreferred: prefsMap['shizukuPreferred'] == true,
      performanceMode: KadakPerformanceMode.fromName(prefsMap['performanceMode']?.toString()),
      downloadMirror: prefsMap['downloadMirror']?.toString() ?? 'direct',
      backendBaseUrl: prefsMap['backendBaseUrl']?.toString() ?? AppConfig.defaultBackendUrl,
      rememberedEmail: prefsMap['rememberedEmail']?.toString() ?? '',
      hasGithubPat: pat != null && pat.isNotEmpty,
      githubPatMasked: (pat != null && pat.length > 8) ? '${pat.substring(0, 4)}••••${pat.substring(pat.length - 4)}' : null,
    );
  }

  Future<void> _persistPrefs() async {
    _sp ??= await SharedPreferences.getInstance();
    await _sp?.setString(_themeKey, jsonEncode(state.theme.toJson()));
    await _sp?.setString(
      _prefsKey,
      jsonEncode({
        'onboardingCompleted': state.onboardingCompleted,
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
      }),
    );
  }

  Future<void> updateTheme(ThemeStudioConfig next) async {
    state = state.copyWith(theme: next);
    await _persistPrefs();
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingCompleted: true);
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
