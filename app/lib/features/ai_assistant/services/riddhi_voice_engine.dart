import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:edge_tts/edge_tts.dart' as edge_tts;
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;
import '../models/ai_models.dart';
import 'ai_platform_bridge.dart';
import 'riddhi_diagnostics_service.dart';
import 'riddhi_voice_pack_service.dart';

class RiddhiSpeechResult {
  final bool ok;
  final String engineUsed;
  final String? error;

  const RiddhiSpeechResult({
    required this.ok,
    required this.engineUsed,
    this.error,
  });
}

class RiddhiVoiceEngine {
  final AiPlatformBridge _bridge;
  final RiddhiVoicePackService _packService;

  Isolate? _ttsIsolate;
  SendPort? _workerSendPort;
  String? _loadedWorkerPackId;
  int _speechGeneration = 0;

  RiddhiVoiceEngine({
    required AiPlatformBridge bridge,
    required RiddhiVoicePackService packService,
  })  : _bridge = bridge,
        _packService = packService;

  static String cleanTextForSpeech(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return '';
    // Remove code fences, inline markdown, URLs, and heavy symbols so neural speech stays natural.
    s = s.replaceAll(RegExp(r'```[\s\S]*?```'), ' code snippet ');
    s = s.replaceAll(RegExp(r'`([^`]+)`'), r'$1');
    s = s.replaceAll(RegExp(r'\[([^\]]+)\]\([^\)]+\)'), r'$1');
    s = s.replaceAll(RegExp(r'https?://\S+'), '');
    s = s.replaceAll(RegExp(r'[*_~#>]+'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.length > 2600) {
      s = '${s.substring(0, 2600)}...';
    }
    return s;
  }

  static bool containsDevanagari(String text) =>
      text.runes.any((r) => r >= 0x0900 && r <= 0x097F);

  static String formatEdgeRate(double speed) {
    final pct = ((speed.clamp(0.5, 1.8) - 1.0) * 100).round();
    return pct >= 0 ? '+$pct%' : '$pct%';
  }

  static String formatEdgePitch(double pitch) {
    final hz = ((pitch.clamp(0.6, 1.4) - 1.0) * 35).round();
    return hz >= 0 ? '+${hz}Hz' : '${hz}Hz';
  }

  Future<RiddhiSpeechResult> speak({
    required String rawText,
    required AiAssistantSettings settings,
  }) async {
    final speechText = cleanTextForSpeech(rawText);
    if (speechText.isEmpty) {
      return const RiddhiSpeechResult(ok: false, engineUsed: 'none', error: 'Empty speech text.');
    }

    final gen = ++_speechGeneration;
    final hasHindiScript = containsDevanagari(speechText);
    final installedPacks = await _packService.scanInstalledPacks();

    Future<bool> stillValid() async => gen == _speechGeneration;

    // 1) Try Offline Neural (Sherpa-ONNX Kokoro / Piper) first if preferred or Auto
    if (settings.voiceEnginePreference == RiddhiVoiceEnginePreference.offlineNeural ||
        settings.voiceEnginePreference == RiddhiVoiceEnginePreference.autoHuman) {
      final pack = _selectBestOfflinePack(
        installedPacks: installedPacks,
        hasHindiScript: hasHindiScript,
        settings: settings,
      );
      if (pack != null) {
        final okOffline = await _speakWithSherpaOffline(
          pack: pack,
          text: speechText,
          settings: settings,
          stillValid: stillValid,
        );
        if (!await stillValid()) {
          return const RiddhiSpeechResult(ok: false, engineUsed: 'interrupted');
        }
        if (okOffline) {
          return RiddhiSpeechResult(
            ok: true,
            engineUsed: '${pack.pack.name} (Offline)',
          );
        }
      }
    }

    // 2) Try Free Edge Neural Voice (requires internet, zero API key!)
    if (settings.voiceEnginePreference == RiddhiVoiceEnginePreference.edgeNeural ||
        settings.voiceEnginePreference == RiddhiVoiceEnginePreference.autoHuman) {
      final chosenVoice = _selectEdgeVoice(
        hasHindiScript: hasHindiScript,
        settings: settings,
      );
      final okEdge = await _speakWithEdgeNeural(
        voiceShortName: chosenVoice,
        text: speechText,
        settings: settings,
        stillValid: stillValid,
      );
      if (!await stillValid()) {
        return const RiddhiSpeechResult(ok: false, engineUsed: 'interrupted');
      }
      if (okEdge) {
        return RiddhiSpeechResult(
          ok: true,
          engineUsed: 'Edge Neural ($chosenVoice)',
        );
      }
    }

    // 3) System TTS Fallback (or explicitly chosen androidSystem)
    if (!await stillValid()) {
      return const RiddhiSpeechResult(ok: false, engineUsed: 'interrupted');
    }
    final locale = settings.speechLanguage == 'auto'
        ? (hasHindiScript ? 'hi-IN' : 'en-IN')
        : settings.speechLanguage;
    final sysOk = await _bridge.speak(
      text: speechText,
      locale: locale,
      voiceName: settings.selectedVoiceName,
      rate: settings.speechRate,
      pitch: settings.speechPitch,
    );
    if (sysOk) {
      RiddhiDiagnosticsService.info('tts', 'Spoke via Android System TTS fallback ($locale).');
      return const RiddhiSpeechResult(ok: true, engineUsed: 'Android System TTS');
    }
    return const RiddhiSpeechResult(
      ok: false,
      engineUsed: 'none',
      error: 'All speech engines failed. Download an Offline Neural pack or check Media Volume.',
    );
  }

  RiddhiInstalledPack? _selectBestOfflinePack({
    required Map<String, RiddhiInstalledPack> installedPacks,
    required bool hasHindiScript,
    required AiAssistantSettings settings,
  }) {
    final ttsInstalled = installedPacks.values
        .where((p) => p.pack.type != RiddhiVoicePackType.wakeWord)
        .toList();
    if (ttsInstalled.isEmpty) return null;

    if (settings.selectedVoicePackId != null) {
      final explicit = installedPacks[settings.selectedVoicePackId!];
      if (explicit != null && explicit.pack.type != RiddhiVoicePackType.wakeWord) {
        // If user forced Hindi script and explicit pack is English Kokoro, prefer Hindi Piper if available.
        if (hasHindiScript && explicit.pack.languageTag.startsWith('en')) {
          final hiPack = ttsInstalled.where((p) => p.pack.languageTag.startsWith('hi')).firstOrNull;
          if (hiPack != null) return hiPack;
        }
        return explicit;
      }
    }

    if (hasHindiScript || settings.speechLanguage == 'hi-IN') {
      final hiPack = ttsInstalled.where((p) => p.pack.languageTag.startsWith('hi')).firstOrNull;
      if (hiPack != null) return hiPack;
      if (settings.voiceEnginePreference == RiddhiVoiceEnginePreference.autoHuman && hasHindiScript) {
        // Let Edge Neural hi-IN-SwaraNeural speak Devanagari if user hasn't downloaded Hindi Piper yet!
        return null;
      }
    }

    return installedPacks['kokoro_multi_v1_1'] ??
        installedPacks['kokoro_en_v0_19'] ??
        installedPacks['piper_en_lessac'] ??
        ttsInstalled.first;
  }

  String _selectEdgeVoice({
    required bool hasHindiScript,
    required AiAssistantSettings settings,
  }) {
    if (hasHindiScript || settings.speechLanguage == 'hi-IN') {
      if (settings.edgeVoiceId.startsWith('hi-IN')) return settings.edgeVoiceId;
      return 'hi-IN-SwaraNeural';
    }
    return settings.edgeVoiceId.isNotEmpty ? settings.edgeVoiceId : 'en-IN-NeerjaNeural';
  }

  Future<bool> _speakWithSherpaOffline({
    required RiddhiInstalledPack pack,
    required String text,
    required AiAssistantSettings settings,
    required Future<bool> Function() stillValid,
  }) async {
    try {
      await _ensureWorkerForPack(pack);
      final port = _workerSendPort;
      if (port == null) return false;

      final tempDir = await getTemporaryDirectory();
      final outPath = '${tempDir.path}/riddhi_tts_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _cleanupOldTempAudio(tempDir, prefix: 'riddhi_tts_');

      final sid = pack.pack.type == RiddhiVoicePackType.kokoro
          ? settings.selectedKokoroSpeakerId
          : 0;
      final replyPort = ReceivePort();
      port.send({
        'text': text,
        'sid': sid,
        'speed': settings.speechRate,
        'outPath': outPath,
        'replyTo': replyPort.sendPort,
      });

      final res = await replyPort.first.timeout(const Duration(seconds: 20)) as Map;
      replyPort.close();
      if (res['ok'] != true) {
        RiddhiDiagnosticsService.warn('tts', 'Offline Sherpa generation error: ${res['error']}');
        return false;
      }
      if (!await stillValid()) return false;

      final playRes = await _bridge.playAudioFile(outPath, speed: 1.0);
      if (playRes['ok'] == true) {
        RiddhiDiagnosticsService.info('tts', 'Speaking with ${pack.pack.name} (offline WAV).');
        return true;
      }
      RiddhiDiagnosticsService.warn('tts', 'MediaPlayer failed on WAV: ${playRes['error']}');
      return false;
    } catch (e) {
      RiddhiDiagnosticsService.warn('tts', 'Offline neural TTS exception: $e');
      return false;
    }
  }

  Future<bool> _speakWithEdgeNeural({
    required String voiceShortName,
    required String text,
    required AiAssistantSettings settings,
    required Future<bool> Function() stillValid,
  }) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final outPath = '${tempDir.path}/riddhi_edge_${DateTime.now().millisecondsSinceEpoch}.mp3';
      await _cleanupOldTempAudio(tempDir, prefix: 'riddhi_edge_');

      final communicate = edge_tts.Communicate(
        text: text,
        voice: voiceShortName,
        rate: formatEdgeRate(settings.speechRate),
        pitch: formatEdgePitch(settings.speechPitch),
      );
      await communicate.save(outPath).timeout(const Duration(seconds: 8));
      if (!await stillValid()) return false;

      final f = File(outPath);
      if (!await f.exists() || await f.length() < 256) {
        return false;
      }
      final playRes = await _bridge.playAudioFile(outPath, speed: 1.0);
      if (playRes['ok'] == true) {
        RiddhiDiagnosticsService.info('tts', 'Speaking via free Edge Neural ($voiceShortName).');
        return true;
      }
      return false;
    } catch (e) {
      RiddhiDiagnosticsService.warn('tts', 'Edge Neural unavailable ($voiceShortName): $e');
      return false;
    }
  }

  Future<void> _ensureWorkerForPack(RiddhiInstalledPack pack) async {
    if (_workerSendPort != null && _loadedWorkerPackId == pack.pack.id) {
      return;
    }
    disposeWorker();

    final initPort = ReceivePort();
    final isKokoro = pack.pack.type == RiddhiVoicePackType.kokoro;
    final hasDataDir = Directory(pack.dataDirPath).existsSync();
    final lexiconJoined = pack.lexiconPaths.join(',');

    final payload = {
      'initSendPort': initPort.sendPort,
      'isKokoro': isKokoro,
      'modelPath': pack.modelPath,
      'voicesPath': pack.voicesPath,
      'tokensPath': pack.tokensPath,
      'dataDirPath': hasDataDir ? pack.dataDirPath : '',
      'lexiconJoined': lexiconJoined,
    };

    _ttsIsolate = await Isolate.spawn(_ttsWorkerEntry, payload, debugName: 'RiddhiSherpaTts');
    final ready = await initPort.first.timeout(const Duration(seconds: 20));
    initPort.close();
    if (ready is SendPort) {
      _workerSendPort = ready;
      _loadedWorkerPackId = pack.pack.id;
    } else {
      disposeWorker();
      throw StateError('Failed to initialize Sherpa-ONNX TTS worker: $ready');
    }
  }

  Future<void> stop() async {
    _speechGeneration++;
    await _bridge.stopAudioFile();
    await _bridge.stopSpeaking();
  }

  void disposeWorker() {
    try {
      _workerSendPort?.send({'quit': true});
    } catch (_) {}
    _ttsIsolate?.kill(priority: Isolate.immediate);
    _ttsIsolate = null;
    _workerSendPort = null;
    _loadedWorkerPackId = null;
  }

  Future<void> _cleanupOldTempAudio(Directory dir, {required String prefix}) async {
    try {
      final entities = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.uri.pathSegments.last.startsWith(prefix))
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (entities.length > 5) {
        for (final stale in entities.skip(5)) {
          await stale.delete();
        }
      }
    } catch (_) {}
  }
}

void _ttsWorkerEntry(Map<String, dynamic> init) {
  final SendPort initReply = init['initSendPort'] as SendPort;
  final receive = ReceivePort();
  sherpa_onnx.OfflineTts? tts;

  try {
    sherpa_onnx.initBindings();
    final isKokoro = init['isKokoro'] == true;
    final modelPath = init['modelPath'] as String;
    final voicesPath = init['voicesPath'] as String;
    final tokensPath = init['tokensPath'] as String;
    final dataDirPath = init['dataDirPath'] as String;
    final lexiconJoined = init['lexiconJoined'] as String;

    final modelCfg = isKokoro
        ? sherpa_onnx.OfflineTtsModelConfig(
            kokoro: sherpa_onnx.OfflineTtsKokoroModelConfig(
              model: modelPath,
              voices: voicesPath,
              tokens: tokensPath,
              // ignore: deprecated_member_use
              dataDir: dataDirPath,
              lexicon: lexiconJoined,
            ),
            numThreads: 2,
            provider: 'cpu',
          )
        : sherpa_onnx.OfflineTtsModelConfig(
            vits: sherpa_onnx.OfflineTtsVitsModelConfig(
              model: modelPath,
              tokens: tokensPath,
              // ignore: deprecated_member_use
              dataDir: dataDirPath,
            ),
            numThreads: 2,
            provider: 'cpu',
          );

    tts = sherpa_onnx.OfflineTts(
      sherpa_onnx.OfflineTtsConfig(
        model: modelCfg,
        maxNumSentences: 1,
        silenceScale: 0.2,
      ),
    );
    initReply.send(receive.sendPort);
  } catch (e) {
    initReply.send('ERROR: $e');
    receive.close();
    return;
  }

  receive.listen((msg) {
    if (msg is! Map) return;
    if (msg['quit'] == true) {
      tts?.free();
      tts = null;
      receive.close();
      return;
    }
    final SendPort reply = msg['replyTo'] as SendPort;
    try {
      final text = msg['text'] as String;
      final sid = (msg['sid'] as int?) ?? 0;
      final speed = ((msg['speed'] as num?)?.toDouble() ?? 1.0).clamp(0.6, 1.8);
      final outPath = msg['outPath'] as String;

      final engine = tts;
      if (engine == null) {
        reply.send({'ok': false, 'error': 'TTS engine disposed'});
        return;
      }
      final safeSid = engine.numSpeakers > 0 ? sid.clamp(0, engine.numSpeakers - 1) : 0;
      final audio = engine.generate(text: text, sid: safeSid, speed: speed);
      if (audio.samples.isEmpty || audio.sampleRate <= 0) {
        reply.send({'ok': false, 'error': 'Generated empty audio'});
        return;
      }
      final wrote = sherpa_onnx.writeWave(
        filename: outPath,
        samples: audio.samples,
        sampleRate: audio.sampleRate,
      );
      reply.send({'ok': wrote, 'sampleRate': audio.sampleRate});
    } catch (e) {
      reply.send({'ok': false, 'error': e.toString()});
    }
  });
}
