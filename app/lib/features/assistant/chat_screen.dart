import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import 'assistant_catalog_logic.dart';
import 'assistant_logic.dart';
import 'local_model_chat.dart';
import 'meeku_face.dart';

/// MEEKU Chat (v3.21.0, Rohit ka order 2026-12-30):
/// AI voice system hata diya — sirf chatting system rakha.
/// Chat bottom navigation ke last mein hai, slide karke dikhta hai.
///
/// Upar floating live cute robot face (palak, saans, emotion jawab
/// ke hisaab se), neeche WhatsApp/ChatGPT jaisi chat patti aur
/// message bubbles. Jawab aane se pehle 5 tarah ki typing
/// animation baari-baari dikhti hai. Chatting Rohit ki custom API
/// (base URL + key, model khud fetch) ya Gemini free API se
/// chalti hai — key user khud settings mein daalta hai, code mein
/// kabhi hardcode nahi. Catalog power chat mein hai: "camera app
/// chahiye" likho, open-source app suggest karke download laga
/// degi. Payment/UPI kabhi khud nahi karegi.

class _Msg {
  final bool fromUser;
  final String text;
  final List<CatalogMatch> suggestions;

  /// Galti/setup wali khabar — ye API ko history mein nahi jati.
  final bool notice;
  const _Msg(
    this.fromUser,
    this.text, {
    this.suggestions = const [],
    this.notice = false,
  });
}

class MeekuChatScreen extends ConsumerStatefulWidget {
  const MeekuChatScreen({super.key});

  @override
  ConsumerState<MeekuChatScreen> createState() => _MeekuChatScreenState();
}

class _MeekuChatScreenState extends ConsumerState<MeekuChatScreen> {
  Emotion _emotion = Emotion.happy;
  bool _typing = false;
  final List<_Msg> _messages = [
    const _Msg(
      false,
      'Hello Aaku! Main MEEKU hoon, tumhari chat dost. Kuch bhi '
      'poochho, ya likho "camera app chahiye" — KadakStore se '
      'badhiya open-source app dhundh dungi.',
    ),
  ];
  List<CatalogMatch> _suggestions = const [];

  final _chatCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _baseCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  final _geminiKeyCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  ChatProvider _provider = ChatProvider.gemini;
  String _model = '';
  List<String> _models = const [];
  String _geminiModel = geminiDefaultModels.first;
  List<String> _geminiModels = geminiDefaultModels;
  bool _fetchingModels = false;
  Timer? _idleTimer;

  /// Local model haalat: null = abhi check nahi hua.
  bool? _localInstalled;
  int? _localProgress;

  /// Streaming jawab jo shabd-shabd ban raha hai.
  String? _streamText;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    _chatCtrl.dispose();
    _scrollCtrl.dispose();
    _baseCtrl.dispose();
    _keyCtrl.dispose();
    _geminiKeyCtrl.dispose();
    _modelCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _provider = ChatProviderX.fromName(prefs.getString('chat_provider'));
      _baseCtrl.text = prefs.getString('assistant_api_base') ?? '';
      _keyCtrl.text = prefs.getString('assistant_api_key') ?? '';
      _model = prefs.getString('assistant_api_model') ?? '';
      _modelCtrl.text = _model;
      _models = prefs.getStringList('assistant_api_models') ?? const [];
      _geminiKeyCtrl.text = prefs.getString('gemini_api_key') ?? '';
      final gm = prefs.getString('gemini_api_model') ?? '';
      if (gm.isNotEmpty) {
        _geminiModel = gm;
        if (!_geminiModels.contains(gm)) {
          _geminiModels = [gm, ..._geminiModels];
        }
      }
      // Pichli chat wapas laao (sirf text, suggestions nahi).
      final saved = prefs.getStringList('meeku_chat_history') ?? const [];
      final turns = <_Msg>[];
      for (final raw in saved) {
        try {
          final turn = ChatTurn.fromJson(jsonDecode(raw));
          if (turn != null) turns.add(_Msg(turn.fromUser, turn.text));
        } catch (_) {}
      }
      if (turns.isNotEmpty) {
        _messages
          ..clear()
          ..addAll(turns);
      }
    });
    _scrollToBottom(jump: true);
    _checkLocalInstalled();
  }

  Future<void> _checkLocalInstalled() async {
    try {
      final installed = await LocalModelChat.isInstalled();
      if (mounted) setState(() => _localInstalled = installed);
    } catch (_) {
      if (mounted) setState(() => _localInstalled = false);
    }
  }

  /// Settings save karo aur wapas padh ke pakka karo ki save
  /// hua bhi hai — "Save karo" dabane par yahi sach batata hai.
  Future<bool> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final base = normalizeBaseUrl(_baseCtrl.text);
    final key = _keyCtrl.text.trim();
    final model = _model.trim();
    final geminiKey = _geminiKeyCtrl.text.trim();
    await prefs.setString('chat_provider', _provider.name);
    await prefs.setString('assistant_api_base', base);
    await prefs.setString('assistant_api_key', key);
    await prefs.setString('assistant_api_model', model);
    await prefs.setStringList('assistant_api_models', _models);
    await prefs.setString('gemini_api_key', geminiKey);
    await prefs.setString('gemini_api_model', _geminiModel);
    return prefs.getString('chat_provider') == _provider.name &&
        prefs.getString('assistant_api_base') == base &&
        prefs.getString('assistant_api_key') == key &&
        prefs.getString('assistant_api_model') == model &&
        prefs.getString('gemini_api_key') == geminiKey &&
        prefs.getString('gemini_api_model') == _geminiModel;
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final turns = _messages
        .map((m) => jsonEncode(ChatTurn(m.fromUser, m.text).toJson()))
        .toList();
    await prefs.setStringList(
      'meeku_chat_history',
      turns.length > 60 ? turns.sublist(turns.length - 60) : turns,
    );
  }

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollCtrl.hasClients) return;
      final target = _scrollCtrl.position.maxScrollExtent;
      if (jump) {
        _scrollCtrl.jumpTo(target);
      } else {
        _scrollCtrl.animateTo(
          target,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _addMeeku(
    String text,
    Emotion emotion, {
    List<CatalogMatch> suggestions = const [],
    bool notice = false,
  }) {
    setState(() {
      _typing = false;
      _emotion = emotion;
      _messages.add(
        _Msg(false, text, suggestions: suggestions, notice: notice),
      );
    });
    _saveHistory();
    _scrollToBottom();
    _idleTimer?.cancel();
    _idleTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && !_typing) setState(() => _emotion = Emotion.idle);
    });
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _typing) return;
    setState(() {
      _messages.add(_Msg(true, text));
      _typing = true;
      _emotion = Emotion.thinking;
    });
    _saveHistory();
    _scrollToBottom();
    // Typing animation thodi der dikhe, phir jawab aaye.
    // Local model mein rukna nahi hai — Rohit ko message
    // bhejte hi fast reply chahiye, streaming turant shuru.
    if (_provider != ChatProvider.local) {
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
    }

    // Suggestion ke baad "haan/download kar do/doosra wala".
    final lower = text.toLowerCase();
    if (_suggestions.isNotEmpty &&
        (lower.contains('download') ||
            lower.contains('haan') ||
            lower == 'ha' ||
            lower.contains('laga do') ||
            lower.contains('doosra') ||
            lower.contains('dusra'))) {
      final pick =
          (lower.contains('doosra') || lower.contains('dusra')) &&
              _suggestions.length > 1
          ? _suggestions[1].app
          : _suggestions.first.app;
      await _downloadSuggested(pick);
      return;
    }

    // Catalog power: "camera app chahiye" / "video downloader
    // download kar de" — catalog se dhundho, suggest/download karo.
    final intent = catalogIntent(text);
    if (intent != null) {
      await _handleCatalog(intent);
      return;
    }

    final fix = fixCommandReply(text);
    if (fix != null) {
      _addMeeku(fix.text, fix.emotion);
      switch (fix.action) {
        case AssistantAction.goApps:
          if (mounted) context.go('/discover');
        case AssistantAction.goCategories:
          if (mounted) context.go('/categories');
        case AssistantAction.goBrowser:
          if (mounted) context.go('/browser');
        case AssistantAction.goCleaner:
          if (mounted) context.go('/cleaner');
        case AssistantAction.none:
        case AssistantAction.refusedPayment:
          break;
      }
      return;
    }

    // Fix jawab nahi mila — local model ya API se jawab.
    if (_provider == ChatProvider.local) {
      await _localChat();
      return;
    }
    try {
      final answer = await _apiChat();
      if (!mounted) return;
      _addMeeku(answer, emotionForAnswer(answer));
    } on ChatApiException catch (e) {
      if (!mounted) return;
      _addMeeku(e.message, Emotion.shy, notice: true);
    } catch (e) {
      if (!mounted) return;
      _addMeeku(networkErrorMessage(e), Emotion.sad, notice: true);
    }
  }

  List<ChatTurn> get _history {
    final turns = [
      for (final m in _messages)
        if (!m.notice) ChatTurn(m.fromUser, m.text),
    ];
    final recent = turns.length > 20
        ? turns.sublist(turns.length - 20)
        : turns;
    return sanitizeChatHistory(recent);
  }

  static const _apiTimeout = Duration(seconds: 45);

  void _apiHeaders(HttpClientRequest req, String key) {
    req.headers.contentType = ContentType.json;
    req.headers.set('Accept', 'application/json');
    // Kuch server Dart wale pehchan-naam ko rok dete hain.
    req.headers.set('User-Agent', 'KadakStore-MEEKU-Chat/1.0');
    if (key.isNotEmpty) req.headers.set('Authorization', 'Bearer $key');
  }

  /// Local model se streaming jawab — shabd-shabd bubble mein
  /// aata dikhta hai, typing animation pehle shabd tak rehti hai.
  Future<void> _localChat() async {
    if (_localInstalled != true) {
      await _checkLocalInstalled();
      if (!mounted) return;
      if (_localInstalled != true) {
        _addMeeku(
          'Local model abhi download nahi hua hai Aaku. Upar gear '
          'dabaa ke "Local Model (bina API)" chuno aur '
          '$localModelSizeLabel wala model ek baar download kar do. '
          'Uske baad bina internet chat chalegi.',
          Emotion.shy,
          notice: true,
        );
        return;
      }
    }
    final buf = StringBuffer();
    try {
      await for (final token in LocalModelChat.replyStream(_history)) {
        buf.write(token);
        if (!mounted) return;
        setState(() => _streamText = buf.toString());
        _scrollToBottom();
      }
      if (!mounted) return;
      final answer = buf.toString().trim();
      setState(() => _streamText = null);
      if (answer.isEmpty) {
        _addMeeku(
          'Local model ne jawab nahi diya Aaku. Ek baar phir '
          'poochho, ya settings mein "Test karo" dabao.',
          Emotion.shy,
          notice: true,
        );
      } else {
        _addMeeku(answer, emotionForAnswer(answer));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _streamText = null);
      _addMeeku(localModelErrorMessage(e), Emotion.sad, notice: true);
    }
  }

  Future<String> _apiChat({List<ChatTurn>? history}) async {
    if (_provider == ChatProvider.local) {
      // "Test karo" ke liye — streaming jawab ikattha karke do.
      if (_localInstalled != true) {
        await _checkLocalInstalled();
        if (_localInstalled != true) {
          throw ChatApiException(
            'Local model download nahi hua hai Aaku. Pehle '
            '"Download karo" dabaa ke $localModelSizeLabel wala '
            'model download karo.',
          );
        }
      }
      final buf = StringBuffer();
      try {
        await for (final token in LocalModelChat.replyStream(
          history ?? _history,
        )) {
          buf.write(token);
        }
      } catch (e) {
        throw ChatApiException(localModelErrorMessage(e));
      }
      final answer = buf.toString().trim();
      if (answer.isEmpty) {
        throw const ChatApiException(
          'Local model ne jawab nahi diya Aaku.',
        );
      }
      return answer;
    }
    if (_provider == ChatProvider.gemini) {
      return _geminiChat(history: history);
    }
    final base = normalizeBaseUrl(_baseCtrl.text);
    final model = _model.trim();
    if (base.isEmpty) {
      throw const ChatApiException(
        'Base URL abhi daala nahi hai Aaku. Upar gear dabaa ke '
        'base URL aur key daalo, phir "Test karo" dabaa ke dekho.',
      );
    }
    if (model.isEmpty) {
      throw const ChatApiException(
        'Model abhi chuna nahi hai Aaku. Upar gear dabaa ke '
        '"Model lao" se list lao, ya model ka naam haath se likh do.',
      );
    }
    final key = _keyCtrl.text.trim();
    final candidates = chatEndpointCandidates(base);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      for (var i = 0; i < candidates.length; i++) {
        final req = await client.postUrl(Uri.parse(candidates[i]));
        _apiHeaders(req, key);
        req.write(
          jsonEncode(customChatBody(model, history ?? _history)),
        );
        final resp = await req.close().timeout(_apiTimeout);
        final body = await resp
            .transform(utf8.decoder)
            .join()
            .timeout(_apiTimeout);
        if (resp.statusCode == 200) {
          final content = parseCustomAnswerBody(body);
          if (content == null) {
            throw const ChatApiException(
              'Server ne jawab bheja par usmein text nahi mila '
              'Aaku. Doosra model chun ke "Test karo" dabao.',
            );
          }
          return content;
        }
        // Address galat ho sakta hai — doosra wala try karo.
        final addressGalat =
            resp.statusCode == 404 || resp.statusCode == 405;
        if (addressGalat && i < candidates.length - 1) continue;
        throw ChatApiException(
          apiHttpErrorMessage(
            status: resp.statusCode,
            body: body,
            providerLabel: 'Custom API',
            model: model,
          ),
        );
      }
      throw const ChatApiException('API se jawab nahi aaya Aaku.');
    } finally {
      client.close(force: true);
    }
  }

  Future<String> _geminiChat({List<ChatTurn>? history}) async {
    final key = _geminiKeyCtrl.text.trim();
    if (key.isEmpty) {
      throw const ChatApiException(
        'Gemini free key abhi daali nahi hai Aaku. Upar gear dabaa '
        'ke apni free Gemini API key daal do (Google AI Studio se '
        'free milti hai), phir "Test karo" dabaa ke dekho.',
      );
    }
    var model = _geminiModel.trim();
    if (model.startsWith('models/')) model = model.substring(7);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/'
        '$model:generateContent',
      );
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      req.headers.set('Accept', 'application/json');
      req.headers.set('User-Agent', 'KadakStore-MEEKU-Chat/1.0');
      req.headers.set('x-goog-api-key', key);
      req.write(jsonEncode(geminiChatBody(history ?? _history)));
      final resp = await req.close().timeout(_apiTimeout);
      final body = await resp
          .transform(utf8.decoder)
          .join()
          .timeout(_apiTimeout);
      if (resp.statusCode != 200) {
        throw ChatApiException(
          apiHttpErrorMessage(
            status: resp.statusCode,
            body: body,
            providerLabel: 'Gemini',
            model: model,
          ),
        );
      }
      final text = geminiAnswerText(jsonDecode(body));
      if (text == null) {
        throw const ChatApiException(
          'Gemini ne jawab bheja par usmein text nahi mila Aaku. '
          'Doosra model chun ke "Test karo" dabao.',
        );
      }
      return text;
    } on ChatApiException {
      rethrow;
    } on FormatException {
      throw const ChatApiException(
        'Gemini ka jawab samajh nahi aaya Aaku. "Test karo" '
        'dabaa ke phir dekho.',
      );
    } finally {
      client.close(force: true);
    }
  }

  /// Settings wala "Test karo" — asal mein chhoti request bhej
  /// ke batata hai chala ya kyun nahi chala. Key kabhi nahi
  /// dikhti, sirf jawab ka chhota hissa dikhta hai.
  Future<String> _testConnection() async {
    await _saveSettings();
    try {
      final answer = await _apiChat(
        history: const [ChatTurn(true, 'Sirf "theek hai" bolo.')],
      );
      final short = answer.length > 80
          ? '${answer.substring(0, 80)}…'
          : answer;
      return 'Test pass ho gaya Aaku ✓ ${_provider.label} chal '
          'rahi hai. Jawab aaya: "$short"';
    } on ChatApiException catch (e) {
      return 'Test fail: ${e.message}';
    } catch (e) {
      return 'Test fail: ${networkErrorMessage(e)}';
    }
  }

  /// Model list lao — natija settings sheet mein dikhta hai,
  /// chat history mein khabar nahi ghusti.
  Future<String> _fetchModels() async {
    if (_fetchingModels) return 'Model aa rahe hain Aaku, ruko…';
    setState(() => _fetchingModels = true);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      if (_provider == ChatProvider.gemini) {
        final key = _geminiKeyCtrl.text.trim();
        if (key.isEmpty) {
          return 'Pehle Gemini free key daalo Aaku, phir model '
              'khud aa jayenge.';
        }
        final req = await client.getUrl(
          Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models'
            '?pageSize=200',
          ),
        );
        req.headers.set('Accept', 'application/json');
        req.headers.set('User-Agent', 'KadakStore-MEEKU-Chat/1.0');
        req.headers.set('x-goog-api-key', key);
        final resp = await req.close().timeout(_apiTimeout);
        final body = await resp
            .transform(utf8.decoder)
            .join()
            .timeout(_apiTimeout);
        if (resp.statusCode != 200) {
          return apiHttpErrorMessage(
            status: resp.statusCode,
            body: body,
            providerLabel: 'Gemini',
          );
        }
        final models = geminiModelsFromList(jsonDecode(body));
        if (!mounted) return '';
        setState(() {
          if (models.isNotEmpty) {
            _geminiModels = models;
            if (!models.contains(_geminiModel)) {
              _geminiModel = models.first;
            }
          }
        });
        await _saveSettings();
        return models.isEmpty
            ? 'Gemini model list khaali aayi Aaku.'
            : '${models.length} Gemini model mil gaye Aaku, '
                  '"$_geminiModel" chun liya hai. Ab "Test karo" dabao.';
      }
      final base = normalizeBaseUrl(_baseCtrl.text);
      if (base.isEmpty) {
        return 'Pehle base URL daalo Aaku, phir model khud '
            'aa jayenge.';
      }
      final key = _keyCtrl.text.trim();
      final candidates = modelsEndpointCandidates(base);
      for (var i = 0; i < candidates.length; i++) {
        final req = await client.getUrl(Uri.parse(candidates[i]));
        req.headers.set('Accept', 'application/json');
        req.headers.set('User-Agent', 'KadakStore-MEEKU-Chat/1.0');
        if (key.isNotEmpty) {
          req.headers.set('Authorization', 'Bearer $key');
        }
        final resp = await req.close().timeout(_apiTimeout);
        final body = await resp
            .transform(utf8.decoder)
            .join()
            .timeout(_apiTimeout);
        if (resp.statusCode != 200) {
          final addressGalat =
              resp.statusCode == 404 || resp.statusCode == 405;
          if (addressGalat && i < candidates.length - 1) continue;
          return apiHttpErrorMessage(
            status: resp.statusCode,
            body: body,
            providerLabel: 'Custom API',
          );
        }
        final models = customModelsFromList(jsonDecode(body));
        if (!mounted) return '';
        setState(() {
          _models = models;
          if (_model.trim().isEmpty && models.isNotEmpty) {
            _model = models.first;
            _modelCtrl.text = _model;
          }
        });
        await _saveSettings();
        return models.isEmpty
            ? 'Model list khaali aayi Aaku. Model ka naam haath '
                  'se likh ke "Test karo" dabao.'
            : '${models.length} model mil gaye Aaku. '
                  '${_model.isEmpty ? '' : '"$_model" chuna hai. '}'
                  'Ab "Test karo" dabao.';
      }
      return 'Model nahi aaye Aaku.';
    } on FormatException {
      return 'Server ka jawab samajh nahi aaya Aaku. Base URL '
          'sahi hai kya dekho.';
    } catch (e) {
      return networkErrorMessage(e);
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _fetchingModels = false);
    }
  }

  Future<void> _handleCatalog(CatalogIntent intent) async {
    final apps = ref.read(catalogProvider).allKnownApps;
    final matches = searchCatalog(apps, intent.query);
    if (!mounted) return;
    setState(() => _suggestions = matches);
    _addMeeku(
      suggestionText(matches, download: intent.wantsDownload),
      matches.isEmpty ? Emotion.sad : Emotion.excited,
      suggestions: matches,
    );
    if (matches.isNotEmpty && intent.wantsDownload) {
      await _downloadSuggested(matches.first.app, alreadySaid: true);
    }
  }

  Future<void> _downloadSuggested(
    StoreApp app, {
    bool alreadySaid = false,
  }) async {
    setState(() => _typing = true);
    final started = await ref
        .read(downloadManagerProvider.notifier)
        .enqueueAppDownload(app);
    if (!mounted) return;
    if (started) {
      _addMeeku(
        alreadySaid
            ? '${app.name} download par lag gaya Aaku. Downloads mein '
                  'progress dikhega, install par phone confirm maangega.'
            : '${app.name} download laga diya Aaku, size '
                  '${formatAppSize(app.apkSizeBytes)}. Install par phone '
                  'khud confirm maangega, woh dabana padega.',
        Emotion.success,
      );
    } else {
      _addMeeku(
        '${app.name} ka download link catalog mein nahi mila Aaku, '
        'isliye download nahi laga. App page se official link milega.',
        Emotion.sad,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final premium = context.tokens.premiumColorTheme;
    final radius = premium.cardRadius;
    final isGlass =
        premium == PremiumColorTheme.liquidGlass ||
        premium == PremiumColorTheme.auroraPop ||
        premium == PremiumColorTheme.neonArena;
    final isPaper = premium == PremiumColorTheme.paperCraft;
    final isClay = premium == PremiumColorTheme.claymorphism;

    BoxDecoration bubbleDeco({required bool fromUser}) {
      return BoxDecoration(
        gradient: fromUser
            ? LinearGradient(colors: premium.gradientColors)
            : null,
        color: fromUser
            ? null
            : scheme.surfaceContainerHighest.withValues(
                alpha: isGlass ? 0.55 : 0.92,
              ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(radius),
          topRight: Radius.circular(radius),
          bottomLeft: Radius.circular(fromUser ? radius : 6),
          bottomRight: Radius.circular(fromUser ? 6 : radius),
        ),
        border: fromUser
            ? null
            : Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
                width: isPaper ? 1.4 : 1,
              ),
        boxShadow: isClay
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.28),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : premium == PremiumColorTheme.neonArena
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.30),
                  blurRadius: 14,
                ),
              ]
            : null,
      );
    }

    Widget glassWrap(Widget child, BorderRadius br) {
      if (!isGlass) return child;
      return ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: child,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('MEEKU Chat'),
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Chat API settings',
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Upar floating live character — Muse live jaisa.
          _FloatingLiveFace(
            emotion: _emotion,
            typing: _typing,
            premium: premium,
            radius: radius,
            providerLabel: _provider.label,
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              itemCount: _messages.length + (_typing ? 1 : 0),
              itemBuilder: (context, i) {
                // Streaming jawab shabd-shabd banta dikhta hai.
                if (_typing &&
                    _streamText != null &&
                    i == _messages.length) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        RobotFace(
                          emotion: Emotion.happy,
                          speaking: true,
                          size: 38,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: glassWrap(
                            Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width * 0.78,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: bubbleDeco(fromUser: false),
                              child: Text(
                                '${_streamText!}▌',
                                style: theme.textTheme.bodyLarge,
                              ),
                            ),
                            BorderRadius.circular(radius),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                if (_typing && i == _messages.length) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        RobotFace(
                          emotion: Emotion.thinking,
                          speaking: true,
                          size: 38,
                        ),
                        const SizedBox(width: 8),
                        glassWrap(
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: bubbleDeco(fromUser: false),
                            child: MeekuTypingIndicator(
                              color: scheme.primary,
                              textColor: scheme.onSurfaceVariant,
                            ),
                          ),
                          BorderRadius.circular(radius),
                        ),
                      ],
                    ),
                  );
                }
                final msg = _messages[i];
                final bubble = Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: bubbleDeco(fromUser: msg.fromUser),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.text,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: msg.fromUser ? Colors.white : null,
                        ),
                      ),
                      if (msg.suggestions.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        for (final m in msg.suggestions) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.app.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'Size: ${formatAppSize(m.app.apkSizeBytes)}'
                                      '${(m.app.limitText?.isNotEmpty ?? false) ? ' • ${m.app.limitText}' : ''}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton.tonal(
                                onPressed: _typing
                                    ? null
                                    : () => _downloadSuggested(m.app),
                                child: const Text('Download'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ],
                  ),
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    mainAxisAlignment: msg.fromUser
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!msg.fromUser) ...[
                        RobotFace(emotion: _emotion, size: 38),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: msg.fromUser
                            ? bubble
                            : glassWrap(bubble, BorderRadius.circular(radius)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // Jaldi wale sawal.
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final c in const [
                  'Camera app chahiye',
                  'YouTube downloader download kar de',
                  'Joke sunao',
                  'Shayari sunao',
                  'Time kya hai',
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(c),
                      onPressed: _typing ? null : () => _send(c),
                    ),
                  ),
              ],
            ),
          ),
          // WhatsApp/ChatGPT jaisi chat patti.
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: glassWrap(
                      Container(
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: isGlass ? 0.55 : 0.92,
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.6),
                            width: isPaper ? 1.4 : 1,
                          ),
                        ),
                        child: TextField(
                          controller: _chatCtrl,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          decoration: const InputDecoration(
                            hintText: 'MEEKU se baat karo...',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                          ),
                          onSubmitted: (v) {
                            _chatCtrl.clear();
                            _send(v);
                          },
                        ),
                      ),
                      BorderRadius.circular(28),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: scheme.primary,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _typing
                          ? null
                          : () {
                              final v = _chatCtrl.text;
                              _chatCtrl.clear();
                              _send(v);
                            },
                      child: const SizedBox(
                        width: 52,
                        height: 52,
                        child: Icon(Icons.send_rounded, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openSettings(BuildContext context) {
    _checkLocalInstalled();
    // Sheet ki apni haalat — status, test chal raha hai ya nahi,
    // key dikhani hai ya nahi.
    String? status;
    var testing = false;
    var showKey = false;
    var showGeminiKey = false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            final theme = Theme.of(context);
            final scheme = theme.colorScheme;
            void refresh(VoidCallback fn) {
              setState(fn);
              setSheet(() {});
              _saveSettings();
            }

            Future<void> runFetch() async {
              setSheet(() => status = 'Model la rahi hoon…');
              final msg = await _fetchModels();
              if (context.mounted) setSheet(() => status = msg);
            }

            final endpoint = _provider == ChatProvider.custom
                ? chatEndpointCandidates(_baseCtrl.text).firstOrNull
                : null;

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                20 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Chatting API settings',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Apni custom API lagao, Gemini free wali, ya '
                      'phone ke andar local model download kar lo. '
                      'Key sirf tumhare phone mein rehti hai. '
                      'Set karke "Save karo", phir "Test karo" dabao — '
                      'asal mein chala ya kyun nahi, wahi bata dega.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    SegmentedButton<ChatProvider>(
                      segments: const [
                        ButtonSegment(
                          value: ChatProvider.gemini,
                          icon: Icon(Icons.auto_awesome_rounded),
                          label: Text('Gemini'),
                        ),
                        ButtonSegment(
                          value: ChatProvider.custom,
                          icon: Icon(Icons.api_rounded),
                          label: Text('Custom'),
                        ),
                        ButtonSegment(
                          value: ChatProvider.local,
                          icon: Icon(Icons.phone_android_rounded),
                          label: Text('Local'),
                        ),
                      ],
                      selected: {_provider},
                      onSelectionChanged: (s) => refresh(() {
                        _provider = s.first;
                        status = null;
                      }),
                    ),
                    const SizedBox(height: 16),
                    if (_provider == ChatProvider.local) ...[
                      Text(
                        'Local Model (bina API)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$localModelName — ek baar $localModelSizeLabel '
                        'download hoga (Wi-Fi par karna badhiya '
                        'rahega), phir bina internet aur bina API key '
                        'chat chalegi, jawab shabd-shabd aayega. '
                        'Sach: chhota model hai, bade API model jitna '
                        'smart nahi hoga, kabhi gadbad karega.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_localProgress != null) ...[
                        LinearProgressIndicator(
                          value: _localProgress! / 100,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Model download ho raha hai… '
                          '$_localProgress%',
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.close_rounded),
                          label: const Text('Download roko'),
                          onPressed: () =>
                              LocalModelChat.cancelDownload(),
                        ),
                      ] else if (_localInstalled == true) ...[
                        const Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              color: Colors.green,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Model download hai — bina internet '
                                'chat taiyaar hai.',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.delete_rounded),
                          label: const Text('Model delete karo'),
                          onPressed: () async {
                            try {
                              await LocalModelChat.delete();
                              if (!mounted) return;
                              setState(() => _localInstalled = false);
                              if (context.mounted) {
                                setSheet(
                                  () => status =
                                      'Model delete ho gaya Aaku, '
                                      '$localModelSizeLabel jagah '
                                      'wapas mil gayi.',
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                setSheet(
                                  () => status =
                                      localModelErrorMessage(e),
                                );
                              }
                            }
                          },
                        ),
                      ] else
                        FilledButton.icon(
                          icon: const Icon(Icons.download_rounded),
                          label: Text(
                            'Download karo ($localModelSizeLabel)',
                          ),
                          onPressed: () async {
                            setState(() => _localProgress = 0);
                            setSheet(() {});
                            try {
                              await LocalModelChat.download(
                                onProgress: (p) {
                                  if (!mounted) return;
                                  setState(() => _localProgress = p);
                                  if (context.mounted) setSheet(() {});
                                },
                              );
                              if (!mounted) return;
                              setState(() {
                                _localProgress = null;
                                _localInstalled = true;
                              });
                              if (context.mounted) {
                                setSheet(
                                  () => status =
                                      'Model download ho gaya Aaku ✓ '
                                      'Ab bina internet chat chalegi. '
                                      '"Test karo" dabaa ke dekho.',
                                );
                              }
                            } catch (e) {
                              if (!mounted) return;
                              setState(() => _localProgress = null);
                              await _checkLocalInstalled();
                              if (context.mounted) {
                                setSheet(
                                  () => status =
                                      localModelErrorMessage(e),
                                );
                              }
                            }
                          },
                        ),
                    ] else if (_provider == ChatProvider.gemini) ...[
                      TextField(
                        controller: _geminiKeyCtrl,
                        obscureText: !showGeminiKey,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: 'Gemini free API key',
                          hintText: 'Google AI Studio se free key daalo',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              showGeminiKey
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                            ),
                            tooltip: 'Key dikhao/chhupao',
                            onPressed: () =>
                                setSheet(() => showGeminiKey = !showGeminiKey),
                          ),
                        ),
                        onChanged: (_) => _saveSettings(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButton<String>(
                              isExpanded: true,
                              value: _geminiModels.contains(_geminiModel)
                                  ? _geminiModel
                                  : null,
                              hint: const Text('Gemini model chuno'),
                              items: [
                                for (final m in _geminiModels)
                                  DropdownMenuItem(value: m, child: Text(m)),
                              ],
                              onChanged: (v) => refresh(
                                () => _geminiModel = v ?? _geminiModel,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          FilledButton.tonal(
                            onPressed: _fetchingModels ? null : runFetch,
                            child: Text(
                              _fetchingModels ? 'La rahi...' : 'Model lao',
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      TextField(
                        controller: _baseCtrl,
                        keyboardType: TextInputType.url,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: const InputDecoration(
                          labelText: 'Base URL',
                          hintText:
                              'https://api.example.com/v1 — /v1 ho ya '
                              'na ho, dono chalega',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) {
                          _saveSettings();
                          setSheet(() {});
                        },
                      ),
                      if (endpoint != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Chat is address par jayegi: $endpoint',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _keyCtrl,
                        obscureText: !showKey,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: 'API key',
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              showKey
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                            ),
                            tooltip: 'Key dikhao/chhupao',
                            onPressed: () =>
                                setSheet(() => showKey = !showKey),
                          ),
                        ),
                        onChanged: (_) => _saveSettings(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _modelCtrl,
                              autocorrect: false,
                              enableSuggestions: false,
                              decoration: const InputDecoration(
                                labelText: 'Model naam',
                                hintText: 'Haath se bhi likh sakte ho',
                                border: OutlineInputBorder(),
                              ),
                              onChanged: (v) {
                                _model = v.trim();
                                _saveSettings();
                                setSheet(() {});
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: FilledButton.tonal(
                              onPressed: _fetchingModels ? null : runFetch,
                              child: Text(
                                _fetchingModels
                                    ? 'La rahi...'
                                    : 'Model lao',
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_models.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        DropdownButton<String>(
                          isExpanded: true,
                          value: _models.contains(_model) ? _model : null,
                          hint: const Text('List se model chuno'),
                          items: [
                            for (final m in _models)
                              DropdownMenuItem(value: m, child: Text(m)),
                          ],
                          onChanged: (v) => refresh(() {
                            _model = v ?? '';
                            _modelCtrl.text = _model;
                          }),
                        ),
                      ],
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            icon: const Icon(Icons.save_rounded),
                            label: const Text('Save karo'),
                            onPressed: () async {
                              // Base URL saaf karke wapas dikhao,
                              // taaki set hua saaf dikhe.
                              final base = normalizeBaseUrl(
                                _baseCtrl.text,
                              );
                              if (base.isNotEmpty) {
                                _baseCtrl.text = base;
                              }
                              _model = _modelCtrl.text.trim().isEmpty
                                  ? _model
                                  : _modelCtrl.text.trim();
                              final ok = await _saveSettings();
                              if (!context.mounted) return;
                              setSheet(
                                () => status = ok
                                    ? 'Save ho gaya Aaku ✓ Settings '
                                          'band karke phir kholo, sab '
                                          'waisa hi dikhega. Ab '
                                          '"Test karo" dabao.'
                                    : 'Save nahi ho paya Aaku. Phir '
                                          'se "Save karo" dabao.',
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(
                              testing ? 'Test chal raha...' : 'Test karo',
                            ),
                            onPressed: testing
                                ? null
                                : () async {
                                    setSheet(() {
                                      testing = true;
                                      status =
                                          'Test chal raha hai Aaku, '
                                          'asal request bhej rahi '
                                          'hoon…';
                                    });
                                    final msg = await _testConnection();
                                    if (!context.mounted) return;
                                    setSheet(() {
                                      testing = false;
                                      status = msg;
                                    });
                                  },
                          ),
                        ),
                      ],
                    ),
                    if (status != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest.withValues(
                            alpha: 0.7,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                        child: Text(status!),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      'Catalog wale sawal ("camera app chahiye") bina '
                      'API ke chalte hain. Payment/UPI MEEKU kabhi khud '
                      'nahi karegi. Local model Qwen2.5 (Apache-2.0), '
                      'engine flutter_gemma (MIT).',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Upar floating live character — halka upar-neeche tairta hai,
/// peeche theme gradient aur glow ring, saath mein live haalat.
class _FloatingLiveFace extends StatefulWidget {
  final Emotion emotion;
  final bool typing;
  final PremiumColorTheme premium;
  final double radius;
  final String providerLabel;
  const _FloatingLiveFace({
    required this.emotion,
    required this.typing,
    required this.premium,
    required this.radius,
    required this.providerLabel,
  });

  @override
  State<_FloatingLiveFace> createState() => _FloatingLiveFaceState();
}

class _FloatingLiveFaceState extends State<_FloatingLiveFace>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 2, 14, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.premium.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = _c.value * math.pi * 2;
              return Transform.translate(
                offset: Offset(0, math.sin(t) * 5),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(
                          alpha: 0.35 + 0.20 * (0.5 + 0.5 * math.sin(t)),
                        ),
                        blurRadius: 22,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: child,
                ),
              );
            },
            child: RobotFace(
              emotion: widget.typing ? Emotion.thinking : widget.emotion,
              speaking: widget.typing,
              size: 92,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'MEEKU',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        '● LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.typing
                      ? 'Likh rahi hoon...'
                      : 'Online hai, baat karo Aaku',
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  widget.providerLabel,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Typing animation — 5 andaaz baari-baari badalte hain:
/// 1) uchhalte dots, 2) awaaz-jaisi leher (wave bars),
/// 3) shimmer text, 4) type hota text + cursor,
/// 5) ghoomte dil/sitaare.
class MeekuTypingIndicator extends StatefulWidget {
  final Color color;
  final Color textColor;
  const MeekuTypingIndicator({
    super.key,
    required this.color,
    required this.textColor,
  });

  static const int styleCount = 5;

  @override
  State<MeekuTypingIndicator> createState() => _MeekuTypingIndicatorState();
}

class _MeekuTypingIndicatorState extends State<MeekuTypingIndicator>
    with TickerProviderStateMixin {
  late final AnimationController _anim;
  Timer? _rotate;
  int _style = 0;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
    _rotate = Timer.periodic(const Duration(milliseconds: 1700), (_) {
      if (mounted) {
        setState(() => _style = (_style + 1) % MeekuTypingIndicator.styleCount);
      }
    });
  }

  @override
  void dispose() {
    _rotate?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final t = _anim.value;
        final child = switch (_style) {
          0 => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                Transform.translate(
                  offset: Offset(
                    0,
                    -6 * math.max(0, math.sin(t * math.pi * 2 - i * 0.9)),
                  ),
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: widget.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                if (i < 2) const SizedBox(width: 6),
              ],
            ],
          ),
          1 => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 7; i++) ...[
                Container(
                  width: 4,
                  height: 6 + 16 * (0.5 + 0.5 * math.sin(t * math.pi * 2 + i)),
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                if (i < 6) const SizedBox(width: 4),
              ],
            ],
          ),
          2 => ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [widget.textColor, widget.color, widget.textColor],
              stops: [
                (t - 0.3).clamp(0.0, 1.0),
                t.clamp(0.0, 1.0),
                (t + 0.3).clamp(0.0, 1.0),
              ],
            ).createShader(bounds),
            child: const Text(
              'Meeku likh rahi hai...',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          3 => Builder(
            builder: (_) {
              const full = 'Soch ke likh rahi hoon';
              final count = (t * (full.length + 4)).floor().clamp(
                0,
                full.length,
              );
              final cursorOn = (t * 6).floor().isEven;
              return Text(
                '${full.substring(0, count)}${cursorOn ? '▌' : ' '}',
                style: TextStyle(
                  color: widget.textColor,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
          _ => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++) ...[
                Transform.translate(
                  offset: Offset(
                    0,
                    -5 * (0.5 + 0.5 * math.sin(t * math.pi * 2 + i * 2.1)),
                  ),
                  child: Transform.rotate(
                    angle: math.sin(t * math.pi * 2 + i) * 0.35,
                    child: Icon(
                      i == 1 ? Icons.favorite_rounded : Icons.star_rounded,
                      size: 16,
                      color: widget.color,
                    ),
                  ),
                ),
                if (i < 2) const SizedBox(width: 6),
              ],
            ],
          ),
        };
        return SizedBox(
          height: 26,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.85, end: 1).animate(
                  CurvedAnimation(parent: a, curve: Curves.easeOutBack),
                ),
                child: c,
              ),
            ),
            child: KeyedSubtree(key: ValueKey(_style), child: child),
          ),
        );
      },
    );
  }
}
