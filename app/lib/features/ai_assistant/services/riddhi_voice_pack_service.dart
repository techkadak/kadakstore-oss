import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'package:archive/archive_io.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../models/ai_models.dart';
import 'riddhi_diagnostics_service.dart';

class RiddhiInstalledPack {
  final RiddhiVoicePack pack;
  final String folderPath;
  final int diskSizeBytes;

  const RiddhiInstalledPack({
    required this.pack,
    required this.folderPath,
    required this.diskSizeBytes,
  });

  String get modelPath => '$folderPath/${pack.modelFileName}';
  String get voicesPath => pack.voicesFileName.isEmpty ? '' : '$folderPath/${pack.voicesFileName}';
  String get tokensPath => '$folderPath/${pack.tokensFileName}';
  String get dataDirPath => '$folderPath/espeak-ng-data';

  List<String> get lexiconPaths => pack.lexiconFiles
      .map((f) => '$folderPath/$f')
      .where((p) => File(p).existsSync())
      .toList();

  String get kwsEncoderPath => '$folderPath/encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx';
  String get kwsDecoderPath => '$folderPath/decoder-epoch-12-avg-2-chunk-16-left-64.onnx';
  String get kwsJoinerPath => '$folderPath/joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx';
  String get kwsTokensPath => '$folderPath/tokens.txt';
  String get kwsBpeVocabPath => '$folderPath/bpe.model';
}

class RiddhiVoicePackProgress {
  final String packId;
  final String stage; // downloading | extracting | verifying | completed | cancelled | error
  final double progress;
  final int downloadedBytes;
  final int totalBytes;
  final String? errorMessage;

  const RiddhiVoicePackProgress({
    required this.packId,
    required this.stage,
    required this.progress,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
    this.errorMessage,
  });
}

class RiddhiVoicePackService {
  final Dio _dio;
  final Map<String, CancelToken> _cancelTokens = {};

  RiddhiVoicePackService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(minutes: 10),
                followRedirects: true,
                maxRedirects: 6,
              ),
            );

  Future<Directory> _baseRootDir() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}/riddhi_voice_packs');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> _packContainerDir(String packId) async {
    final root = await _baseRootDir();
    return Directory('${root.path}/$packId');
  }

  Future<RiddhiInstalledPack?> getInstalledPack(String packId) async {
    final pack = RiddhiVoicePack.catalog.where((p) => p.id == packId).firstOrNull;
    if (pack == null) return null;
    final container = await _packContainerDir(pack.id);
    if (!await container.exists()) return null;

    var contentDir = Directory('${container.path}/${pack.extractedFolderName}');
    if (!await contentDir.exists()) {
      final children = container.listSync().whereType<Directory>().toList();
      if (children.isEmpty) return null;
      contentDir = children.first;
    }

    if (!_verifyPackFilesSync(pack, contentDir.path)) return null;

    final sizeBytes = _directorySizeSync(contentDir);
    return RiddhiInstalledPack(
      pack: pack,
      folderPath: contentDir.path,
      diskSizeBytes: sizeBytes,
    );
  }

  Future<Map<String, RiddhiInstalledPack>> scanInstalledPacks() async {
    final out = <String, RiddhiInstalledPack>{};
    for (final pack in RiddhiVoicePack.catalog) {
      final installed = await getInstalledPack(pack.id);
      if (installed != null) {
        out[pack.id] = installed;
      }
    }
    return out;
  }

  bool _verifyPackFilesSync(RiddhiVoicePack pack, String dirPath) {
    if (pack.type == RiddhiVoicePackType.wakeWord) {
      final encoder = File('$dirPath/encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx');
      final decoder = File('$dirPath/decoder-epoch-12-avg-2-chunk-16-left-64.onnx');
      final joiner = File('$dirPath/joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx');
      final tokens = File('$dirPath/tokens.txt');
      return encoder.existsSync() && decoder.existsSync() && joiner.existsSync() && tokens.existsSync();
    }
    final model = File('$dirPath/${pack.modelFileName}');
    final tokens = File('$dirPath/${pack.tokensFileName}');
    if (!model.existsSync() || model.lengthSync() < 500_000 || !tokens.existsSync()) {
      return false;
    }
    if (pack.type == RiddhiVoicePackType.kokoro) {
      final voices = File('$dirPath/${pack.voicesFileName}');
      if (!voices.existsSync() || voices.lengthSync() < 100_000) return false;
    }
    return true;
  }

  int _directorySizeSync(Directory dir) {
    var total = 0;
    try {
      for (final ent in dir.listSync(recursive: true, followLinks: false)) {
        if (ent is File) {
          total += ent.lengthSync();
        }
      }
    } catch (_) {}
    return total;
  }

  void cancelDownload(String packId) {
    final token = _cancelTokens.remove(packId);
    if (token != null && !token.isCancelled) {
      token.cancel('Cancelled by user');
    }
  }

  Future<void> deletePack(String packId) async {
    cancelDownload(packId);
    final dir = await _packContainerDir(packId);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    RiddhiDiagnosticsService.info('tts', 'Removed voice pack "$packId" from device storage.');
  }

  Stream<RiddhiVoicePackProgress> downloadAndInstall(RiddhiVoicePack pack) {
    final controller = StreamController<RiddhiVoicePackProgress>();
    unawaited(_runInstall(pack, controller));
    return controller.stream;
  }

  Future<void> _runInstall(
    RiddhiVoicePack pack,
    StreamController<RiddhiVoicePackProgress> controller,
  ) async {
    final cancelToken = CancelToken();
    _cancelTokens[pack.id] = cancelToken;

    final container = await _packContainerDir(pack.id);
    if (await container.exists()) {
      await container.delete(recursive: true);
    }
    await container.create(recursive: true);
    final tmpArchive = File('${container.path}/archive.tar.bz2.part');

    try {
      RiddhiDiagnosticsService.info('tts', 'Downloading ${pack.name} (~${pack.approxSizeMb} MB)...');
      controller.add(RiddhiVoicePackProgress(
        packId: pack.id,
        stage: 'downloading',
        progress: 0.02,
      ));

      var lastEmitMs = 0;
      await _dio.download(
        pack.archiveUrl,
        tmpArchive.path,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          if (controller.isClosed) return;
          final effectiveTotal = total > 0 ? total : (pack.approxSizeMb * 1024 * 1024);
          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - lastEmitMs >= 160 || received >= effectiveTotal) {
            lastEmitMs = now;
            final ratio = effectiveTotal > 0 ? (received / effectiveTotal).clamp(0.0, 1.0) : 0.0;
            controller.add(RiddhiVoicePackProgress(
              packId: pack.id,
              stage: 'downloading',
              progress: ratio * 0.78,
              downloadedBytes: received,
              totalBytes: effectiveTotal,
            ));
          }
        },
      );

      if (cancelToken.isCancelled) {
        if (await container.exists()) await container.delete(recursive: true);
        controller.add(RiddhiVoicePackProgress(
          packId: pack.id,
          stage: 'cancelled',
          progress: 0,
          errorMessage: 'Download cancelled.',
        ));
        return;
      }

      controller.add(RiddhiVoicePackProgress(
        packId: pack.id,
        stage: 'extracting',
        progress: 0.82,
      ));

      final archivePath = tmpArchive.path;
      final outPath = container.path;
      await Isolate.run(() async {
        await extractFileToDisk(archivePath, outPath, throwOnError: true);
      });

      if (await tmpArchive.exists()) {
        await tmpArchive.delete();
      }

      controller.add(RiddhiVoicePackProgress(
        packId: pack.id,
        stage: 'verifying',
        progress: 0.95,
      ));

      final verified = await getInstalledPack(pack.id);
      if (verified == null) {
        if (await container.exists()) await container.delete(recursive: true);
        RiddhiDiagnosticsService.error('tts', 'Extracted pack ${pack.id} failed file verification.');
        controller.add(RiddhiVoicePackProgress(
          packId: pack.id,
          stage: 'error',
          progress: 0,
          errorMessage: 'Archive extracted but model files were incomplete or corrupted.',
        ));
        return;
      }

      RiddhiDiagnosticsService.info(
        'tts',
        'Installed ${pack.name} (${(verified.diskSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB on disk).',
      );
      controller.add(RiddhiVoicePackProgress(
        packId: pack.id,
        stage: 'completed',
        progress: 1.0,
      ));
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        try {
          if (await container.exists()) await container.delete(recursive: true);
        } catch (_) {}
        controller.add(RiddhiVoicePackProgress(
          packId: pack.id,
          stage: 'cancelled',
          progress: 0,
          errorMessage: 'Download cancelled.',
        ));
      } else {
        try {
          if (await container.exists()) await container.delete(recursive: true);
        } catch (_) {}
        RiddhiDiagnosticsService.error('tts', 'Voice pack ${pack.id} download error: ${e.message}');
        controller.add(RiddhiVoicePackProgress(
          packId: pack.id,
          stage: 'error',
          progress: 0,
          errorMessage: 'Download failed: ${e.message ?? 'Network error'}',
        ));
      }
    } catch (e) {
      try {
        if (await container.exists()) await container.delete(recursive: true);
      } catch (_) {}
      RiddhiDiagnosticsService.error('tts', 'Voice pack ${pack.id} failed: $e');
      controller.add(RiddhiVoicePackProgress(
        packId: pack.id,
        stage: 'error',
        progress: 0,
        errorMessage: 'Install error: $e',
      ));
    } finally {
      _cancelTokens.remove(pack.id);
      if (!controller.isClosed) {
        await controller.close();
      }
    }
  }
}
