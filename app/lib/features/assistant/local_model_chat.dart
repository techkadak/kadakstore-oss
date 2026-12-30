import 'package:flutter_gemma/flutter_gemma.dart';
import 'package:flutter_gemma_mediapipe/flutter_gemma_mediapipe.dart';

import 'assistant_logic.dart';

/// Local Model (bina API) — Qwen2.5 0.5B Instruct phone ke
/// andar chalta hai (Rohit ka order 2026-12-30: "local queen
/// wala model dal hi de do", message bhejte hi fast reply).
///
/// Ek baar ~547 MB download, phir bina internet aur bina API
/// key chat chalti hai, jawab shabd-shabd (streaming) aata hai.
/// Engine flutter_gemma (MIT licence) + MediaPipe hai, model
/// Apache-2.0 licence ka hai aur official litert-community
/// jagah se aata hai — koi token/gated rukawat nahi.
/// Third-party code copy nahi kiya, library licence ke hisaab
/// se use hui hai.
class LocalModelChat {
  LocalModelChat._();

  static bool _initialized = false;
  static InferenceModel? _model;

  static Future<void> _ensureInit() async {
    if (_initialized) return;
    await FlutterGemma.initialize(inferenceEngines: [MediaPipeEngine()]);
    _initialized = true;
  }

  /// Model phone mein download hai ya nahi.
  static Future<bool> isInstalled() async {
    await _ensureInit();
    return FlutterGemma.isModelInstalled(localModelFile);
  }

  static CancelToken? _downloadToken;

  /// Model download karo — progress 0-100 aata hai, beech mein
  /// [cancelDownload] se rok sakte ho. Pehle se download ho
  /// toh install() khud skip kar deta hai.
  static Future<void> download({
    required void Function(int percent) onProgress,
  }) async {
    await _ensureInit();
    _downloadToken = CancelToken();
    try {
      await FlutterGemma.installModel(
        modelType: ModelType.qwen,
        fileType: ModelFileType.task,
      )
          .fromNetwork(localModelUrl, foreground: true)
          .withProgress(onProgress)
          .withCancelToken(_downloadToken!)
          .install();
    } finally {
      _downloadToken = null;
    }
  }

  static void cancelDownload() => _downloadToken?.cancel('User cancelled');

  /// Model phone se hata do — jagah wapas mil jayegi.
  static Future<void> delete() async {
    await _ensureInit();
    await _model?.close();
    _model = null;
    await FlutterGemma.uninstallModel(localModelFile);
  }

  static Future<InferenceModel> _loadModel() async {
    await _ensureInit();
    // Model ka KV cache 1280 token ka hai (ekv1280), isliye
    // context utna hi rakho — zyada maangne par load fail hoga.
    _model ??= await FlutterGemma.getActiveModel(maxTokens: 1280);
    return _model!;
  }

  /// Jawab shabd-shabd (streaming) — pehla shabd jaldi aata
  /// hai, poora jawab bante hue dikhta hai. History ke aakhri
  /// kuch turn hi jate hain taaki chhota context na bhare.
  static Stream<String> replyStream(List<ChatTurn> history) async* {
    final model = await _loadModel();
    final chat = await model.createChat(
      systemInstruction: meekuSystemPrompt,
      temperature: 0.8,
      topK: 40,
      maxOutputTokens: 256,
      modelType: ModelType.qwen,
    );
    try {
      final turns = history.length > 8
          ? history.sublist(history.length - 8)
          : history;
      for (final turn in turns) {
        await chat.addQueryChunk(
          Message(text: turn.text, isUser: turn.fromUser),
        );
      }
      await for (final response in chat.generateChatResponseAsync()) {
        if (response is TextResponse && response.token.isNotEmpty) {
          yield response.token;
        }
      }
    } finally {
      await chat.close();
    }
  }
}
