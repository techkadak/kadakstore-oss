import 'dart:convert';

enum AiProviderFormat {
  geminiNative('Gemini Native', 'Google Gemini v1beta REST & SSE'),
  openAiCompatible('OpenAI Compatible', 'OpenAI / Groq / OpenRouter / DeepSeek / Proxy'),
  anthropic('Anthropic Messages', 'Claude /v1/messages & x-api-key'),
  ollama('Ollama Local / LAN', 'Ollama /api/tags & /api/chat');

  final String label;
  final String subtitle;
  const AiProviderFormat(this.label, this.subtitle);
}

enum AiCharacterDesign {
  astraBot('Astra Helmet', 'Sleek 3D astronaut visor bot'),
  echoMecha('Echo Mecha', 'Glowing cyber antennas & torso bot'),
  lumiOrb('Lumi Orb', 'Iridescent reactive plasma sphere'),
  mochiCloud('Mochi Cloud', 'Soft tactile 3D wellness companion');

  final String label;
  final String subtitle;
  const AiCharacterDesign(this.label, this.subtitle);
}

enum AiCharacterAnimStyle {
  fluid3d('Fluid 3D'),
  energeticBounce('Energetic'),
  calmZen('Calm Zen');

  final String label;
  const AiCharacterAnimStyle(this.label);
}

enum AiCharacterAppearance {
  auto('Match Theme'),
  light('Light Pearl'),
  dark('Dark Obsidian');

  final String label;
  const AiCharacterAppearance(this.label);
}

enum AiEmotion {
  happy('Happy'),
  excited('Excited'),
  curious('Curious'),
  thinking('Thinking'),
  confused('Confused'),
  surprised('Surprised'),
  serious('Serious'),
  focused('Focused'),
  sad('Sad'),
  calm('Calm'),
  explaining('Explaining'),
  celebrating('Celebrating'),
  listening('Listening'),
  speaking('Speaking');

  final String label;
  const AiEmotion(this.label);
}

enum VoiceInteractionState {
  idle('Ready to talk'),
  listening('Listening...'),
  speechRecognition('Hearing your voice...'),
  thinking('Thinking...'),
  generating('Generating answer...'),
  speaking('Speaking'),
  interrupted('Interrupted'),
  error('Voice issue'),
  completed('Completed');

  final String label;
  const VoiceInteractionState(this.label);
}

enum AiThemePreset {
  liquidGlass('Liquid Glass', 'Frosted multi-pastel refraction cards'),
  auroraGradient('Aurora Gradient', 'Warm peach, sky cyan & glowing mist'),
  pastelAi('Pastel AI', 'Soft lavender pearl & studio floating bubbles'),
  deepSpace('Deep Space', 'Midnight cobalt & starlight depth'),
  darkNeon('Dark Neon', 'Obsidian matte with electric cyan glow'),
  purpleGalaxy('Purple Galaxy', 'Deep cosmic violet & toroidal neon waves'),
  minimalWhite('Minimal White', 'Crisp editorial monochrome studio'),
  cyberAi('Cyber AI', 'Futuristic JARVIS grid with magenta-cyan edge');

  final String label;
  final String subtitle;
  const AiThemePreset(this.label, this.subtitle);
}

enum AiAssistantSection {
  chat('Chat Assistant'),
  voice('Live Voice');

  final String label;
  const AiAssistantSection(this.label);
}

class AiModelInfo {
  final String id;
  final String displayName;
  final int? contextWindow;
  final bool supportsChat;
  final bool supportsStreaming;
  final bool supportsVision;
  final bool supportsAudio;
  final bool supportsTools;

  const AiModelInfo({
    required this.id,
    String? displayName,
    this.contextWindow,
    this.supportsChat = true,
    this.supportsStreaming = true,
    this.supportsVision = false,
    this.supportsAudio = false,
    this.supportsTools = true,
  }) : displayName = displayName ?? id;

  factory AiModelInfo.fromJson(Map<String, dynamic> json) => AiModelInfo(
        id: json['id']?.toString() ?? '',
        displayName: json['displayName']?.toString(),
        contextWindow: (json['contextWindow'] as num?)?.toInt(),
        supportsChat: json['supportsChat'] != false,
        supportsStreaming: json['supportsStreaming'] != false,
        supportsVision: json['supportsVision'] == true,
        supportsAudio: json['supportsAudio'] == true,
        supportsTools: json['supportsTools'] != false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'contextWindow': contextWindow,
        'supportsChat': supportsChat,
        'supportsStreaming': supportsStreaming,
        'supportsVision': supportsVision,
        'supportsAudio': supportsAudio,
        'supportsTools': supportsTools,
      };
}

class AiProviderConfig {
  final String id;
  final String name;
  final String baseUrl;
  final AiProviderFormat format;
  final Map<String, String> customHeaders;
  final List<AiModelInfo> models;
  final String selectedChatModel;
  final String selectedVoiceModel;
  final bool supportsChat;
  final bool supportsStreaming;
  final bool supportsVision;
  final bool supportsAudio;
  final bool supportsTools;
  final int? lastLatencyMs;
  final int? lastTestedAt;
  final bool isBuiltIn;

  const AiProviderConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.format,
    this.customHeaders = const {},
    this.models = const [],
    this.selectedChatModel = '',
    this.selectedVoiceModel = '',
    this.supportsChat = true,
    this.supportsStreaming = true,
    this.supportsVision = true,
    this.supportsAudio = false,
    this.supportsTools = true,
    this.lastLatencyMs,
    this.lastTestedAt,
    this.isBuiltIn = false,
  });

  AiModelInfo? get activeChatModelInfo =>
      models.where((m) => m.id == selectedChatModel).firstOrNull;

  AiModelInfo? get activeVoiceModelInfo {
    final target = selectedVoiceModel.isNotEmpty ? selectedVoiceModel : selectedChatModel;
    return models.where((m) => m.id == target).firstOrNull;
  }

  AiProviderConfig copyWith({
    String? name,
    String? baseUrl,
    AiProviderFormat? format,
    Map<String, String>? customHeaders,
    List<AiModelInfo>? models,
    String? selectedChatModel,
    String? selectedVoiceModel,
    bool? supportsChat,
    bool? supportsStreaming,
    bool? supportsVision,
    bool? supportsAudio,
    bool? supportsTools,
    int? Function()? lastLatencyMs,
    int? Function()? lastTestedAt,
  }) {
    return AiProviderConfig(
      id: id,
      name: name ?? this.name,
      baseUrl: baseUrl ?? this.baseUrl,
      format: format ?? this.format,
      customHeaders: customHeaders ?? this.customHeaders,
      models: models ?? this.models,
      selectedChatModel: selectedChatModel ?? this.selectedChatModel,
      selectedVoiceModel: selectedVoiceModel ?? this.selectedVoiceModel,
      supportsChat: supportsChat ?? this.supportsChat,
      supportsStreaming: supportsStreaming ?? this.supportsStreaming,
      supportsVision: supportsVision ?? this.supportsVision,
      supportsAudio: supportsAudio ?? this.supportsAudio,
      supportsTools: supportsTools ?? this.supportsTools,
      lastLatencyMs: lastLatencyMs != null ? lastLatencyMs() : this.lastLatencyMs,
      lastTestedAt: lastTestedAt != null ? lastTestedAt() : this.lastTestedAt,
      isBuiltIn: isBuiltIn,
    );
  }

  factory AiProviderConfig.fromJson(Map<String, dynamic> json) {
    final fmtName = json['format']?.toString() ?? 'openAiCompatible';
    final fmt = AiProviderFormat.values.firstWhere(
      (f) => f.name == fmtName,
      orElse: () => AiProviderFormat.openAiCompatible,
    );
    final rawHeaders = (json['customHeaders'] as Map?) ?? const {};
    final headers = <String, String>{
      for (final e in rawHeaders.entries) e.key.toString(): e.value?.toString() ?? '',
    };
    final rawModels = (json['models'] as List?) ?? const [];
    final models = rawModels
        .whereType<Map>()
        .map((m) => AiModelInfo.fromJson(Map<String, dynamic>.from(m)))
        .toList();
    return AiProviderConfig(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Custom AI',
      baseUrl: json['baseUrl']?.toString() ?? '',
      format: fmt,
      customHeaders: headers,
      models: models,
      selectedChatModel: json['selectedChatModel']?.toString() ?? '',
      selectedVoiceModel: json['selectedVoiceModel']?.toString() ?? '',
      supportsChat: json['supportsChat'] != false,
      supportsStreaming: json['supportsStreaming'] != false,
      supportsVision: json['supportsVision'] == true,
      supportsAudio: json['supportsAudio'] == true,
      supportsTools: json['supportsTools'] != false,
      lastLatencyMs: (json['lastLatencyMs'] as num?)?.toInt(),
      lastTestedAt: (json['lastTestedAt'] as num?)?.toInt(),
      isBuiltIn: json['isBuiltIn'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'baseUrl': baseUrl,
        'format': format.name,
        'customHeaders': customHeaders,
        'models': models.map((m) => m.toJson()).toList(),
        'selectedChatModel': selectedChatModel,
        'selectedVoiceModel': selectedVoiceModel,
        'supportsChat': supportsChat,
        'supportsStreaming': supportsStreaming,
        'supportsVision': supportsVision,
        'supportsAudio': supportsAudio,
        'supportsTools': supportsTools,
        'lastLatencyMs': lastLatencyMs,
        'lastTestedAt': lastTestedAt,
        'isBuiltIn': isBuiltIn,
      };

  static List<AiProviderConfig> builtInDefaults() => [
        const AiProviderConfig(
          id: 'builtin_gemini',
          name: 'Google Gemini',
          baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
          format: AiProviderFormat.geminiNative,
          selectedChatModel: 'gemini-2.5-flash',
          selectedVoiceModel: 'gemini-2.5-flash',
          supportsChat: true,
          supportsStreaming: true,
          supportsVision: true,
          supportsAudio: true,
          supportsTools: true,
          isBuiltIn: true,
          models: [
            AiModelInfo(
              id: 'gemini-2.5-flash',
              displayName: 'Gemini 2.5 Flash',
              supportsVision: true,
              supportsAudio: true,
              supportsTools: true,
            ),
            AiModelInfo(
              id: 'gemini-2.5-pro',
              displayName: 'Gemini 2.5 Pro',
              supportsVision: true,
              supportsAudio: true,
              supportsTools: true,
            ),
            AiModelInfo(
              id: 'gemini-2.0-flash',
              displayName: 'Gemini 2.0 Flash',
              supportsVision: true,
              supportsAudio: true,
              supportsTools: true,
            ),
          ],
        ),
        const AiProviderConfig(
          id: 'builtin_openai',
          name: 'OpenAI',
          baseUrl: 'https://api.openai.com/v1',
          format: AiProviderFormat.openAiCompatible,
          selectedChatModel: 'gpt-4o-mini',
          selectedVoiceModel: 'gpt-4o-mini',
          supportsChat: true,
          supportsStreaming: true,
          supportsVision: true,
          supportsAudio: false,
          supportsTools: true,
          isBuiltIn: true,
          models: [
            AiModelInfo(id: 'gpt-4o-mini', displayName: 'GPT-4o mini', supportsVision: true, supportsTools: true),
            AiModelInfo(id: 'gpt-4.1-mini', displayName: 'GPT-4.1 mini', supportsVision: true, supportsTools: true),
            AiModelInfo(id: 'gpt-4o', displayName: 'GPT-4o', supportsVision: true, supportsTools: true),
          ],
        ),
      ];
}

class AiProviderQuickTemplate {
  final String name;
  final String baseUrl;
  final AiProviderFormat format;
  final String hintModel;
  final bool requiresKey;

  const AiProviderQuickTemplate({
    required this.name,
    required this.baseUrl,
    required this.format,
    required this.hintModel,
    this.requiresKey = true,
  });

  static const templates = <AiProviderQuickTemplate>[
    AiProviderQuickTemplate(
      name: 'Google Gemini',
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta',
      format: AiProviderFormat.geminiNative,
      hintModel: 'gemini-2.5-flash',
    ),
    AiProviderQuickTemplate(
      name: 'OpenAI',
      baseUrl: 'https://api.openai.com/v1',
      format: AiProviderFormat.openAiCompatible,
      hintModel: 'gpt-4o-mini',
    ),
    AiProviderQuickTemplate(
      name: 'OpenRouter',
      baseUrl: 'https://openrouter.ai/api/v1',
      format: AiProviderFormat.openAiCompatible,
      hintModel: 'google/gemini-2.5-flash',
    ),
    AiProviderQuickTemplate(
      name: 'Groq Cloud',
      baseUrl: 'https://api.groq.com/openai/v1',
      format: AiProviderFormat.openAiCompatible,
      hintModel: 'llama-3.3-70b-versatile',
    ),
    AiProviderQuickTemplate(
      name: 'DeepSeek',
      baseUrl: 'https://api.deepseek.com/v1',
      format: AiProviderFormat.openAiCompatible,
      hintModel: 'deepseek-chat',
    ),
    AiProviderQuickTemplate(
      name: 'Anthropic Claude',
      baseUrl: 'https://api.anthropic.com/v1',
      format: AiProviderFormat.anthropic,
      hintModel: 'claude-sonnet-4-20250514',
    ),
    AiProviderQuickTemplate(
      name: 'Local Ollama',
      baseUrl: 'http://127.0.0.1:11434',
      format: AiProviderFormat.ollama,
      hintModel: 'llama3.2',
      requiresKey: false,
    ),
    AiProviderQuickTemplate(
      name: 'Custom Endpoint',
      baseUrl: 'https://',
      format: AiProviderFormat.openAiCompatible,
      hintModel: '',
    ),
  ];
}

class AiAttachment {
  final String id;
  final String kind; // image | document
  final String name;
  final String mimeType;
  final int sizeBytes;
  final String? base64Data;
  final String? textPreview;

  const AiAttachment({
    required this.id,
    required this.kind,
    required this.name,
    required this.mimeType,
    this.sizeBytes = 0,
    this.base64Data,
    this.textPreview,
  });

  bool get isImage => kind == 'image' && (base64Data?.isNotEmpty ?? false);

  factory AiAttachment.fromJson(Map<String, dynamic> json) => AiAttachment(
        id: json['id']?.toString() ?? '',
        kind: json['kind']?.toString() ?? 'document',
        name: json['name']?.toString() ?? 'file',
        mimeType: json['mimeType']?.toString() ?? 'application/octet-stream',
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        base64Data: json['base64Data']?.toString(),
        textPreview: json['textPreview']?.toString(),
      );

  Map<String, dynamic> toJson({bool includeHeavyPayload = true}) => {
        'id': id,
        'kind': kind,
        'name': name,
        'mimeType': mimeType,
        'sizeBytes': sizeBytes,
        if (includeHeavyPayload) 'base64Data': base64Data,
        if (includeHeavyPayload) 'textPreview': textPreview,
      };
}

enum AiToolStepStatus {
  planned,
  awaitingConfirmation,
  running,
  completed,
  failed,
  cancelled,
}

class AiToolExecutionStep {
  final String id;
  final String toolName;
  final String description;
  final Map<String, dynamic> args;
  final AiToolStepStatus status;
  final String? resultMessage;
  final bool needsPermission;

  const AiToolExecutionStep({
    required this.id,
    required this.toolName,
    required this.description,
    this.args = const {},
    this.status = AiToolStepStatus.planned,
    this.resultMessage,
    this.needsPermission = false,
  });

  AiToolExecutionStep copyWith({
    AiToolStepStatus? status,
    String? resultMessage,
    bool? needsPermission,
  }) =>
      AiToolExecutionStep(
        id: id,
        toolName: toolName,
        description: description,
        args: args,
        status: status ?? this.status,
        resultMessage: resultMessage ?? this.resultMessage,
        needsPermission: needsPermission ?? this.needsPermission,
      );

  factory AiToolExecutionStep.fromJson(Map<String, dynamic> json) => AiToolExecutionStep(
        id: json['id']?.toString() ?? '',
        toolName: json['toolName']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        args: json['args'] is Map ? Map<String, dynamic>.from(json['args'] as Map) : const {},
        status: AiToolStepStatus.values.firstWhere(
          (s) => s.name == json['status']?.toString(),
          orElse: () => AiToolStepStatus.completed,
        ),
        resultMessage: json['resultMessage']?.toString(),
        needsPermission: json['needsPermission'] == true,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'toolName': toolName,
        'description': description,
        'args': args,
        'status': status.name,
        'resultMessage': resultMessage,
        'needsPermission': needsPermission,
      };
}

class AiChatMessage {
  final String id;
  final String conversationId;
  final String role; // user | assistant | system
  final String content;
  final List<AiAttachment> attachments;
  final List<AiToolExecutionStep> toolSteps;
  final AiEmotion emotion;
  final String? errorMessage;
  final bool isStreaming;
  final String? providerLabel;
  final String? modelId;
  final int createdAt;

  const AiChatMessage({
    required this.id,
    required this.conversationId,
    required this.role,
    required this.content,
    this.attachments = const [],
    this.toolSteps = const [],
    this.emotion = AiEmotion.calm,
    this.errorMessage,
    this.isStreaming = false,
    this.providerLabel,
    this.modelId,
    required this.createdAt,
  });

  AiChatMessage copyWith({
    String? content,
    List<AiAttachment>? attachments,
    List<AiToolExecutionStep>? toolSteps,
    AiEmotion? emotion,
    String? Function()? errorMessage,
    bool? isStreaming,
    String? providerLabel,
    String? modelId,
  }) {
    return AiChatMessage(
      id: id,
      conversationId: conversationId,
      role: role,
      content: content ?? this.content,
      attachments: attachments ?? this.attachments,
      toolSteps: toolSteps ?? this.toolSteps,
      emotion: emotion ?? this.emotion,
      errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
      isStreaming: isStreaming ?? this.isStreaming,
      providerLabel: providerLabel ?? this.providerLabel,
      modelId: modelId ?? this.modelId,
      createdAt: createdAt,
    );
  }

  factory AiChatMessage.fromDbRow(Map<String, dynamic> row) {
    final attRaw = (jsonDecode(row['attachments_json']?.toString() ?? '[]') as List?) ?? const [];
    final toolRaw = (jsonDecode(row['tool_steps_json']?.toString() ?? '[]') as List?) ?? const [];
    final emotionName = row['emotion']?.toString() ?? 'calm';
    return AiChatMessage(
      id: row['id'].toString(),
      conversationId: row['conversation_id'].toString(),
      role: row['role'].toString(),
      content: row['content'].toString(),
      attachments: attRaw.whereType<Map>().map((m) => AiAttachment.fromJson(Map<String, dynamic>.from(m))).toList(),
      toolSteps: toolRaw.whereType<Map>().map((m) => AiToolExecutionStep.fromJson(Map<String, dynamic>.from(m))).toList(),
      emotion: AiEmotion.values.firstWhere((e) => e.name == emotionName, orElse: () => AiEmotion.calm),
      errorMessage: row['error_message']?.toString(),
      providerLabel: row['provider_label']?.toString(),
      modelId: row['model_id']?.toString(),
      createdAt: (row['created_at'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'conversation_id': conversationId,
        'role': role,
        'content': content,
        'attachments_json': jsonEncode(attachments.map((a) => a.toJson(includeHeavyPayload: true)).toList()),
        'tool_steps_json': jsonEncode(toolSteps.map((t) => t.toJson()).toList()),
        'emotion': emotion.name,
        'error_message': errorMessage,
        'provider_label': providerLabel,
        'model_id': modelId,
        'created_at': createdAt,
      };
}

class AiConversation {
  final String id;
  final String title;
  final bool pinned;
  final String? providerId;
  final String? modelId;
  final String lastPreview;
  final int createdAt;
  final int updatedAt;

  const AiConversation({
    required this.id,
    required this.title,
    this.pinned = false,
    this.providerId,
    this.modelId,
    this.lastPreview = '',
    required this.createdAt,
    required this.updatedAt,
  });

  AiConversation copyWith({
    String? title,
    bool? pinned,
    String? providerId,
    String? modelId,
    String? lastPreview,
    int? updatedAt,
  }) =>
      AiConversation(
        id: id,
        title: title ?? this.title,
        pinned: pinned ?? this.pinned,
        providerId: providerId ?? this.providerId,
        modelId: modelId ?? this.modelId,
        lastPreview: lastPreview ?? this.lastPreview,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory AiConversation.fromDbRow(Map<String, dynamic> row) => AiConversation(
        id: row['id'].toString(),
        title: row['title'].toString(),
        pinned: (row['pinned'] as num?)?.toInt() == 1,
        providerId: row['provider_id']?.toString(),
        modelId: row['model_id']?.toString(),
        lastPreview: row['last_preview']?.toString() ?? '',
        createdAt: (row['created_at'] as num?)?.toInt() ?? 0,
        updatedAt: (row['updated_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'title': title,
        'pinned': pinned ? 1 : 0,
        'provider_id': providerId,
        'model_id': modelId,
        'last_preview': lastPreview,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };
}

class AiMemoryItem {
  final String id;
  final String category; // preference | language | command | instruction
  final String content;
  final String source;
  final bool enabled;
  final int createdAt;

  const AiMemoryItem({
    required this.id,
    required this.category,
    required this.content,
    this.source = 'user',
    this.enabled = true,
    required this.createdAt,
  });

  AiMemoryItem copyWith({String? content, String? category, bool? enabled}) => AiMemoryItem(
        id: id,
        category: category ?? this.category,
        content: content ?? this.content,
        source: source,
        enabled: enabled ?? this.enabled,
        createdAt: createdAt,
      );

  factory AiMemoryItem.fromDbRow(Map<String, dynamic> row) => AiMemoryItem(
        id: row['id'].toString(),
        category: row['category'].toString(),
        content: row['content'].toString(),
        source: row['source']?.toString() ?? 'user',
        enabled: (row['enabled'] as num?)?.toInt() != 0,
        createdAt: (row['created_at'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'category': category,
        'content': content,
        'source': source,
        'enabled': enabled ? 1 : 0,
        'created_at': createdAt,
      };
}

class AiActionLogEntry {
  final String id;
  final String commandText;
  final List<AiToolExecutionStep> steps;
  final String status;
  final int createdAt;

  const AiActionLogEntry({
    required this.id,
    required this.commandText,
    required this.steps,
    required this.status,
    required this.createdAt,
  });

  factory AiActionLogEntry.fromDbRow(Map<String, dynamic> row) {
    final decoded = (jsonDecode(row['steps_json']?.toString() ?? '[]') as List?) ?? const [];
    return AiActionLogEntry(
      id: row['id'].toString(),
      commandText: row['command_text'].toString(),
      steps: decoded.whereType<Map>().map((m) => AiToolExecutionStep.fromJson(Map<String, dynamic>.from(m))).toList(),
      status: row['status'].toString(),
      createdAt: (row['created_at'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toDbRow() => {
        'id': id,
        'command_text': commandText,
        'steps_json': jsonEncode(steps.map((s) => s.toJson()).toList()),
        'status': status,
        'created_at': createdAt,
      };
}

class ShizukuStatusSnapshot {
  final bool installed;
  final bool running;
  final bool authorized;
  final bool preV11;
  final int uid;
  final int version;

  const ShizukuStatusSnapshot({
    this.installed = false,
    this.running = false,
    this.authorized = false,
    this.preV11 = false,
    this.uid = -1,
    this.version = -1,
  });

  factory ShizukuStatusSnapshot.fromMap(Map<dynamic, dynamic>? m) {
    if (m == null) return const ShizukuStatusSnapshot();
    return ShizukuStatusSnapshot(
      installed: m['installed'] == true,
      running: m['running'] == true,
      authorized: m['authorized'] == true,
      preV11: m['preV11'] == true,
      uid: (m['uid'] as num?)?.toInt() ?? -1,
      version: (m['version'] as num?)?.toInt() ?? -1,
    );
  }
}

class AiPermissionsSnapshot {
  final int sdkInt;
  final String release;
  final bool microphone;
  final bool speechRecognition;
  final bool notifications;
  final bool foregroundService;
  final bool backgroundVoiceRunning;
  final bool media;
  final int safFoldersCount;
  final bool contacts;
  final bool accessibility;
  final String currentPackage;
  final ShizukuStatusSnapshot shizuku;

  const AiPermissionsSnapshot({
    this.sdkInt = 34,
    this.release = '14',
    this.microphone = false,
    this.speechRecognition = false,
    this.notifications = false,
    this.foregroundService = false,
    this.backgroundVoiceRunning = false,
    this.media = false,
    this.safFoldersCount = 0,
    this.contacts = false,
    this.accessibility = false,
    this.currentPackage = '',
    this.shizuku = const ShizukuStatusSnapshot(),
  });

  factory AiPermissionsSnapshot.fromMap(Map<dynamic, dynamic>? m) {
    if (m == null) return const AiPermissionsSnapshot();
    return AiPermissionsSnapshot(
      sdkInt: (m['sdkInt'] as num?)?.toInt() ?? 34,
      release: m['release']?.toString() ?? '14',
      microphone: m['microphone'] == true,
      speechRecognition: m['speechRecognition'] == true,
      notifications: m['notifications'] == true,
      foregroundService: m['foregroundService'] == true,
      backgroundVoiceRunning: m['backgroundVoiceRunning'] == true,
      media: m['media'] == true,
      safFoldersCount: (m['safFoldersCount'] as num?)?.toInt() ?? 0,
      contacts: m['contacts'] == true,
      accessibility: m['accessibility'] == true,
      currentPackage: m['currentPackage']?.toString() ?? '',
      shizuku: ShizukuStatusSnapshot.fromMap(m['shizuku'] as Map?),
    );
  }
}

class AiVoiceOption {
  final String name;
  final String locale;
  final String language;
  final bool requiresNetwork;
  final int quality;

  const AiVoiceOption({
    required this.name,
    required this.locale,
    required this.language,
    this.requiresNetwork = false,
    this.quality = 300,
  });

  factory AiVoiceOption.fromMap(Map<dynamic, dynamic> m) => AiVoiceOption(
        name: m['name']?.toString() ?? '',
        locale: m['locale']?.toString() ?? 'en-US',
        language: m['language']?.toString() ?? 'English',
        requiresNetwork: m['requiresNetwork'] == true,
        quality: (m['quality'] as num?)?.toInt() ?? 300,
      );
}

class AiAssistantSettings {
  final AiThemePreset theme;
  final AiAssistantSection defaultSection;
  final AiCharacterDesign characterDesign;
  final int characterColorIndex;
  final AiCharacterAnimStyle characterAnimStyle;
  final AiCharacterAppearance characterAppearance;
  final bool animationsEnabled;
  final String assistantName;
  final String speechLanguage; // auto | hi-IN | en-IN | en-US
  final String? selectedVoiceName;
  final double speechRate;
  final double speechPitch;
  final bool autoSpeakVoiceReplies;
  final bool backgroundVoiceEnabled;
  final bool webSearchEnabled;
  final bool deviceAutomationEnabled;
  final bool screenReadAllowed;
  final bool memoryEnabled;
  final bool confirmSensitiveActions;
  final String customSystemPrompt;
  final double temperature;

  const AiAssistantSettings({
    this.theme = AiThemePreset.purpleGalaxy,
    this.defaultSection = AiAssistantSection.chat,
    this.characterDesign = AiCharacterDesign.astraBot,
    this.characterColorIndex = 0,
    this.characterAnimStyle = AiCharacterAnimStyle.fluid3d,
    this.characterAppearance = AiCharacterAppearance.auto,
    this.animationsEnabled = true,
    this.assistantName = 'Ridhi',
    this.speechLanguage = 'auto',
    this.selectedVoiceName,
    this.speechRate = 1.0,
    this.speechPitch = 1.0,
    this.autoSpeakVoiceReplies = true,
    this.backgroundVoiceEnabled = false,
    this.webSearchEnabled = true,
    this.deviceAutomationEnabled = true,
    this.screenReadAllowed = false,
    this.memoryEnabled = true,
    this.confirmSensitiveActions = true,
    this.customSystemPrompt = '',
    this.temperature = 0.7,
  });

  AiAssistantSettings copyWith({
    AiThemePreset? theme,
    AiAssistantSection? defaultSection,
    AiCharacterDesign? characterDesign,
    int? characterColorIndex,
    AiCharacterAnimStyle? characterAnimStyle,
    AiCharacterAppearance? characterAppearance,
    bool? animationsEnabled,
    String? assistantName,
    String? speechLanguage,
    String? Function()? selectedVoiceName,
    double? speechRate,
    double? speechPitch,
    bool? autoSpeakVoiceReplies,
    bool? backgroundVoiceEnabled,
    bool? webSearchEnabled,
    bool? deviceAutomationEnabled,
    bool? screenReadAllowed,
    bool? memoryEnabled,
    bool? confirmSensitiveActions,
    String? customSystemPrompt,
    double? temperature,
  }) =>
      AiAssistantSettings(
        theme: theme ?? this.theme,
        defaultSection: defaultSection ?? this.defaultSection,
        characterDesign: characterDesign ?? this.characterDesign,
        characterColorIndex: characterColorIndex ?? this.characterColorIndex,
        characterAnimStyle: characterAnimStyle ?? this.characterAnimStyle,
        characterAppearance: characterAppearance ?? this.characterAppearance,
        animationsEnabled: animationsEnabled ?? this.animationsEnabled,
        assistantName: assistantName ?? this.assistantName,
        speechLanguage: speechLanguage ?? this.speechLanguage,
        selectedVoiceName: selectedVoiceName != null ? selectedVoiceName() : this.selectedVoiceName,
        speechRate: speechRate ?? this.speechRate,
        speechPitch: speechPitch ?? this.speechPitch,
        autoSpeakVoiceReplies: autoSpeakVoiceReplies ?? this.autoSpeakVoiceReplies,
        backgroundVoiceEnabled: backgroundVoiceEnabled ?? this.backgroundVoiceEnabled,
        webSearchEnabled: webSearchEnabled ?? this.webSearchEnabled,
        deviceAutomationEnabled: deviceAutomationEnabled ?? this.deviceAutomationEnabled,
        screenReadAllowed: screenReadAllowed ?? this.screenReadAllowed,
        memoryEnabled: memoryEnabled ?? this.memoryEnabled,
        confirmSensitiveActions: confirmSensitiveActions ?? this.confirmSensitiveActions,
        customSystemPrompt: customSystemPrompt ?? this.customSystemPrompt,
        temperature: temperature ?? this.temperature,
      );

  factory AiAssistantSettings.fromJson(Map<String, dynamic> json) => AiAssistantSettings(
        theme: AiThemePreset.values.firstWhere(
          (e) => e.name == json['theme']?.toString(),
          orElse: () => AiThemePreset.purpleGalaxy,
        ),
        defaultSection: AiAssistantSection.values.firstWhere(
          (e) => e.name == json['defaultSection']?.toString(),
          orElse: () => AiAssistantSection.chat,
        ),
        characterDesign: AiCharacterDesign.values.firstWhere(
          (e) => e.name == json['characterDesign']?.toString(),
          orElse: () => AiCharacterDesign.astraBot,
        ),
        characterColorIndex: ((json['characterColorIndex'] as num?)?.toInt() ?? 0).clamp(0, 5),
        characterAnimStyle: AiCharacterAnimStyle.values.firstWhere(
          (e) => e.name == json['characterAnimStyle']?.toString(),
          orElse: () => AiCharacterAnimStyle.fluid3d,
        ),
        characterAppearance: AiCharacterAppearance.values.firstWhere(
          (e) => e.name == json['characterAppearance']?.toString(),
          orElse: () => AiCharacterAppearance.auto,
        ),
        animationsEnabled: json['animationsEnabled'] != false,
        assistantName: (json['assistantName']?.toString().trim().isNotEmpty == true)
            ? json['assistantName'].toString().trim()
            : 'Ridhi',
        speechLanguage: json['speechLanguage']?.toString() ?? 'auto',
        selectedVoiceName: json['selectedVoiceName']?.toString(),
        speechRate: ((json['speechRate'] as num?)?.toDouble() ?? 1.0).clamp(0.5, 1.8),
        speechPitch: ((json['speechPitch'] as num?)?.toDouble() ?? 1.0).clamp(0.6, 1.4),
        autoSpeakVoiceReplies: json['autoSpeakVoiceReplies'] != false,
        backgroundVoiceEnabled: json['backgroundVoiceEnabled'] == true,
        webSearchEnabled: json['webSearchEnabled'] != false,
        deviceAutomationEnabled: json['deviceAutomationEnabled'] != false,
        screenReadAllowed: json['screenReadAllowed'] == true,
        memoryEnabled: json['memoryEnabled'] != false,
        confirmSensitiveActions: json['confirmSensitiveActions'] != false,
        customSystemPrompt: json['customSystemPrompt']?.toString() ?? '',
        temperature: ((json['temperature'] as num?)?.toDouble() ?? 0.7).clamp(0.0, 1.5),
      );

  Map<String, dynamic> toJson() => {
        'theme': theme.name,
        'defaultSection': defaultSection.name,
        'characterDesign': characterDesign.name,
        'characterColorIndex': characterColorIndex,
        'characterAnimStyle': characterAnimStyle.name,
        'characterAppearance': characterAppearance.name,
        'animationsEnabled': animationsEnabled,
        'assistantName': assistantName,
        'speechLanguage': speechLanguage,
        'selectedVoiceName': selectedVoiceName,
        'speechRate': speechRate,
        'speechPitch': speechPitch,
        'autoSpeakVoiceReplies': autoSpeakVoiceReplies,
        'backgroundVoiceEnabled': backgroundVoiceEnabled,
        'webSearchEnabled': webSearchEnabled,
        'deviceAutomationEnabled': deviceAutomationEnabled,
        'screenReadAllowed': screenReadAllowed,
        'memoryEnabled': memoryEnabled,
        'confirmSensitiveActions': confirmSensitiveActions,
        'customSystemPrompt': customSystemPrompt,
        'temperature': temperature,
      };
}
