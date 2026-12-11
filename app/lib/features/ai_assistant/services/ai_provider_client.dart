import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../models/ai_models.dart';

class AiModelFetchResult {
  final bool ok;
  final List<AiModelInfo> models;
  final int latencyMs;
  final String? error;

  const AiModelFetchResult({
    required this.ok,
    this.models = const [],
    this.latencyMs = 0,
    this.error,
  });
}

class AiToolCallInvocation {
  final String id;
  final String name;
  final Map<String, dynamic> arguments;

  const AiToolCallInvocation({
    required this.id,
    required this.name,
    required this.arguments,
  });
}

sealed class AiStreamEvent {
  const AiStreamEvent();
}

class AiStreamTextDelta extends AiStreamEvent {
  final String delta;
  const AiStreamTextDelta(this.delta);
}

class AiStreamToolCalls extends AiStreamEvent {
  final List<AiToolCallInvocation> calls;
  const AiStreamToolCalls(this.calls);
}

class AiStreamDone extends AiStreamEvent {
  const AiStreamDone();
}

class AiStreamError extends AiStreamEvent {
  final String message;
  const AiStreamError(this.message);
}

class AiProviderClient {
  final Dio _dio;

  AiProviderClient({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 28),
                sendTimeout: const Duration(seconds: 20),
              ),
            );

  static String? validateBaseUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return 'Base URL cannot be empty.';
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'Enter a valid URL starting with https:// (or http://localhost / LAN).';
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') {
      return 'Only https:// or http:// URLs are supported.';
    }
    return null;
  }

  static String normalizeBaseUrl(String rawUrl) {
    var url = rawUrl.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  static String redactSecret(String input, String secret) {
    if (secret.isEmpty) return input;
    return input.replaceAll(secret, '[REDACTED]');
  }

  Future<AiModelFetchResult> fetchModels({
    required AiProviderConfig provider,
    required String apiKey,
    Map<String, String> extraHeaders = const {},
  }) async {
    final urlErr = validateBaseUrl(provider.baseUrl);
    if (urlErr != null) {
      return AiModelFetchResult(ok: false, error: urlErr);
    }
    final cleanKey = apiKey.trim();
    if (provider.format != AiProviderFormat.ollama && cleanKey.isEmpty) {
      return const AiModelFetchResult(ok: false, error: 'Please enter an API key before fetching models.');
    }

    final base = normalizeBaseUrl(provider.baseUrl);
    final sw = Stopwatch()..start();

    try {
      switch (provider.format) {
        case AiProviderFormat.geminiNative:
          final modelsUrl = base.endsWith('/models') ? base : '$base/models';
          final resp = await _dio.get<dynamic>(
            modelsUrl,
            queryParameters: {'pageSize': 100},
            options: Options(
              headers: {
                'x-goog-api-key': cleanKey,
                ...provider.customHeaders,
                ...extraHeaders,
              },
            ),
          );
          sw.stop();
          final rawList = (resp.data is Map ? resp.data['models'] : null) as List? ?? const [];
          final parsed = <AiModelInfo>[];
          for (final item in rawList.whereType<Map>()) {
            final methods = (item['supportedGenerationMethods'] as List?)?.map((e) => e.toString()).toList() ?? const [];
            if (methods.isNotEmpty && !methods.contains('generateContent')) continue;
            final fullName = item['name']?.toString() ?? '';
            final id = fullName.startsWith('models/') ? fullName.substring(7) : fullName;
            if (id.isEmpty) continue;
            parsed.add(
              AiModelInfo(
                id: id,
                displayName: item['displayName']?.toString().isNotEmpty == true ? item['displayName'].toString() : id,
                contextWindow: (item['inputTokenLimit'] as num?)?.toInt(),
                supportsChat: true,
                supportsStreaming: true,
                supportsVision: !id.contains('embedding') && !id.contains('aqa'),
                supportsAudio: id.contains('2.0') || id.contains('2.5') || id.contains('live'),
                supportsTools: !id.contains('gemma'),
              ),
            );
          }
          if (parsed.isEmpty) {
            return AiModelFetchResult(
              ok: false,
              latencyMs: sw.elapsedMilliseconds,
              error: 'Connected to Gemini, but no generateContent models were returned.',
            );
          }
          return AiModelFetchResult(ok: true, models: parsed, latencyMs: sw.elapsedMilliseconds);

        case AiProviderFormat.openAiCompatible:
          var endpointBase = base;
          if (endpointBase.endsWith('/chat/completions')) {
            endpointBase = endpointBase.substring(0, endpointBase.length - '/chat/completions'.length);
          }
          final modelsUrl = endpointBase.endsWith('/models') ? endpointBase : '$endpointBase/models';
          final resp = await _dio.get<dynamic>(
            modelsUrl,
            options: Options(
              headers: {
                'Authorization': 'Bearer $cleanKey',
                ...provider.customHeaders,
                ...extraHeaders,
              },
            ),
          );
          sw.stop();
          final body = resp.data;
          final rawList = (body is Map ? (body['data'] ?? body['models']) : body) as List? ?? const [];
          final parsed = rawList.whereType<Map>().map((m) {
            final id = (m['id'] ?? m['name'] ?? '').toString();
            final low = id.toLowerCase();
            return AiModelInfo(
              id: id,
              displayName: (m['name'] ?? id).toString(),
              contextWindow: (m['context_length'] as num?)?.toInt() ?? (m['max_context_length'] as num?)?.toInt(),
              supportsChat: true,
              supportsStreaming: true,
              supportsVision: low.contains('vision') ||
                  low.contains('4o') ||
                  low.contains('4.1') ||
                  low.contains('gemini') ||
                  low.contains('claude') ||
                  low.contains('vl'),
              supportsAudio: low.contains('audio') || low.contains('realtime'),
              supportsTools: !low.contains('instruct-legacy'),
            );
          }).where((m) => m.id.isNotEmpty).toList();
          if (parsed.isEmpty) {
            return AiModelFetchResult(
              ok: false,
              latencyMs: sw.elapsedMilliseconds,
              error: 'Endpoint responded (HTTP ${resp.statusCode}), but returned 0 models. You can type a Model ID manually.',
            );
          }
          return AiModelFetchResult(ok: true, models: parsed, latencyMs: sw.elapsedMilliseconds);

        case AiProviderFormat.anthropic:
          final modelsUrl = base.endsWith('/models') ? base : '$base/models';
          final resp = await _dio.get<dynamic>(
            modelsUrl,
            options: Options(
              headers: {
                'x-api-key': cleanKey,
                'anthropic-version': '2023-06-01',
                ...provider.customHeaders,
                ...extraHeaders,
              },
            ),
          );
          sw.stop();
          final rawList = (resp.data is Map ? resp.data['data'] : null) as List? ?? const [];
          final parsed = rawList.whereType<Map>().map((m) {
            final id = m['id']?.toString() ?? '';
            return AiModelInfo(
              id: id,
              displayName: m['display_name']?.toString() ?? id,
              supportsChat: true,
              supportsStreaming: true,
              supportsVision: true,
              supportsTools: true,
            );
          }).where((m) => m.id.isNotEmpty).toList();
          return AiModelFetchResult(
            ok: parsed.isNotEmpty,
            models: parsed,
            latencyMs: sw.elapsedMilliseconds,
            error: parsed.isEmpty ? 'No Anthropic models returned.' : null,
          );

        case AiProviderFormat.ollama:
          var root = base;
          if (root.endsWith('/v1')) root = root.substring(0, root.length - 3);
          if (root.endsWith('/api')) root = root.substring(0, root.length - 4);
          final tagsUrl = '$root/api/tags';
          final resp = await _dio.get<dynamic>(
            tagsUrl,
            options: Options(
              headers: {
                if (cleanKey.isNotEmpty) 'Authorization': 'Bearer $cleanKey',
                ...provider.customHeaders,
                ...extraHeaders,
              },
            ),
          );
          sw.stop();
          final rawList = (resp.data is Map ? resp.data['models'] : null) as List? ?? const [];
          final parsed = rawList.whereType<Map>().map((m) {
            final id = (m['model'] ?? m['name'] ?? '').toString();
            final low = id.toLowerCase();
            return AiModelInfo(
              id: id,
              displayName: id,
              supportsChat: true,
              supportsStreaming: true,
              supportsVision: low.contains('llava') || low.contains('vision') || low.contains('vl'),
              supportsTools: true,
            );
          }).where((m) => m.id.isNotEmpty).toList();
          return AiModelFetchResult(
            ok: parsed.isNotEmpty,
            models: parsed,
            latencyMs: sw.elapsedMilliseconds,
            error: parsed.isEmpty ? 'Ollama responded but no pulled models were found.' : null,
          );
      }
    } on DioException catch (e) {
      sw.stop();
      final status = e.response?.statusCode;
      final serverMsg = _extractHttpErrorMessage(e.response?.data);
      final rawErr = serverMsg ?? e.message ?? 'Connection failed';
      final msg = redactSecret(
        status != null ? 'HTTP $status: $rawErr' : rawErr,
        cleanKey,
      );
      return AiModelFetchResult(ok: false, latencyMs: sw.elapsedMilliseconds, error: msg);
    } catch (e) {
      sw.stop();
      return AiModelFetchResult(
        ok: false,
        latencyMs: sw.elapsedMilliseconds,
        error: redactSecret(e.toString(), cleanKey),
      );
    }
  }

  Stream<AiStreamEvent> streamCompletion({
    required AiProviderConfig provider,
    required String apiKey,
    required String modelId,
    required List<AiChatMessage> history,
    required String systemPrompt,
    required double temperature,
    required bool enableTools,
    required bool enableGoogleSearchGrounding,
    List<Map<String, dynamic>>? toolResultsFollowUp,
    Map<String, String> extraHeaders = const {},
    CancelToken? cancelToken,
  }) async* {
    final urlErr = validateBaseUrl(provider.baseUrl);
    if (urlErr != null) {
      yield AiStreamError(urlErr);
      return;
    }
    final cleanKey = apiKey.trim();
    if (provider.format != AiProviderFormat.ollama && cleanKey.isEmpty) {
      yield AiStreamError('API key for ${provider.name} is missing. Add your key in AI Providers.');
      return;
    }
    final model = modelId.trim();
    if (model.isEmpty) {
      yield AiStreamError('No model selected for ${provider.name}. Select or fetch a model first.');
      return;
    }

    final base = normalizeBaseUrl(provider.baseUrl);
    var retryWithoutTools = false;

    for (var attempt = 0; attempt < 2; attempt++) {
      final useTools = enableTools && provider.supportsTools && !retryWithoutTools;
      var emittedSomething = false;
      String? attemptError;

      try {
        final stream = switch (provider.format) {
          AiProviderFormat.geminiNative => _streamGemini(
              base: base,
              apiKey: cleanKey,
              model: model,
              history: history,
              systemPrompt: systemPrompt,
              temperature: temperature,
              supportsVision: provider.supportsVision,
              enableTools: useTools,
              enableGoogleSearch: enableGoogleSearchGrounding && !retryWithoutTools,
              disableThinkingForSpeed: !retryWithoutTools,
              extraHeaders: {...provider.customHeaders, ...extraHeaders},
              cancelToken: cancelToken,
            ),
          AiProviderFormat.openAiCompatible => _streamOpenAi(
              base: base,
              apiKey: cleanKey,
              model: model,
              history: history,
              systemPrompt: systemPrompt,
              temperature: temperature,
              supportsVision: provider.supportsVision,
              enableTools: useTools,
              extraHeaders: {...provider.customHeaders, ...extraHeaders},
              cancelToken: cancelToken,
            ),
          AiProviderFormat.anthropic => _streamAnthropic(
              base: base,
              apiKey: cleanKey,
              model: model,
              history: history,
              systemPrompt: systemPrompt,
              temperature: temperature,
              supportsVision: provider.supportsVision,
              enableTools: useTools,
              extraHeaders: {...provider.customHeaders, ...extraHeaders},
              cancelToken: cancelToken,
            ),
          AiProviderFormat.ollama => _streamOllama(
              base: base,
              apiKey: cleanKey,
              model: model,
              history: history,
              systemPrompt: systemPrompt,
              temperature: temperature,
              supportsVision: provider.supportsVision,
              enableTools: useTools,
              extraHeaders: {...provider.customHeaders, ...extraHeaders},
              cancelToken: cancelToken,
            ),
        };

        await for (final ev in stream.timeout(
          const Duration(seconds: 26),
          onTimeout: (sink) {
            sink.add(const AiStreamError('Response timed out after 26s. Check model availability, internet speed, or API key.'));
            sink.close();
          },
        )) {
          if (ev is AiStreamError) {
            attemptError = ev.message;
          } else {
            emittedSomething = true;
            yield ev;
          }
        }
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) {
          yield const AiStreamDone();
          return;
        }
        var errText = e.message ?? 'Network error';
        if (e.response?.data is ResponseBody) {
          try {
            final bodyBytes = await (e.response!.data as ResponseBody).stream
                .fold<List<int>>(<int>[], (prev, elem) => prev..addAll(elem))
                .timeout(const Duration(seconds: 4));
            final decoded = utf8.decode(bodyBytes, allowMalformed: true);
            errText = _extractHttpErrorMessage(decoded) ?? decoded;
          } catch (_) {}
        } else {
          errText = _extractHttpErrorMessage(e.response?.data) ?? errText;
        }
        final code = e.response?.statusCode;
        final fullErr = redactSecret(code != null ? 'HTTP $code: $errText' : errText, cleanKey);

        // Retry once cleanly without tools/thinkingConfig if model/proxy rejects HTTP 400 schema features
        final isRetryable400 = attempt == 0 &&
            !emittedSomething &&
            code == 400 &&
            (useTools || provider.format == AiProviderFormat.geminiNative);
        if (isRetryable400) {
          retryWithoutTools = true;
          continue;
        }
        yield AiStreamError(fullErr);
        return;
      } catch (e) {
        yield AiStreamError(redactSecret(e.toString(), cleanKey));
        return;
      }

      if (attemptError != null) {
        final canFallback = attempt == 0 && !emittedSomething && useTools;
        if (canFallback) {
          retryWithoutTools = true;
          continue;
        }
        yield AiStreamError(attemptError);
        return;
      }
      if (!emittedSomething && attempt == 0) {
        yield const AiStreamError('Model returned an empty response. Check selected model ID or quota.');
      }
      return;
    }
  }

  /// Fast single-turn non-streaming completion used by the JARVIS screen-reading planner loop.
  Future<String> requestSingleDecision({
    required AiProviderConfig provider,
    required String apiKey,
    required String modelId,
    required String systemPrompt,
    required String userPrompt,
    CancelToken? cancelToken,
  }) async {
    final buf = StringBuffer();
    String? err;
    await for (final ev in streamCompletion(
      provider: provider,
      apiKey: apiKey,
      modelId: modelId,
      history: [
        AiChatMessage(
          id: 'jarvis_q',
          conversationId: 'jarvis',
          role: 'user',
          content: userPrompt,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      ],
      systemPrompt: systemPrompt,
      temperature: 0.15,
      enableTools: false,
      enableGoogleSearchGrounding: false,
      cancelToken: cancelToken,
    )) {
      if (ev is AiStreamTextDelta) buf.write(ev.delta);
      if (ev is AiStreamError) err = ev.message;
    }
    if (err != null && buf.isEmpty) {
      throw Exception(err);
    }
    return buf.toString();
  }

  Stream<AiStreamEvent> _streamGemini({
    required String base,
    required String apiKey,
    required String model,
    required List<AiChatMessage> history,
    required String systemPrompt,
    required double temperature,
    required bool supportsVision,
    required bool enableTools,
    required bool enableGoogleSearch,
    bool disableThinkingForSpeed = true,
    required Map<String, String> extraHeaders,
    CancelToken? cancelToken,
  }) async* {
    final cleanModel = model.startsWith('models/') ? model.substring(7) : model;
    final url = '$base/models/$cleanModel:streamGenerateContent';

    // Build cleanly alternating Gemini contents[] (merge adjacent same-role turns, drop empty failed turns)
    final contents = <Map<String, dynamic>>[];
    for (final msg in history) {
      if (msg.role == 'system') continue;
      final parts = <Map<String, dynamic>>[];
      final textBuf = StringBuffer();
      if (msg.content.trim().isNotEmpty) textBuf.write(msg.content);
      for (final att in msg.attachments) {
        if (att.isImage && supportsVision) {
          parts.add({
            'inlineData': {'mimeType': att.mimeType, 'data': att.base64Data},
          });
        } else if (att.textPreview != null && att.textPreview!.isNotEmpty) {
          textBuf.writeln('\n\n[Attached File: ${att.name}]\n${att.textPreview}');
        }
      }
      final finalTxt = textBuf.toString().trim();
      if (finalTxt.isNotEmpty) parts.insert(0, {'text': finalTxt});
      if (parts.isEmpty) continue;
      final geminiRole = msg.role == 'assistant' ? 'model' : 'user';
      if (contents.isNotEmpty && contents.last['role'] == geminiRole) {
        (contents.last['parts'] as List).addAll(parts);
      } else {
        contents.add({
          'role': geminiRole,
          'parts': parts,
        });
      }
    }

    final toolsPayload = <Map<String, dynamic>>[];
    if (enableTools) {
      toolsPayload.add({
        'functionDeclarations': assistantToolSchemas(),
      });
    }
    if (enableGoogleSearch && !enableTools) {
      toolsPayload.add({'google_search': {}});
    }

    final lowModel = cleanModel.toLowerCase();
    final genConfig = <String, dynamic>{
      'temperature': temperature,
    };
    if (disableThinkingForSpeed && lowModel.contains('gemini-2.5')) {
      genConfig['thinkingConfig'] = {
        'thinkingBudget': lowModel.contains('pro') ? 512 : 0,
      };
    }

    final body = <String, dynamic>{
      'contents': contents,
      if (systemPrompt.trim().isNotEmpty)
        'systemInstruction': {
          'parts': [
            {'text': systemPrompt.trim()},
          ],
        },
      'generationConfig': genConfig,
      if (toolsPayload.isNotEmpty) 'tools': toolsPayload,
    };

    final resp = await _dio.post<ResponseBody>(
      url,
      queryParameters: {'alt': 'sse'},
      data: jsonEncode(body),
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': apiKey,
          ...extraHeaders,
        },
      ),
    );

    final pendingToolCalls = <AiToolCallInvocation>[];
    await for (final line in _readLines(resp.data!.stream)) {
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload.isEmpty || payload == '[DONE]') continue;
      try {
        final decoded = jsonDecode(payload);
        if (decoded is! Map) continue;
        if (decoded['error'] is Map) {
          yield AiStreamError(decoded['error']['message']?.toString() ?? 'Gemini error');
          return;
        }
        final candidates = decoded['candidates'] as List? ?? const [];
        if (candidates.isEmpty) continue;
        final content = candidates.first['content'] as Map?;
        final parts = content?['parts'] as List? ?? const [];
        for (final p in parts.whereType<Map>()) {
          if (p['thought'] == true) continue;
          if (p['text'] is String && (p['text'] as String).isNotEmpty) {
            yield AiStreamTextDelta(p['text'] as String);
          }
          if (p['functionCall'] is Map) {
            final fc = p['functionCall'] as Map;
            pendingToolCalls.add(
              AiToolCallInvocation(
                id: 'gemini_fc_${pendingToolCalls.length + 1}',
                name: fc['name']?.toString() ?? '',
                arguments: fc['args'] is Map ? Map<String, dynamic>.from(fc['args'] as Map) : const {},
              ),
            );
          }
        }
      } catch (_) {}
    }

    if (pendingToolCalls.isNotEmpty) {
      yield AiStreamToolCalls(pendingToolCalls);
    }
    yield const AiStreamDone();
  }

  Stream<AiStreamEvent> _streamOpenAi({
    required String base,
    required String apiKey,
    required String model,
    required List<AiChatMessage> history,
    required String systemPrompt,
    required double temperature,
    required bool supportsVision,
    required bool enableTools,
    required Map<String, String> extraHeaders,
    CancelToken? cancelToken,
  }) async* {
    var endpoint = base;
    if (!endpoint.endsWith('/chat/completions')) {
      endpoint = '$endpoint/chat/completions';
    }

    final messages = <Map<String, dynamic>>[];
    if (systemPrompt.trim().isNotEmpty) {
      messages.add({'role': 'system', 'content': systemPrompt.trim()});
    }
    for (final msg in history) {
      if (msg.role == 'system' || (msg.role == 'assistant' && msg.content.trim().isEmpty && msg.attachments.isEmpty)) continue;
      final images = supportsVision ? msg.attachments.where((a) => a.isImage).toList() : <AiAttachment>[];
      final docs = msg.attachments.where((a) => !a.isImage && (a.textPreview?.isNotEmpty ?? false)).toList();
      final combinedText = StringBuffer(msg.content);
      for (final d in docs) {
        combinedText.writeln('\n\n[Attached File: ${d.name}]\n${d.textPreview}');
      }
      if (images.isNotEmpty) {
        final contentArr = <Map<String, dynamic>>[
          if (combinedText.toString().trim().isNotEmpty)
            {'type': 'text', 'text': combinedText.toString().trim()},
          for (final img in images)
            {
              'type': 'image_url',
              'image_url': {'url': 'data:${img.mimeType};base64,${img.base64Data}'},
            },
        ];
        messages.add({'role': msg.role, 'content': contentArr});
      } else {
        messages.add({'role': msg.role, 'content': combinedText.toString()});
      }
    }

    final body = <String, dynamic>{
      'model': model,
      'stream': true,
      'temperature': temperature,
      'messages': messages,
      if (enableTools)
        'tools': assistantToolSchemas()
            .map((schema) => {'type': 'function', 'function': schema})
            .toList(),
    };

    final resp = await _dio.post<ResponseBody>(
      endpoint,
      data: jsonEncode(body),
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
          ...extraHeaders,
        },
      ),
    );

    final toolBuffers = <int, _OpenAiToolAccumulator>{};
    final rawNonSseBuffer = StringBuffer();
    var sawSseData = false;

    await for (final line in _readLines(resp.data!.stream)) {
      if (line.startsWith('data:')) {
        sawSseData = true;
        final payload = line.substring(5).trim();
        if (payload == '[DONE]' || payload.isEmpty) continue;
        try {
          final decoded = jsonDecode(payload);
          if (decoded is! Map) continue;
          if (decoded['error'] is Map) {
            yield AiStreamError(decoded['error']['message']?.toString() ?? 'Provider stream error');
            return;
          }
          final choices = decoded['choices'] as List? ?? const [];
          if (choices.isEmpty) continue;
          final delta = choices.first['delta'] as Map?;
          if (delta == null) continue;
          final contentPiece = delta['content']?.toString();
          if (contentPiece != null && contentPiece.isNotEmpty) {
            yield AiStreamTextDelta(contentPiece);
          }
          final tcList = delta['tool_calls'] as List?;
          if (tcList != null) {
            for (final item in tcList.whereType<Map>()) {
              final idx = (item['index'] as num?)?.toInt() ?? 0;
              final acc = toolBuffers.putIfAbsent(idx, () => _OpenAiToolAccumulator());
              if (item['id'] != null) acc.id = item['id'].toString();
              final fn = item['function'] as Map?;
              if (fn != null) {
                if (fn['name'] != null) acc.name = fn['name'].toString();
                if (fn['arguments'] != null) acc.argsBuffer.write(fn['arguments'].toString());
              }
            }
          }
        } catch (_) {}
      } else if (!sawSseData && line.trim().isNotEmpty) {
        rawNonSseBuffer.write(line);
      }
    }

    // Fallback when custom proxy ignores stream=true and returns a standard JSON object
    if (!sawSseData && rawNonSseBuffer.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawNonSseBuffer.toString());
        if (decoded is Map) {
          final choices = decoded['choices'] as List? ?? const [];
          if (choices.isNotEmpty) {
            final msg = choices.first['message'] as Map?;
            final content = msg?['content']?.toString() ?? '';
            if (content.isNotEmpty) yield AiStreamTextDelta(content);
          }
        }
      } catch (_) {}
    }

    if (toolBuffers.isNotEmpty) {
      final calls = toolBuffers.values
          .where((b) => b.name.isNotEmpty)
          .map((b) => AiToolCallInvocation(
                id: b.id.isNotEmpty ? b.id : 'tool_${b.name}',
                name: b.name,
                arguments: _tryJsonMap(b.argsBuffer.toString()),
              ))
          .toList();
      if (calls.isNotEmpty) yield AiStreamToolCalls(calls);
    }

    yield const AiStreamDone();
  }

  Stream<AiStreamEvent> _streamAnthropic({
    required String base,
    required String apiKey,
    required String model,
    required List<AiChatMessage> history,
    required String systemPrompt,
    required double temperature,
    required bool supportsVision,
    required bool enableTools,
    required Map<String, String> extraHeaders,
    CancelToken? cancelToken,
  }) async* {
    final endpoint = base.endsWith('/messages') ? base : '$base/messages';
    final messages = <Map<String, dynamic>>[];
    for (final msg in history) {
      if (msg.role == 'system' || (msg.role == 'assistant' && msg.content.trim().isEmpty && msg.attachments.isEmpty)) continue;
      final contentBlocks = <Map<String, dynamic>>[];
      if (supportsVision) {
        for (final img in msg.attachments.where((a) => a.isImage)) {
          contentBlocks.add({
            'type': 'image',
            'source': {'type': 'base64', 'media_type': img.mimeType, 'data': img.base64Data},
          });
        }
      }
      final buf = StringBuffer(msg.content);
      for (final doc in msg.attachments.where((a) => !a.isImage && (a.textPreview?.isNotEmpty ?? false))) {
        buf.writeln('\n\n[Attached File: ${doc.name}]\n${doc.textPreview}');
      }
      if (buf.toString().trim().isNotEmpty) {
        contentBlocks.add({'type': 'text', 'text': buf.toString().trim()});
      }
      if (contentBlocks.isEmpty) continue;
      messages.add({
        'role': msg.role == 'assistant' ? 'assistant' : 'user',
        'content': contentBlocks,
      });
    }

    final body = <String, dynamic>{
      'model': model,
      'max_tokens': 2048,
      'stream': true,
      'temperature': temperature,
      if (systemPrompt.trim().isNotEmpty) 'system': systemPrompt.trim(),
      'messages': messages,
      if (enableTools)
        'tools': assistantToolSchemas()
            .map((s) => {
                  'name': s['name'],
                  'description': s['description'],
                  'input_schema': s['parameters'],
                })
            .toList(),
    };

    final resp = await _dio.post<ResponseBody>(
      endpoint,
      data: jsonEncode(body),
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': apiKey,
          'anthropic-version': '2023-06-01',
          ...extraHeaders,
        },
      ),
    );

    final toolCalls = <AiToolCallInvocation>[];
    String activeToolId = '';
    String activeToolName = '';
    final activeToolArgs = StringBuffer();

    await for (final line in _readLines(resp.data!.stream)) {
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload.isEmpty) continue;
      try {
        final decoded = jsonDecode(payload);
        if (decoded is! Map) continue;
        final type = decoded['type']?.toString();
        if (type == 'content_block_start') {
          final cb = decoded['content_block'] as Map?;
          if (cb?['type'] == 'tool_use') {
            activeToolId = cb?['id']?.toString() ?? 'tool';
            activeToolName = cb?['name']?.toString() ?? '';
            activeToolArgs.clear();
          }
        } else if (type == 'content_block_delta') {
          final delta = decoded['delta'] as Map?;
          if (delta?['type'] == 'text_delta') {
            final t = delta?['text']?.toString() ?? '';
            if (t.isNotEmpty) yield AiStreamTextDelta(t);
          } else if (delta?['type'] == 'input_json_delta') {
            activeToolArgs.write(delta?['partial_json']?.toString() ?? '');
          }
        } else if (type == 'content_block_stop' && activeToolName.isNotEmpty) {
          toolCalls.add(
            AiToolCallInvocation(
              id: activeToolId,
              name: activeToolName,
              arguments: _tryJsonMap(activeToolArgs.toString()),
            ),
          );
          activeToolName = '';
          activeToolArgs.clear();
        }
      } catch (_) {}
    }

    if (toolCalls.isNotEmpty) yield AiStreamToolCalls(toolCalls);
    yield const AiStreamDone();
  }

  Stream<AiStreamEvent> _streamOllama({
    required String base,
    required String apiKey,
    required String model,
    required List<AiChatMessage> history,
    required String systemPrompt,
    required double temperature,
    required bool supportsVision,
    required bool enableTools,
    required Map<String, String> extraHeaders,
    CancelToken? cancelToken,
  }) async* {
    var root = base;
    if (root.endsWith('/v1')) root = root.substring(0, root.length - 3);
    if (root.endsWith('/api')) root = root.substring(0, root.length - 4);
    final endpoint = '$root/api/chat';

    final messages = <Map<String, dynamic>>[];
    if (systemPrompt.trim().isNotEmpty) {
      messages.add({'role': 'system', 'content': systemPrompt.trim()});
    }
    for (final msg in history) {
      if (msg.role == 'system' || (msg.role == 'assistant' && msg.content.trim().isEmpty && msg.attachments.isEmpty)) continue;
      final buf = StringBuffer(msg.content);
      for (final d in msg.attachments.where((a) => !a.isImage && (a.textPreview?.isNotEmpty ?? false))) {
        buf.writeln('\n\n[Attached File: ${d.name}]\n${d.textPreview}');
      }
      final images = supportsVision
          ? msg.attachments.where((a) => a.isImage).map((a) => a.base64Data!).toList()
          : const <String>[];
      messages.add({
        'role': msg.role,
        'content': buf.toString(),
        if (images.isNotEmpty) 'images': images,
      });
    }

    final resp = await _dio.post<ResponseBody>(
      endpoint,
      data: jsonEncode({
        'model': model,
        'stream': true,
        'options': {'temperature': temperature},
        'messages': messages,
      }),
      cancelToken: cancelToken,
      options: Options(
        responseType: ResponseType.stream,
        headers: {
          'Content-Type': 'application/json',
          if (apiKey.isNotEmpty) 'Authorization': 'Bearer $apiKey',
          ...extraHeaders,
        },
      ),
    );

    await for (final line in _readLines(resp.data!.stream)) {
      if (line.trim().isEmpty) continue;
      try {
        final decoded = jsonDecode(line);
        if (decoded is! Map) continue;
        final chunk = decoded['message']?['content']?.toString() ?? '';
        if (chunk.isNotEmpty) yield AiStreamTextDelta(chunk);
      } catch (_) {}
    }
    yield const AiStreamDone();
  }

  Stream<String> _readLines(Stream<Uint8List> stream) {
    return stream
        .cast<List<int>>()
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter());
  }

  static Map<String, dynamic> _tryJsonMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return const {};
  }

  static String? _extractHttpErrorMessage(dynamic data) {
    if (data == null) return null;
    try {
      final map = data is String ? jsonDecode(data) : data;
      if (map is Map) {
        if (map['error'] is Map && map['error']['message'] != null) {
          return map['error']['message'].toString();
        }
        if (map['message'] != null) return map['message'].toString();
        if (map['error'] is String) return map['error'].toString();
      }
    } catch (_) {
      if (data is String && data.trim().isNotEmpty) {
        return data.trim().substring(0, data.trim().length.clamp(0, 220));
      }
    }
    return null;
  }

  static List<Map<String, dynamic>> assistantToolSchemas() => const [
        {
          'name': 'run_jarvis_task',
          'description':
              'Autonomous multi-step Android UI agent (JARVIS): opens any app, reads visible screen buttons & coordinates via Accessibility, taps/types/scrolls step by step until complete (e.g. Open YouTube, search song & tap to play; Open Clock app & set alarm; Navigate any app UI).',
          'parameters': {
            'type': 'object',
            'properties': {
              'goal': {
                'type': 'string',
                'description': 'Full end-to-end user goal, e.g. "Search Sidhu Moose Wala song on YouTube and play the top video".',
              },
              'start_app': {
                'type': 'string',
                'description': 'Starting app name like YouTube, Clock, Instagram, WhatsApp, Settings.',
              },
            },
            'required': ['goal'],
          },
        },
        {
          'name': 'launch_app',
          'description': 'Launch an installed Android app by name or package ID (e.g., YouTube, Instagram, Chrome, WhatsApp).',
          'parameters': {
            'type': 'object',
            'properties': {
              'app_name': {'type': 'string', 'description': 'Human name or package name of the Android app to open.'},
            },
            'required': ['app_name'],
          },
        },
        {
          'name': 'scroll_screen',
          'description': 'Scroll the currently visible Android screen up or down using Accessibility gestures.',
          'parameters': {
            'type': 'object',
            'properties': {
              'direction': {
                'type': 'string',
                'enum': ['down', 'up', 'left', 'right'],
                'description': 'Scroll direction.',
              },
            },
            'required': ['direction'],
          },
        },
        {
          'name': 'tap_element',
          'description': 'Tap an accessible UI button or text element on the current screen.',
          'parameters': {
            'type': 'object',
            'properties': {
              'target_text': {'type': 'string', 'description': 'Visible label or content description of element to tap.'},
            },
            'required': ['target_text'],
          },
        },
        {
          'name': 'search_in_app',
          'description': 'Multi-step automation: launch an installed Android app, focus its search bar, and search for a query.',
          'parameters': {
            'type': 'object',
            'properties': {
              'app_name': {'type': 'string', 'description': 'App to open (e.g. YouTube, Play Store, KadakStore).'},
              'query': {'type': 'string', 'description': 'Text to type into search.'},
            },
            'required': ['app_name', 'query'],
          },
        },
        {
          'name': 'navigate_device',
          'description': 'Perform global Android navigation like back, home, recents, notifications, or quick settings.',
          'parameters': {
            'type': 'object',
            'properties': {
              'action': {
                'type': 'string',
                'enum': ['back', 'home', 'recents', 'notifications', 'quick_settings'],
              },
            },
            'required': ['action'],
          },
        },
        {
          'name': 'open_settings',
          'description': 'Open Android Settings or a specific settings panel.',
          'parameters': {
            'type': 'object',
            'properties': {
              'section': {
                'type': 'string',
                'enum': ['main', 'wifi', 'bluetooth', 'display', 'sound', 'storage', 'accessibility', 'battery', 'apps'],
              },
            },
            'required': ['section'],
          },
        },
        {
          'name': 'set_timer',
          'description': 'Create a countdown timer in the Android Clock app.',
          'parameters': {
            'type': 'object',
            'properties': {
              'seconds': {'type': 'integer', 'description': 'Duration in seconds.'},
              'label': {'type': 'string', 'description': 'Label for the timer.'},
            },
            'required': ['seconds'],
          },
        },
        {
          'name': 'create_reminder',
          'description': 'Open Android reminder / calendar event creation for a task.',
          'parameters': {
            'type': 'object',
            'properties': {
              'title': {'type': 'string'},
              'minutes_from_now': {'type': 'integer'},
            },
            'required': ['title'],
          },
        },
        {
          'name': 'read_screen',
          'description': 'Read visible text from the active screen only when the user explicitly requests reading the screen.',
          'parameters': {
            'type': 'object',
            'properties': {
              'max_lines': {'type': 'integer'},
            },
          },
        },
        {
          'name': 'search_kadakstore_catalog',
          'description': 'Search KadakStore OSS open-source Android app catalog by keywords or category.',
          'parameters': {
            'type': 'object',
            'properties': {
              'query': {'type': 'string'},
            },
            'required': ['query'],
          },
        },
        {
          'name': 'web_search',
          'description': 'Search the public web for fresh facts, definitions, or open-source software info.',
          'parameters': {
            'type': 'object',
            'properties': {
              'query': {'type': 'string'},
            },
            'required': ['query'],
          },
        },
      ];
}

class _OpenAiToolAccumulator {
  String id = '';
  String name = '';
  final StringBuffer argsBuffer = StringBuffer();
}
