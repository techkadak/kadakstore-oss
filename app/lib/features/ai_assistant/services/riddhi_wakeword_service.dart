import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;
import 'ai_platform_bridge.dart';
import 'riddhi_diagnostics_service.dart';
import 'riddhi_voice_pack_service.dart';

enum RiddhiWakeWordStage {
  stopped,
  modelMissing,
  permissionMissing,
  starting,
  listening,
  pausedForSpeech,
  error,
}

class RiddhiWakeWordStatus {
  final RiddhiWakeWordStage stage;
  final String summary;
  final List<String> activePhrases;
  final bool foregroundServiceActive;

  const RiddhiWakeWordStatus({
    this.stage = RiddhiWakeWordStage.stopped,
    this.summary = 'Wake word is off.',
    this.activePhrases = const [],
    this.foregroundServiceActive = false,
  });
}

/// Pure BPE tokenizer encoding wake phrases (e.g. "Hey Riddhi") into Sherpa-ONNX KWS rules.
String encodeWakePhrasesToKwsRules(List<String> phrases, String tokensFileContent) {
  final vocab = <String>{};
  var maxTokenLen = 1;
  for (final rawLine in tokensFileContent.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final lastSpace = line.lastIndexOf(' ');
    final tok = (lastSpace > 0 ? line.substring(0, lastSpace) : line).trim();
    if (tok.isEmpty || tok.startsWith('<')) continue;
    vocab.add(tok);
    if (tok.length > maxTokenLen) {
      maxTokenLen = tok.length;
    }
  }

  if (vocab.isEmpty) return '';

  final outLines = <String>[];
  final seen = <String>{};

  for (final rawPhrase in phrases) {
    final phrase = rawPhrase.trim();
    if (phrase.isEmpty) continue;
    final words = phrase
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) continue;

    final tokens = <String>[];
    for (final w in words) {
      final piece = '\u2581$w';
      var i = 0;
      while (i < piece.length) {
        String? matched;
        final upperBound = (piece.length - i) < maxTokenLen ? (piece.length - i) : maxTokenLen;
        for (var len = upperBound; len >= 1; len--) {
          final sub = piece.substring(i, i + len);
          if (vocab.contains(sub)) {
            matched = sub;
            break;
          }
        }
        if (matched != null) {
          tokens.add(matched);
          i += matched.length;
        } else {
          i += 1;
        }
      }
    }

    if (tokens.isNotEmpty) {
      final rule = '${tokens.join(' ')} @$phrase';
      if (seen.add(rule)) {
        outLines.add(rule);
      }
    }
  }

  return outLines.join('\n');
}

class RiddhiWakeWordService {
  final AiPlatformBridge _bridge;
  final RiddhiVoicePackService _packService;

  Isolate? _workerIsolate;
  SendPort? _workerSendPort;
  ReceivePort? _hostReceivePort;
  StreamSubscription? _hostSub;
  DateTime _lastTriggeredAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _running = false;
  RiddhiWakeWordStage _stage = RiddhiWakeWordStage.stopped;

  RiddhiWakeWordStatus _status = const RiddhiWakeWordStatus();
  RiddhiWakeWordStatus get status => _status;

  void Function(String detectedPhrase)? onWakeDetected;
  void Function(RiddhiWakeWordStatus status)? onStatusChanged;

  RiddhiWakeWordService({
    required AiPlatformBridge bridge,
    required RiddhiVoicePackService packService,
  })  : _bridge = bridge,
        _packService = packService;

  void _updateStatus(RiddhiWakeWordStatus next) {
    _status = next;
    _stage = next.stage;
    onStatusChanged?.call(next);
  }

  Future<bool> start({
    required List<String> phrases,
    required double sensitivity,
    required bool micPermissionGranted,
  }) async {
    if (!micPermissionGranted) {
      _updateStatus(const RiddhiWakeWordStatus(
        stage: RiddhiWakeWordStage.permissionMissing,
        summary: 'Microphone permission required for "Hey Riddhi" wake word.',
      ));
      return false;
    }

    final installed = await _packService.getInstalledPack('kws_hey_riddhi');
    if (installed == null) {
      _updateStatus(const RiddhiWakeWordStatus(
        stage: RiddhiWakeWordStage.modelMissing,
        summary: 'Download "Hey Riddhi Wake Word Model" (13 MB) in Voice Studio to enable hotword.',
      ));
      return false;
    }

    await stop(clearStage: false);
    _updateStatus(RiddhiWakeWordStatus(
      stage: RiddhiWakeWordStage.starting,
      summary: 'Initializing Sherpa-ONNX on-device keyword spotter...',
      activePhrases: phrases,
    ));

    try {
      final tokensTxt = await File(installed.kwsTokensPath).readAsString();
      final rules = encodeWakePhrasesToKwsRules(phrases, tokensTxt);
      if (rules.isEmpty) {
        _updateStatus(const RiddhiWakeWordStatus(
          stage: RiddhiWakeWordStage.error,
          summary: 'Could not encode wake phrases against model vocabulary.',
        ));
        return false;
      }

      final keywordsPath = '${installed.folderPath}/riddhi_keywords.txt';
      await File(keywordsPath).writeAsString('$rules\n');

      final readyPort = ReceivePort();
      final eventPort = ReceivePort();
      _hostReceivePort = eventPort;

      _hostSub = eventPort.listen((msg) {
        if (msg is Map && msg['type'] == 'hit') {
          final phrase = msg['phrase']?.toString() ?? 'Hey Riddhi';
          final now = DateTime.now();
          if (now.difference(_lastTriggeredAt).inMilliseconds >= 2200) {
            _lastTriggeredAt = now;
            RiddhiDiagnosticsService.info('kws', 'Wake word triggered: "$phrase"');
            onWakeDetected?.call(phrase);
          }
        } else if (msg is Map && msg['type'] == 'err') {
          final err = msg['message']?.toString() ?? 'KWS decode error';
          RiddhiDiagnosticsService.error('kws', err);
          _updateStatus(RiddhiWakeWordStatus(
            stage: RiddhiWakeWordStage.error,
            summary: err,
          ));
        }
      });

      final threshold = (1.0 - sensitivity).clamp(0.15, 0.85);
      _workerIsolate = await Isolate.spawn(
        _kwsWorkerEntry,
        {
          'readyPort': readyPort.sendPort,
          'eventPort': eventPort.sendPort,
          'encoder': installed.kwsEncoderPath,
          'decoder': installed.kwsDecoderPath,
          'joiner': installed.kwsJoinerPath,
          'tokens': installed.kwsTokensPath,
          'bpeVocab': File(installed.kwsBpeVocabPath).existsSync() ? installed.kwsBpeVocabPath : '',
          'keywordsFile': keywordsPath,
          'threshold': threshold,
        },
        debugName: 'RiddhiWakeWordKws',
      );

      final initResult = await readyPort.first.timeout(const Duration(seconds: 15));
      readyPort.close();
      if (initResult is! SendPort) {
        await stop(clearStage: false);
        _updateStatus(RiddhiWakeWordStatus(
          stage: RiddhiWakeWordStage.error,
          summary: 'KWS engine failed: $initResult',
        ));
        return false;
      }
      _workerSendPort = initResult;

      final fgOk = await _bridge.setForegroundVoiceSession(
        true,
        status: 'Listening for "Hey Riddhi"...',
      );
      final pcmRes = await _bridge.startPcmCapture();
      if (pcmRes['ok'] != true) {
        final err = pcmRes['error']?.toString() ?? 'Microphone stream refused.';
        await stop(clearStage: false);
        _updateStatus(RiddhiWakeWordStatus(
          stage: RiddhiWakeWordStage.error,
          summary: err,
        ));
        return false;
      }

      _running = true;
      _updateStatus(RiddhiWakeWordStatus(
        stage: RiddhiWakeWordStage.listening,
        summary: 'Active: Say "${phrases.first}" (Foreground mic notification visible).',
        activePhrases: phrases,
        foregroundServiceActive: fgOk,
      ));
      RiddhiDiagnosticsService.info('kws', 'Started wake word listener for ${phrases.join(", ")}.');
      return true;
    } catch (e) {
      await stop(clearStage: false);
      RiddhiDiagnosticsService.error('kws', 'Wake word startup failed: $e');
      _updateStatus(RiddhiWakeWordStatus(
        stage: RiddhiWakeWordStage.error,
        summary: 'Wake word error: $e',
      ));
      return false;
    }
  }

  void feedPcmBytes(Uint8List pcmBytes) {
    if (!_running || _workerSendPort == null || pcmBytes.isEmpty) return;
    _workerSendPort!.send(pcmBytes);
  }

  Future<void> pauseForActiveSpeech() async {
    if (!_running && _stage != RiddhiWakeWordStage.listening) return;
    await _bridge.stopPcmCapture();
    if (_status.stage == RiddhiWakeWordStage.listening) {
      _updateStatus(RiddhiWakeWordStatus(
        stage: RiddhiWakeWordStage.pausedForSpeech,
        summary: 'Paused hotword while Riddhi listens/speaks...',
        activePhrases: _status.activePhrases,
        foregroundServiceActive: _status.foregroundServiceActive,
      ));
    }
  }

  Future<void> resumeAfterSpeech() async {
    if (!_running || _workerSendPort == null) return;
    final pcmRes = await _bridge.startPcmCapture();
    if (pcmRes['ok'] == true) {
      _updateStatus(RiddhiWakeWordStatus(
        stage: RiddhiWakeWordStage.listening,
        summary: 'Active: Say "${_status.activePhrases.isNotEmpty ? _status.activePhrases.first : 'Hey Riddhi'}".',
        activePhrases: _status.activePhrases,
        foregroundServiceActive: _status.foregroundServiceActive,
      ));
    }
  }

  Future<void> stop({bool clearStage = true}) async {
    _running = false;
    await _bridge.stopPcmCapture();
    try {
      _workerSendPort?.send({'quit': true});
    } catch (_) {}
    _workerIsolate?.kill(priority: Isolate.immediate);
    _workerIsolate = null;
    _workerSendPort = null;
    await _hostSub?.cancel();
    _hostSub = null;
    _hostReceivePort?.close();
    _hostReceivePort = null;
    if (clearStage) {
      _updateStatus(const RiddhiWakeWordStatus(
        stage: RiddhiWakeWordStage.stopped,
        summary: 'Wake word is off.',
      ));
    }
  }
}

void _kwsWorkerEntry(Map<String, dynamic> init) {
  final SendPort readyPort = init['readyPort'] as SendPort;
  final SendPort eventPort = init['eventPort'] as SendPort;
  final receive = ReceivePort();

  sherpa_onnx.KeywordSpotter? spotter;
  sherpa_onnx.OnlineStream? stream;

  try {
    sherpa_onnx.initBindings();
    final cfg = sherpa_onnx.KeywordSpotterConfig(
      feat: const sherpa_onnx.FeatureConfig(sampleRate: 16000, featureDim: 80),
      model: sherpa_onnx.OnlineModelConfig(
        transducer: sherpa_onnx.OnlineTransducerModelConfig(
          encoder: init['encoder'] as String,
          decoder: init['decoder'] as String,
          joiner: init['joiner'] as String,
        ),
        tokens: init['tokens'] as String,
        modelType: 'transducer',
        modelingUnit: 'bpe',
        bpeVocab: init['bpeVocab'] as String,
        numThreads: 1,
        provider: 'cpu',
      ),
      keywordsFile: init['keywordsFile'] as String,
      keywordsThreshold: (init['threshold'] as num).toDouble(),
      keywordsScore: 1.25,
    );
    spotter = sherpa_onnx.KeywordSpotter(cfg);
    stream = spotter.createStream();
    readyPort.send(receive.sendPort);
  } catch (e) {
    readyPort.send('ERROR: $e');
    receive.close();
    return;
  }

  receive.listen((msg) {
    if (msg is Map && msg['quit'] == true) {
      stream?.free();
      spotter?.free();
      stream = null;
      spotter = null;
      receive.close();
      return;
    }
    if (msg is Uint8List && spotter != null && stream != null) {
      try {
        final sampleCount = msg.lengthInBytes ~/ 2;
        if (sampleCount <= 0) return;
        final bd = ByteData.sublistView(msg);
        final floats = Float32List(sampleCount);
        for (var i = 0; i < sampleCount; i++) {
          floats[i] = bd.getInt16(i * 2, Endian.little) / 32768.0;
        }
        stream!.acceptWaveform(samples: floats, sampleRate: 16000);
        while (spotter!.isReady(stream!)) {
          spotter!.decode(stream!);
        }
        final hit = spotter!.getResult(stream!).keyword.trim();
        if (hit.isNotEmpty) {
          spotter!.reset(stream!);
          eventPort.send({'type': 'hit', 'phrase': hit});
        }
      } catch (e) {
        eventPort.send({'type': 'err', 'message': e.toString()});
      }
    }
  });
}
