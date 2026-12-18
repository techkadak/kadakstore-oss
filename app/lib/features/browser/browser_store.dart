import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'browser_models.dart';

/// Persistent storage for Miku Browser: settings, history, bookmarks,
/// homepage shortcuts, downloads and the open-tab session. Uses the app's
/// existing SharedPreferences store (same as AppPreferencesState).
class BrowserStore {
  static const _kSettings = 'miku_browser_settings_v1';
  static const _kHistory = 'miku_browser_history_v1';
  static const _kBookmarks = 'miku_browser_bookmarks_v1';
  static const _kShortcuts = 'miku_browser_shortcuts_v1';
  static const _kDownloads = 'miku_browser_downloads_v1';
  static const _kSession = 'miku_browser_session_v1';
  static const _kBlockedCount = 'miku_browser_blocked_count_v1';
  static const _kAllowlist = 'miku_browser_allowlist_v1';

  SharedPreferences? _sp;

  Future<SharedPreferences> get _prefs async =>
      _sp ??= await SharedPreferences.getInstance();

  Future<BrowserSettings> loadSettings() async {
    final sp = await _prefs;
    final raw = sp.getString(_kSettings);
    if (raw == null) return const BrowserSettings();
    try {
      return BrowserSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const BrowserSettings();
    }
  }

  Future<void> saveSettings(BrowserSettings settings) async {
    final sp = await _prefs;
    await sp.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  Future<List<BrowserHistoryEntry>> loadHistory() async {
    final sp = await _prefs;
    return _decodeList(sp.getString(_kHistory), BrowserHistoryEntry.fromJson);
  }

  Future<void> saveHistory(List<BrowserHistoryEntry> history) async {
    final sp = await _prefs;
    // Cap history so storage stays bounded.
    final capped = history.take(1000).toList();
    await sp.setString(
      _kHistory,
      jsonEncode(capped.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<BrowserBookmark>> loadBookmarks() async {
    final sp = await _prefs;
    return _decodeList(sp.getString(_kBookmarks), BrowserBookmark.fromJson);
  }

  Future<void> saveBookmarks(List<BrowserBookmark> bookmarks) async {
    final sp = await _prefs;
    await sp.setString(
      _kBookmarks,
      jsonEncode(bookmarks.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<BrowserShortcut>> loadShortcuts() async {
    final sp = await _prefs;
    final raw = sp.getString(_kShortcuts);
    if (raw == null) return List.of(kDefaultShortcuts);
    return _decodeList(raw, BrowserShortcut.fromJson);
  }

  Future<void> saveShortcuts(List<BrowserShortcut> shortcuts) async {
    final sp = await _prefs;
    await sp.setString(
      _kShortcuts,
      jsonEncode(shortcuts.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<BrowserDownload>> loadDownloads() async {
    final sp = await _prefs;
    final list = _decodeList(
      sp.getString(_kDownloads),
      BrowserDownload.fromJson,
    );
    // A download that was mid-flight when the app died is resumable, shown
    // as paused rather than pretending it is still running.
    return list
        .map(
          (d) => d.status == BrowserDownloadStatus.downloading
              ? d.copyWith(status: BrowserDownloadStatus.paused)
              : d,
        )
        .toList();
  }

  Future<void> saveDownloads(List<BrowserDownload> downloads) async {
    final sp = await _prefs;
    await sp.setString(
      _kDownloads,
      jsonEncode(downloads.map((e) => e.toJson()).toList()),
    );
  }

  /// Open normal-tab URLs for session restore (private tabs never saved).
  Future<List<String>> loadSession() async {
    final sp = await _prefs;
    return sp.getStringList(_kSession) ?? const [];
  }

  Future<void> saveSession(List<String> urls) async {
    final sp = await _prefs;
    await sp.setStringList(_kSession, urls);
  }

  Future<int> loadBlockedCount() async {
    final sp = await _prefs;
    return sp.getInt(_kBlockedCount) ?? 0;
  }

  Future<void> saveBlockedCount(int count) async {
    final sp = await _prefs;
    await sp.setInt(_kBlockedCount, count);
  }

  Future<Set<String>> loadAllowlist() async {
    final sp = await _prefs;
    return (sp.getStringList(_kAllowlist) ?? const []).toSet();
  }

  Future<void> saveAllowlist(Set<String> allowlist) async {
    final sp = await _prefs;
    await sp.setStringList(_kAllowlist, allowlist.toList());
  }

  List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().map(fromJson).toList();
    } catch (_) {
      return [];
    }
  }
}
