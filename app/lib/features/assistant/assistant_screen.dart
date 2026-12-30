import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import 'assistant_catalog_logic.dart';
import 'assistant_logic.dart';
import 'meeku_face.dart';

/// MEEKU Assistant section (v3.20.0, Rohit ka order 2026-12-30):
/// Jarvis assistant ka poora structure KadakStore ke andar, alag
/// section mein (More drawer se khulta hai, bottom 5 tab waisi hi).
///
/// Andar hai: cute jeeta-jagta face, 16 emotions, glass UI jo app
/// ke 8 themes ke saath badalta hai, Hindi/Hinglish sunna, natural
/// Hindi ladki voice (Edge TTS, phone voice fallback), fix commands,
/// chat likh ke bhejna, custom API (base URL + key, model khud
/// fetch), permissions ki haalat.
///
/// Floating bubble, "Hey Meeku" wake word, power-button default
/// assistant aur Accessibility phone-control bhi hain — sab opt-in,
/// user khud ON kare tabhi chalte hain. Catalog power: chat/voice
/// mein "camera app chahiye" bolo, catalog se open-source app
/// suggest karke andar hi download laga degi. Payment/UPI kabhi
/// khud nahi karegi.
const _channel = MethodChannel('com.techkadak.kadakstore/assistant');

class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen>
    with WidgetsBindingObserver {
  Emotion _emotion = Emotion.happy;
  bool _listening = false;
  bool _speaking = false;
  bool _busy = false;
  String _status = 'Hello Aaku! Mic dabao ya likh ke bolo, main sun rahi hoon.';
  String _transcript = '';
  Map<String, bool> _permissions = const {};
  String _voice = 'en-IN-NeerjaExpressiveNeural';
  List<CatalogMatch> _suggestions = const [];

  final _chatCtrl = TextEditingController();
  final _baseCtrl = TextEditingController();
  final _keyCtrl = TextEditingController();
  String _model = '';
  List<String> _models = const [];
  bool _fetchingModels = false;
  Timer? _idleTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler(_onNative);
    _loadSettings();
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idleTimer?.cancel();
    _channel.setMethodCallHandler(null);
    _chatCtrl.dispose();
    _baseCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _baseCtrl.text = prefs.getString('assistant_api_base') ?? '';
      _keyCtrl.text = prefs.getString('assistant_api_key') ?? '';
      _model = prefs.getString('assistant_api_model') ?? '';
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('assistant_api_base', _baseCtrl.text.trim());
    await prefs.setString('assistant_api_key', _keyCtrl.text.trim());
    await prefs.setString('assistant_api_model', _model);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Settings/permission dialog se wapas aate hi asal haalat dikhao.
    if (state == AppLifecycleState.resumed) _refreshPermissions();
  }

  Future<void> _refreshPermissions() async {
    try {
      final r = await _channel.invokeMapMethod<String, dynamic>(
        'permissionStatus',
      );
      if (!mounted || r == null) return;
      setState(
        () =>
            _permissions = {for (final e in r.entries) e.key: e.value == true},
      );
    } catch (_) {
      // Native bridge na mile toh haalat anjaan hi rahegi.
    }
  }

  Future<void> _requestPermission(AssistantPermission perm) async {
    try {
      await _channel.invokeMethod('requestPermission', {'kind': perm.kind});
    } catch (_) {}
    // Dialog band hone par lifecycle resumed se refresh hoga; thoda
    // ruk ke bhi check kar lo taaki haalat purani na dikhe.
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await _refreshPermissions();
    if (!mounted) return;
    if (_permissions[perm.kind] != true) {
      setState(() {
        _emotion = Emotion.shy;
        _status = perm.deniedHelp;
      });
    }
  }

  Future<dynamic> _onNative(MethodCall call) async {
    if (!mounted) return null;
    switch (call.method) {
      case 'onListening':
        setState(() {
          _listening = true;
          _emotion = Emotion.listening;
          _status = 'Sun rahi hoon... bolo Aaku';
        });
      case 'onPartial':
        setState(() => _transcript = call.arguments as String? ?? '');
      case 'onResult':
        final text = call.arguments as String? ?? '';
        setState(() {
          _listening = false;
          _transcript = text;
        });
        _handle(text);
      case 'onVoiceError':
        setState(() {
          _listening = false;
          _busy = false;
          _emotion = Emotion.shy;
          _status = call.arguments as String? ?? 'Sun nahi paayi Aaku';
        });
      case 'onSpeakingStart':
        setState(() => _speaking = true);
      case 'onSpeakingDone':
        setState(() {
          _speaking = false;
          _busy = false;
        });
        _idleTimer?.cancel();
        _idleTimer = Timer(const Duration(milliseconds: 1800), () {
          if (mounted && !_speaking && !_listening) {
            setState(() => _emotion = Emotion.idle);
          }
        });
    }
    return null;
  }

  Future<void> _listen() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _channel.invokeMethod('listen');
      _refreshPermissions();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _emotion = Emotion.sad;
        _status = 'Mic nahi khula Aaku, permission check karo neeche.';
      });
    }
  }

  void _speak(String text, Emotion emotion) {
    setState(() {
      _emotion = emotion;
      _status = text;
    });
    _channel.invokeMethod('speak', {'text': text}).catchError((_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _speaking = false;
        });
      }
      return null;
    });
  }

  Future<void> _handle(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) {
      setState(() => _busy = false);
      return;
    }
    setState(() {
      _busy = true;
      _emotion = Emotion.thinking;
      _status = 'Soch rahi hoon...';
      _transcript = text;
    });

    // Suggestion ke baad "haan/download kar do/doosra wala".
    final lower = text.toLowerCase();
    if (_suggestions.isNotEmpty &&
        (lower.contains('download') ||
            lower.contains('haan') ||
            lower.contains('ha ') ||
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
      await _runAction(fix);
      return;
    }

    // Fix command nahi mila — custom API se jawab.
    if (_baseCtrl.text.trim().isEmpty || _model.isEmpty) {
      _speak(
        'Iska jawab API se aayega Aaku. Neeche base URL, key daal ke '
        'model chun lo, phir main sab jawab dungi.',
        Emotion.shy,
      );
      return;
    }
    try {
      final answer = await _apiChat(text);
      _speak(answer, emotionForAnswer(answer));
    } catch (_) {
      _speak(
        'API se jawab nahi aaya Aaku. Base URL aur key check karo.',
        Emotion.sad,
      );
    }
  }

  Future<void> _runAction(AssistantReply fix) async {
    switch (fix.action) {
      case AssistantAction.torchOn:
      case AssistantAction.torchOff:
        final ok = await _nativeBool('torch', {
          'on': fix.action == AssistantAction.torchOn,
        });
        if (ok) {
          _speak(fix.text, fix.emotion);
        } else {
          _speak(assistantPermissionByKind('camera')!.deniedHelp, Emotion.shy);
        }
      case AssistantAction.alarm:
        final ok = await _nativeBool('alarm', {'hour': fix.minutes});
        _speak(
          ok
              ? fix.text
              : 'Alarm wala app nahi khula Aaku, phone ki clock app '
                    'check karo.',
          ok ? fix.emotion : Emotion.shy,
        );
      case AssistantAction.timer:
        final ok = await _nativeBool('timer', {'minutes': fix.minutes});
        _speak(
          ok
              ? fix.text
              : 'Timer wala app nahi khula Aaku, phone ki clock app '
                    'check karo.',
          ok ? fix.emotion : Emotion.shy,
        );
      case AssistantAction.battery:
        final level = await _nativeInt('battery');
        _speak(
          level == null
              ? 'Battery pata nahi chali Aaku.'
              : 'Battery $level percent hai Aaku.',
          Emotion.happy,
        );
      case AssistantAction.volumeUp:
      case AssistantAction.volumeDown:
        await _native('volume', {'up': fix.action == AssistantAction.volumeUp});
        _speak(fix.text, fix.emotion);
      case AssistantAction.openWifiSettings:
        final ok = await _nativeBool('openSettings', {'kind': 'wifi'});
        _speak(
          ok ? fix.text : 'Wi-Fi settings nahi khuli Aaku.',
          ok ? fix.emotion : Emotion.shy,
        );
      case AssistantAction.openBluetoothSettings:
        final ok = await _nativeBool('openSettings', {'kind': 'bluetooth'});
        _speak(
          ok ? fix.text : 'Bluetooth settings nahi khuli Aaku.',
          ok ? fix.emotion : Emotion.shy,
        );
      case AssistantAction.goApps:
        _speak(fix.text, fix.emotion);
        if (mounted) context.go('/discover');
      case AssistantAction.goCategories:
        _speak(fix.text, fix.emotion);
        if (mounted) context.go('/categories');
      case AssistantAction.goBrowser:
        _speak(fix.text, fix.emotion);
        if (mounted) context.go('/browser');
      case AssistantAction.goCleaner:
        _speak(fix.text, fix.emotion);
        if (mounted) context.go('/cleaner');
      case AssistantAction.none:
      case AssistantAction.needsApi:
      case AssistantAction.refusedPayment:
        _speak(fix.text, fix.emotion);
    }
  }

  Future<void> _handleCatalog(CatalogIntent intent) async {
    final apps = ref.read(catalogProvider).allKnownApps;
    final matches = searchCatalog(apps, intent.query);
    if (!mounted) return;
    setState(() => _suggestions = matches);
    _speak(
      suggestionSpeech(matches, download: intent.wantsDownload),
      matches.isEmpty ? Emotion.sad : Emotion.excited,
    );
    if (matches.isNotEmpty && intent.wantsDownload) {
      await _downloadSuggested(matches.first.app, alreadySpoken: true);
    }
  }

  Future<void> _downloadSuggested(
    StoreApp app, {
    bool alreadySpoken = false,
  }) async {
    final started = await ref
        .read(downloadManagerProvider.notifier)
        .enqueueAppDownload(app);
    if (!mounted) return;
    if (started) {
      _speak(
        alreadySpoken
            ? '${app.name} download par lag gaya Aaku. Downloads mein '
                  'progress dikhega, install par phone confirm maangega.'
            : '${app.name} download laga diya Aaku, size '
                  '${formatAppSize(app.apkSizeBytes)}. Install par phone '
                  'khud confirm maangega, woh dabana padega.',
        Emotion.success,
      );
    } else {
      _speak(
        '${app.name} ka download link catalog mein nahi mila Aaku, '
        'isliye download nahi laga. App page se official link milega.',
        Emotion.sad,
      );
    }
  }

  Future<void> _setVoice(String voice, String label) async {
    setState(() => _voice = voice);
    await _native('setVoice', {'voice': voice});
    _speak(
      'Hello Aaku, main Meeku hoon. Ye meri $label awaaz hai, '
      'kaisi lagi?',
      Emotion.love,
    );
  }

  Future<void> _native(String method, [Map<String, dynamic>? args]) async {
    try {
      await _channel.invokeMethod(method, args);
    } catch (_) {
      // Native hissa na chale toh jawab phir bhi bol degi.
    }
  }

  Future<bool> _nativeBool(String method, [Map<String, dynamic>? args]) async {
    try {
      return await _channel.invokeMethod<bool>(method, args) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<int?> _nativeInt(String method) async {
    try {
      return await _channel.invokeMethod<int>(method);
    } catch (_) {
      return null;
    }
  }

  Future<String> _apiChat(String text) async {
    final base = _baseCtrl.text.trim().replaceAll(RegExp(r'/+$'), '');
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.postUrl(Uri.parse('$base/chat/completions'));
      req.headers.contentType = ContentType.json;
      final key = _keyCtrl.text.trim();
      if (key.isNotEmpty) req.headers.set('Authorization', 'Bearer $key');
      req.write(
        jsonEncode({
          'model': _model,
          'messages': [
            {
              'role': 'system',
              'content':
                  'Tum MEEKU ho, Rohit ki cute AI assistant, KadakStore app '
                  'ke andar. Hamesha natural Hinglish mein chhota, pyaara '
                  'aur saaf jawab do. 2-4 line se zyada mat bolo jab tak '
                  'zaroori na ho. User ko Aaku bulao.',
            },
            {'role': 'user', 'content': text},
          ],
          'temperature': 0.8,
        }),
      );
      final resp = await req.close();
      final body = await resp.transform(utf8.decoder).join();
      if (resp.statusCode != 200) {
        throw Exception('HTTP ${resp.statusCode}');
      }
      final choices = (jsonDecode(body) as Map)['choices'] as List?;
      final content =
          ((choices?.firstOrNull as Map?)?['message'] as Map?)?['content']
              as String?;
      if (content == null || content.trim().isEmpty) {
        throw Exception('Jawab khaali aaya');
      }
      return content.trim();
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _fetchModels() async {
    final base = _baseCtrl.text.trim().replaceAll(RegExp(r'/+$'), '');
    if (base.isEmpty) {
      _speak(
        'Pehle base URL daalo Aaku, phir model khud aa jayenge.',
        Emotion.shy,
      );
      return;
    }
    setState(() => _fetchingModels = true);
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(Uri.parse('$base/models'));
      final key = _keyCtrl.text.trim();
      if (key.isNotEmpty) req.headers.set('Authorization', 'Bearer $key');
      final resp = await req.close();
      final body = await resp.transform(utf8.decoder).join();
      if (resp.statusCode != 200) {
        throw Exception('HTTP ${resp.statusCode}');
      }
      final data = (jsonDecode(body) as Map)['data'] as List? ?? [];
      final models = <String>[
        for (final m in data)
          if (m is Map && (m['id'] as String?)?.isNotEmpty == true)
            m['id'] as String,
      ]..sort();
      if (!mounted) return;
      setState(() {
        _models = models;
        if (models.isNotEmpty && !models.contains(_model)) {
          _model = models.first;
        }
      });
      await _saveSettings();
      _speak(
        models.isEmpty
            ? 'Model list khaali aayi Aaku.'
            : '${models.length} model mil gaye Aaku, ek chun liya hai.',
        models.isEmpty ? Emotion.sad : Emotion.success,
      );
    } catch (_) {
      if (mounted) {
        _speak(
          'Model nahi aaye Aaku, base URL aur key check karo.',
          Emotion.sad,
        );
      }
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _fetchingModels = false);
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

    Widget card({required Widget child, EdgeInsets? padding}) {
      final inner = Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withValues(
            alpha: isGlass ? 0.55 : 0.9,
          ),
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
            width: isPaper ? 1.4 : 1,
          ),
          boxShadow: isClay
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.30),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ]
              : premium == PremiumColorTheme.neonArena
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.35),
                    blurRadius: 16,
                  ),
                ]
              : null,
        ),
        child: child,
      );
      if (!isGlass) return inner;
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: inner,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('MEEKU Assistant'),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // Face wala card — theme gradient par glass/sticker andaaz.
          Transform.rotate(
            angle: isPaper ? -0.01 : 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: premium.gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(radius),
              ),
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              child: Column(
                children: [
                  RobotFace(
                    emotion: _emotion,
                    speaking: _speaking,
                    listening: _listening,
                    size: 240,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'MEEKU',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _WaveBars(
                    active: _listening || _speaking,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _status,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  if (_transcript.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '“$_transcript”',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _busy ? null : _listen,
                    icon: Icon(_listening ? Icons.hearing : Icons.mic),
                    label: Text(_listening ? 'Sun rahi hoon...' : 'Bolo Aaku'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(180, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          premium == PremiumColorTheme.cupertinoStore
                              ? 999
                              : radius / 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Chat likh ke bhejna.
          card(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatCtrl,
                    textInputAction: TextInputAction.send,
                    decoration: const InputDecoration(
                      hintText: 'Yahan likho, jaise: torch jalao',
                      border: InputBorder.none,
                    ),
                    onSubmitted: (v) {
                      _chatCtrl.clear();
                      _handle(v);
                    },
                  ),
                ),
                IconButton.filled(
                  onPressed: () {
                    final v = _chatCtrl.text;
                    _chatCtrl.clear();
                    _handle(v);
                  },
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Jaldi wale commands.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in const [
                'Torch jalao',
                'Battery kitni hai',
                'Time kya hai',
                'Joke sunao',
                'Shayari sunao',
                'Browser kholo',
              ])
                ActionChip(label: Text(c), onPressed: () => _handle(c)),
            ],
          ),
          const SizedBox(height: 14),

          // 16 emotions — tap karke chehra dekho.
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mere 16 emotions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in Emotion.values)
                      ChoiceChip(
                        label: Text(e.name),
                        selected: _emotion == e,
                        onSelected: (_) => setState(() => _emotion = e),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Custom API settings.
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chatting API (free ya custom)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Base URL aur key daalo, model list khud aa jayegi. '
                  'Fix commands bina API ke chalte hain.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _baseCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Base URL',
                    hintText: 'https://api.example.com/v1',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveSettings(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _keyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'API key',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => _saveSettings(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _models.isEmpty
                          ? Text(
                              _model.isEmpty
                                  ? 'Model abhi chuna nahi'
                                  : 'Model: $_model',
                              style: theme.textTheme.bodyMedium,
                            )
                          : DropdownButton<String>(
                              isExpanded: true,
                              value: _models.contains(_model) ? _model : null,
                              hint: const Text('Model chuno'),
                              items: [
                                for (final m in _models)
                                  DropdownMenuItem(value: m, child: Text(m)),
                              ],
                              onChanged: (v) {
                                setState(() => _model = v ?? '');
                                _saveSettings();
                              },
                            ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.tonal(
                      onPressed: _fetchingModels ? null : _fetchModels,
                      child: Text(_fetchingModels ? 'La rahi...' : 'Model lao'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Catalog suggestions — naam, kaam, size, limit, download.
          if (_suggestions.isNotEmpty) ...[
            card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KadakStore se mile apps',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final m in _suggestions) ...[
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
                                m.app.tagline.isNotEmpty
                                    ? m.app.tagline
                                    : m.app.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                'Size: ${formatAppSize(m.app.apkSizeBytes)}'
                                '${(m.app.limitText?.isNotEmpty ?? false) ? ' • ${m.app.limitText}' : ''}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () => _downloadSuggested(m.app),
                          child: const Text('Download'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Voice picker — natural ladki voice, robotic nahi.
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Meri awaaz',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Natural neural ladki voice hai, phone ki robotic '
                  'voice nahi. Internet par chalti hai; internet na ho '
                  'toh phone voice fallback bolegi aur main saaf bata '
                  'dungi. Chip dabate hi awaaz sunai degi.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Neerja — Hinglish, pyari'),
                      selected: _voice == 'en-IN-NeerjaExpressiveNeural',
                      onSelected: (_) => _setVoice(
                        'en-IN-NeerjaExpressiveNeural',
                        'Neerja Hinglish',
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('Swara — pure Hindi'),
                      selected: _voice == 'hi-IN-SwaraNeural',
                      onSelected: (_) =>
                          _setVoice('hi-IN-SwaraNeural', 'Swara Hindi'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Wake / floating / phone-control — sab opt-in.
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Floating bubble aur wake-up',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Sab band rehta hai jab tak tum khud ON na karo. '
                  'Wake word battery khayega, isliye soch ke ON karna.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Floating bubble har screen par'),
                  subtitle: Text(
                    _permissions['overlay'] == true
                        ? 'Cute face wala bubble, drag hota hai, tap par wake screen'
                        : 'Pehle overlay permission ON karo',
                  ),
                  value:
                      _permissions['floating'] == true &&
                      _permissions['overlay'] == true,
                  onChanged: (on) async {
                    if (on && _permissions['overlay'] != true) {
                      await _native('openOverlaySettings');
                      return;
                    }
                    await _nativeBool('setFloating', {'on': on});
                    await _refreshPermissions();
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('"Hey Meeku" wake word'),
                  subtitle: const Text(
                    'Bolne par wake screen khulegi. Battery zyada lagegi.',
                  ),
                  value: _permissions['wakeWord'] == true,
                  onChanged: (on) async {
                    await _nativeBool('setWakeWord', {'on': on});
                    if (on && _permissions['floating'] != true) {
                      _speak(
                        'Wake word ke liye floating bubble bhi ON karo Aaku.',
                        Emotion.shy,
                      );
                    }
                    await _refreshPermissions();
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Power-button hold assistant'),
                  subtitle: Text(
                    _permissions['assistantRole'] == true
                        ? 'ON hai — power button dabaye rakhne par MEEKU khulegi'
                        : 'KadakStore ko default assistant banao',
                  ),
                  trailing: _permissions['assistantRole'] == true
                      ? const Icon(Icons.check_circle_rounded)
                      : FilledButton.tonal(
                          onPressed: () async {
                            await _nativeBool('requestAssistantRole');
                            await _refreshPermissions();
                          },
                          child: const Text('ON karo'),
                        ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Phone control (Accessibility)'),
                  subtitle: Text(
                    _permissions['accessibility'] == true
                        ? 'ON hai — back, home, scroll, screen padhna chalega'
                        : 'Settings mein MEEKU Assistant ON karo',
                  ),
                  trailing: _permissions['accessibility'] == true
                      ? const Icon(Icons.check_circle_rounded)
                      : FilledButton.tonal(
                          onPressed: () async {
                            await _nativeBool('openAccessibilitySettings');
                            await _refreshPermissions();
                          },
                          child: const Text('ON karo'),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Permissions ki haalat.
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Permissions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sirf wahi permissions jo assistant asal mein istemal '
                  'karti hai. Mana kar do toh app band nahi hogi, bas '
                  'woh wala kaam nahi chalega.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                for (final perm in assistantPermissions) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        _permissions[perm.kind] == true
                            ? Icons.check_circle_rounded
                            : Icons.error_outline_rounded,
                        color: _permissions[perm.kind] == true
                            ? scheme.primary
                            : scheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${perm.label}: '
                              '${_permissions[perm.kind] == true ? 'ON hai' : 'OFF hai'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              perm.reason,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_permissions[perm.kind] != true)
                        FilledButton.tonal(
                          onPressed: () => _requestPermission(perm),
                          child: const Text('ON karo'),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    await _native('openSettings', {'kind': 'app'});
                    _refreshPermissions();
                  },
                  icon: const Icon(Icons.settings_rounded),
                  label: const Text('App settings kholo'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Sach wali baat — phone-control hissa alag app mein.
          card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ek sach wali baat',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Floating bubble, wake word aur phone control tabhi '
                  'chalte hain jab tum khud ON karo — bina ON kiye kuch '
                  'nahi chalta. Wake word battery khayega. Catalog se '
                  'app suggest/download kar sakti hoon, par install par '
                  'phone khud confirm maangega. Aur haan, payment/UPI '
                  'main kabhi khud nahi karungi.',
                  style: theme.textTheme.bodyMedium?.copyWith(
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

/// Awaaz ki leher — sunte/bolte waqt hilti hai.
class _WaveBars extends StatefulWidget {
  final bool active;
  final Color color;
  const _WaveBars({required this.active, required this.color});

  @override
  State<_WaveBars> createState() => _WaveBarsState();
}

class _WaveBarsState extends State<_WaveBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 9; i++) ...[
              Container(
                width: 4,
                height: widget.active
                    ? 8 +
                          16 *
                              (0.5 + 0.5 * math.sin(_c.value * math.pi * 2 + i))
                    : 6,
                decoration: BoxDecoration(
                  color: widget.color.withValues(
                    alpha: widget.active ? 1 : 0.4,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              if (i < 8) const SizedBox(width: 5),
            ],
          ],
        );
      },
    );
  }
}
