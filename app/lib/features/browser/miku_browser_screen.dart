import 'dart:async';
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
import 'browser_models.dart';
import 'browser_store.dart';

/// Miku Browser — KadakStore's integrated premium browser tab.
///
/// Engine: Android System WebView via flutter_inappwebview (real HTML5/CSS/
/// JS/WebAssembly rendering, cookies, DOM storage, IndexedDB, service
/// workers, HTML5 media, file upload/download hooks). The browser UI is
/// driven by KadakStore's theme tokens, so all 28 app themes restyle it.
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
  String url;
  String title = '';
  int progress = 0;
  bool loading = false;
  bool canBack = false;
  bool canForward = false;
  String? errorMessage;
  Uint8List? preview;
  int findMatches = 0;
  int findActive = 0;
  InAppWebViewController? controller;
  PullToRefreshController? pullToRefresh;
  late final FindInteractionController findController;
  final GlobalKey webViewKey = GlobalKey();

  _BrowserTab({
    required this.id,
    required this.isPrivate,
    required this.isHome,
    required this.url,
    required this.desktopMode,
  }) {
    findController = FindInteractionController(
      onFindResultReceived:
          (controller, activeMatchOrdinal, numberOfMatches, isDoneCounting) {
            findActive = activeMatchOrdinal + 1;
            findMatches = numberOfMatches;
          },
    );
  }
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
  int _blockedCount = 0;
  int _blockedThisSession = 0;

  final List<_BrowserTab> _tabs = [];
  final List<String> _closedTabUrls = [];
  int _activeTab = 0;
  int _tabSeq = 0;
  bool _ready = false;
  bool _toolbarVisible = true;
  bool _fullscreen = false;
  int _lastScrollY = 0;
  List<String> _suggestions = [];
  String? _clipboardUrl;
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  final Map<String, CancelToken> _downloadTokens = {};
  final Map<String, double> _downloadSpeeds = {};

  _BrowserTab get _tab => _tabs[_activeTab];

  static const String _desktopUa =
      'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/131.0.0.0 Safari/537.36 MikuBrowser/1.0';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _addressFocus.addListener(() {
      if (_addressFocus.hasFocus) {
        _addressCtrl.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _addressCtrl.text.length,
        );
        _checkClipboard();
      } else {
        setState(() => _suggestions = []);
      }
    });
    _clockTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    unawaited(_init());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    _addressCtrl.dispose();
    _addressFocus.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_saveSession());
    }
  }

  Future<void> _init() async {
    _settings = await _store.loadSettings();
    _history = await _store.loadHistory();
    _bookmarks = await _store.loadBookmarks();
    _shortcuts = await _store.loadShortcuts();
    _downloads = await _store.loadDownloads();
    _allowlist = await _store.loadAllowlist();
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
    }
    if (!mounted) return;
    setState(() => _ready = true);
    _syncAddressBar();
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

  // ---------------------------------------------------------------- tabs

  void _openTab({String? url, bool isPrivate = false, bool switchTo = true}) {
    final tab = _newTab(
      isPrivate: isPrivate,
      isHome: url == null,
      url: url ?? 'about:blank',
    );
    setState(() {
      _tabs.add(tab);
      if (switchTo) _activeTab = _tabs.length - 1;
    });
    _syncAddressBar();
    unawaited(_saveSession());
  }

  void _closeTab(int index) {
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
    });
    _syncAddressBar();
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
    } catch (_) {}
  }

  void _switchTab(int index) {
    unawaited(_capturePreview(_tab));
    setState(() {
      _activeTab = index;
      _toolbarVisible = true;
    });
    _syncAddressBar();
  }

  Future<void> _capturePreview(_BrowserTab tab) async {
    try {
      final shot = await tab.controller?.takeScreenshot();
      if (shot != null) tab.preview = shot;
    } catch (_) {}
  }

  // ---------------------------------------------------------- navigation

  Map<String, String> _requestHeaders() => {
    if (_settings.doNotTrack) 'DNT': '1',
    'X-Requested-With': 'com.techkadak.kadakstore',
  };

  Future<void> _loadInput(String input, {_BrowserTab? inTab}) async {
    final tab = inTab ?? _tab;
    final url = resolveAddressInput(
      input,
      engine: _settings.searchEngine,
      customTemplate: _settings.customSearchTemplate,
    );
    await _loadUrl(url, inTab: tab);
  }

  Future<void> _loadUrl(String url, {_BrowserTab? inTab}) async {
    final tab = inTab ?? _tab;
    setState(() {
      tab.isHome = url == 'about:blank';
      tab.url = url;
      tab.errorMessage = null;
      _suggestions = [];
    });
    _addressFocus.unfocus();
    _syncAddressBar();
    await tab.controller?.loadUrl(
      urlRequest: URLRequest(url: WebUri(url), headers: _requestHeaders()),
    );
    unawaited(_saveSession());
  }

  void _syncAddressBar() {
    if (_tabs.isEmpty) return;
    final tab = _tab;
    _addressCtrl.text = tab.isHome ? '' : tab.url;
  }

  Future<void> _checkClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (mounted) {
        setState(() => _clipboardUrl = looksLikeUrl(text) ? text : null);
      }
    } catch (_) {}
  }

  Future<void> _fetchSuggestions(String query) async {
    if (!_settings.searchSuggestions || query.trim().length < 2) {
      setState(() => _suggestions = []);
      return;
    }
    final historyMatches = _history
        .where(
          (h) =>
              h.title.toLowerCase().contains(query.toLowerCase()) ||
              h.url.toLowerCase().contains(query.toLowerCase()),
        )
        .map((h) => h.url)
        .take(3)
        .toList();
    try {
      final res = await _dio.get<dynamic>(
        'https://suggestqueries.google.com/complete/search',
        queryParameters: {'client': 'firefox', 'q': query},
        options: Options(responseType: ResponseType.json),
      );
      final data = res.data;
      final remote = (data is List && data.length > 1 && data[1] is List)
          ? (data[1] as List).whereType<String>().take(6).toList()
          : <String>[];
      if (!mounted || !_addressFocus.hasFocus) return;
      setState(() => _suggestions = {...historyMatches, ...remote}.toList());
    } catch (_) {
      if (mounted) setState(() => _suggestions = historyMatches);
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
    unawaited(_store.saveHistory(_history));
  }

  bool get _isBookmarked => _bookmarks.any((b) => b.url == _tab.url);

  void _toggleBookmark() {
    final tab = _tab;
    if (tab.isHome) return;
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

  Future<void> _startDownload(String url, {String suggestedName = ''}) async {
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
    );
    setState(() => _downloads.insert(0, download));
    _snack('Download shuru: $fileName');
    unawaited(_runDownload(download));
  }

  Future<void> _runDownload(BrowserDownload download) async {
    final file = File(download.savedPath);
    var existing = await file.exists() ? await file.length() : 0;
    if (download.status == BrowserDownloadStatus.completed) existing = 0;
    final token = CancelToken();
    _downloadTokens[download.id] = token;
    _updateDownload(
      download.id,
      status: BrowserDownloadStatus.downloading,
      received: existing,
    );
    final stopwatch = Stopwatch()..start();
    var lastBytes = existing;
    var lastMs = 0;
    try {
      final response = await _dio.get<ResponseBody>(
        download.url,
        cancelToken: token,
        options: Options(
          responseType: ResponseType.stream,
          headers: {
            if (existing > 0) 'Range': 'bytes=$existing-',
            'User-Agent': _desktopUa,
          },
          validateStatus: (s) => s != null && s < 400,
        ),
      );
      final resumed = response.statusCode == 206 && existing > 0;
      if (!resumed) existing = 0;
      final contentLength =
          int.tryParse(response.headers.value('content-length') ?? '') ?? 0;
      final total = contentLength > 0 ? existing + contentLength : 0;
      _updateDownload(download.id, total: total, received: existing);
      final sink = file.openWrite(
        mode: resumed ? FileMode.append : FileMode.write,
      );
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
        _updateDownload(download.id, received: received);
      }
      await sink.flush();
      await sink.close();
      if (token.isCancelled) {
        _updateDownload(
          download.id,
          status: BrowserDownloadStatus.paused,
          received: received,
        );
      } else {
        _updateDownload(
          download.id,
          status: BrowserDownloadStatus.completed,
          received: received,
          total: total > 0 ? total : received,
        );
        _snack('Download complete ✅ ${download.fileName}');
      }
    } on DioException catch (e) {
      _updateDownload(
        download.id,
        status: CancelToken.isCancel(e)
            ? BrowserDownloadStatus.paused
            : BrowserDownloadStatus.failed,
      );
      if (!CancelToken.isCancel(e)) {
        _snack('Download fail ho gaya — retry kar sakte ho');
      }
    } catch (_) {
      _updateDownload(download.id, status: BrowserDownloadStatus.failed);
    } finally {
      _downloadTokens.remove(download.id);
      _downloadSpeeds.remove(download.id);
      unawaited(_store.saveDownloads(_downloads));
    }
  }

  void _updateDownload(
    String id, {
    int? total,
    int? received,
    BrowserDownloadStatus? status,
  }) {
    final index = _downloads.indexWhere((d) => d.id == id);
    if (index < 0) return;
    final updated = _downloads[index].copyWith(
      totalBytes: total,
      receivedBytes: received,
      status: status,
    );
    if (mounted) {
      setState(() => _downloads[index] = updated);
    } else {
      _downloads[index] = updated;
    }
  }

  void _pauseDownload(BrowserDownload download) {
    _downloadTokens[download.id]?.cancel('paused');
  }

  Future<void> _deleteDownload(
    BrowserDownload download, {
    bool deleteFile = true,
  }) async {
    _pauseDownload(download);
    if (deleteFile) {
      try {
        final f = File(download.savedPath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    setState(() => _downloads.removeWhere((d) => d.id == download.id));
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
    for (final tab in _tabs) {
      await tab.controller?.setSettings(settings: _webViewSettings(tab));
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
        setState(() {
          tab.loading = true;
          tab.progress = 0;
          tab.errorMessage = null;
          if (url != null) tab.url = url.toString();
        });
        if (identical(tab, _tab)) _syncAddressBar();
      },
      onProgressChanged: (controller, progress) {
        if (!mounted) return;
        setState(() => tab.progress = progress);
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
        setState(() {
          tab.loading = false;
          tab.progress = 100;
          if (url != null) tab.url = url.toString();
          if (title.isNotEmpty) tab.title = title;
          tab.canBack = canBack;
          tab.canForward = canForward;
        });
        if (identical(tab, _tab)) _syncAddressBar();
        _recordHistory(tab);
        unawaited(_saveSession());
      },
      onTitleChanged: (controller, title) {
        if (title != null && title.isNotEmpty && mounted) {
          setState(() => tab.title = title);
        }
      },
      onUpdateVisitedHistory: (controller, url, androidIsReload) {
        if (url != null && mounted) {
          setState(() => tab.url = url.toString());
          if (identical(tab, _tab) && !_addressFocus.hasFocus) {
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
          } catch (_) {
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
            if (mounted) setState(() {});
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
              '${_safeFileName(name, url)}\n${request.mimeType ?? ''}',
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
          await _startDownload(url, suggestedName: name);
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
        if (!mounted) return;
        setState(() {
          tab.loading = false;
          tab.errorMessage = _friendlyError(error);
        });
        unawaited(tab.pullToRefresh?.endRefreshing());
      },
      onReceivedServerTrustAuthRequest: (controller, challenge) async {
        // SSL errors are never bypassed.
        return ServerTrustAuthResponse(
          action: ServerTrustAuthResponseAction.CANCEL,
        );
      },
      onPermissionRequest: (controller, request) async {
        final granted = await _askSitePermission(
          tab.url,
          request.resources.map(_permissionLabel).join(', '),
        );
        return PermissionResponse(
          resources: request.resources,
          action: granted
              ? PermissionResponseAction.GRANT
              : PermissionResponseAction.DENY,
        );
      },
      onGeolocationPermissionsShowPrompt: (controller, origin) async {
        final granted = await _askSitePermission(origin, 'location');
        return GeolocationPermissionShowPromptResponse(
          origin: origin,
          allow: granted,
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
        if (_fullscreen) return;
        final delta = y - _lastScrollY;
        if (delta > 24 && _toolbarVisible && y > 120) {
          setState(() => _toolbarVisible = false);
        } else if (delta < -24 && !_toolbarVisible) {
          setState(() => _toolbarVisible = true);
        }
        _lastScrollY = y;
      },
      onEnterFullscreen: (controller) {
        setState(() => _fullscreen = true);
        unawaited(
          SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
        );
      },
      onExitFullscreen: (controller) {
        setState(() => _fullscreen = false);
        unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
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

  String _permissionLabel(PermissionResourceType resource) {
    if (resource == PermissionResourceType.CAMERA) return 'camera';
    if (resource == PermissionResourceType.MICROPHONE) return 'microphone';
    if (resource == PermissionResourceType.CAMERA_AND_MICROPHONE) {
      return 'camera + microphone';
    }
    if (resource == PermissionResourceType.PROTECTED_MEDIA_ID) {
      return 'protected media';
    }
    if (resource == PermissionResourceType.MIDI_SYSEX) return 'MIDI';
    if (resource == PermissionResourceType.DEVICE_ORIENTATION_AND_MOTION) {
      return 'device motion';
    }
    return resource.toValue();
  }

  Future<bool> _askSitePermission(String origin, String what) async {
    if (!mounted) return false;
    final host = Uri.tryParse(origin)?.host ?? origin;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Site permission'),
        content: Text('$host ko $what use karne ki permission dein?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Block'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Allow'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showLinkMenu(String url, _BrowserTab fromTab) {
    showModalBottomSheet<void>(
      context: context,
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
                unawaited(_startDownload(url));
              },
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ UI

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    if (!_ready) {
      return Scaffold(
        backgroundColor: tokens.bgBottom,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final tab = _tab;
    final landscape =
        MediaQuery.of(context).orientation == Orientation.landscape;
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
            ? const Color(0xFF14101F)
            : tokens.bgBottom,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (!_fullscreen)
                AnimatedContainer(
                  duration: tokens.motionDuration(240),
                  curve: Curves.easeOutCubic,
                  height: _toolbarVisible ? (landscape ? 52 : 60) : 0,
                  child: _toolbarVisible
                      ? _buildToolbar(context, compact: landscape)
                      : const SizedBox.shrink(),
                ),
              if (tab.loading && tab.progress < 100)
                LinearProgressIndicator(
                  value: tab.progress / 100,
                  minHeight: 2.5,
                  color: tokens.primary,
                  backgroundColor: Colors.transparent,
                ),
              if (_suggestions.isNotEmpty && _addressFocus.hasFocus)
                _buildSuggestions(context),
              Expanded(
                child: Stack(
                  children: [
                    IndexedStack(
                      index: _activeTab,
                      children: [
                        for (final t in _tabs)
                          t.isHome
                              ? _buildHomePage(context, t)
                              : _buildWebView(t),
                      ],
                    ),
                    if (tab.errorMessage != null && !tab.isHome)
                      _buildErrorPage(context, tab),
                  ],
                ),
              ),
              if (!_fullscreen) _buildBrowserBar(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToolbar(BuildContext context, {required bool compact}) {
    final tokens = context.tokens;
    final tab = _tab;
    final host = Uri.tryParse(tab.url)?.host ?? '';
    final isHttps = tab.url.startsWith('https://');
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      child: Row(
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: tokens.motionDuration(240),
              decoration: BoxDecoration(
                color: tab.isPrivate
                    ? const Color(0xFF241B3A)
                    : tokens.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: _addressFocus.hasFocus
                      ? tokens.primary
                      : tokens.border,
                  width: _addressFocus.hasFocus ? 1.6 : 1,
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
              child: Row(
                children: [
                  const SizedBox(width: 10),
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
                        imageUrl:
                            'https://www.google.com/s2/favicons?domain=$host&sz=64',
                        width: 19,
                        height: 19,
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
                        color: tab.isPrivate
                            ? Colors.white
                            : tokens.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: tab.isPrivate
                            ? 'Private search ya URL likho'
                            : 'Search karo ya URL likho',
                        hintStyle: TextStyle(color: tokens.textSecondary),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                      onChanged: (v) => unawaited(_fetchSuggestions(v)),
                      onSubmitted: (v) => unawaited(_loadInput(v)),
                    ),
                  ),
                  if (_addressCtrl.text.isNotEmpty)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      color: tokens.textSecondary,
                      onPressed: () {
                        _addressCtrl.clear();
                        setState(() => _suggestions = []);
                      },
                    )
                  else
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.mic_rounded, size: 19),
                      color: tokens.primary,
                      tooltip: 'Voice search',
                      onPressed: () => unawaited(_voiceSearch()),
                    ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      tab.loading ? Icons.close_rounded : Icons.refresh_rounded,
                      size: 19,
                    ),
                    color: tokens.textSecondary,
                    tooltip: tab.loading ? 'Stop' : 'Refresh',
                    onPressed: () async {
                      if (tab.loading) {
                        await tab.controller?.stopLoading();
                        if (mounted) setState(() => tab.loading = false);
                      } else if (!tab.isHome) {
                        await tab.controller?.reload();
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          _tabCountButton(context),
        ],
      ),
    );
  }

  Widget _tabCountButton(BuildContext context) {
    final tokens = context.tokens;
    return GestureDetector(
      onTap: _showTabOverview,
      child: Container(
        width: 40,
        height: 40,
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in _suggestions)
            ListTile(
              dense: true,
              leading: Icon(
                looksLikeUrl(s) ? Icons.language_rounded : Icons.search_rounded,
                size: 18,
                color: tokens.textSecondary,
              ),
              title: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => unawaited(_loadInput(s)),
            ),
        ],
      ),
    );
  }

  Widget _buildBrowserBar(BuildContext context) {
    final tokens = context.tokens;
    final tab = _tab;
    Widget btn(
      IconData icon,
      String tip,
      VoidCallback? onTap, {
      bool active = false,
    }) {
      return IconButton(
        icon: Icon(icon, size: 22),
        tooltip: tip,
        color: onTap == null
            ? tokens.textSecondary.withValues(alpha: 0.35)
            : (active ? tokens.primary : tokens.textPrimary),
        onPressed: onTap,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: (tab.isPrivate ? const Color(0xFF1B142E) : tokens.surface)
            .withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: tokens.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          btn(
            Icons.arrow_back_rounded,
            'Back',
            tab.canBack ? () => unawaited(tab.controller?.goBack()) : null,
          ),
          btn(
            Icons.arrow_forward_rounded,
            'Forward',
            tab.canForward
                ? () => unawaited(tab.controller?.goForward())
                : null,
          ),
          btn(Icons.home_rounded, 'Miku Home', () {
            setState(() {
              tab.isHome = true;
              tab.url = 'about:blank';
              tab.errorMessage = null;
            });
            _syncAddressBar();
          }, active: tab.isHome),
          btn(
            _isBookmarked ? Icons.star_rounded : Icons.star_border_rounded,
            'Bookmark',
            tab.isHome ? null : _toggleBookmark,
            active: _isBookmarked,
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
                  });
                  _syncAddressBar();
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
    );
  }

  String get _greeting {
    final h = _now.hour;
    if (h < 5) return 'Raat ko browsing? 🌙';
    if (h < 12) return 'Good Morning ☀️';
    if (h < 17) return 'Good Afternoon 🌤️';
    if (h < 21) return 'Good Evening 🌇';
    return 'Good Night 🌙';
  }

  Widget _buildHomePage(BuildContext context, _BrowserTab tab) {
    final tokens = context.tokens;
    final private = tab.isPrivate;
    final fg = private ? Colors.white : tokens.textPrimary;
    final fg2 = private ? Colors.white70 : tokens.textSecondary;
    final hour = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final minute = _now.minute.toString().padLeft(2, '0');
    final ampm = _now.hour >= 12 ? 'PM' : 'AM';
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
              ? const [Color(0xFF241B3A), Color(0xFF14101F)]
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
          Text(
            '$hour:$minute $ampm',
            style: TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w900,
              color: fg,
            ),
          ),
          Text(
            '${days[_now.weekday - 1]}, ${_now.day} ${months[_now.month - 1]} • $_greeting',
            style: TextStyle(color: fg2, fontSize: 14),
          ),
          const SizedBox(height: 22),
          if (_clipboardUrl != null && !private)
            Card(
              color: tokens.surface,
              child: ListTile(
                leading: Icon(
                  Icons.content_paste_rounded,
                  color: tokens.primary,
                ),
                title: const Text('Clipboard link kholein?'),
                subtitle: Text(
                  _clipboardUrl!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: FilledButton(
                  onPressed: () => unawaited(_loadInput(_clipboardUrl!)),
                  child: const Text('Paste & Go'),
                ),
              ),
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
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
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
                          ? Icon(Icons.language_rounded, color: tokens.primary)
                          : CachedNetworkImage(
                              imageUrl:
                                  'https://www.google.com/s2/favicons?domain=$host&sz=128',
                              width: 30,
                              height: 30,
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
              'Private tab mein history save nahi hoti. '
              'Note: Android WebView ka cookie store app-wide shared hota hai, '
              'isliye ye desktop browser jaisi complete isolation nahi hai.',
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
    if (ok == true && urlCtrl.text.trim().isNotEmpty) {
      final url = resolveAddressInput(urlCtrl.text);
      setState(
        () => _shortcuts.add(
          BrowserShortcut(
            name: nameCtrl.text.trim().isEmpty
                ? (Uri.tryParse(url)?.host ?? url)
                : nameCtrl.text.trim(),
            url: url,
          ),
        ),
      );
      unawaited(_store.saveShortcuts(_shortcuts));
    }
  }

  void _shortcutMenu(BrowserShortcut shortcut) {
    showModalBottomSheet<void>(
      context: context,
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
    final tab = _tab;
    showModalBottomSheet<void>(
      context: context,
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
                    'Page translate karo (Hindi)',
                    () {
                      final u = Uri.encodeComponent(tab.url);
                      _openTab(
                        url:
                            'https://translate.google.com/translate?sl=auto&tl=hi&u=$u',
                      );
                    },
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
                  () {},
                  subtitle: _settings.adBlockEnabled
                      ? 'ON • ab tak $_blockedCount blocked'
                      : 'OFF',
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
    final tab = _tab;
    var cookieCount = 0;
    try {
      final cookies = await CookieManager.instance().getCookies(
        url: WebUri(tab.url),
      );
      cookieCount = cookies.length;
    } catch (_) {}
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
              } catch (_) {}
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
    final ctrl = TextEditingController();
    var matches = 0;
    var active = 0;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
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
                    suffixText: matches == 0 ? '' : '$active/$matches',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) async {
                    if (v.isEmpty) {
                      await _tab.findController.clearMatches();
                      setSheet(() {
                        matches = 0;
                        active = 0;
                      });
                      return;
                    }
                    await _tab.findController.findAll(find: v);
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_up_rounded),
                onPressed: () =>
                    unawaited(_tab.findController.findNext(forward: false)),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                onPressed: () =>
                    unawaited(_tab.findController.findNext(forward: true)),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () async {
                  await _tab.findController.clearMatches();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
    // Match counts are shown from the tab state updated by
    // FindInteractionController.onFindResultReceived; refresh the sheet shortly after typing.
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        matches = _tab.findMatches;
        active = _tab.findActive;
      }),
    );
  }

  Future<void> _openReaderMode() async {
    final tab = _tab;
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
    } catch (_) {}
    if (!mounted) return;
    if (text.trim().length < 80) {
      _snack('Is page par reader mode ke liye text nahi mila');
      return;
    }
    var fontSize = 17.0;
    var theme = 0; // 0 light, 1 dark, 2 sepia
    final words = text.split(RegExp(r'\s+')).length;
    final minutes = (words / 200).ceil().clamp(1, 999);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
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
    unawaited(_capturePreview(_tab));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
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
                        setState(() {
                          final pinned = _tabs.where((t) => t.pinned).toList();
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
                        });
                        _syncAddressBar();
                        unawaited(_saveSession());
                        setSheet(() {});
                      },
                      child: const Text('Sab band karo'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.78,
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
                                ? const Color(0xFF241B3A)
                                : tokens.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: active ? tokens.primary : tokens.border,
                              width: active ? 2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(10, 8, 4, 4),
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
                                      child: Text(
                                        t.isHome
                                            ? 'Miku Home'
                                            : (t.title.isEmpty
                                                  ? t.url
                                                  : t.title),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: t.isPrivate
                                              ? Colors.white
                                              : tokens.textPrimary,
                                        ),
                                      ),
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
                                child: Text(
                                  t.url,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: tokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
    final t = _tabs[index];
    showModalBottomSheet<void>(
      context: context,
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
    showModalBottomSheet<void>(
      context: context,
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
    showModalBottomSheet<void>(
      context: context,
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
                      ? const Center(
                          child: Text(
                            'Koi bookmark nahi hai.\nPage par ⭐ dabakar save karo.',
                          ),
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
    if (ok == true) {
      final index = _bookmarks.indexOf(bookmark);
      if (index >= 0) {
        setState(() {
          _bookmarks[index] = BrowserBookmark(
            title: titleCtrl.text.trim(),
            url: bookmark.url,
            folder: folderCtrl.text.trim(),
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          // Refresh progress while the panel is open.
          Timer(const Duration(milliseconds: 700), () {
            if (ctx.mounted) setSheet(() {});
          });
          return _panelScaffold(
            ctx,
            title: 'Downloads',
            child: _downloads.isEmpty
                ? const Center(child: Text('Koi download nahi hai'))
                : ListView.builder(
                    itemCount: _downloads.length,
                    itemBuilder: (ctx, i) {
                      final d = _downloads[i];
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
                              ' • ${d.status.name}',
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
                                final ok = await launchUrl(
                                  Uri.file(d.savedPath),
                                  mode: LaunchMode.externalApplication,
                                );
                                if (!ok) {
                                  _snack(
                                    'File kholne wala app nahi mila, share karke dekho',
                                  );
                                }
                              case 'share':
                                unawaited(
                                  Share.shareXFiles([XFile(d.savedPath)]),
                                );
                              case 'delete':
                                await _deleteDownload(d);
                            }
                            setSheet(() {});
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

  void _showBrowserSettings() {
    showModalBottomSheet<void>(
      context: context,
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
                      controller: TextEditingController(
                        text: _settings.customSearchTemplate,
                      ),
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
                    await _tab.controller?.reload();
                  },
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
                  subtitle: const Text('App dobara khulne par tabs wapas laao'),
                  value: _settings.restoreSession,
                  onChanged: (v) =>
                      unawaited(update(_settings.copyWith(restoreSession: v))),
                ),
                ListTile(
                  title: const Text('Text size'),
                  subtitle: Slider(
                    value: _settings.textZoom.toDouble(),
                    min: 50,
                    max: 200,
                    divisions: 15,
                    label: '${_settings.textZoom}%',
                    onChanged: (v) => unawaited(
                      update(_settings.copyWith(textZoom: v.round())),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded),
                  title: const Text('Browsing data clear karo'),
                  subtitle: const Text('History, cookies aur cache saaf hoga'),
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
                    } catch (_) {}
                    _snack('Browsing data clear ho gaya 🧹');
                    setSheet(() {});
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('Miku Browser ke baare mein'),
                  subtitle: const Text(
                    'Engine: Android System WebView. Private tabs history '
                    'save nahi karte, lekin Android ka cookie store app-wide '
                    'shared hota hai — complete isolation possible nahi hai. '
                    'Ad blocking curated domain list se hota hai, first-party '
                    'ads phir bhi dikh sakte hain. SSL certificate errors '
                    'kabhi bypass nahi hote.',
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
