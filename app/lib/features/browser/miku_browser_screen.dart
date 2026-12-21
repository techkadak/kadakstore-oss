import 'dart:async';
import '../../core/widgets/kadak_image_cache.dart';
import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/kadak_theme.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/widgets/kadak_empty_state.dart';
import 'browser_models.dart';
import 'browser_store.dart';
import 'browser_system_ui.dart';

/// Miku Browser — KadakStore's integrated premium browser tab.
///
/// Engine: Android System WebView via flutter_inappwebview (real HTML5/CSS/
/// JS/WebAssembly rendering, cookies, DOM storage, IndexedDB, service
/// workers, HTML5 media, file upload/download hooks). The browser UI is
/// driven by KadakStore's premium theme tokens, so every colour/anime
/// theme restyles it in its own andaaz.
///
/// Honest platform limits (also shown in Browser Settings > About):
/// Android WebView shares one cookie/process store per app, so private
/// tabs cannot be perfectly isolated like a desktop browser profile;
/// the built-in blocker uses a curated domain list, not full EasyList;
/// Do-Not-Track is sent on the initial request of each navigation we
/// start ourselves.
class MikuBrowserScreen extends StatefulWidget {
  const MikuBrowserScreen({super.key});

  @override
  State<MikuBrowserScreen> createState() => _MikuBrowserScreenState();
}

class _BrowserTab {
  final String id;
  final bool isPrivate;
  bool isHome;
  bool pinned = false;
  bool desktopMode;
  String? errorMessage;
  Uint8List? preview;
  InAppWebViewController? controller;
  PullToRefreshController? pullToRefresh;
  FindInteractionController? _findController;

  /// Lazily created: a home tab needs no WebView platform objects.
  FindInteractionController get findController =>
      _findController ??= FindInteractionController(
        onFindResultReceived:
            (controller, activeMatchOrdinal, numberOfMatches, isDoneCounting) {
              if (_notifiersDisposed) return;
              findNotifier.value = (
                active: numberOfMatches == 0 ? 0 : activeMatchOrdinal + 1,
                matches: numberOfMatches,
              );
            },
      );

  /// Stable key so rotation / tab-list changes never recreate the platform
  /// WebView for a live tab.
  final GlobalKey webViewKey = GlobalKey();

  // Frequently-changing page state lives in notifiers so WebView callbacks
  // (progress ticks, URL/title changes) rebuild only the small widget that
  // displays them instead of the whole browser screen. The plain
  // getters/setters keep call sites simple; setters no-op on equal values.
  final ValueNotifier<String> urlNotifier;
  final ValueNotifier<String> titleNotifier = ValueNotifier('');
  final ValueNotifier<int> progressNotifier = ValueNotifier(0);
  final ValueNotifier<bool> loadingNotifier = ValueNotifier(false);
  final ValueNotifier<bool> canBackNotifier = ValueNotifier(false);
  final ValueNotifier<bool> canForwardNotifier = ValueNotifier(false);
  final ValueNotifier<({int active, int matches})> findNotifier = ValueNotifier(
    (active: 0, matches: 0),
  );

  // --- WebView memory manager (LRU hibernation) state ---
  /// True when this tab's WebView has been disposed to save memory. URL,
  /// title, favicon (derived from URL) and scroll position are preserved;
  /// the page reloads lazily when the tab is reopened.
  bool hibernated = false;
  int lastUsedSeq = 0;
  int scrollX = 0;
  int scrollY = 0;
  bool restoreScrollPending = false;

  _BrowserTab({
    required this.id,
    required this.isPrivate,
    required this.isHome,
    required String url,
    required this.desktopMode,
  }) : urlNotifier = ValueNotifier(url);

  String get url => urlNotifier.value;
  set url(String value) {
    if (!_notifiersDisposed && urlNotifier.value != value) {
      urlNotifier.value = value;
    }
  }

  String get title => titleNotifier.value;
  set title(String value) {
    if (!_notifiersDisposed && titleNotifier.value != value) {
      titleNotifier.value = value;
    }
  }

  int get progress => progressNotifier.value;
  set progress(int value) {
    if (!_notifiersDisposed && progressNotifier.value != value) {
      progressNotifier.value = value;
    }
  }

  bool get loading => loadingNotifier.value;
  set loading(bool value) {
    if (!_notifiersDisposed && loadingNotifier.value != value) {
      loadingNotifier.value = value;
    }
  }

  bool get canBack => canBackNotifier.value;
  set canBack(bool value) {
    if (!_notifiersDisposed && canBackNotifier.value != value) {
      canBackNotifier.value = value;
    }
  }

  bool get canForward => canForwardNotifier.value;
  set canForward(bool value) {
    if (!_notifiersDisposed && canForwardNotifier.value != value) {
      canForwardNotifier.value = value;
    }
  }

  bool get hasLiveWebView => !isHome && !hibernated;

  bool _notifiersDisposed = false;

  void disposeNotifiers() {
    if (_notifiersDisposed) return;
    _notifiersDisposed = true;
    urlNotifier.dispose();
    titleNotifier.dispose();
    progressNotifier.dispose();
    loadingNotifier.dispose();
    canBackNotifier.dispose();
    canForwardNotifier.dispose();
    findNotifier.dispose();
  }
}

/// In-memory-only context for a download started from a page. The cookie
/// header is never persisted and never logged; it only lives here so a
/// paused download can resume within the same app session.
class _DownloadContext {
  final String? referer;
  final String? cookieHeader;
  const _DownloadContext({this.referer, this.cookieHeader});
}

class _MikuBrowserScreenState extends State<MikuBrowserScreen>
    with WidgetsBindingObserver {
  final BrowserStore _store = BrowserStore();
  final Dio _dio = Dio();
  final TextEditingController _addressCtrl = TextEditingController();
  final FocusNode _addressFocus = FocusNode();
  final SpeechToText _speech = SpeechToText();

  BrowserSettings _settings = const BrowserSettings();
  List<BrowserHistoryEntry> _history = [];
  List<BrowserBookmark> _bookmarks = [];
  List<BrowserShortcut> _shortcuts = List.of(kDefaultShortcuts);
  List<BrowserDownload> _downloads = [];
  Set<String> _allowlist = {};
  List<SitePermissionRule> _sitePermissions = [];

  static const MethodChannel _platformChannel = MethodChannel(
    'com.techkadak.kadakstore/platform',
  );
  int _blockedCount = 0;
  int _blockedThisSession = 0;

  final List<_BrowserTab> _tabs = [];
  final List<String> _closedTabUrls = [];
  int _activeTab = 0;
  int _tabSeq = 0;
  bool _ready = false;

  // Isolated UI state: these change from WebView callbacks / timers /
  // download chunks and must not rebuild the whole screen.
  final ValueNotifier<bool> _toolbarVisible = ValueNotifier(true);
  final ValueNotifier<bool> _fullscreen = ValueNotifier(false);
  final ValueNotifier<List<String>> _suggestions = ValueNotifier(const []);
  final ValueNotifier<String?> _clipboardUrl = ValueNotifier(null);
  final ValueNotifier<DateTime> _clock = ValueNotifier(DateTime.now());
  final ValueNotifier<bool> _addressFocused = ValueNotifier(false);
  final ValueNotifier<bool> _addressHasText = ValueNotifier(false);
  final ValueNotifier<List<BrowserDownload>> _downloadsUi = ValueNotifier(
    const [],
  );

  Timer? _clockTimer;
  Timer? _suggestionTimer;
  Timer? _sessionTimer;
  int _suggestionSeq = 0;
  CancelToken? _suggestionToken;
  final Map<String, List<String>> _suggestionCache = {};
  int _useSeq = 0;
  Brightness _lastBrightness = Brightness.dark;
  final Map<String, CancelToken> _downloadTokens = {};
  final Map<String, double> _downloadSpeeds = {};
  final Map<String, _DownloadContext> _downloadContexts = {};
  final Map<String, int> _downloadUiLastMs = {};

  /// Max simultaneously-live WebViews (active tab + most recent inactive
  /// ones). Beyond this, least-recently-used inactive tabs hibernate.
  static const int _maxLiveWebViews = 4;

  /// Active tab. Only call after [_ready] (build/menu code); async or
  /// callback code must use [_tabOrNull] so nothing crashes before init
  /// has created the first tab.
  _BrowserTab get _tab => _tabs[_activeTab.clamp(0, _tabs.length - 1)];

  _BrowserTab? get _tabOrNull =>
      _tabs.isEmpty ? null : _tabs[_activeTab.clamp(0, _tabs.length - 1)];

  /// Debug-only error log. Logs the operation and error type only — never
  /// URLs, cookies, headers or other secrets an exception might embed.
  void _logError(String operation, Object error) {
    debugPrint('[MikuBrowser] $operation failed (${error.runtimeType})');
  }

  /// All browser bottom sheets go through here so they stay width-
  /// constrained on landscape/tablet instead of stretching full-width.
  Future<T?> _showBrowserSheet<T>({
    required WidgetBuilder builder,
    bool isScrollControlled = false,
    double maxWidth = 640,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      constraints: BoxConstraints(maxWidth: maxWidth),
      builder: builder,
    );
  }

  static const String _desktopUa =
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/131.0.0.0 Safari/537.36 MikuBrowser/1.0';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _addressFocus.addListener(() {
      _addressFocused.value = _addressFocus.hasFocus;
      if (_addressFocus.hasFocus) {
        _addressCtrl.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _addressCtrl.text.length,
        );
        unawaited(_checkClipboard());
      } else {
        _cancelSuggestions();
      }
    });
    _addressCtrl.addListener(() {
      final hasText = _addressCtrl.text.isNotEmpty;
      if (_addressHasText.value != hasText) _addressHasText.value = hasText;
    });
    unawaited(_init());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    _suggestionTimer?.cancel();
    _sessionTimer?.cancel();
    _suggestionToken?.cancel('disposed');
    unawaited(_store.flushHistory());
    if (_fullscreen.value) {
      unawaited(BrowserSystemUi.exitFullscreen(brightness: _lastBrightness));
    }
    for (final token in _downloadTokens.values) {
      token.cancel('disposed');
    }
    unawaited(_speech.stop());
    _addressCtrl.dispose();
    _addressFocus.dispose();
    _toolbarVisible.dispose();
    _fullscreen.dispose();
    _suggestions.dispose();
    _clipboardUrl.dispose();
    _clock.dispose();
    _addressFocused.dispose();
    _addressHasText.dispose();
    _downloadsUi.dispose();
    for (final tab in _tabs) {
      tab.disposeNotifiers();
    }
    super.dispose();
  }

  /// The 20s homepage clock only ticks while a homepage is actually the
  /// visible tab; it used to rebuild the whole screen forever (the shell
  /// keeps this branch alive even when another app tab is showing).
  void _syncClockTimer() {
    final homepageVisible = _ready && (_tabOrNull?.isHome ?? false);
    if (homepageVisible) {
      _clock.value = DateTime.now();
      _clockTimer ??= Timer.periodic(const Duration(seconds: 20), (_) {
        _clock.value = DateTime.now();
      });
    } else {
      _clockTimer?.cancel();
      _clockTimer = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _sessionTimer?.cancel();
      unawaited(_saveSession());
      unawaited(_store.flushHistory());
    }
  }

  Future<void> _init() async {
    _settings = await _store.loadSettings();
    _history = await _store.loadHistory();
    _bookmarks = await _store.loadBookmarks();
    _shortcuts = await _store.loadShortcuts();
    _downloads = await _store.loadDownloads();
    _allowlist = await _store.loadAllowlist();
    _sitePermissions = await _store.loadSitePermissions();
    _blockedCount = await _store.loadBlockedCount();
    final session = _settings.restoreSession
        ? await _store.loadSession()
        : const <String>[];
    if (session.isEmpty) {
      _tabs.add(_newTab(isPrivate: false, isHome: true, url: 'about:blank'));
    } else {
      for (final url in session.take(10)) {
        _tabs.add(
          _newTab(isPrivate: false, isHome: url == 'about:blank', url: url),
        );
      }
      // Lazy session restore: only the active tab instantiates a WebView;
      // the rest stay hibernated until first opened, instead of spawning
      // up to 10 live WebViews at once.
      for (var i = 1; i < _tabs.length; i++) {
        if (!_tabs[i].isHome) _tabs[i].hibernated = true;
      }
    }
    _downloadsUi.value = List.unmodifiable(_downloads);
    if (!mounted) return;
    setState(() => _ready = true);
    _touchTab(_tab);
    _syncAddressBar();
    _syncClockTimer();
    unawaited(_checkClipboard());
  }

  _BrowserTab _newTab({
    required bool isPrivate,
    required bool isHome,
    required String url,
  }) {
    return _BrowserTab(
      id: 'tab-${_tabSeq++}',
      isPrivate: isPrivate,
      isHome: isHome,
      url: url,
      desktopMode: _settings.desktopModeDefault,
    );
  }

  Future<void> _saveSession() async {
    if (!_settings.restoreSession) return;
    await _store.saveSession(
      _tabs.where((t) => !t.isPrivate).map((t) => t.url).toList(),
    );
  }

  /// Debounced session save for frequent events (page load stop); explicit
  /// tab open/close and app-pause still save immediately.
  void _scheduleSaveSession() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer(
      const Duration(milliseconds: 800),
      () => unawaited(_saveSession()),
    );
  }

  void _touchTab(_BrowserTab tab) {
    tab.lastUsedSeq = ++_useSeq;
  }

  /// Enforces the live-WebView budget: keeps the active tab plus the most
  /// recently used inactive tabs live, hibernates the rest (disposing
  /// their WebViews). The active tab is never hibernated.
  Future<void> _enforceWebViewBudget() async {
    final live = _tabs.where((t) => t.hasLiveWebView).toList()
      ..sort((a, b) => b.lastUsedSeq.compareTo(a.lastUsedSeq));
    if (live.length <= _maxLiveWebViews) return;
    final active = _tabOrNull;
    final keep = <_BrowserTab>{
      if (active != null && active.hasLiveWebView) active,
    };
    for (final tab in live) {
      if (keep.length >= _maxLiveWebViews) break;
      keep.add(tab);
    }
    final victims = live.where((t) => !keep.contains(t)).toList();
    if (victims.isEmpty) return;
    // Preserve scroll (and a preview for the tab overview) before the
    // WebView leaves the tree.
    for (final tab in victims) {
      try {
        tab.scrollX = await tab.controller?.getScrollX() ?? tab.scrollX;
        tab.scrollY = await tab.controller?.getScrollY() ?? tab.scrollY;
      } catch (e) {
        _logError('hibernate scroll capture', e);
      }
      await _capturePreview(tab);
    }
    if (!mounted) return;
    // Re-check after the awaits: a victim may have become active meanwhile.
    final stillVictims = victims
        .where((t) => t.hasLiveWebView && !identical(t, _tabOrNull))
        .toList();
    if (stillVictims.isEmpty) return;
    setState(() {
      for (final tab in stillVictims) {
        tab.hibernated = true;
        tab.restoreScrollPending = tab.scrollX > 0 || tab.scrollY > 0;
        tab.controller = null;
        tab.loading = false;
      }
    });
  }

  /// Wakes a hibernated tab (its WebView is recreated and reloads the
  /// preserved URL; scroll is restored after load).
  void _wakeTab(_BrowserTab tab) {
    if (tab.hibernated) {
      tab.hibernated = false;
      tab.restoreScrollPending = tab.scrollX > 0 || tab.scrollY > 0;
    }
    _touchTab(tab);
  }

  // ---------------------------------------------------------------- tabs

  void _openTab({String? url, bool isPrivate = false, bool switchTo = true}) {
    final outgoing = _tabOrNull;
    if (switchTo && outgoing != null) unawaited(_capturePreview(outgoing));
    final tab = _newTab(
      isPrivate: isPrivate,
      isHome: url == null,
      url: url ?? 'about:blank',
    );
    _touchTab(tab);
    setState(() {
      _tabs.add(tab);
      if (switchTo) {
        _activeTab = _tabs.length - 1;
        _toolbarVisible.value = true;
      }
    });
    _syncAddressBar();
    _syncClockTimer();
    unawaited(_saveSession());
    unawaited(_enforceWebViewBudget());
  }

  void _closeTab(int index) {
    if (index < 0 || index >= _tabs.length) return;
    final tab = _tabs[index];
    if (!tab.isPrivate && tab.url != 'about:blank') {
      _closedTabUrls.add(tab.url);
    }
    setState(() {
      _tabs.removeAt(index);
      if (_tabs.isEmpty) {
        _tabs.add(_newTab(isPrivate: false, isHome: true, url: 'about:blank'));
        _activeTab = 0;
      } else if (_activeTab >= _tabs.length) {
        _activeTab = _tabs.length - 1;
      } else if (index < _activeTab) {
        _activeTab--;
      }
      // The newly-active tab may be hibernated; wake it lazily.
      _wakeTab(_tab);
    });
    // Dispose notifiers after the frame that removes their listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) => tab.disposeNotifiers());
    _syncAddressBar();
    _syncClockTimer();
    unawaited(_saveSession());
    if (tab.isPrivate) unawaited(_cleanupPrivate());
  }

  Future<void> _cleanupPrivate() async {
    // Android WebView has one process-wide cookie store; the strongest
    // cleanup available is clearing session cookies + web storage when the
    // last private tab closes. Normal-tab cookies are kept where possible.
    if (_tabs.any((t) => t.isPrivate)) return;
    try {
      await CookieManager.instance().removeSessionCookies();
    } catch (e) {
      _logError('private session-cookie cleanup', e);
    }
  }

  void _switchTab(int index) {
    if (index < 0 || index >= _tabs.length) return;
    final outgoing = _tabOrNull;
    if (outgoing != null && index != _activeTab) {
      unawaited(_capturePreview(outgoing));
    }
    setState(() {
      _activeTab = index;
      _toolbarVisible.value = true;
      _wakeTab(_tab);
    });
    _syncAddressBar();
    _syncClockTimer();
    unawaited(_enforceWebViewBudget());
  }

  Future<void> _capturePreview(_BrowserTab tab) async {
    if (tab.controller == null || tab.isHome) return;
    try {
      final shot = await tab.controller?.takeScreenshot();
      if (shot != null) tab.preview = shot;
    } catch (e) {
      _logError('tab preview capture', e);
    }
  }

  // ---------------------------------------------------------- navigation

  Map<String, String> _requestHeaders() => {
    if (_settings.doNotTrack) 'DNT': '1',
    'X-Requested-With': 'com.techkadak.kadakstore',
  };

  Future<void> _loadInput(String input, {_BrowserTab? inTab}) async {
    final tab = inTab ?? _tabOrNull;
    if (tab == null) return;
    final url = resolveAddressInput(
      input,
      engine: _settings.searchEngine,
      customTemplate: _settings.customSearchTemplate,
    );
    await _loadUrl(url, inTab: tab);
  }

  Future<void> _loadUrl(String url, {_BrowserTab? inTab}) async {
    final tab = inTab ?? _tabOrNull;
    if (tab == null) return;
    final wasHibernated = tab.hibernated;
    setState(() {
      tab.isHome = url == 'about:blank';
      tab.url = url;
      tab.errorMessage = null;
      if (tab.isHome) {
        tab.controller = null;
        tab.loading = false;
      } else {
        _wakeTab(tab);
      }
    });
    _cancelSuggestions();
    _addressFocus.unfocus();
    _syncAddressBar();
    _syncClockTimer();
    // A just-woken tab loads via initialUrlRequest when its WebView is
    // created; calling loadUrl on a not-yet-created controller would be
    // lost, so only drive live controllers here.
    if (!wasHibernated && !tab.isHome) {
      await tab.controller?.loadUrl(
        urlRequest: URLRequest(url: WebUri(url), headers: _requestHeaders()),
      );
    }
    _scheduleSaveSession();
    unawaited(_enforceWebViewBudget());
  }

  void _syncAddressBar() {
    final tab = _tabOrNull;
    if (tab == null) return;
    final text = tab.isHome ? '' : tab.url;
    if (_addressCtrl.text != text) _addressCtrl.text = text;
  }

  Future<void> _checkClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (mounted) {
        _clipboardUrl.value = looksLikeUrl(text) ? text : null;
      }
    } catch (e) {
      _logError('clipboard check', e);
    }
  }

  void _cancelSuggestions() {
    _suggestionTimer?.cancel();
    _suggestionSeq++;
    _suggestionToken?.cancel('cancelled');
    _suggestionToken = null;
    if (_suggestions.value.isNotEmpty) _suggestions.value = const [];
  }

  /// Debounced entry point from the address bar: typing no longer fires a
  /// network request per keystroke.
  void _scheduleSuggestions(String query) {
    _suggestionTimer?.cancel();
    final seq = ++_suggestionSeq;
    if (!_settings.searchSuggestions || query.trim().length < 2) {
      _suggestions.value = const [];
      return;
    }
    _suggestionTimer = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_fetchSuggestions(query.trim(), seq)),
    );
  }

  Future<void> _fetchSuggestions(String query, int seq) async {
    final isPrivate = _tabOrNull?.isPrivate ?? false;
    // Private tab: no history leak, and the query is not sent to any
    // suggest service.
    if (isPrivate) {
      if (seq == _suggestionSeq) _suggestions.value = const [];
      return;
    }
    final lower = query.toLowerCase();
    final historyMatches = _history
        .where(
          (h) =>
              h.title.toLowerCase().contains(lower) ||
              h.url.toLowerCase().contains(lower),
        )
        .map((h) => h.url)
        .take(3)
        .toList();
    // Engine-aware: only the selected engine's own suggest endpoint is
    // queried; engines without a known endpoint get history-only results.
    final endpoint = suggestionEndpointForEngine(
      _settings.searchEngineId,
      query,
    );
    if (endpoint == null) {
      if (seq == _suggestionSeq && _addressFocus.hasFocus) {
        _suggestions.value = historyMatches;
      }
      return;
    }
    final cacheKey = '${_settings.searchEngineId}|$lower';
    final cached = _suggestionCache[cacheKey];
    if (cached != null) {
      if (seq == _suggestionSeq && _addressFocus.hasFocus) {
        _suggestions.value = {...historyMatches, ...cached}.toList();
      }
      return;
    }
    _suggestionToken?.cancel('superseded');
    final token = CancelToken();
    _suggestionToken = token;
    try {
      final res = await _dio.get<dynamic>(
        endpoint,
        cancelToken: token,
        options: Options(responseType: ResponseType.json),
      );
      final remote = parseSuggestionResponse(res.data);
      if (_suggestionCache.length >= 50) {
        _suggestionCache.remove(_suggestionCache.keys.first);
      }
      _suggestionCache[cacheKey] = remote;
      // Stale-response protection: a slower earlier request must never
      // overwrite suggestions for the current query.
      if (!mounted || seq != _suggestionSeq || !_addressFocus.hasFocus) {
        return;
      }
      _suggestions.value = {...historyMatches, ...remote}.toList();
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) return;
      _logError('search suggestions', e);
      if (mounted && seq == _suggestionSeq && _addressFocus.hasFocus) {
        _suggestions.value = historyMatches;
      }
    }
  }

  Future<void> _voiceSearch() async {
    final available = await _speech.initialize();
    if (!available) {
      _snack('Voice search is device par available nahi hai');
      return;
    }
    _snack('Boliye… sun raha hoon 🎤');
    await _speech.listen(
      onResult: (result) {
        if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
          unawaited(_loadInput(result.recognizedWords));
        }
      },
    );
  }

  void _recordHistory(_BrowserTab tab) {
    if (tab.isPrivate) return;
    final url = tab.url;
    if (!url.startsWith('http')) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = _history.indexWhere((h) => h.url == url);
    if (existing >= 0) {
      final old = _history.removeAt(existing);
      _history.insert(
        0,
        BrowserHistoryEntry(
          title: tab.title.isEmpty ? old.title : tab.title,
          url: url,
          visitedAtMs: now,
          visitCount: old.visitCount + 1,
        ),
      );
    } else {
      _history.insert(
        0,
        BrowserHistoryEntry(title: tab.title, url: url, visitedAtMs: now),
      );
    }
    if (_history.length > 1000) {
      _history = _history.take(1000).toList();
    }
    // Debounced: no full-history JSON rewrite on every page load.
    _store.saveHistoryDebounced(_history);
  }

  bool get _isBookmarked {
    final tab = _tabOrNull;
    return tab != null && _bookmarks.any((b) => b.url == tab.url);
  }

  void _toggleBookmark() {
    final tab = _tabOrNull;
    if (tab == null || tab.isHome) return;
    setState(() {
      if (_isBookmarked) {
        _bookmarks.removeWhere((b) => b.url == tab.url);
      } else {
        _bookmarks.insert(
          0,
          BrowserBookmark(
            title: tab.title.isEmpty ? tab.url : tab.title,
            url: tab.url,
            addedAtMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
    });
    unawaited(_store.saveBookmarks(_bookmarks));
    _snack(_isBookmarked ? 'Bookmark save ho gaya ⭐' : 'Bookmark hata diya');
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  // ------------------------------------------------------------ downloads

  Future<Directory> _downloadDir() async {
    final external = await getExternalStorageDirectory();
    final base = external ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/MikuDownloads');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  String _safeFileName(String name, String url) {
    var candidate = name.trim();
    if (candidate.isEmpty) {
      candidate = (Uri.tryParse(url)?.pathSegments.isNotEmpty ?? false)
          ? Uri.parse(url).pathSegments.last
          : 'download';
    }
    candidate = candidate.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    if (candidate.isEmpty) candidate = 'download';
    return candidate;
  }

  /// Starts a download. [referer] is the page the download came from;
  /// cookies and the referer are attached only when the download URL is
  /// same-origin with that page — never sent to an unrelated host.
  /// [userAgent] preserves the WebView's actual UA when known.
  Future<void> _startDownload(
    String url, {
    String suggestedName = '',
    String? referer,
    String? userAgent,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      _snack('Ye download link supported nahi hai');
      return;
    }
    final dir = await _downloadDir();
    var fileName = _safeFileName(suggestedName, url);
    var path = '${dir.path}/$fileName';
    var counter = 1;
    while (await File(path).exists() &&
        !_downloads.any((d) => d.savedPath == path && d.url == url)) {
      final dot = fileName.lastIndexOf('.');
      final stem = dot > 0 ? fileName.substring(0, dot) : fileName;
      final ext = dot > 0 ? fileName.substring(dot) : '';
      fileName = '$stem (${counter++})$ext';
      path = '${dir.path}/$fileName';
    }
    final download = BrowserDownload(
      id: 'dl-${DateTime.now().millisecondsSinceEpoch}',
      fileName: fileName,
      url: url,
      savedPath: path,
      totalBytes: 0,
      receivedBytes: 0,
      status: BrowserDownloadStatus.downloading,
      startedAtMs: DateTime.now().millisecondsSinceEpoch,
      userAgent: userAgent ?? '',
    );
    _downloads.insert(0, download);
    _notifyDownloads();
    // Cookie/referer context: same-origin only, memory-only, never logged
    // or persisted.
    if (referer != null && isSameOrigin(referer, url)) {
      String? cookieHeader;
      try {
        final cookies = await CookieManager.instance().getCookies(
          url: WebUri(url),
        );
        if (cookies.isNotEmpty) {
          cookieHeader = cookies.map((c) => '${c.name}=${c.value}').join('; ');
        }
      } catch (e) {
        _logError('download cookie lookup', e);
      }
      _downloadContexts[download.id] = _DownloadContext(
        referer: referer,
        cookieHeader: cookieHeader,
      );
    }
    _snack('Download shuru: $fileName');
    unawaited(_runDownload(download));
  }

  void _notifyDownloads() {
    if (!mounted) return;
    _downloadsUi.value = List.unmodifiable(_downloads);
  }

  Future<void> _runDownload(BrowserDownload download) async {
    final file = File(download.savedPath);
    var existing = await file.exists() ? await file.length() : 0;
    if (download.status == BrowserDownloadStatus.completed) existing = 0;
    final token = CancelToken();
    _downloadTokens[download.id] = token;
    final dlContext = _downloadContexts[download.id];
    _updateDownload(
      download.id,
      status: BrowserDownloadStatus.downloading,
      received: existing,
      forceUi: true,
    );
    final stopwatch = Stopwatch()..start();
    var lastBytes = existing;
    var lastMs = 0;
    IOSink? sink;
    try {
      // Manual redirect handling (max 5 hops): Dio/dart:io would otherwise
      // forward the Cookie header to whatever host a redirect points at.
      // Each hop re-checks same-origin against the original page before
      // cookies/referer are attached.
      var currentUrl = download.url;
      Response<ResponseBody>? response;
      var resumed = false;
      for (var hop = 0; hop <= 5; hop++) {
        final referer = dlContext?.referer;
        final cookieHeader = dlContext?.cookieHeader;
        final sameOrigin = referer != null && isSameOrigin(referer, currentUrl);
        response = await _dio.get<ResponseBody>(
          currentUrl,
          cancelToken: token,
          options: Options(
            responseType: ResponseType.stream,
            followRedirects: false,
            headers: {
              if (existing > 0) 'Range': 'bytes=$existing-',
              'User-Agent': download.userAgent.isNotEmpty
                  ? download.userAgent
                  : _desktopUa,
              if (sameOrigin && cookieHeader != null) 'Cookie': cookieHeader,
              if (sameOrigin) 'Referer': referer,
            },
            validateStatus: (s) => s != null && s < 400,
          ),
        );
        final status = response.statusCode ?? 0;
        final location = response.headers.value('location');
        if (status >= 300 && status < 400 && location != null) {
          await response.data?.stream.drain<void>();
          response = null;
          if (hop == 5) {
            throw DioException(
              requestOptions: RequestOptions(path: currentUrl),
              message: 'Too many redirects',
            );
          }
          currentUrl = Uri.parse(currentUrl).resolve(location).toString();
          final next = Uri.tryParse(currentUrl);
          if (next == null ||
              (next.scheme != 'http' && next.scheme != 'https')) {
            throw DioException(
              requestOptions: RequestOptions(path: currentUrl),
              message: 'Unsupported redirect',
            );
          }
          continue;
        }
        resumed = status == 206 && existing > 0;
        break;
      }
      if (response == null) {
        throw DioException(
          requestOptions: RequestOptions(path: currentUrl),
          message: 'No response',
        );
      }
      if (!resumed) existing = 0;
      final contentLength =
          int.tryParse(response.headers.value('content-length') ?? '') ?? 0;
      final total = contentLength > 0 ? existing + contentLength : 0;
      _updateDownload(
        download.id,
        total: total,
        received: existing,
        forceUi: true,
      );
      sink = file.openWrite(mode: resumed ? FileMode.append : FileMode.write);
      var received = existing;
      await for (final chunk in response.data!.stream) {
        if (token.isCancelled) break;
        sink.add(chunk);
        received += chunk.length;
        final elapsed = stopwatch.elapsedMilliseconds;
        if (elapsed - lastMs > 500) {
          _downloadSpeeds[download.id] =
              (received - lastBytes) * 1000 / (elapsed - lastMs);
          lastBytes = received;
          lastMs = elapsed;
        }
        // Throttled + isolated: updates only the downloads notifier (at
        // most ~4x/sec), never setState on the whole screen per chunk.
        _updateDownload(download.id, received: received);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (token.isCancelled) {
        _updateDownload(
          download.id,
          status: BrowserDownloadStatus.paused,
          received: received,
          forceUi: true,
        );
      } else {
        _updateDownload(
          download.id,
          status: BrowserDownloadStatus.completed,
          received: received,
          total: total > 0 ? total : received,
          forceUi: true,
        );
        _downloadContexts.remove(download.id);
        // Publish into the user's public Downloads/KadakStore folder
        // (MediaStore on Android 10+). Staging file is removed only
        // after a successful publish; on failure the file stays in the
        // app folder and the panel labels it honestly.
        final published = await _publishDownload(download);
        _snack(
          published
              ? 'Download complete ✅ Downloads/KadakStore mein save ho gaya'
              : 'Download complete ✅ (app folder mein hai, Downloads '
                    'mein nahi ja paya)',
        );
      }
    } on DioException catch (e) {
      _updateDownload(
        download.id,
        status: CancelToken.isCancel(e)
            ? BrowserDownloadStatus.paused
            : BrowserDownloadStatus.failed,
        forceUi: true,
      );
      if (!CancelToken.isCancel(e)) {
        _logError('download', e);
        _snack('Download fail ho gaya — retry kar sakte ho');
      }
    } catch (e) {
      _logError('download', e);
      _updateDownload(
        download.id,
        status: BrowserDownloadStatus.failed,
        forceUi: true,
      );
    } finally {
      try {
        await sink?.close();
      } catch (e) {
        _logError('download file close', e);
      }
      _downloadTokens.remove(download.id);
      _downloadSpeeds.remove(download.id);
      _downloadUiLastMs.remove(download.id);
      unawaited(_store.saveDownloads(_downloads));
    }
  }

  /// Updates a download entry. Progress-only updates are throttled to
  /// ~250ms and only notify [_downloadsUi] listeners (the downloads panel),
  /// so the browser screen itself never rebuilds per chunk.
  void _updateDownload(
    String id, {
    int? total,
    int? received,
    BrowserDownloadStatus? status,
    String? publicUri,
    String? fileName,
    bool forceUi = false,
  }) {
    final index = _downloads.indexWhere((d) => d.id == id);
    if (index < 0) return;
    final old = _downloads[index];
    _downloads[index] = BrowserDownload(
      id: old.id,
      fileName: fileName ?? old.fileName,
      url: old.url,
      savedPath: old.savedPath,
      totalBytes: total ?? old.totalBytes,
      receivedBytes: received ?? old.receivedBytes,
      status: status ?? old.status,
      startedAtMs: old.startedAtMs,
      userAgent: old.userAgent,
      publicUri: publicUri ?? old.publicUri,
    );
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final lastMs = _downloadUiLastMs[id] ?? 0;
    if (forceUi || status != null || nowMs - lastMs >= 250) {
      _downloadUiLastMs[id] = nowMs;
      _notifyDownloads();
    }
  }

  void _pauseDownload(BrowserDownload download) {
    _downloadTokens[download.id]?.cancel('paused');
  }

  /// Moves a finished staging file into public Downloads/KadakStore via
  /// the native bridge. Returns true only when the public copy exists.
  Future<bool> _publishDownload(BrowserDownload download) async {
    try {
      final res = await _platformChannel.invokeMapMethod<String, dynamic>(
        'browserPublishDownload',
        {'path': download.savedPath, 'fileName': download.fileName},
      );
      final uri = res?['uri'] as String?;
      if (uri == null || uri.isEmpty) return false;
      _updateDownload(
        download.id,
        publicUri: uri,
        fileName: (res?['displayName'] as String?) ?? download.fileName,
        forceUi: true,
      );
      unawaited(_store.saveDownloads(_downloads));
      // Public copy pakki hai, ab staging copy hatao (do jagah jagah
      // nahi ghiregi).
      try {
        final staging = File(download.savedPath);
        if (await staging.exists()) await staging.delete();
      } catch (e) {
        _logError('download staging cleanup', e);
      }
      return true;
    } catch (e) {
      _logError('download publish', e);
      return false;
    }
  }

  Future<void> _deleteDownload(BrowserDownload download) async {
    // User file hai: bina confirm kabhi delete nahi.
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Download delete karein?'),
        content: Text(
          '${download.fileName}\n${download.locationLabel} se file '
          'hamesha ke liye delete ho jayegi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _pauseDownload(download);
    var removed = false;
    if (download.isInPublicDownloads) {
      try {
        removed =
            await _platformChannel.invokeMethod<bool>('browserDeleteDownload', {
              'uri': download.publicUri,
            }) ??
            false;
      } catch (e) {
        _logError('public download delete', e);
      }
    }
    try {
      final f = File(download.savedPath);
      if (await f.exists()) {
        await f.delete();
        removed = true;
      } else if (!download.isInPublicDownloads) {
        removed = true; // staging file pehle se gayab hai
      }
    } catch (e) {
      _logError('download file delete', e);
    }
    if (!removed) {
      _snack('File delete nahi ho payi — Downloads folder se khud hatao');
      return;
    }
    _downloads.removeWhere((d) => d.id == download.id);
    _downloadContexts.remove(download.id);
    _notifyDownloads();
    unawaited(_store.saveDownloads(_downloads));
  }

  // ------------------------------------------------------------- webview

  InAppWebViewSettings _webViewSettings(_BrowserTab tab) {
    return InAppWebViewSettings(
      javaScriptEnabled: _settings.javaScriptEnabled,
      useShouldOverrideUrlLoading: true,
      useOnDownloadStart: true,
      useShouldInterceptRequest: _settings.adBlockEnabled,
      mediaPlaybackRequiresUserGesture: false,
      allowsInlineMediaPlayback: true,
      iframeAllowFullscreen: true,
      thirdPartyCookiesEnabled: _settings.thirdPartyCookies,
      incognito: tab.isPrivate,
      cacheEnabled: !tab.isPrivate,
      domStorageEnabled: true,
      databaseEnabled: true,
      geolocationEnabled: true,
      javaScriptCanOpenWindowsAutomatically: true,
      supportMultipleWindows: true,
      transparentBackground: true,
      safeBrowsingEnabled: true,
      mixedContentMode: MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
      supportZoom: true,
      builtInZoomControls: true,
      displayZoomControls: false,
      textZoom: _settings.textZoom,
      userAgent: tab.desktopMode ? _desktopUa : null,
      preferredContentMode: tab.desktopMode
          ? UserPreferredContentMode.DESKTOP
          : UserPreferredContentMode.MOBILE,
      allowFileAccess: true,
      allowContentAccess: true,
    );
  }

  Future<void> _applySettingsToTabs() async {
    // Hibernated tabs have no controller; they pick up current settings
    // from initialSettings when their WebView is recreated.
    for (final tab in _tabs) {
      try {
        await tab.controller?.setSettings(settings: _webViewSettings(tab));
      } catch (e) {
        _logError('apply settings to tab', e);
      }
    }
  }

  Widget _buildWebView(_BrowserTab tab) {
    tab.pullToRefresh ??= PullToRefreshController(
      settings: PullToRefreshSettings(color: context.tokens.primary),
      onRefresh: () async {
        await tab.controller?.reload();
      },
    );
    return InAppWebView(
      key: tab.webViewKey,
      initialUrlRequest: tab.isHome
          ? null
          : URLRequest(url: WebUri(tab.url), headers: _requestHeaders()),
      initialSettings: _webViewSettings(tab),
      pullToRefreshController: tab.pullToRefresh,
      findInteractionController: tab.findController,
      onWebViewCreated: (controller) {
        tab.controller = controller;
        if (!tab.isHome && tab.url != 'about:blank') {
          unawaited(
            controller.loadUrl(
              urlRequest: URLRequest(
                url: WebUri(tab.url),
                headers: _requestHeaders(),
              ),
            ),
          );
        }
      },
      onLoadStart: (controller, url) {
        if (!mounted) return;
        tab.loading = true;
        tab.progress = 0;
        if (url != null) tab.url = url.toString();
        if (tab.errorMessage != null) {
          setState(() => tab.errorMessage = null);
        }
        if (identical(tab, _tabOrNull) && !_addressFocus.hasFocus) {
          _syncAddressBar();
        }
      },
      onProgressChanged: (controller, progress) {
        // Notifier only: the progress bar rebuilds, not the whole screen.
        tab.progress = progress;
        if (progress >= 100) {
          unawaited(tab.pullToRefresh?.endRefreshing());
        }
      },
      onLoadStop: (controller, url) async {
        await tab.pullToRefresh?.endRefreshing();
        final title = await controller.getTitle() ?? '';
        final canBack = await controller.canGoBack();
        final canForward = await controller.canGoForward();
        if (!mounted) return;
        tab.loading = false;
        tab.progress = 100;
        if (url != null) tab.url = url.toString();
        if (title.isNotEmpty) tab.title = title;
        tab.canBack = canBack;
        tab.canForward = canForward;
        if (identical(tab, _tabOrNull) && !_addressFocus.hasFocus) {
          _syncAddressBar();
        }
        // Restore scroll position preserved across hibernation.
        if (tab.restoreScrollPending) {
          tab.restoreScrollPending = false;
          try {
            await controller.scrollTo(
              x: tab.scrollX,
              y: tab.scrollY,
              animated: false,
            );
          } catch (e) {
            _logError('scroll restore', e);
          }
        }
        _recordHistory(tab);
        _scheduleSaveSession();
      },
      onTitleChanged: (controller, title) {
        if (title != null && title.isNotEmpty) tab.title = title;
      },
      onUpdateVisitedHistory: (controller, url, androidIsReload) {
        if (url != null) {
          tab.url = url.toString();
          if (identical(tab, _tabOrNull) && !_addressFocus.hasFocus) {
            _syncAddressBar();
          }
        }
      },
      shouldOverrideUrlLoading: (controller, action) async {
        final uri = action.request.url;
        if (uri == null) return NavigationActionPolicy.ALLOW;
        final scheme = uri.scheme.toLowerCase();
        if (['http', 'https', 'about', 'data', 'blob'].contains(scheme)) {
          return NavigationActionPolicy.ALLOW;
        }
        // tel:, mailto:, intent:, upi:, whatsapp: etc. go to the real app.
        final external = Uri.tryParse(uri.toString());
        if (external != null) {
          try {
            await launchUrl(external, mode: LaunchMode.externalApplication);
          } catch (e) {
            _logError('external scheme launch', e);
            _snack('Ye link kholne wala app nahi mila');
          }
        }
        return NavigationActionPolicy.CANCEL;
      },
      shouldInterceptRequest: (controller, request) async {
        if (!_settings.adBlockEnabled) return null;
        final host = request.url.host;
        if (host.isEmpty) return null;
        final pageHost = Uri.tryParse(tab.url)?.host ?? '';
        if (host == pageHost) return null; // never block the page itself
        if (isBlockedHost(host, allowlist: _allowlist)) {
          _blockedCount++;
          _blockedThisSession++;
          if (_blockedThisSession % 10 == 0) {
            unawaited(_store.saveBlockedCount(_blockedCount));
          }
          return WebResourceResponse(
            contentType: 'text/plain',
            contentEncoding: 'utf-8',
            data: Uint8List(0),
            statusCode: 204,
            reasonPhrase: 'Blocked by Miku Browser',
          );
        }
        return null;
      },
      onDownloadStarting: (controller, request) async {
        final url = request.url.toString();
        final name = request.suggestedFilename ?? '';
        if (!mounted) return DownloadStartResponse(handled: true);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Download karein?'),
            content: Text(
              '${_safeFileName(name, url)}\n${request.mimeType ?? ''}'
              '${tab.isPrivate ? '\n\nPrivate tab se download karne par bhi file aur download list entry save hogi.' : ''}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Download'),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          await _startDownload(
            url,
            suggestedName: name,
            referer: tab.url,
            userAgent: request.userAgent,
          );
        }
        // The app handles the download itself; the platform must not
        // start a second one.
        return DownloadStartResponse(handled: true);
      },
      onCreateWindow: (controller, action) async {
        final url = action.request.url?.toString();
        if (url != null && url.isNotEmpty) {
          _openTab(url: url, isPrivate: tab.isPrivate);
          return true;
        }
        return false;
      },
      onReceivedError: (controller, request, error) {
        if (!(request.isForMainFrame ?? true)) return;
        tab.loading = false;
        if (!mounted) return;
        setState(() => tab.errorMessage = _friendlyError(error));
        unawaited(tab.pullToRefresh?.endRefreshing());
      },
      onReceivedServerTrustAuthRequest: (controller, challenge) async {
        // SSL errors are never bypassed.
        return ServerTrustAuthResponse(
          action: ServerTrustAuthResponseAction.CANCEL,
        );
      },
      onPermissionRequest: (controller, request) async {
        final kinds = <SitePermissionKind>{
          for (final resource in request.resources)
            ..._kindsForResource(resource),
        };
        // Protected media / MIDI / motion have no Android runtime
        // permission to ask for; deny those honestly instead of
        // granting what we cannot verify.
        final unsupported = request.resources.any(
          (r) => _kindsForResource(r).isEmpty,
        );
        var granted = !unsupported && kinds.isNotEmpty;
        if (granted) {
          granted = await _resolveSitePermissions(
            origin: request.origin.toString(),
            kinds: kinds.toList(),
            isPrivate: tab.isPrivate,
          );
        }
        return PermissionResponse(
          resources: request.resources,
          action: granted
              ? PermissionResponseAction.GRANT
              : PermissionResponseAction.DENY,
        );
      },
      onGeolocationPermissionsShowPrompt: (controller, origin) async {
        final granted = await _resolveSitePermissions(
          origin: origin,
          kinds: const [SitePermissionKind.location],
          isPrivate: tab.isPrivate,
        );
        return GeolocationPermissionShowPromptResponse(
          origin: origin,
          allow: granted,
          // We remember the decision ourselves (per exact host);
          // WebView retaining it too would outlive a revoke in
          // Browser Settings.
          retain: false,
        );
      },
      onLongPressHitTestResult: (controller, hitTestResult) {
        final extra = hitTestResult.extra;
        if (extra != null && extra.startsWith('http')) {
          _showLinkMenu(extra, tab);
        }
      },
      onScrollChanged: (controller, x, y) {
        // Keep the preserved scroll position fresh for hibernation.
        final delta = y - tab.scrollY;
        tab.scrollX = x;
        tab.scrollY = y;
        if (_fullscreen.value || !identical(tab, _tabOrNull)) return;
        if (delta > 24 && _toolbarVisible.value && y > 120) {
          _toolbarVisible.value = false;
        } else if (delta < -24 && !_toolbarVisible.value) {
          _toolbarVisible.value = true;
        }
      },
      onEnterFullscreen: (controller) {
        if (mounted) _fullscreen.value = true;
        unawaited(BrowserSystemUi.enterFullscreen());
      },
      onExitFullscreen: (controller) {
        if (mounted) {
          _fullscreen.value = false;
          _toolbarVisible.value = true;
        }
        // Restore edge-to-edge + theme-matched overlay style, not just
        // the UI mode, so system bar icons stay readable.
        unawaited(BrowserSystemUi.exitFullscreen(brightness: _lastBrightness));
      },
    );
  }

  String _friendlyError(WebResourceError error) {
    final desc = error.description.toLowerCase();
    if (desc.contains('ssl') || desc.contains('cert')) {
      return 'Is site ka security certificate sahi nahi hai. '
          'Suraksha ke liye page nahi khola gaya.';
    }
    if (desc.contains('host') ||
        desc.contains('dns') ||
        desc.contains('name_not_resolved')) {
      return 'Site nahi mili. Address check karo ya internet dekho.';
    }
    if (desc.contains('timeout') || desc.contains('timed')) {
      return 'Site khulne mein bahut time lag raha hai. Dobara try karo.';
    }
    if (desc.contains('internet') || desc.contains('connect')) {
      return 'Internet connection nahi hai. Connection check karke retry karo.';
    }
    return 'Page load nahi ho paya. (${error.description})';
  }

  List<SitePermissionKind> _kindsForResource(PermissionResourceType resource) {
    if (resource == PermissionResourceType.CAMERA) {
      return const [SitePermissionKind.camera];
    }
    if (resource == PermissionResourceType.MICROPHONE) {
      return const [SitePermissionKind.microphone];
    }
    if (resource == PermissionResourceType.CAMERA_AND_MICROPHONE) {
      return const [SitePermissionKind.camera, SitePermissionKind.microphone];
    }
    return const [];
  }

  /// Full site-permission flow (Phase 5):
  /// 1. Remembered per-host decision wins (private tabs never read or
  ///    write remembered decisions).
  /// 2. Otherwise ask the user, with a "yaad rakho" choice.
  /// 3. On allow, ask Android itself for the runtime permission —
  ///    without it the WebView cannot actually use camera/mic/location,
  ///    whatever the site prompt said. Android denial = site denial.
  Future<bool> _resolveSitePermissions({
    required String origin,
    required List<SitePermissionKind> kinds,
    required bool isPrivate,
  }) async {
    final host = Uri.tryParse(origin)?.host.toLowerCase() ?? '';
    if (host.isEmpty || kinds.isEmpty) return false;

    final undecided = <SitePermissionKind>[];
    for (final kind in kinds) {
      final remembered = isPrivate
          ? null
          : rememberedSitePermission(_sitePermissions, host, kind);
      if (remembered == false) return false;
      if (remembered == null) undecided.add(kind);
    }

    if (undecided.isNotEmpty) {
      final decision = await _askSitePermission(host, undecided);
      if (decision == null) return false; // dismissed = deny, not saved
      if (decision.remember && !isPrivate) {
        var rules = _sitePermissions;
        for (final kind in undecided) {
          rules = upsertSitePermission(rules, host, kind, decision.allowed);
        }
        _sitePermissions = rules;
        unawaited(_store.saveSitePermissions(rules));
      }
      if (!decision.allowed) return false;
    }

    // Site said yes (or remembered yes): Android must agree too.
    final androidGranted = await _requestAndroidPermissions(kinds);
    if (!androidGranted) {
      _snack(
        'Android permission nahi mili, isliye site ko '
        '${kinds.map((k) => k.label).join(' + ')} nahi diya gaya. '
        'Phone Settings > Apps > KadakStore se permission de sakte ho.',
      );
      return false;
    }
    return true;
  }

  Future<bool> _requestAndroidPermissions(
    List<SitePermissionKind> kinds,
  ) async {
    try {
      final res = await _platformChannel.invokeMapMethod<String, dynamic>(
        'browserRequestSitePermissions',
        {'types': kinds.map((k) => k.name).toList()},
      );
      if (res == null) return false;
      return kinds.every((k) => res[k.name] == true);
    } catch (e) {
      _logError('site runtime permission', e);
      return false;
    }
  }

  Future<({bool allowed, bool remember})?> _askSitePermission(
    String host,
    List<SitePermissionKind> kinds,
  ) async {
    if (!mounted) return null;
    var remember = true;
    final what = kinds.map((k) => k.label).join(' + ');
    return showDialog<({bool allowed, bool remember})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Site permission'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$host ko $what use karne ki permission dein?'),
              const SizedBox(height: 8),
              Text(
                'Allow karne par Android bhi apni permission maangega. '
                'Baad mein Browser Settings se kabhi bhi badal sakte ho.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Is site ke liye yaad rakho'),
                value: remember,
                onChanged: (v) => setDialog(() => remember = v ?? true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(ctx, (allowed: false, remember: remember)),
              child: const Text('Block'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(ctx, (allowed: true, remember: remember)),
              child: const Text('Allow'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLinkMenu(String url, _BrowserTab fromTab) {
    unawaited(
      _showBrowserSheet<void>(
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(url, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded),
                title: const Text('Naye tab mein kholo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openTab(url: url, isPrivate: fromTab.isPrivate);
                },
              ),
              ListTile(
                leading: const Icon(Icons.visibility_off_rounded),
                title: const Text('Private tab mein kholo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _openTab(url: url, isPrivate: true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Link copy karo'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await Clipboard.setData(ClipboardData(text: url));
                  _snack('Link copy ho gaya');
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_rounded),
                title: const Text('Share karo'),
                onTap: () {
                  Navigator.pop(ctx);
                  unawaited(Share.share(url));
                },
              ),
              ListTile(
                leading: const Icon(Icons.download_rounded),
                title: const Text('Download karo'),
                onTap: () {
                  Navigator.pop(ctx);
                  unawaited(
                    _startDownload(
                      url,
                      referer: fromTab.url,
                      userAgent: fromTab.desktopMode ? _desktopUa : null,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    _lastBrightness = Theme.of(context).brightness;
    if (!_ready) {
      return Scaffold(
        backgroundColor: tokens.bgBottom,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final tab = _tab;
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await tab.controller?.canGoBack() ?? false) {
          await tab.controller?.goBack();
        }
      },
      child: Scaffold(
        backgroundColor: tab.isPrivate
            ? Color.alphaBlend(
                tokens.accent.withValues(alpha: 0.16),
                tokens.bgBottom,
              )
            : tokens.bgBottom,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Toolbar visibility/fullscreen/progress/suggestions are
              // notifier-driven: callback ticks rebuild only these small
              // pieces, never the WebView stack below.
              AnimatedBuilder(
                animation: Listenable.merge([_fullscreen, _toolbarVisible]),
                builder: (context, _) {
                  if (_fullscreen.value) return const SizedBox.shrink();
                  return AnimatedContainer(
                    duration: tokens.motionDuration(240),
                    curve: Curves.easeOutCubic,
                    height: _toolbarVisible.value ? (landscape ? 48 : 60) : 0,
                    child: _toolbarVisible.value
                        ? _buildToolbar(context, compact: landscape)
                        : const SizedBox.shrink(),
                  );
                },
              ),
              AnimatedBuilder(
                animation: Listenable.merge([
                  tab.loadingNotifier,
                  tab.progressNotifier,
                ]),
                builder: (context, _) {
                  if (!tab.loading || tab.progress >= 100) {
                    return const SizedBox.shrink();
                  }
                  return LinearProgressIndicator(
                    value: tab.progress / 100,
                    minHeight: 2.5,
                    color: tokens.primary,
                    backgroundColor: Colors.transparent,
                  );
                },
              ),
              AnimatedBuilder(
                animation: Listenable.merge([_suggestions, _addressFocused]),
                builder: (context, _) {
                  if (_suggestions.value.isEmpty || !_addressFocused.value) {
                    return const SizedBox.shrink();
                  }
                  return _buildSuggestions(context);
                },
              ),
              Expanded(
                child: Stack(
                  children: [
                    IndexedStack(
                      index: _activeTab,
                      children: [
                        for (var i = 0; i < _tabs.length; i++)
                          _buildTabBody(context, _tabs[i], i == _activeTab),
                      ],
                    ),
                    if (tab.errorMessage != null && !tab.isHome)
                      _buildErrorPage(context, tab),
                  ],
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: _fullscreen,
                builder: (context, fullscreen, _) => fullscreen
                    ? const SizedBox.shrink()
                    : _buildBrowserBar(context, compact: landscape),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBody(BuildContext context, _BrowserTab tab, bool active) {
    if (tab.isHome) {
      // Only the visible homepage is built; inactive home tabs cost
      // nothing (and their clock does not tick).
      return active
          ? _buildHomePage(context, tab)
          : SizedBox.shrink(key: ValueKey('home-${tab.id}'));
    }
    if (tab.hibernated) {
      return _buildHibernatedPlaceholder(context, tab);
    }
    return _buildWebView(tab);
  }

  Widget _buildHibernatedPlaceholder(BuildContext context, _BrowserTab tab) {
    final tokens = context.tokens;
    return Container(
      key: ValueKey('hibernated-${tab.id}'),
      color: tokens.bgBottom,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bedtime_rounded, size: 52, color: tokens.textSecondary),
            const SizedBox(height: 14),
            Text(
              tab.title.isEmpty ? tab.url : tab.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Memory bachane ke liye ye tab pause hai. '
              'Kholne par page dobara load hoga.',
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _switchTab(_tabs.indexOf(tab)),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tab kholo'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(BuildContext context, {required bool compact}) {
    final tokens = context.tokens;
    final tab = _tab;
    return Padding(
      padding: EdgeInsets.fromLTRB(10, compact ? 4 : 6, 10, 4),
      child: Row(
        children: [
          Expanded(
            child: ValueListenableBuilder<bool>(
              valueListenable: _addressFocused,
              builder: (context, focused, child) => AnimatedContainer(
                duration: tokens.motionDuration(240),
                decoration: BoxDecoration(
                  color: tab.isPrivate
                      ? Color.alphaBlend(
                          tokens.accent.withValues(alpha: 0.22),
                          tokens.surface,
                        )
                      : tokens.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: focused ? tokens.primary : tokens.border,
                    width: focused ? 1.6 : 1,
                  ),
                  boxShadow: tokens.useGlow
                      ? [
                          BoxShadow(
                            color: tokens.primary.withValues(alpha: 0.16),
                            blurRadius: 16,
                          ),
                        ]
                      : null,
                ),
                child: child,
              ),
              child: Row(
                children: [
                  const SizedBox(width: 10),
                  // Favicon + lock rebuild only when the URL changes.
                  ValueListenableBuilder<String>(
                    valueListenable: tab.urlNotifier,
                    builder: (context, url, _) {
                      final host = Uri.tryParse(url)?.host ?? '';
                      final isHttps = url.startsWith('https://');
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (tab.isHome)
                            Icon(
                              Icons.search_rounded,
                              size: 19,
                              color: tokens.textSecondary,
                            )
                          else if (host.isNotEmpty)
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: CachedNetworkImage(
                                cacheManager: KadakImageCacheManager.instance,
                                // Seedha site se favicon — koi third-party
                                // service ko visited host nahi jaata.
                                imageUrl: faviconUrlForHost(host) ?? '',
                                width: 19,
                                height: 19,
                                memCacheWidth: 57,
                                errorWidget: (_, _, _) => Icon(
                                  Icons.language_rounded,
                                  size: 19,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ),
                          const SizedBox(width: 4),
                          Icon(
                            tab.isPrivate
                                ? Icons.visibility_off_rounded
                                : (isHttps
                                      ? Icons.lock_rounded
                                      : Icons.lock_open_rounded),
                            size: 15,
                            color: isHttps || tab.isPrivate
                                ? tokens.primary
                                : tokens.warning,
                          ),
                        ],
                      );
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _addressCtrl,
                      focusNode: _addressFocus,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      autocorrect: false,
                      enableSuggestions: false,
                      style: TextStyle(
                        fontSize: compact ? 13 : 14,
                        color: tokens.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: tab.isPrivate
                            ? 'Private search ya URL likho'
                            : 'Search karo ya URL likho',
                        hintStyle: TextStyle(color: tokens.textSecondary),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          vertical: compact ? 9 : 12,
                        ),
                      ),
                      onChanged: _scheduleSuggestions,
                      onSubmitted: (v) => unawaited(_loadInput(v)),
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: _addressHasText,
                    builder: (context, hasText, _) => hasText
                        ? IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.close_rounded, size: 18),
                            color: tokens.textSecondary,
                            onPressed: () {
                              _addressCtrl.clear();
                              _cancelSuggestions();
                            },
                          )
                        : IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.mic_rounded, size: 19),
                            color: tokens.primary,
                            tooltip: 'Voice search',
                            onPressed: () => unawaited(_voiceSearch()),
                          ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: tab.loadingNotifier,
                    builder: (context, loading, _) => IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        loading ? Icons.close_rounded : Icons.refresh_rounded,
                        size: 19,
                      ),
                      color: tokens.textSecondary,
                      tooltip: loading ? 'Stop' : 'Refresh',
                      onPressed: () async {
                        if (loading) {
                          await tab.controller?.stopLoading();
                          tab.loading = false;
                        } else if (!tab.isHome) {
                          await tab.controller?.reload();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _tabCountButton(context, compact: compact),
        ],
      ),
    );
  }

  Widget _tabCountButton(BuildContext context, {bool compact = false}) {
    final tokens = context.tokens;
    final size = compact ? 36.0 : 40.0;
    return GestureDetector(
      onTap: _showTabOverview,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: tokens.primary, width: 1.8),
          color: tokens.surface.withValues(alpha: 0.9),
        ),
        alignment: Alignment.center,
        child: Text(
          '${_tabs.length}',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: tokens.primary,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestions(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: tokens.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 280),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final s in _suggestions.value)
              ListTile(
                dense: true,
                leading: Icon(
                  looksLikeUrl(s)
                      ? Icons.language_rounded
                      : Icons.search_rounded,
                  size: 18,
                  color: tokens.textSecondary,
                ),
                title: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => unawaited(_loadInput(s)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrowserBar(BuildContext context, {bool compact = false}) {
    final tokens = context.tokens;
    final tab = _tab;
    Widget btn(
      IconData icon,
      String tip,
      VoidCallback? onTap, {
      bool active = false,
    }) {
      return IconButton(
        icon: Icon(icon, size: compact ? 20 : 22),
        tooltip: tip,
        visualDensity: compact ? VisualDensity.compact : null,
        padding: compact ? const EdgeInsets.all(6) : null,
        constraints: compact
            ? const BoxConstraints(minWidth: 40, minHeight: 36)
            : null,
        color: onTap == null
            ? tokens.textSecondary.withValues(alpha: 0.35)
            : (active ? tokens.primary : tokens.textPrimary),
        onPressed: onTap,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color:
            (tab.isPrivate
                    ? Color.alphaBlend(
                        tokens.accent.withValues(alpha: 0.20),
                        tokens.surface,
                      )
                    : tokens.surface)
                .withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // Back/forward/bookmark state rebuilds in isolation when the
          // page URL or history stack changes.
          AnimatedBuilder(
            animation: Listenable.merge([
              tab.canBackNotifier,
              tab.canForwardNotifier,
              tab.urlNotifier,
            ]),
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                btn(
                  Icons.arrow_back_rounded,
                  'Back',
                  tab.canBack
                      ? () => unawaited(tab.controller?.goBack())
                      : null,
                ),
                btn(
                  Icons.arrow_forward_rounded,
                  'Forward',
                  tab.canForward
                      ? () => unawaited(tab.controller?.goForward())
                      : null,
                ),
              ],
            ),
          ),
          btn(Icons.home_rounded, 'Miku Home', () {
            setState(() {
              tab.isHome = true;
              tab.url = 'about:blank';
              tab.errorMessage = null;
              tab.controller = null;
              tab.loading = false;
            });
            _syncAddressBar();
            _syncClockTimer();
          }, active: tab.isHome),
          ValueListenableBuilder<String>(
            valueListenable: tab.urlNotifier,
            builder: (context, _, _) => btn(
              _isBookmarked ? Icons.star_rounded : Icons.star_border_rounded,
              'Bookmark',
              tab.isHome ? null : _toggleBookmark,
              active: _isBookmarked,
            ),
          ),
          btn(Icons.add_rounded, 'Naya tab', () => _openTab()),
          btn(Icons.more_vert_rounded, 'Menu', _showBrowserMenu),
        ],
      ),
    );
  }

  Widget _buildErrorPage(BuildContext context, _BrowserTab tab) {
    final tokens = context.tokens;
    return Container(
      color: tokens.bgBottom,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(28),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 64, color: tokens.warning),
            const SizedBox(height: 16),
            Text(
              'Oops! Page nahi khula',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tab.errorMessage ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(color: tokens.textSecondary),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    setState(() {
                      tab.isHome = true;
                      tab.errorMessage = null;
                      tab.url = 'about:blank';
                      tab.controller = null;
                      tab.loading = false;
                    });
                    _syncAddressBar();
                    _syncClockTimer();
                  },
                  icon: const Icon(Icons.home_rounded),
                  label: const Text('Home'),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () {
                    setState(() => tab.errorMessage = null);
                    unawaited(tab.controller?.reload());
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _greetingFor(DateTime now) {
    final h = now.hour;
    if (h < 5) return 'Raat ko browsing? 🌙';
    if (h < 12) return 'Good Morning ☀️';
    if (h < 17) return 'Good Afternoon 🌤️';
    if (h < 21) return 'Good Evening 🌇';
    return 'Good Night 🌙';
  }

  Widget _buildHomePage(BuildContext context, _BrowserTab tab) {
    final tokens = context.tokens;
    final private = tab.isPrivate;
    final fg = tokens.textPrimary;
    final fg2 = tokens.textSecondary;
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: private
              ? [
                  Color.alphaBlend(
                    tokens.accent.withValues(alpha: 0.24),
                    tokens.bgTop,
                  ),
                  Color.alphaBlend(
                    tokens.accent.withValues(alpha: 0.12),
                    tokens.bgBottom,
                  ),
                ]
              : [tokens.bgTop, tokens.bgBottom],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [tokens.primary, tokens.secondary],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '🌸 MIKU BROWSER',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 1.2,
                    color: Colors.black,
                  ),
                ),
              ),
              const Spacer(),
              if (private)
                const Chip(
                  avatar: Icon(Icons.visibility_off_rounded, size: 16),
                  label: Text('Private'),
                ),
            ],
          ),
          const SizedBox(height: 26),
          // Only this clock text rebuilds on the 20s tick.
          ValueListenableBuilder<DateTime>(
            valueListenable: _clock,
            builder: (context, now, _) {
              final hour = now.hour % 12 == 0 ? 12 : now.hour % 12;
              final minute = now.minute.toString().padLeft(2, '0');
              final ampm = now.hour >= 12 ? 'PM' : 'AM';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$hour:$minute $ampm',
                    style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      color: fg,
                    ),
                  ),
                  Text(
                    '${days[now.weekday - 1]}, ${now.day} '
                    '${months[now.month - 1]} • ${_greetingFor(now)}',
                    style: TextStyle(color: fg2, fontSize: 14),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          if (!private)
            ValueListenableBuilder<String?>(
              valueListenable: _clipboardUrl,
              builder: (context, clipboardUrl, _) {
                if (clipboardUrl == null) return const SizedBox.shrink();
                return Card(
                  color: tokens.surface,
                  child: ListTile(
                    leading: Icon(
                      Icons.content_paste_rounded,
                      color: tokens.primary,
                    ),
                    title: const Text('Clipboard link kholein?'),
                    subtitle: Text(
                      clipboardUrl,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: FilledButton(
                      onPressed: () => unawaited(_loadInput(clipboardUrl)),
                      child: const Text('Paste & Go'),
                    ),
                  ),
                );
              },
            ),
          const SizedBox(height: 8),
          Text(
            'Quick Access',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
              color: fg,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final columns = width >= 900
                  ? 8
                  : width >= 600
                  ? 6
                  : 4;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.82,
                ),
                itemCount: _shortcuts.length + 1,
                itemBuilder: (ctx, i) {
                  if (i == _shortcuts.length) {
                    return _shortcutTile(
                      context,
                      icon: Icons.add_rounded,
                      label: 'Add',
                      fg: fg,
                      onTap: _addShortcutDialog,
                    );
                  }
                  final s = _shortcuts[i];
                  final host = Uri.tryParse(s.url)?.host ?? '';
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => unawaited(_loadUrl(s.url, inTab: tab)),
                    onLongPress: () => _shortcutMenu(s),
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: tokens.surface.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: tokens.border),
                          ),
                          alignment: Alignment.center,
                          child: host.isEmpty
                              ? Icon(
                                  Icons.language_rounded,
                                  color: tokens.primary,
                                )
                              : CachedNetworkImage(
                                  cacheManager: KadakImageCacheManager.instance,
                                  imageUrl: faviconUrlForHost(host) ?? '',
                                  width: 30,
                                  height: 30,
                                  memCacheWidth: 90,
                                  errorWidget: (_, _, _) => Icon(
                                    Icons.language_rounded,
                                    color: tokens.primary,
                                  ),
                                ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: fg),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _homeAction(
                context,
                Icons.history_rounded,
                'History',
                () => _showHistoryPanel(),
              ),
              _homeAction(
                context,
                Icons.star_rounded,
                'Bookmarks',
                () => _showBookmarksPanel(),
              ),
              _homeAction(
                context,
                Icons.download_rounded,
                'Downloads',
                () => _showDownloadsPanel(),
              ),
              _homeAction(
                context,
                Icons.visibility_off_rounded,
                'Private',
                () => _openTab(isPrivate: true),
              ),
            ],
          ),
          if (!private && _history.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              'Continue Browsing',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: fg,
              ),
            ),
            const SizedBox(height: 8),
            for (final h in _history.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.history_rounded, color: fg2),
                title: Text(
                  h.title.isEmpty ? h.url : h.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: fg),
                ),
                subtitle: Text(
                  h.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: fg2),
                ),
                onTap: () => unawaited(_loadUrl(h.url, inTab: tab)),
              ),
          ],
          if (private) ...[
            const SizedBox(height: 24),
            Text(
              'Private tab mein history aur session save nahi hote, aur '
              'search suggestions bhi band rehte hain. Lekin imaandari se: '
              'Android WebView ka cookie store app-wide shared hota hai, '
              'isliye ye desktop browser jaisi complete isolation nahi hai '
              '— kuch cookies/site data normal tabs ke saath share ho sakta '
              'hai, aur private tab se kiya gaya download download list '
              'mein dikhega. Private tab band karne par sirf session '
              'cookies clear hote hain.',
              style: TextStyle(color: fg2, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _shortcutTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color fg,
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: tokens.surface.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.border),
            ),
            child: Icon(icon, color: tokens.primary),
          ),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(fontSize: 12, color: fg)),
        ],
      ),
    );
  }

  Widget _homeAction(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    final tokens = context.tokens;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 17, color: tokens.primary),
          label: Text(label, style: const TextStyle(fontSize: 12)),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 10),
            side: BorderSide(color: tokens.border),
          ),
        ),
      ),
    );
  }

  Future<void> _addShortcutDialog() async {
    final nameCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Shortcut add karo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Naam'),
            ),
            TextField(
              controller: urlCtrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'URL'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    final name = nameCtrl.text.trim();
    final rawUrl = urlCtrl.text.trim();
    nameCtrl.dispose();
    urlCtrl.dispose();
    if (ok == true && rawUrl.isNotEmpty) {
      final url = resolveAddressInput(rawUrl);
      setState(
        () => _shortcuts.add(
          BrowserShortcut(
            name: name.isEmpty ? (Uri.tryParse(url)?.host ?? url) : name,
            url: url,
          ),
        ),
      );
      unawaited(_store.saveShortcuts(_shortcuts));
    }
  }

  void _shortcutMenu(BrowserShortcut shortcut) {
    _showBrowserSheet<void>(
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(shortcut.name), subtitle: Text(shortcut.url)),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Shortcut hatao'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _shortcuts.remove(shortcut));
                unawaited(_store.saveShortcuts(_shortcuts));
              },
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- menu

  void _showBrowserMenu() {
    final tab = _tabOrNull;
    if (tab == null) return;
    _showBrowserSheet<void>(
      isScrollControlled: true,
      builder: (ctx) {
        Widget item(
          IconData icon,
          String label,
          VoidCallback onTap, {
          String? subtitle,
        }) {
          return ListTile(
            leading: Icon(icon),
            title: Text(label),
            subtitle: subtitle == null ? null : Text(subtitle),
            onTap: () {
              Navigator.pop(ctx);
              onTap();
            },
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ListTile(
                  title: Text(
                    '🌸 Miku Browser',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text('KadakStore ka apna browser'),
                ),
                item(Icons.add_rounded, 'Naya tab', () => _openTab()),
                item(
                  Icons.visibility_off_rounded,
                  'Naya private tab',
                  () => _openTab(isPrivate: true),
                ),
                item(Icons.restore_rounded, 'Band tab wapas kholo', () {
                  if (_closedTabUrls.isEmpty) {
                    _snack('Koi band tab nahi hai');
                  } else {
                    _openTab(url: _closedTabUrls.removeLast());
                  }
                }),
                item(
                  Icons.tab_rounded,
                  'Saare tabs (${_tabs.length})',
                  _showTabOverview,
                ),
                const Divider(),
                item(Icons.history_rounded, 'History', _showHistoryPanel),
                item(Icons.star_rounded, 'Bookmarks', _showBookmarksPanel),
                item(Icons.download_rounded, 'Downloads', _showDownloadsPanel),
                const Divider(),
                if (!tab.isHome) ...[
                  item(
                    Icons.find_in_page_rounded,
                    'Page mein dhundho',
                    _showFindBar,
                  ),
                  item(
                    Icons.menu_book_rounded,
                    'Reader Mode',
                    () => unawaited(_openReaderMode()),
                  ),
                  item(
                    Icons.translate_rounded,
                    'Google Translate mein kholo (Hindi)',
                    () {
                      final u = Uri.encodeComponent(tab.url);
                      _openTab(
                        url:
                            'https://translate.google.com/translate?sl=auto&tl=hi&u=$u',
                      );
                    },
                    subtitle: 'Page ka URL Google ko jayega',
                  ),
                  item(
                    Icons.desktop_windows_rounded,
                    tab.desktopMode
                        ? 'Mobile site dekho'
                        : 'Desktop site dekho',
                    () async {
                      setState(() => tab.desktopMode = !tab.desktopMode);
                      await tab.controller?.setSettings(
                        settings: _webViewSettings(tab),
                      );
                      await tab.controller?.reload();
                    },
                  ),
                  item(Icons.copy_rounded, 'URL copy karo', () async {
                    await Clipboard.setData(ClipboardData(text: tab.url));
                    _snack('URL copy ho gaya');
                  }),
                  item(
                    Icons.share_rounded,
                    'Page share karo',
                    () => unawaited(Share.share(tab.url)),
                  ),
                  item(
                    Icons.open_in_browser_rounded,
                    'External browser mein kholo',
                    () async {
                      final uri = Uri.tryParse(tab.url);
                      if (uri != null) {
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                  ),
                  item(
                    Icons.code_rounded,
                    'Page source dekho',
                    () => _openTab(url: 'view-source:${tab.url}'),
                  ),
                  item(
                    Icons.info_outline_rounded,
                    'Site info',
                    () => unawaited(_showSiteInfo()),
                  ),
                ],
                const Divider(),
                item(
                  Icons.shield_rounded,
                  'Ad/Tracker blocking',
                  _showAdBlockPanel,
                  subtitle: _settings.adBlockEnabled
                      ? 'ON • ab tak $_blockedCount blocked • '
                            '${_allowlist.length} site allowlist mein'
                      : 'OFF • tap karke settings dekho',
                ),
                item(
                  Icons.settings_rounded,
                  'Browser Settings',
                  _showBrowserSettings,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showSiteInfo() async {
    final tab = _tabOrNull;
    if (tab == null) return;
    var cookieCount = 0;
    try {
      final cookies = await CookieManager.instance().getCookies(
        url: WebUri(tab.url),
      );
      cookieCount = cookies.length;
    } catch (e) {
      _logError('site cookie count', e);
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Site info'),
        content: Text(
          'Title: ${tab.title}\n'
          'URL: ${tab.url}\n'
          'Connection: ${tab.url.startsWith('https://') ? 'Secure (HTTPS) 🔒' : 'Not secure'}\n'
          'Cookies: $cookieCount\n'
          'Mode: ${tab.isPrivate ? 'Private' : 'Normal'}'
          '${tab.desktopMode ? ' • Desktop' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await CookieManager.instance().deleteCookies(
                  url: WebUri(tab.url),
                );
                _snack('Is site ke cookies clear ho gaye');
              } catch (e) {
                _logError('site cookie clear', e);
              }
            },
            child: const Text('Cookies clear karo'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showFindBar() {
    final tab = _tabOrNull;
    if (tab == null || tab.isHome) return;
    final ctrl = TextEditingController();
    tab.findNotifier.value = (active: 0, matches: 0);
    unawaited(
      _showBrowserSheet<void>(
        isScrollControlled: true,
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: ctrl,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: 'Page mein dhundho…',
                    // Live count from onFindResultReceived via the tab's
                    // find notifier (previously this never refreshed
                    // after typing). Isolated builder so the TextField
                    // itself does not rebuild / lose focus.
                    suffixIcon:
                        ValueListenableBuilder<({int active, int matches})>(
                          valueListenable: tab.findNotifier,
                          builder: (context, find, _) => find.matches == 0
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: Text('${find.active}/${find.matches}'),
                                ),
                        ),
                    suffixIconConstraints: const BoxConstraints(
                      minWidth: 0,
                      minHeight: 0,
                    ),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) async {
                    if (v.isEmpty) {
                      await tab.findController.clearMatches();
                      tab.findNotifier.value = (active: 0, matches: 0);
                      return;
                    }
                    await tab.findController.findAll(find: v);
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_up_rounded),
                onPressed: () =>
                    unawaited(tab.findController.findNext(forward: false)),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                onPressed: () =>
                    unawaited(tab.findController.findNext(forward: true)),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () async {
                  await tab.findController.clearMatches();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ).whenComplete(() {
        ctrl.dispose();
        unawaited(tab.findController.clearMatches());
      }),
    );
  }

  Future<void> _openReaderMode() async {
    final tab = _tabOrNull;
    if (tab == null) return;
    String title = tab.title;
    String text = '';
    try {
      final result = await tab.controller?.evaluateJavascript(
        source: '''
        (() => {
          const el = document.querySelector('article') ||
                     document.querySelector('main') || document.body;
          return JSON.stringify({
            title: document.title,
            text: (el ? el.innerText : '').slice(0, 60000)
          });
        })()
      ''',
      );
      final raw = result is String ? result : jsonEncode(result);
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        title = (decoded['title'] as String?) ?? title;
        text = (decoded['text'] as String?) ?? '';
      } else if (decoded is String) {
        final inner = jsonDecode(decoded);
        if (inner is Map) {
          title = (inner['title'] as String?) ?? title;
          text = (inner['text'] as String?) ?? '';
        }
      }
    } catch (e) {
      _logError('reader mode extraction', e);
    }
    if (!mounted) return;
    if (text.trim().length < 80) {
      _snack('Is page par reader mode ke liye text nahi mila');
      return;
    }
    var fontSize = 17.0;
    var theme = 0; // 0 light, 1 dark, 2 sepia
    final words = text.split(RegExp(r'\s+')).length;
    final minutes = (words / 200).ceil().clamp(1, 999);
    await _showBrowserSheet<void>(
      isScrollControlled: true,
      maxWidth: 760,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final bg = [
            Colors.white,
            const Color(0xFF121212),
            const Color(0xFFF4ECD8),
          ][theme];
          final fg = theme == 1 ? Colors.white : Colors.black87;
          return Container(
            height: MediaQuery.of(ctx).size.height * 0.92,
            color: bg,
            child: Column(
              children: [
                AppBar(
                  backgroundColor: bg,
                  foregroundColor: fg,
                  elevation: 0,
                  title: const Text('Reader Mode'),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.text_decrease_rounded),
                      onPressed: () => setSheet(
                        () => fontSize = (fontSize - 1).clamp(13, 26),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.text_increase_rounded),
                      onPressed: () => setSheet(
                        () => fontSize = (fontSize + 1).clamp(13, 26),
                      ),
                    ),
                    PopupMenuButton<int>(
                      icon: const Icon(Icons.palette_rounded),
                      onSelected: (v) => setSheet(() => theme = v),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 0, child: Text('Light')),
                        PopupMenuItem(value: 1, child: Text('Dark')),
                        PopupMenuItem(value: 2, child: Text('Sepia')),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.share_rounded),
                      onPressed: () =>
                          unawaited(Share.share('$title\n${tab.url}')),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(22),
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: fg,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$minutes min read • ${tab.url}',
                        style: TextStyle(
                          color: fg.withValues(alpha: 0.6),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SelectableText(
                        text,
                        style: TextStyle(
                          fontSize: fontSize,
                          height: 1.65,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------- tab overview

  void _showTabOverview() {
    final active = _tabOrNull;
    if (active != null) unawaited(_capturePreview(active));
    _showBrowserSheet<void>(
      isScrollControlled: true,
      maxWidth: 900,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final tokens = ctx.tokens;
          return Container(
            height: MediaQuery.of(ctx).size.height * 0.88,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      'Tabs (${_tabs.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.visibility_off_rounded),
                      tooltip: 'Private tab',
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openTab(isPrivate: true);
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_rounded),
                      tooltip: 'Naya tab',
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openTab();
                      },
                    ),
                    TextButton(
                      onPressed: () {
                        final pinned = _tabs.where((t) => t.pinned).toList();
                        final removed = _tabs.where((t) => !t.pinned).toList();
                        final hadPrivate = removed.any((t) => t.isPrivate);
                        setState(() {
                          _tabs
                            ..clear()
                            ..addAll(
                              pinned.isEmpty
                                  ? [
                                      _newTab(
                                        isPrivate: false,
                                        isHome: true,
                                        url: 'about:blank',
                                      ),
                                    ]
                                  : pinned,
                            );
                          _activeTab = 0;
                          _wakeTab(_tab);
                        });
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          for (final tab in removed) {
                            tab.disposeNotifiers();
                          }
                        });
                        _syncAddressBar();
                        _syncClockTimer();
                        unawaited(_saveSession());
                        unawaited(_enforceWebViewBudget());
                        if (hadPrivate) unawaited(_cleanupPrivate());
                        setSheet(() {});
                      },
                      child: const Text('Sab band karo'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      // Width-based columns: landscape/tablet get more,
                      // narrower tiles instead of two giant ones.
                      final columns = width >= 1000
                          ? 5
                          : width >= 760
                          ? 4
                          : width >= 520
                          ? 3
                          : 2;
                      return GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: columns > 2 ? 1.0 : 0.78,
                        ),
                        itemCount: _tabs.length,
                        itemBuilder: (ctx, i) {
                          final t = _tabs[i];
                          final active = i == _activeTab;
                          return GestureDetector(
                            onTap: () {
                              Navigator.pop(ctx);
                              _switchTab(i);
                            },
                            onLongPress: () => _tabMenu(i, setSheet),
                            child: Container(
                              decoration: BoxDecoration(
                                color: t.isPrivate
                                    ? Color.alphaBlend(
                                        tokens.accent.withValues(alpha: 0.22),
                                        tokens.surface,
                                      )
                                    : tokens.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: active
                                      ? tokens.primary
                                      : tokens.border,
                                  width: active ? 2 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      10,
                                      8,
                                      4,
                                      4,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          t.isPrivate
                                              ? Icons.visibility_off_rounded
                                              : Icons.language_rounded,
                                          size: 15,
                                          color: tokens.primary,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: ValueListenableBuilder<String>(
                                            valueListenable: t.titleNotifier,
                                            builder: (context, title, _) =>
                                                Text(
                                                  t.isHome
                                                      ? 'Miku Home'
                                                      : (title.isEmpty
                                                            ? t.url
                                                            : title),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: tokens.textPrimary,
                                                  ),
                                                ),
                                          ),
                                        ),
                                        if (t.hibernated)
                                          Icon(
                                            Icons.bedtime_rounded,
                                            size: 14,
                                            color: tokens.textSecondary,
                                          ),
                                        if (t.pinned)
                                          Icon(
                                            Icons.push_pin_rounded,
                                            size: 14,
                                            color: tokens.primary,
                                          ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 17,
                                          ),
                                          onPressed: () {
                                            _closeTab(i);
                                            setSheet(() {});
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: t.preview != null
                                        ? Image.memory(
                                            t.preview!,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                          )
                                        : Container(
                                            color: tokens.surfaceAlt,
                                            alignment: Alignment.center,
                                            child: Icon(
                                              t.isHome
                                                  ? Icons.home_rounded
                                                  : Icons.language_rounded,
                                              size: 40,
                                              color: tokens.textSecondary,
                                            ),
                                          ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: ValueListenableBuilder<String>(
                                      valueListenable: t.urlNotifier,
                                      builder: (context, url, _) => Text(
                                        url,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                const Text(
                  'Long-press: pin / duplicate tab',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _tabMenu(int index, StateSetter refreshSheet) {
    if (index < 0 || index >= _tabs.length) return;
    final t = _tabs[index];
    _showBrowserSheet<void>(
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                t.pinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
              ),
              title: Text(t.pinned ? 'Tab unpin karo' : 'Tab pin karo'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => t.pinned = !t.pinned);
                refreshSheet(() {});
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy_all_rounded),
              title: const Text('Tab duplicate karo'),
              onTap: () {
                Navigator.pop(ctx);
                _openTab(url: t.isHome ? null : t.url, isPrivate: t.isPrivate);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close_rounded),
              title: const Text('Tab band karo'),
              onTap: () {
                Navigator.pop(ctx);
                _closeTab(index);
                refreshSheet(() {});
              },
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------------------- panels

  Widget _panelScaffold(
    BuildContext ctx, {
    required String title,
    required Widget child,
    List<Widget> actions = const [],
  }) {
    return Container(
      height: MediaQuery.of(ctx).size.height * 0.88,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              ...actions,
            ],
          ),
          const SizedBox(height: 10),
          Expanded(child: child),
        ],
      ),
    );
  }

  void _showHistoryPanel() {
    var query = '';
    _showBrowserSheet<void>(
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final filtered = _history
              .where(
                (h) =>
                    query.isEmpty ||
                    h.title.toLowerCase().contains(query) ||
                    h.url.toLowerCase().contains(query),
              )
              .toList();
          return _panelScaffold(
            ctx,
            title: 'History',
            actions: [
              PopupMenuButton<int>(
                icon: const Icon(Icons.delete_sweep_rounded),
                tooltip: 'History clear karo',
                onSelected: (hours) {
                  setState(() {
                    if (hours < 0) {
                      _history = [];
                    } else {
                      final cutoff = DateTime.now()
                          .subtract(Duration(hours: hours))
                          .millisecondsSinceEpoch;
                      _history = _history
                          .where((h) => h.visitedAtMs < cutoff)
                          .toList();
                    }
                  });
                  unawaited(_store.saveHistory(_history));
                  setSheet(() {});
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 1, child: Text('Last 1 hour')),
                  PopupMenuItem(value: 24, child: Text('Last 24 hours')),
                  PopupMenuItem(value: 168, child: Text('Last 7 days')),
                  PopupMenuItem(value: 720, child: Text('Last 30 days')),
                  PopupMenuItem(value: -1, child: Text('Sab clear karo')),
                ],
              ),
            ],
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'History search karo…',
                    prefixIcon: Icon(Icons.search_rounded),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setSheet(() => query = v.toLowerCase()),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(child: Text('History khaali hai'))
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final h = filtered[i];
                            final date = DateTime.fromMillisecondsSinceEpoch(
                              h.visitedAtMs,
                            );
                            return ListTile(
                              leading: const Icon(Icons.history_rounded),
                              title: Text(
                                h.title.isEmpty ? h.url : h.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${h.url}\n${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')} • ${h.visitCount} visits',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              isThreeLine: true,
                              trailing: IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  setState(() => _history.remove(h));
                                  unawaited(_store.saveHistory(_history));
                                  setSheet(() {});
                                },
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                unawaited(_loadUrl(h.url));
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showBookmarksPanel() {
    var query = '';
    _showBrowserSheet<void>(
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final filtered = _bookmarks
              .where(
                (b) =>
                    query.isEmpty ||
                    b.title.toLowerCase().contains(query) ||
                    b.url.toLowerCase().contains(query),
              )
              .toList();
          return _panelScaffold(
            ctx,
            title: 'Bookmarks ⭐',
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Bookmarks search karo…',
                    prefixIcon: Icon(Icons.search_rounded),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setSheet(() => query = v.toLowerCase()),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? KadakEmptyState(
                          kind: KadakEmptyKind.emptyBookmarks,
                          compact: true,
                          reasonOverride: query.isEmpty
                              ? 'Page par ⭐ dabakar save karo — bookmark '
                                    'yahan dikhega.'
                              : '"$query" ke liye koi bookmark nahi mila.',
                          actionLabelOverride: 'Panel Band Karo',
                          onAction: () => Navigator.pop(ctx),
                        )
                      : ListView.builder(
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final b = filtered[i];
                            return ListTile(
                              leading: const Icon(Icons.star_rounded),
                              title: Text(
                                b.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                b.folder.isEmpty
                                    ? b.url
                                    : '${b.folder} • ${b.url}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (action) async {
                                  if (action == 'delete') {
                                    setState(() => _bookmarks.remove(b));
                                    unawaited(_store.saveBookmarks(_bookmarks));
                                    setSheet(() {});
                                  } else if (action == 'edit') {
                                    await _editBookmark(b);
                                    setSheet(() {});
                                  } else if (action == 'share') {
                                    unawaited(Share.share(b.url));
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit karo'),
                                  ),
                                  PopupMenuItem(
                                    value: 'share',
                                    child: Text('Share karo'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete karo'),
                                  ),
                                ],
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                unawaited(_loadUrl(b.url));
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _editBookmark(BrowserBookmark bookmark) async {
    final titleCtrl = TextEditingController(text: bookmark.title);
    final folderCtrl = TextEditingController(text: bookmark.folder);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bookmark edit karo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: folderCtrl,
              decoration: const InputDecoration(labelText: 'Folder (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final title = titleCtrl.text.trim();
    final folder = folderCtrl.text.trim();
    titleCtrl.dispose();
    folderCtrl.dispose();
    if (ok == true) {
      final index = _bookmarks.indexOf(bookmark);
      if (index >= 0) {
        setState(() {
          _bookmarks[index] = BrowserBookmark(
            title: title,
            url: bookmark.url,
            folder: folder,
            addedAtMs: bookmark.addedAtMs,
          );
        });
        unawaited(_store.saveBookmarks(_bookmarks));
      }
    }
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  void _showDownloadsPanel() {
    _showBrowserSheet<void>(
      isScrollControlled: true,
      builder: (ctx) => ValueListenableBuilder<List<BrowserDownload>>(
        // Progress updates arrive throttled via this notifier; no polling
        // timer and no whole-screen rebuilds.
        valueListenable: _downloadsUi,
        builder: (ctx, downloads, _) {
          return _panelScaffold(
            ctx,
            title: 'Downloads',
            child: downloads.isEmpty
                ? KadakEmptyState(
                    kind: KadakEmptyKind.emptyDownloads,
                    compact: true,
                    reasonOverride:
                        'Browser se kuch download karo, woh yahan '
                        'dikhega — file Downloads/KadakStore mein '
                        'jaati hai.',
                    actionLabelOverride: 'Panel Band Karo',
                    onAction: () => Navigator.pop(ctx),
                  )
                : ListView.builder(
                    itemCount: downloads.length,
                    itemBuilder: (ctx, i) {
                      final d = downloads[i];
                      final speed = _downloadSpeeds[d.id];
                      return ListTile(
                        leading: Icon(
                          d.status == BrowserDownloadStatus.completed
                              ? Icons.download_done_rounded
                              : Icons.downloading_rounded,
                        ),
                        title: Text(
                          d.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${d.category} • ${_formatBytes(d.receivedBytes)}'
                              '${d.totalBytes > 0 ? ' / ${_formatBytes(d.totalBytes)}' : ''}'
                              '${speed != null ? ' • ${_formatBytes(speed.round())}/s' : ''}'
                              ' • ${d.status.name}'
                              '${d.status == BrowserDownloadStatus.completed ? '\n${d.locationLabel}' : ''}',
                            ),
                            if (d.status == BrowserDownloadStatus.downloading)
                              LinearProgressIndicator(
                                value: d.totalBytes > 0 ? d.progress : null,
                              ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            switch (action) {
                              case 'pause':
                                _pauseDownload(d);
                              case 'resume':
                                unawaited(_runDownload(d));
                              case 'open':
                                var ok = false;
                                if (d.isInPublicDownloads) {
                                  try {
                                    ok =
                                        await _platformChannel
                                            .invokeMethod<bool>(
                                              'browserOpenDownload',
                                              {'uri': d.publicUri},
                                            ) ??
                                        false;
                                  } catch (e) {
                                    _logError('download open', e);
                                  }
                                } else {
                                  ok = await launchUrl(
                                    Uri.file(d.savedPath),
                                    mode: LaunchMode.externalApplication,
                                  );
                                }
                                if (!ok) {
                                  _snack(
                                    'File kholne wala app nahi mila, share karke dekho',
                                  );
                                }
                              case 'share':
                                if (d.isInPublicDownloads) {
                                  var shared = false;
                                  try {
                                    shared =
                                        await _platformChannel
                                            .invokeMethod<bool>(
                                              'browserShareDownload',
                                              {'uri': d.publicUri},
                                            ) ??
                                        false;
                                  } catch (e) {
                                    _logError('download share', e);
                                  }
                                  if (!shared) {
                                    _snack('Share nahi ho paya');
                                  }
                                } else {
                                  unawaited(
                                    Share.shareXFiles([XFile(d.savedPath)]),
                                  );
                                }
                              case 'delete':
                                await _deleteDownload(d);
                            }
                          },
                          itemBuilder: (_) => [
                            if (d.status == BrowserDownloadStatus.downloading)
                              const PopupMenuItem(
                                value: 'pause',
                                child: Text('Pause'),
                              ),
                            if (d.status == BrowserDownloadStatus.paused ||
                                d.status == BrowserDownloadStatus.failed)
                              const PopupMenuItem(
                                value: 'resume',
                                child: Text('Resume / Retry'),
                              ),
                            if (d.status ==
                                BrowserDownloadStatus.completed) ...[
                              const PopupMenuItem(
                                value: 'open',
                                child: Text('Kholo'),
                              ),
                              const PopupMenuItem(
                                value: 'share',
                                child: Text('Share karo'),
                              ),
                            ],
                            const PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete karo'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }

  /// Adblock panel: on/off, asal blocked count, aur allowlist ka poora
  /// UI (site jodo/hatao, current site ek tap mein). Allowlist wali site
  /// ke ads/trackers block nahi hote — site tootti ho toh yahi ilaaj hai.
  void _showAdBlockPanel() {
    final addCtrl = TextEditingController();
    unawaited(
      _showBrowserSheet<void>(
        isScrollControlled: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheet) {
            final tokens = ctx.tokens;
            final currentHost =
                Uri.tryParse(_tabOrNull?.url ?? '')?.host.toLowerCase() ?? '';
            Future<void> persistAllowlist() async {
              await _store.saveAllowlist(_allowlist);
              setSheet(() {});
              // Blocking faisla page load par hota hai.
              await _tabOrNull?.controller?.reload();
            }

            return _panelScaffold(
              ctx,
              title: 'Ad/Tracker Blocking',
              child: ListView(
                children: [
                  SwitchListTile(
                    title: const Text('Blocking ON/OFF'),
                    subtitle: Text(
                      'Ab tak $_blockedCount requests blocked. Curated '
                      'list hai — har ad block nahi hoga, first-party '
                      'ads dikh sakte hain.',
                    ),
                    value: _settings.adBlockEnabled,
                    onChanged: (v) async {
                      setState(
                        () => _settings = _settings.copyWith(adBlockEnabled: v),
                      );
                      await _store.saveSettings(_settings);
                      await _applySettingsToTabs();
                      await _tabOrNull?.controller?.reload();
                      setSheet(() {});
                    },
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text(
                      'Allowlist (in sites par blocking band)',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: const Text(
                      'Site tootti ho ya login nahi hota ho toh use '
                      'allowlist mein dalo.',
                    ),
                  ),
                  if (currentHost.isNotEmpty &&
                      !_tabOrNull!.isHome &&
                      !_allowlist.contains(currentHost))
                    ListTile(
                      leading: Icon(
                        Icons.add_circle_outline_rounded,
                        color: tokens.primary,
                      ),
                      title: Text('Current site jodo: $currentHost'),
                      onTap: () async {
                        setState(() => _allowlist.add(currentHost));
                        await persistAllowlist();
                      },
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: addCtrl,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              labelText: 'Site ka domain',
                              hintText: 'example.com',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: () async {
                            final host = normalizeAllowlistHost(addCtrl.text);
                            if (host == null) {
                              _snack('Sahi domain likho, jaise example.com');
                              return;
                            }
                            addCtrl.clear();
                            setState(() => _allowlist.add(host));
                            await persistAllowlist();
                          },
                          child: const Text('Jodo'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_allowlist.isEmpty)
                    const ListTile(
                      title: Text('Allowlist khaali hai'),
                      subtitle: Text(
                        'Koi site exempt nahi hai — blocking sab par laagu hai.',
                      ),
                    )
                  else
                    for (final host in _allowlist.toList()..sort())
                      ListTile(
                        leading: Icon(
                          Icons.verified_user_rounded,
                          color: tokens.success,
                        ),
                        title: Text(host),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          tooltip: 'Allowlist se hatao',
                          onPressed: () async {
                            setState(() => _allowlist.remove(host));
                            await persistAllowlist();
                          },
                        ),
                      ),
                ],
              ),
            );
          },
        ),
      ).whenComplete(addCtrl.dispose),
    );
  }

  /// Remembered site permissions (camera/mic/location) — dekho aur
  /// revoke karo. Revoke ke baad site dobara maangegi.
  void _showSitePermissionsPanel() {
    unawaited(
      _showBrowserSheet<void>(
        isScrollControlled: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheet) {
            final tokens = ctx.tokens;
            return _panelScaffold(
              ctx,
              title: 'Site Permissions',
              child: _sitePermissions.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Abhi kisi site ki permission yaad nahi rakhi '
                          'hai. Jab koi site camera/mic/location '
                          'maangegi aur tum "yaad rakho" chunoge, woh '
                          'yahan dikhegi.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView(
                      children: [
                        for (final rule in _sitePermissions)
                          ListTile(
                            leading: Icon(
                              switch (rule.kind) {
                                SitePermissionKind.camera =>
                                  Icons.videocam_rounded,
                                SitePermissionKind.microphone =>
                                  Icons.mic_rounded,
                                SitePermissionKind.location =>
                                  Icons.location_on_rounded,
                              },
                              color: rule.allowed
                                  ? tokens.success
                                  : tokens.danger,
                            ),
                            title: Text(rule.host),
                            subtitle: Text(
                              '${rule.kind.label} • '
                              '${rule.allowed ? 'Allowed' : 'Blocked'}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline_rounded),
                              tooltip: 'Bhool jao (dobara poochhega)',
                              onPressed: () async {
                                setState(
                                  () => _sitePermissions = _sitePermissions
                                      .where((r) => r != rule)
                                      .toList(),
                                );
                                await _store.saveSitePermissions(
                                  _sitePermissions,
                                );
                                setSheet(() {});
                              },
                            ),
                          ),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }

  void _showBrowserSettings() {
    // Created once for the sheet (previously a new controller was created
    // on every rebuild, leaking and resetting the cursor).
    final customTemplateCtrl = TextEditingController(
      text: _settings.customSearchTemplate,
    );
    var textZoomDraft = _settings.textZoom.toDouble();
    unawaited(
      _showBrowserSheet<void>(
        isScrollControlled: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setSheet) {
            Future<void> update(BrowserSettings next) async {
              setState(() => _settings = next);
              setSheet(() {});
              await _store.saveSettings(next);
              await _applySettingsToTabs();
            }

            return _panelScaffold(
              ctx,
              title: 'Browser Settings',
              child: ListView(
                children: [
                  ListTile(
                    title: const Text('Search engine'),
                    trailing: DropdownButton<String>(
                      value: _settings.searchEngineId,
                      items: [
                        for (final e in kSearchEngines)
                          DropdownMenuItem(value: e.id, child: Text(e.name)),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          _suggestionCache.clear();
                          _cancelSuggestions();
                          unawaited(
                            update(_settings.copyWith(searchEngineId: v)),
                          );
                        }
                      },
                    ),
                  ),
                  if (_settings.searchEngineId == 'custom')
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        controller: customTemplateCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Custom search URL (%s = query)',
                          hintText: 'https://example.com/search?q=%s',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (v) => unawaited(
                          update(_settings.copyWith(customSearchTemplate: v)),
                        ),
                      ),
                    ),
                  SwitchListTile(
                    title: const Text('Search suggestions'),
                    subtitle: const Text(
                      'Sirf chune hue search engine ko query jaati hai; '
                      'jis engine ka suggestion service nahi hai wahan sirf '
                      'history dikhti hai. Private tab mein hamesha band.',
                    ),
                    value: _settings.searchSuggestions,
                    onChanged: (v) => unawaited(
                      update(_settings.copyWith(searchSuggestions: v)),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('JavaScript'),
                    subtitle: const Text(
                      'Band karne par kai sites kaam nahi karengi',
                    ),
                    value: _settings.javaScriptEnabled,
                    onChanged: (v) => unawaited(
                      update(_settings.copyWith(javaScriptEnabled: v)),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Ad / Tracker blocking'),
                    subtitle: Text(
                      'Ab tak $_blockedCount requests blocked. Curated list hai, har ad block nahi hoga.',
                    ),
                    value: _settings.adBlockEnabled,
                    onChanged: (v) async {
                      await update(_settings.copyWith(adBlockEnabled: v));
                      // Interception is wired at WebView creation, so reload.
                      await _tabOrNull?.controller?.reload();
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.verified_user_rounded),
                    title: const Text('Adblock allowlist'),
                    subtitle: Text(
                      _allowlist.isEmpty
                          ? 'Koi site exempt nahi hai'
                          : '${_allowlist.length} site par blocking band hai',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showAdBlockPanel,
                  ),
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings_rounded),
                    title: const Text('Site permissions'),
                    subtitle: Text(
                      _sitePermissions.isEmpty
                          ? 'Camera/mic/location ki yaad rakhi permission koi nahi'
                          : '${_sitePermissions.length} yaad rakhi permission — dekho/revoke karo',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showSitePermissionsPanel,
                  ),
                  SwitchListTile(
                    title: const Text('Third-party cookies'),
                    subtitle: const Text(
                      'OFF = zyada privacy, kuch logins par asar pad sakta hai',
                    ),
                    value: _settings.thirdPartyCookies,
                    onChanged: (v) => unawaited(
                      update(_settings.copyWith(thirdPartyCookies: v)),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Do Not Track'),
                    subtitle: const Text(
                      'Navigation shuru karte waqt DNT header bheja jata hai',
                    ),
                    value: _settings.doNotTrack,
                    onChanged: (v) =>
                        unawaited(update(_settings.copyWith(doNotTrack: v))),
                  ),
                  SwitchListTile(
                    title: const Text('Desktop mode (default)'),
                    value: _settings.desktopModeDefault,
                    onChanged: (v) => unawaited(
                      update(_settings.copyWith(desktopModeDefault: v)),
                    ),
                  ),
                  SwitchListTile(
                    title: const Text('Session restore'),
                    subtitle: const Text(
                      'App dobara khulne par tabs wapas laao',
                    ),
                    value: _settings.restoreSession,
                    onChanged: (v) => unawaited(
                      update(_settings.copyWith(restoreSession: v)),
                    ),
                  ),
                  ListTile(
                    title: const Text('Text size'),
                    subtitle: Slider(
                      value: textZoomDraft,
                      min: 50,
                      max: 200,
                      divisions: 15,
                      label: '${textZoomDraft.round()}%',
                      // Draft locally while dragging; persisting + applying
                      // to every tab happens once, on release.
                      onChanged: (v) => setSheet(() => textZoomDraft = v),
                      onChangeEnd: (v) => unawaited(
                        update(_settings.copyWith(textZoom: v.round())),
                      ),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.delete_sweep_rounded),
                    title: const Text('Browsing data clear karo'),
                    subtitle: const Text(
                      'History, cookies aur cache saaf hoga',
                    ),
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: ctx,
                        builder: (dctx) => AlertDialog(
                          title: const Text('Data clear karein?'),
                          content: const Text(
                            'History, cookies aur cache delete ho jayega. Bookmarks aur downloads rahenge.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dctx, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(dctx, true),
                              child: const Text('Clear karo'),
                            ),
                          ],
                        ),
                      );
                      if (ok != true) return;
                      setState(() => _history = []);
                      await _store.saveHistory(_history);
                      try {
                        await CookieManager.instance().deleteAllCookies();
                        await WebStorageManager.instance().deleteAllData();
                        await InAppWebViewController.clearAllCache();
                      } catch (e) {
                        _logError('clear browsing data', e);
                      }
                      _snack('Browsing data clear ho gaya 🧹');
                      setSheet(() {});
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text('Miku Browser ke baare mein'),
                    subtitle: const Text(
                      'Engine: Android System WebView. Private tabs history '
                      'aur session save nahi karte aur unmein search '
                      'suggestions band rehte hain, lekin Android ka cookie '
                      'store app-wide shared hota hai — complete isolation '
                      'possible nahi hai, kuch cookies/site data share ho '
                      'sakta hai aur private download download list mein '
                      'dikhega. Ad blocking curated domain list se hota hai, '
                      'first-party ads phir bhi dikh sakte hain. SSL '
                      'certificate errors kabhi bypass nahi hote.',
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ).whenComplete(customTemplateCtrl.dispose),
    );
  }
}
