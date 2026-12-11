import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/storage/local_database.dart';
import '../models/ai_models.dart';
import '../services/ai_automation_engine.dart';
import '../services/ai_platform_bridge.dart';
import '../services/ai_provider_client.dart';
import '../services/ai_secure_storage.dart';
import '../services/riddhi_diagnostics_service.dart';
import '../services/riddhi_voice_engine.dart';
import '../services/riddhi_voice_pack_service.dart';
import '../services/riddhi_wakeword_service.dart';

class AiAssistantState {
  final bool initialized;
  final AiAssistantSection activeSection;
  final AiAssistantSettings settings;
  final List<AiProviderConfig> providers;
  final String activeProviderId;
  final Map<String, String?> maskedKeys; // id -> masked preview
  final List<AiConversation> conversations;
  final String? activeConversationId;
  final List<AiChatMessage> messages;
  final List<AiMemoryItem> memories;
  final List<AiActionLogEntry> actionLogs;
  final AiPermissionsSnapshot permissions;
  final List<AiVoiceOption> availableVoices;

  final bool isGenerating;
  final bool isFetchingModels;
  final AiEmotion characterEmotion;
  final VoiceInteractionState voiceState;
  final double voiceAudioLevel; // 0.0..1.0 real mic RMS or TTS cadence
  final String liveTranscript;
  final String liveAiSpeechText;
  final bool voiceMuted;
  final bool voicePaused;
  final String? voiceError;
  final bool isExecutingTask;
  final String? activeTaskLabel;

  // Riddhi v1.9.0 Upgrade State
  final Map<String, RiddhiInstalledPack> installedVoicePacks;
  final Map<String, RiddhiVoicePackProgress> packProgress;
  final RiddhiWakeWordStatus wakeStatus;
  final String activeVoiceEngineLabel;
  final int? lastCloudSyncAt;
  final String? pendingRouteNavigation; // e.g. '/ai' when invoked from Assist/Overlay

  const AiAssistantState({
    this.initialized = false,
    this.activeSection = AiAssistantSection.chat,
    this.settings = const AiAssistantSettings(),
    this.providers = const [],
    this.activeProviderId = 'builtin_gemini',
    this.maskedKeys = const {},
    this.conversations = const [],
    this.activeConversationId,
    this.messages = const [],
    this.memories = const [],
    this.actionLogs = const [],
    this.permissions = const AiPermissionsSnapshot(),
    this.availableVoices = const [],
    this.isGenerating = false,
    this.isFetchingModels = false,
    this.characterEmotion = AiEmotion.calm,
    this.voiceState = VoiceInteractionState.idle,
    this.voiceAudioLevel = 0.0,
    this.liveTranscript = '',
    this.liveAiSpeechText = '',
    this.voiceMuted = false,
    this.voicePaused = false,
    this.voiceError,
    this.isExecutingTask = false,
    this.activeTaskLabel,
    this.installedVoicePacks = const {},
    this.packProgress = const {},
    this.wakeStatus = const RiddhiWakeWordStatus(),
    this.activeVoiceEngineLabel = 'Edge Neural / System',
    this.lastCloudSyncAt,
    this.pendingRouteNavigation,
  });

  AiProviderConfig get activeProvider {
    return providers.where((p) => p.id == activeProviderId).firstOrNull ??
        (providers.isNotEmpty ? providers.first : AiProviderConfig.builtInDefaults().first);
  }

  AiConversation? get activeConversation =>
      conversations.where((c) => c.id == activeConversationId).firstOrNull;

  AiAssistantState copyWith({
    bool? initialized,
    AiAssistantSection? activeSection,
    AiAssistantSettings? settings,
    List<AiProviderConfig>? providers,
    String? activeProviderId,
    Map<String, String?>? maskedKeys,
    List<AiConversation>? conversations,
    String? Function()? activeConversationId,
    List<AiChatMessage>? messages,
    List<AiMemoryItem>? memories,
    List<AiActionLogEntry>? actionLogs,
    AiPermissionsSnapshot? permissions,
    List<AiVoiceOption>? availableVoices,
    bool? isGenerating,
    bool? isFetchingModels,
    AiEmotion? characterEmotion,
    VoiceInteractionState? voiceState,
    double? voiceAudioLevel,
    String? liveTranscript,
    String? liveAiSpeechText,
    bool? voiceMuted,
    bool? voicePaused,
    String? Function()? voiceError,
    bool? isExecutingTask,
    String? Function()? activeTaskLabel,
    Map<String, RiddhiInstalledPack>? installedVoicePacks,
    Map<String, RiddhiVoicePackProgress>? packProgress,
    RiddhiWakeWordStatus? wakeStatus,
    String? activeVoiceEngineLabel,
    int? Function()? lastCloudSyncAt,
    String? Function()? pendingRouteNavigation,
  }) {
    return AiAssistantState(
      initialized: initialized ?? this.initialized,
      activeSection: activeSection ?? this.activeSection,
      settings: settings ?? this.settings,
      providers: providers ?? this.providers,
      activeProviderId: activeProviderId ?? this.activeProviderId,
      maskedKeys: maskedKeys ?? this.maskedKeys,
      conversations: conversations ?? this.conversations,
      activeConversationId: activeConversationId != null ? activeConversationId() : this.activeConversationId,
      messages: messages ?? this.messages,
      memories: memories ?? this.memories,
      actionLogs: actionLogs ?? this.actionLogs,
      permissions: permissions ?? this.permissions,
      availableVoices: availableVoices ?? this.availableVoices,
      isGenerating: isGenerating ?? this.isGenerating,
      isFetchingModels: isFetchingModels ?? this.isFetchingModels,
      characterEmotion: characterEmotion ?? this.characterEmotion,
      voiceState: voiceState ?? this.voiceState,
      voiceAudioLevel: voiceAudioLevel ?? this.voiceAudioLevel,
      liveTranscript: liveTranscript ?? this.liveTranscript,
      liveAiSpeechText: liveAiSpeechText ?? this.liveAiSpeechText,
      voiceMuted: voiceMuted ?? this.voiceMuted,
      voicePaused: voicePaused ?? this.voicePaused,
      voiceError: voiceError != null ? voiceError() : this.voiceError,
      isExecutingTask: isExecutingTask ?? this.isExecutingTask,
      activeTaskLabel: activeTaskLabel != null ? activeTaskLabel() : this.activeTaskLabel,
      installedVoicePacks: installedVoicePacks ?? this.installedVoicePacks,
      packProgress: packProgress ?? this.packProgress,
      wakeStatus: wakeStatus ?? this.wakeStatus,
      activeVoiceEngineLabel: activeVoiceEngineLabel ?? this.activeVoiceEngineLabel,
      lastCloudSyncAt: lastCloudSyncAt != null ? lastCloudSyncAt() : this.lastCloudSyncAt,
      pendingRouteNavigation:
          pendingRouteNavigation != null ? pendingRouteNavigation() : this.pendingRouteNavigation,
    );
  }
}

class AiAssistantController extends StateNotifier<AiAssistantState> {
  final Ref _ref;
  final LocalDatabase _db;
  final AiSecureStorage _storage;
  final AiProviderClient _client;
  final AiPlatformBridge _bridge;
  late final AiAutomationEngine _automation;
  late final RiddhiVoicePackService _voicePacks;
  late final RiddhiVoiceEngine _voiceEngine;
  late final RiddhiWakeWordService _wakeWordService;

  StreamSubscription<Map<String, dynamic>>? _voiceSub;
  final Map<String, StreamSubscription<RiddhiVoicePackProgress>> _packSubs = {};
  CancelToken? _activeCancelToken;
  bool _taskCancelled = false;
  Timer? _ttsDecayTimer;
  Future<void>? _initFuture;

  AiAssistantController({
    required Ref ref,
    required LocalDatabase db,
    AiSecureStorage storage = const AiSecureStorage(),
    AiProviderClient? client,
    AiPlatformBridge? bridge,
  })  : _ref = ref,
        _db = db,
        _storage = storage,
        _client = client ?? AiProviderClient(),
        _bridge = bridge ?? AiPlatformBridge(),
        super(AiAssistantState(providers: AiProviderConfig.builtInDefaults())) {
    _automation = AiAutomationEngine(bridge: _bridge);
    _voicePacks = RiddhiVoicePackService();
    _voiceEngine = RiddhiVoiceEngine(bridge: _bridge, packService: _voicePacks);
    _wakeWordService = RiddhiWakeWordService(bridge: _bridge, packService: _voicePacks);
    _wakeWordService.onStatusChanged = (st) {
      if (mounted) state = state.copyWith(wakeStatus: st);
    };
    _wakeWordService.onWakeDetected = (phrase) {
      unawaited(_onWakePhraseTriggered(phrase));
    };
    init();
  }

  Future<void> init() => _initFuture ??= _performInit();

  Future<void> _performInit() async {
    if (state.initialized) return;
    final settings = await _storage.loadSettings();
    final providers = await _storage.loadProviders();
    final activeId = await _storage.loadActiveProviderId(providers);
    final masked = <String, String?>{};
    for (final p in providers) {
      masked[p.id] = await _storage.getMaskedApiKey(p.id);
    }

    var convs = const <AiConversation>[];
    var mems = const <AiMemoryItem>[];
    var logs = const <AiActionLogEntry>[];
    var initialMsgs = const <AiChatMessage>[];
    String? firstConvId;

    try {
      convs = (await _db.loadAiConversations()).map(AiConversation.fromDbRow).toList();
      mems = (await _db.loadAiMemories()).map(AiMemoryItem.fromDbRow).toList();
      logs = (await _db.loadAiActionLogs()).map(AiActionLogEntry.fromDbRow).toList();
      firstConvId = convs.isNotEmpty ? convs.first.id : null;
      if (firstConvId != null) {
        initialMsgs = _sanitizeLoadedMessages(
          (await _db.loadAiMessages(firstConvId)).map(AiChatMessage.fromDbRow).toList(),
        );
      }
    } catch (_) {
      // Gracefully ignore when SQLite platform plugins are unavailable (e.g. unit tests)
    }

    if (!mounted) return;
    state = state.copyWith(
      initialized: true,
      activeSection: settings.defaultSection,
      settings: settings,
      providers: providers,
      activeProviderId: activeId,
      maskedKeys: masked,
      conversations: convs,
      activeConversationId: () => firstConvId,
      messages: initialMsgs,
      memories: mems,
      actionLogs: logs,
    );

    try {
      _listenVoiceEvents();
      await refreshPermissionsAndVoices();
      await refreshVoicePacks();
      unawaited(_bridge.syncFloatingOverlay(
        variantIndex: settings.floatingVariant.index,
        glowIntensity: settings.floatingGlowIntensity,
        animSpeed: settings.floatingAnimSpeed,
        transparency: settings.floatingTransparency,
      ));
      if (settings.floatingOverlayEnabled && state.permissions.overlay) {
        unawaited(_bridge.startFloatingOverlay(
          variantIndex: settings.floatingVariant.index,
          glowIntensity: settings.floatingGlowIntensity,
          animSpeed: settings.floatingAnimSpeed,
          transparency: settings.floatingTransparency,
        ));
      }
      if (settings.wakeWordEnabled) {
        unawaited(_syncWakeWordState(settings));
      }
      if (settings.firebaseCloudSyncEnabled) {
        unawaited(pullCloudConfigAndMemories());
      }
      final launch = await _bridge.consumeLaunchIntent();
      if (launch != null) {
        unawaited(_handleAssistantLaunchPayload(launch));
      }
    } catch (_) {}
  }

  void clearPendingRouteNavigation() {
    if (state.pendingRouteNavigation != null) {
      state = state.copyWith(pendingRouteNavigation: () => null);
    }
  }

  Future<void> _handleAssistantLaunchPayload(Map<String, dynamic> payload) async {
    final sectionStr = payload['section']?.toString() ?? 'voice';
    final section = sectionStr == 'chat' ? AiAssistantSection.chat : AiAssistantSection.voice;
    final prompt = (payload['prompt']?.toString() ?? '').trim();
    final automic = payload['automic'] == true;

    RiddhiDiagnosticsService.info('assistant', 'Assistant invoked ($sectionStr, prompt="${prompt.length} chars", automic=$automic).');
    state = state.copyWith(
      activeSection: section,
      pendingRouteNavigation: () => '/ai',
    );
    if (prompt.isNotEmpty) {
      await sendMessage(prompt, fromVoice: section == AiAssistantSection.voice);
    } else if (automic) {
      if (state.settings.wakeActivationChime) {
        unawaited(_bridge.playActivationChime());
      }
      await startVoiceListening();
    }
  }

  Future<void> _onWakePhraseTriggered(String phrase) async {
    if (!mounted) return;
    if (state.settings.wakeActivationChime) {
      unawaited(_bridge.playActivationChime());
    }
    state = state.copyWith(
      activeSection: AiAssistantSection.voice,
      pendingRouteNavigation: () => state.settings.wakeOpenFloatingUi ? '/ai' : null,
      characterEmotion: AiEmotion.excited,
      liveTranscript: 'Wake phrase: "$phrase"',
    );
    await startVoiceListening();
  }

  Future<void> _syncWakeWordState(AiAssistantSettings s) async {
    if (!s.wakeWordEnabled) {
      await _wakeWordService.stop();
      return;
    }
    await _wakeWordService.start(
      phrases: s.wakePhrases,
      sensitivity: s.wakeSensitivity,
      micPermissionGranted: state.permissions.microphone,
    );
  }

  void _listenVoiceEvents() {
    _voiceSub?.cancel();
    _voiceSub = _bridge.voiceEventsStream.listen((ev) {
      final type = ev['type']?.toString();
      switch (type) {
        case 'rms':
          if (state.voiceState == VoiceInteractionState.listening ||
              state.voiceState == VoiceInteractionState.speechRecognition) {
            final lvl = (ev['level'] as num?)?.toDouble() ?? 0.0;
            state = state.copyWith(voiceAudioLevel: lvl);
          }
          break;
        case 'sttState':
          final st = ev['state']?.toString();
          if (st == 'listening') {
            state = state.copyWith(
              voiceState: VoiceInteractionState.listening,
              characterEmotion: AiEmotion.listening,
              voiceError: () => null,
            );
          } else if (st == 'recognizing') {
            state = state.copyWith(
              voiceState: VoiceInteractionState.speechRecognition,
              characterEmotion: AiEmotion.listening,
            );
          } else if (st == 'processing') {
            state = state.copyWith(
              voiceState: VoiceInteractionState.thinking,
              characterEmotion: AiEmotion.thinking,
              voiceAudioLevel: 0.0,
            );
          }
          break;
        case 'sttPartial':
          final text = ev['text']?.toString() ?? '';
          state = state.copyWith(
            liveTranscript: text,
            voiceState: VoiceInteractionState.speechRecognition,
            characterEmotion: AiEmotion.listening,
          );
          break;
        case 'sttFinal':
          final text = (ev['text']?.toString() ?? '').trim();
          state = state.copyWith(
            liveTranscript: text,
            voiceAudioLevel: 0.0,
          );
          if (text.isNotEmpty) {
            unawaited(_handleVoiceTranscriptCompleted(text));
          } else {
            state = state.copyWith(
              voiceState: VoiceInteractionState.idle,
              characterEmotion: AiEmotion.calm,
            );
          }
          break;
        case 'pcmChunk':
          final rawPcm = ev['pcm'];
          if (rawPcm is Uint8List) {
            _wakeWordService.feedPcmBytes(rawPcm);
          } else if (rawPcm is List) {
            _wakeWordService.feedPcmBytes(Uint8List.fromList(rawPcm.cast<int>()));
          }
          break;
        case 'assistantLaunch':
          unawaited(_handleAssistantLaunchPayload(ev));
          break;
        case 'sttError':
          final msg = ev['message']?.toString() ?? 'Speech recognition failed.';
          RiddhiDiagnosticsService.warn('voice', 'STT error: $msg');
          state = state.copyWith(
            voiceState: VoiceInteractionState.error,
            characterEmotion: AiEmotion.confused,
            voiceAudioLevel: 0.0,
            voiceError: () => msg,
          );
          if (state.settings.wakeWordEnabled) {
            unawaited(_wakeWordService.resumeAfterSpeech());
          }
          break;
        case 'ttsState':
          final st = ev['state']?.toString();
          if (st == 'speaking') {
            state = state.copyWith(
              voiceState: VoiceInteractionState.speaking,
              characterEmotion: AiEmotion.speaking,
              voiceAudioLevel: 0.45,
            );
          } else if (st == 'done') {
            _ttsDecayTimer?.cancel();
            state = state.copyWith(
              voiceState: VoiceInteractionState.completed,
              characterEmotion: AiEmotion.happy,
              voiceAudioLevel: 0.0,
            );
            if (state.settings.wakeWordEnabled) {
              unawaited(_wakeWordService.resumeAfterSpeech());
            }
          } else if (st == 'interrupted') {
            _ttsDecayTimer?.cancel();
            state = state.copyWith(
              voiceState: VoiceInteractionState.interrupted,
              characterEmotion: AiEmotion.surprised,
              voiceAudioLevel: 0.0,
            );
            if (state.settings.wakeWordEnabled) {
              unawaited(_wakeWordService.resumeAfterSpeech());
            }
          } else if (st == 'error') {
            _ttsDecayTimer?.cancel();
            final ttsErr = ev['message']?.toString() ?? 'Text-to-speech playback failed on this device.';
            RiddhiDiagnosticsService.warn('tts', ttsErr);
            state = state.copyWith(
              voiceState: VoiceInteractionState.error,
              characterEmotion: AiEmotion.confused,
              voiceAudioLevel: 0.0,
              voiceError: () => ttsErr,
            );
            if (state.settings.wakeWordEnabled) {
              unawaited(_wakeWordService.resumeAfterSpeech());
            }
          }
          break;
        case 'ttsPulse':
          final directAmp = (ev['amplitude'] as num?)?.toDouble();
          final double amp;
          if (directAmp != null) {
            amp = directAmp.clamp(0.05, 1.0);
          } else {
            final start = (ev['start'] as num?)?.toInt() ?? 0;
            final end = (ev['end'] as num?)?.toInt() ?? 0;
            amp = ((end - start).clamp(1, 10) / 10.0) * 0.55 + 0.35;
          }
          state = state.copyWith(voiceAudioLevel: amp);
          _ttsDecayTimer?.cancel();
          _ttsDecayTimer = Timer(const Duration(milliseconds: 160), () {
            if (state.voiceState == VoiceInteractionState.speaking) {
              state = state.copyWith(voiceAudioLevel: 0.18);
            }
          });
          break;
        case 'foregroundStopped':
          unawaited(updateSettings(state.settings.copyWith(
            backgroundVoiceEnabled: false,
            wakeWordEnabled: false,
          )));
          unawaited(refreshPermissionsAndVoices());
          break;
      }
    });
  }

  Future<void> refreshPermissionsAndVoices() async {
    final perms = await _bridge.getPermissionsStatus();
    final voices = await _bridge.getAvailableVoices();
    state = state.copyWith(permissions: perms, availableVoices: voices);
  }

  Future<void> refreshVoicePacks() async {
    final packs = await _voicePacks.scanInstalledPacks();
    if (!mounted) return;
    state = state.copyWith(installedVoicePacks: packs);
  }

  void installVoicePack(RiddhiVoicePack pack) {
    if (_packSubs.containsKey(pack.id)) return;
    final sub = _voicePacks.downloadAndInstall(pack).listen((progress) async {
      if (!mounted) return;
      final nextProgress = {...state.packProgress, pack.id: progress};
      state = state.copyWith(packProgress: nextProgress);
      if (progress.stage == 'completed' ||
          progress.stage == 'cancelled' ||
          progress.stage == 'error') {
        unawaited(_packSubs.remove(pack.id)?.cancel());
        await refreshVoicePacks();
        if (progress.stage == 'completed' &&
            pack.type == RiddhiVoicePackType.wakeWord &&
            state.settings.wakeWordEnabled) {
          await _syncWakeWordState(state.settings);
        }
      }
    });
    _packSubs[pack.id] = sub;
  }

  void cancelVoicePackDownload(String packId) {
    _voicePacks.cancelDownload(packId);
    _packSubs.remove(packId)?.cancel();
    final nextProgress = Map<String, RiddhiVoicePackProgress>.from(state.packProgress)..remove(packId);
    state = state.copyWith(packProgress: nextProgress);
  }

  Future<void> deleteVoicePack(String packId) async {
    await _voicePacks.deletePack(packId);
    if (packId == 'kws_hey_riddhi' && state.settings.wakeWordEnabled) {
      await _wakeWordService.stop();
    }
    if (state.settings.selectedVoicePackId == packId) {
      await updateSettings(state.settings.copyWith(selectedVoicePackId: () => null));
    }
    await refreshVoicePacks();
  }

  Future<void> syncCloudNow() async {
    final fb = _ref.read(firebaseServiceProvider);
    final user = fb.currentStoreUser();
    if (user == null || user.id.trim().isEmpty) {
      RiddhiDiagnosticsService.warn('sync', 'Cloud sync skipped: user is not signed into Firebase.');
      return;
    }
    try {
      await fb.saveRiddhiConfig(
        user.id,
        state.settings.toCloudSafeMap(
          activeProviderId: state.activeProviderId,
          activeChatModel: state.activeProvider.selectedChatModel,
          activeVoiceModel: state.activeProvider.selectedVoiceModel,
        ),
      );
      await fb.syncRiddhiMemories(
        user.id,
        state.memories.map((m) => {'id': m.id, 'category': m.category, 'content': m.content, 'enabled': m.enabled}).toList(),
      );
      await fb.syncRiddhiConversations(
        user.id,
        state.conversations
            .take(20)
            .map((c) => {
                  'id': c.id,
                  'title': c.title,
                  'lastPreview': c.lastPreview,
                  'pinned': c.pinned,
                  'updatedAt': c.updatedAt,
                })
            .toList(),
      );
      state = state.copyWith(lastCloudSyncAt: () => DateTime.now().millisecondsSinceEpoch);
      RiddhiDiagnosticsService.info('sync', 'Synced Riddhi config & memories to Firebase (no secrets uploaded).');
    } catch (e) {
      RiddhiDiagnosticsService.warn('sync', 'Firebase sync error: $e');
    }
  }

  Future<void> pullCloudConfigAndMemories() async {
    final fb = _ref.read(firebaseServiceProvider);
    final user = fb.currentStoreUser();
    if (user == null || user.id.trim().isEmpty) return;
    try {
      final cfg = await fb.fetchRiddhiConfig(user.id);
      if (cfg != null) {
        final merged = AiAssistantSettings.fromJson({
          ...state.settings.toJson(),
          ...cfg,
          // Keep user's explicit opt-in active
          'firebaseCloudSyncEnabled': state.settings.firebaseCloudSyncEnabled,
        });
        state = state.copyWith(settings: merged);
        await _storage.saveSettings(merged);
      }
      final cloudMems = await fb.fetchRiddhiMemories(user.id);
      if (cloudMems.isNotEmpty) {
        final existingContents = state.memories.map((m) => m.content.trim().toLowerCase()).toSet();
        for (final row in cloudMems) {
          final content = row['content']?.toString().trim() ?? '';
          if (content.isNotEmpty && !existingContents.contains(content.toLowerCase())) {
            await addMemory(
              content,
              category: row['category']?.toString() ?? 'preference',
            );
          }
        }
      }
      state = state.copyWith(lastCloudSyncAt: () => DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      RiddhiDiagnosticsService.warn('sync', 'Cloud config pull failed: $e');
    }
  }

  Future<bool> requestPermission(String type) async {
    final granted = await _bridge.requestPermission(type);
    await refreshPermissionsAndVoices();
    if (type == 'microphone' && granted && state.settings.wakeWordEnabled) {
      await _syncWakeWordState(state.settings);
    }
    return granted;
  }

  Future<bool> requestShizukuPermission() async {
    final granted = await _bridge.requestShizukuPermission();
    await refreshPermissionsAndVoices();
    return granted;
  }

  Future<void> openShizukuApp() async {
    await _bridge.openShizukuApp();
  }

  Future<void> openAndroidSettings(String section) async {
    await _bridge.openAndroidSettings(section);
  }

  void setActiveSection(AiAssistantSection section) {
    state = state.copyWith(activeSection: section);
  }

  Future<void> updateSettings(AiAssistantSettings next) async {
    final prev = state.settings;
    state = state.copyWith(settings: next);
    await _storage.saveSettings(next);

    if (prev.backgroundVoiceEnabled != next.backgroundVoiceEnabled && !next.wakeWordEnabled) {
      await _bridge.setForegroundVoiceSession(
        next.backgroundVoiceEnabled,
        status: '${next.assistantName} live voice ready',
      );
      await refreshPermissionsAndVoices();
    }

    if (prev.wakeWordEnabled != next.wakeWordEnabled ||
        prev.wakePhrases != next.wakePhrases ||
        prev.wakeSensitivity != next.wakeSensitivity) {
      await _syncWakeWordState(next);
    }

    if (prev.floatingOverlayEnabled != next.floatingOverlayEnabled) {
      if (next.floatingOverlayEnabled) {
        final ok = await _bridge.startFloatingOverlay(
          variantIndex: next.floatingVariant.index,
          glowIntensity: next.floatingGlowIntensity,
          animSpeed: next.floatingAnimSpeed,
          transparency: next.floatingTransparency,
        );
        if (!ok) {
          RiddhiDiagnosticsService.warn('overlay', 'Overlay permission needed to show floating orb outside app.');
        }
      } else {
        await _bridge.stopFloatingOverlay();
      }
      await refreshPermissionsAndVoices();
    } else if (prev.floatingVariant != next.floatingVariant ||
        prev.floatingGlowIntensity != next.floatingGlowIntensity ||
        prev.floatingAnimSpeed != next.floatingAnimSpeed ||
        prev.floatingTransparency != next.floatingTransparency) {
      await _bridge.syncFloatingOverlay(
        variantIndex: next.floatingVariant.index,
        glowIntensity: next.floatingGlowIntensity,
        animSpeed: next.floatingAnimSpeed,
        transparency: next.floatingTransparency,
      );
    }

    if (next.firebaseCloudSyncEnabled) {
      unawaited(syncCloudNow());
    }
  }

  // ---- Provider & Model Management ----

  Future<void> setActiveProvider(String providerId, {String? modelId}) async {
    final idx = state.providers.indexWhere((p) => p.id == providerId);
    if (idx == -1) return;
    var updatedList = [...state.providers];
    if (modelId != null && modelId.isNotEmpty) {
      updatedList[idx] = updatedList[idx].copyWith(
        selectedChatModel: modelId,
        selectedVoiceModel: updatedList[idx].selectedVoiceModel.isEmpty ? modelId : null,
      );
      await _storage.saveProviders(updatedList);
    }
    state = state.copyWith(providers: updatedList, activeProviderId: providerId);
    await _storage.saveActiveProviderId(providerId);
  }

  Future<void> updateSelectedModels(
    String providerId, {
    String? chatModel,
    String? voiceModel,
  }) async {
    final idx = state.providers.indexWhere((p) => p.id == providerId);
    if (idx == -1) return;
    final list = [...state.providers];
    list[idx] = list[idx].copyWith(
      selectedChatModel: chatModel,
      selectedVoiceModel: voiceModel,
    );
    state = state.copyWith(providers: list);
    await _storage.saveProviders(list);
  }

  Future<String> getProviderApiKey(String providerId) => _storage.getApiKey(providerId);

  Future<void> saveProvider(AiProviderConfig config, {String? apiKey}) async {
    final list = [...state.providers];
    final idx = list.indexWhere((p) => p.id == config.id);
    if (idx >= 0) {
      list[idx] = config;
    } else {
      list.add(config);
    }
    if (apiKey != null) {
      await _storage.setApiKey(config.id, apiKey);
    }
    final masked = await _storage.getMaskedApiKey(config.id);
    final nextMasked = {...state.maskedKeys, config.id: masked};
    state = state.copyWith(providers: list, maskedKeys: nextMasked);
    await _storage.saveProviders(list);
  }

  Future<void> deleteProvider(String providerId) async {
    final list = state.providers.where((p) => p.id != providerId).toList();
    if (list.isEmpty) return;
    await _storage.deleteApiKey(providerId);
    final nextMasked = Map<String, String?>.from(state.maskedKeys)..remove(providerId);
    final nextActive = state.activeProviderId == providerId ? list.first.id : state.activeProviderId;
    state = state.copyWith(
      providers: list,
      maskedKeys: nextMasked,
      activeProviderId: nextActive,
    );
    await _storage.saveProviders(list);
    await _storage.saveActiveProviderId(nextActive);
  }

  Future<AiModelFetchResult> testAndFetchModels(
    AiProviderConfig config, {
    String? overrideApiKey,
  }) async {
    state = state.copyWith(isFetchingModels: true);
    try {
      final key = (overrideApiKey ?? await _storage.getApiKey(config.id)).trim();
      final res = await _client.fetchModels(provider: config, apiKey: key);
      if (res.ok) {
        final existingIdx = state.providers.indexWhere((p) => p.id == config.id);
        final chosenChat = res.models.any((m) => m.id == config.selectedChatModel)
            ? config.selectedChatModel
            : (res.models.isNotEmpty ? res.models.first.id : config.selectedChatModel);
        final chosenVoice = res.models.any((m) => m.id == config.selectedVoiceModel)
            ? config.selectedVoiceModel
            : chosenChat;
        final updated = config.copyWith(
          models: res.models,
          selectedChatModel: chosenChat,
          selectedVoiceModel: chosenVoice,
          lastLatencyMs: () => res.latencyMs,
          lastTestedAt: () => DateTime.now().millisecondsSinceEpoch,
        );
        if (existingIdx >= 0) {
          await saveProvider(updated, apiKey: overrideApiKey);
        }
      }
      return res;
    } finally {
      state = state.copyWith(isFetchingModels: false);
    }
  }

  // ---- Conversations Management ----

  Future<String> startNewConversation({String title = 'New Conversation'}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final conv = AiConversation(
      id: 'conv_$now',
      title: title,
      providerId: state.activeProviderId,
      modelId: state.activeProvider.selectedChatModel,
      createdAt: now,
      updatedAt: now,
    );
    await _db.upsertAiConversation(conv.toDbRow());
    state = state.copyWith(
      conversations: [conv, ...state.conversations],
      activeConversationId: () => conv.id,
      messages: const [],
      characterEmotion: AiEmotion.happy,
    );
    return conv.id;
  }

  List<AiChatMessage> _sanitizeLoadedMessages(List<AiChatMessage> raw) {
    return raw.map((m) {
      if (m.role == 'assistant' && m.content.trim().isEmpty && (m.errorMessage?.isEmpty ?? true) && m.toolSteps.isEmpty) {
        return m.copyWith(
          isStreaming: false,
          errorMessage: () => 'Previous request did not complete. Tap Retry to run again.',
          emotion: AiEmotion.confused,
        );
      }
      return m.isStreaming ? m.copyWith(isStreaming: false) : m;
    }).toList();
  }

  Future<void> selectConversation(String conversationId) async {
    final rows = await _db.loadAiMessages(conversationId);
    final msgs = _sanitizeLoadedMessages(rows.map(AiChatMessage.fromDbRow).toList());
    state = state.copyWith(
      activeConversationId: () => conversationId,
      messages: msgs,
      characterEmotion: msgs.isNotEmpty ? msgs.last.emotion : AiEmotion.calm,
    );
  }

  Future<void> searchConversations(String query) async {
    final rows = await _db.loadAiConversations(query: query);
    state = state.copyWith(conversations: rows.map(AiConversation.fromDbRow).toList());
  }

  Future<void> togglePinConversation(String conversationId) async {
    final idx = state.conversations.indexWhere((c) => c.id == conversationId);
    if (idx == -1) return;
    final updated = state.conversations[idx].copyWith(pinned: !state.conversations[idx].pinned);
    await _db.upsertAiConversation(updated.toDbRow());
    final rows = await _db.loadAiConversations();
    state = state.copyWith(conversations: rows.map(AiConversation.fromDbRow).toList());
  }

  Future<void> renameConversation(String conversationId, String newTitle) async {
    final clean = newTitle.trim();
    if (clean.isEmpty) return;
    final idx = state.conversations.indexWhere((c) => c.id == conversationId);
    if (idx == -1) return;
    final updated = state.conversations[idx].copyWith(title: clean);
    await _db.upsertAiConversation(updated.toDbRow());
    final list = [...state.conversations];
    list[idx] = updated;
    state = state.copyWith(conversations: list);
  }

  Future<void> deleteConversation(String conversationId) async {
    await _db.deleteAiConversation(conversationId);
    final remaining = state.conversations.where((c) => c.id != conversationId).toList();
    final nextId = state.activeConversationId == conversationId
        ? (remaining.isNotEmpty ? remaining.first.id : null)
        : state.activeConversationId;
    final nextMsgs = nextId != null
        ? (await _db.loadAiMessages(nextId)).map(AiChatMessage.fromDbRow).toList()
        : const <AiChatMessage>[];
    state = state.copyWith(
      conversations: remaining,
      activeConversationId: () => nextId,
      messages: nextMsgs,
    );
  }

  Future<void> clearAllChats() async {
    await _db.clearAllAiConversations();
    state = state.copyWith(
      conversations: const [],
      activeConversationId: () => null,
      messages: const [],
    );
  }

  String exportConversationMarkdown(String conversationId) {
    final conv = state.conversations.where((c) => c.id == conversationId).firstOrNull;
    final buf = StringBuffer('# ${conv?.title ?? 'Kadak AI Conversation'}\n\n');
    for (final m in state.messages.where((e) => e.conversationId == conversationId)) {
      final who = m.role == 'user' ? 'User' : '${state.settings.assistantName} (${m.modelId ?? 'AI'})';
      buf.writeln('## $who');
      buf.writeln(m.content);
      buf.writeln();
    }
    return buf.toString();
  }

  // ---- Memory & Personalization ----

  Future<void> addMemory(String content, {String category = 'preference', String source = 'user'}) async {
    final clean = content.trim();
    if (clean.isEmpty) return;
    final item = AiMemoryItem(
      id: 'mem_${DateTime.now().microsecondsSinceEpoch}',
      category: category,
      content: clean,
      source: source,
      enabled: true,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.upsertAiMemory(item.toDbRow());
    state = state.copyWith(memories: [item, ...state.memories]);
  }

  Future<void> toggleMemory(String id, bool enabled) async {
    final list = [...state.memories];
    final idx = list.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    list[idx] = list[idx].copyWith(enabled: enabled);
    await _db.upsertAiMemory(list[idx].toDbRow());
    state = state.copyWith(memories: list);
  }

  Future<void> editMemory(String id, String content) async {
    final clean = content.trim();
    if (clean.isEmpty) return;
    final list = [...state.memories];
    final idx = list.indexWhere((m) => m.id == id);
    if (idx == -1) return;
    list[idx] = list[idx].copyWith(content: clean);
    await _db.upsertAiMemory(list[idx].toDbRow());
    state = state.copyWith(memories: list);
  }

  Future<void> deleteMemory(String id) async {
    await _db.deleteAiMemory(id);
    state = state.copyWith(memories: state.memories.where((m) => m.id != id).toList());
  }

  Future<void> clearActionHistory() async {
    await _db.clearAiActionLogs();
    state = state.copyWith(actionLogs: const []);
  }

  // ---- Attachment Picker (Real SAF) ----

  Future<AiAttachment?> pickAttachment(String kind) => _bridge.pickAttachment(kind);

  // ---- Chat Send / Stream / Tools / Stop / Edit / Regenerate ----

  Future<void> sendMessage(
    String text, {
    List<AiAttachment> attachments = const [],
    bool fromVoice = false,
  }) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty && attachments.isEmpty) return;
    if (state.isGenerating) return;

    var convId = state.activeConversationId;
    if (convId == null) {
      final autoTitle = cleanText.isNotEmpty
          ? (cleanText.length > 36 ? '${cleanText.substring(0, 36)}...' : cleanText)
          : (attachments.first.name);
      convId = await startNewConversation(title: autoTitle);
    } else {
      final conv = state.activeConversation;
      if (conv != null && conv.title == 'New Conversation' && cleanText.isNotEmpty) {
        final t = cleanText.length > 36 ? '${cleanText.substring(0, 36)}...' : cleanText;
        await renameConversation(conv.id, t);
      }
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final promptEmotion = AiMoodAnalyzer.inferFromUserPrompt(cleanText);
    final userMsg = AiChatMessage(
      id: 'msg_u_$now',
      conversationId: convId,
      role: 'user',
      content: cleanText,
      attachments: attachments,
      emotion: promptEmotion,
      createdAt: now,
    );

    final provider = state.activeProvider;
    final modelId = fromVoice && provider.selectedVoiceModel.isNotEmpty
        ? provider.selectedVoiceModel
        : provider.selectedChatModel;

    final assistantMsgId = 'msg_a_${now + 1}';
    var assistantMsg = AiChatMessage(
      id: assistantMsgId,
      conversationId: convId,
      role: 'assistant',
      content: '',
      emotion: AiEmotion.thinking,
      isStreaming: true,
      providerLabel: provider.name,
      modelId: modelId,
      createdAt: now + 1,
    );

    await _db.upsertAiMessage(userMsg.toDbRow());
    await _db.upsertAiMessage(assistantMsg.toDbRow());

    state = state.copyWith(
      messages: [...state.messages, userMsg, assistantMsg],
      isGenerating: true,
      characterEmotion: promptEmotion == AiEmotion.happy ? AiEmotion.happy : AiEmotion.thinking,
      voiceState: fromVoice ? VoiceInteractionState.thinking : state.voiceState,
      voiceError: () => null,
    );

    await _runAssistantTurn(
      conversationId: convId,
      assistantMsg: assistantMsg,
      fromVoice: fromVoice,
      modelId: modelId,
    );
  }

  Future<void> _runAssistantTurn({
    required String conversationId,
    required AiChatMessage assistantMsg,
    required bool fromVoice,
    required String modelId,
  }) async {
    _taskCancelled = false;
    _activeCancelToken = CancelToken();

    try {
      final provider = state.activeProvider;
      final apiKey = await _storage.getApiKey(provider.id);
      final userHistory = state.messages
          .where((m) =>
              m.conversationId == conversationId &&
              m.id != assistantMsg.id &&
              !(m.role == 'assistant' && m.content.trim().isEmpty && m.attachments.isEmpty))
          .toList();
      final lastUserText = userHistory.where((m) => m.role == 'user').lastOrNull?.content ?? '';
      final catalogApps = _ref.read(catalogProvider).allKnownApps;

      // 1. Check natural-language Android command first when automation is ON
      final plannedCmd = _automation.parseNaturalCommand(
        lastUserText,
        assistantName: state.settings.assistantName,
        automationEnabled: state.settings.deviceAutomationEnabled,
        screenReadAllowed: state.settings.screenReadAllowed,
      );

      if (plannedCmd != null && (userHistory.lastOrNull?.attachments.isEmpty ?? true)) {
        if (plannedCmd.requiresConfirmation) {
          final waitingStep = AiToolExecutionStep(
            id: 'step_${DateTime.now().millisecondsSinceEpoch}',
            toolName: plannedCmd.toolName,
            description: plannedCmd.humanSummary,
            args: plannedCmd.args,
            status: AiToolStepStatus.awaitingConfirmation,
            resultMessage: plannedCmd.confirmationReason,
          );
          final updatedMsg = assistantMsg.copyWith(
            content: plannedCmd.confirmationReason ?? 'Please confirm this Android action below before I execute it.',
            toolSteps: [waitingStep],
            emotion: AiEmotion.serious,
            isStreaming: false,
          );
          await _persistAssistantMessage(conversationId, updatedMsg, fromVoice: fromVoice);
          return;
        }

        if (plannedCmd.toolName == 'run_jarvis_task') {
          state = state.copyWith(
            isExecutingTask: true,
            activeTaskLabel: () => plannedCmd.humanSummary,
            characterEmotion: AiEmotion.focused,
          );
          final jarvisSteps = await _automation.runJarvisUiLoop(
            goal: plannedCmd.args['goal']?.toString() ?? lastUserText,
            startApp: plannedCmd.args['start_app']?.toString(),
            provider: provider,
            apiKey: apiKey,
            modelId: modelId,
            client: _client,
            confirmSensitiveActions: state.settings.confirmSensitiveActions,
            isCancelled: () => _taskCancelled,
            cancelToken: _activeCancelToken,
            onProgress: (steps, label) {
              if (!mounted) return;
              state = state.copyWith(activeTaskLabel: () => label);
              _replaceAssistantInMemory(
                assistantMsg.copyWith(
                  toolSteps: steps,
                  content: label,
                  isStreaming: true,
                ),
              );
            },
          );
          final lastStep = jarvisSteps.lastOrNull;
          final allOk = jarvisSteps.isNotEmpty && lastStep?.status == AiToolStepStatus.completed;
          await _recordActionLog(lastUserText, jarvisSteps);

          final summaryText = lastStep?.resultMessage ??
              (allOk ? 'Completed: ${plannedCmd.humanSummary}' : 'JARVIS could not complete the task.');
          final finalMsg = assistantMsg.copyWith(
            content: summaryText,
            toolSteps: jarvisSteps,
            emotion: allOk ? AiEmotion.celebrating : AiEmotion.confused,
            isStreaming: false,
          );
          state = state.copyWith(isExecutingTask: false, activeTaskLabel: () => null);
          await _persistAssistantMessage(conversationId, finalMsg, fromVoice: fromVoice);
          return;
        }

        state = state.copyWith(
          isExecutingTask: true,
          activeTaskLabel: () => plannedCmd.humanSummary,
          characterEmotion: AiEmotion.focused,
        );
        final runningStep = AiToolExecutionStep(
          id: 'step_${DateTime.now().millisecondsSinceEpoch}',
          toolName: plannedCmd.toolName,
          description: plannedCmd.humanSummary,
          args: plannedCmd.args,
          status: AiToolStepStatus.running,
        );
        _replaceAssistantInMemory(assistantMsg.copyWith(toolSteps: [runningStep], isStreaming: true));

        final doneStep = await _automation.executeToolCall(
          stepId: runningStep.id,
          toolName: plannedCmd.toolName,
          args: plannedCmd.args,
          catalogApps: catalogApps,
          confirmSensitiveActions: state.settings.confirmSensitiveActions,
        );

        final didSucceed = doneStep.status == AiToolStepStatus.completed;
        await _recordActionLog(lastUserText, [doneStep]);

        final finalText = doneStep.resultMessage ??
            (didSucceed ? 'Completed: ${plannedCmd.humanSummary}' : 'Could not complete ${plannedCmd.humanSummary}.');
        final finalMsg = assistantMsg.copyWith(
          content: finalText,
          toolSteps: [doneStep],
          emotion: didSucceed ? AiEmotion.celebrating : AiEmotion.confused,
          isStreaming: false,
        );
        state = state.copyWith(isExecutingTask: false, activeTaskLabel: () => null);
        await _persistAssistantMessage(conversationId, finalMsg, fromVoice: fromVoice);
        return;
      }

      // 2. Stream from configured Gemini / OpenAI / Custom API Provider
      final systemPrompt = _buildSystemPrompt(fromVoice: fromVoice);
      final buffer = StringBuffer();
      final collectedTools = <AiToolCallInvocation>[];
      String? streamError;

      if (fromVoice) {
        state = state.copyWith(
          voiceState: VoiceInteractionState.generating,
          characterEmotion: AiEmotion.explaining,
        );
      }

      await for (final ev in _client.streamCompletion(
        provider: provider,
        apiKey: apiKey,
        modelId: modelId,
        history: userHistory,
        systemPrompt: systemPrompt,
        temperature: state.settings.temperature,
        enableTools: state.settings.deviceAutomationEnabled || state.settings.webSearchEnabled,
        enableGoogleSearchGrounding: state.settings.webSearchEnabled,
        cancelToken: _activeCancelToken,
      )) {
        if (_taskCancelled) break;
        if (ev is AiStreamTextDelta) {
          buffer.write(ev.delta);
          final curText = buffer.toString();
          final curMsg = assistantMsg.copyWith(
            content: curText,
            emotion: AiEmotion.explaining,
            isStreaming: true,
          );
          _replaceAssistantInMemory(curMsg);
          if (fromVoice) {
            state = state.copyWith(liveAiSpeechText: curText);
          }
        } else if (ev is AiStreamToolCalls) {
          collectedTools.addAll(ev.calls);
        } else if (ev is AiStreamError) {
          streamError = ev.message;
        }
      }

      // 3. Execute structured tool calls returned by model if any
      if (collectedTools.isNotEmpty && !_taskCancelled && streamError == null) {
        final executedSteps = <AiToolExecutionStep>[];
        state = state.copyWith(isExecutingTask: true, characterEmotion: AiEmotion.focused);

        for (final call in collectedTools) {
          if (_taskCancelled) break;
          if (call.name == 'run_jarvis_task') {
            final jSteps = await _automation.runJarvisUiLoop(
              goal: call.arguments['goal']?.toString() ?? lastUserText,
              startApp: call.arguments['start_app']?.toString(),
              provider: provider,
              apiKey: apiKey,
              modelId: modelId,
              client: _client,
              confirmSensitiveActions: state.settings.confirmSensitiveActions,
              isCancelled: () => _taskCancelled,
              cancelToken: _activeCancelToken,
              onProgress: (steps, label) {
                if (!mounted) return;
                state = state.copyWith(activeTaskLabel: () => label);
                _replaceAssistantInMemory(
                  assistantMsg.copyWith(
                    content: buffer.isEmpty ? label : buffer.toString(),
                    toolSteps: [...executedSteps, ...steps],
                    isStreaming: true,
                  ),
                );
              },
            );
            executedSteps.addAll(jSteps);
            continue;
          }
          if (call.name == 'read_screen' && !state.settings.screenReadAllowed) {
            executedSteps.add(
              AiToolExecutionStep(
                id: call.id,
                toolName: call.name,
                description: 'Read active screen',
                args: call.arguments,
                status: AiToolStepStatus.awaitingConfirmation,
                resultMessage: 'Screen reading requires your explicit permission in AI Settings.',
                needsPermission: true,
              ),
            );
            continue;
          }
          state = state.copyWith(activeTaskLabel: () => 'Running ${call.name}...');
          final step = await _automation.executeToolCall(
            stepId: call.id,
            toolName: call.name,
            args: call.arguments,
            catalogApps: catalogApps,
            confirmSensitiveActions: state.settings.confirmSensitiveActions,
          );
          executedSteps.add(step);
          _replaceAssistantInMemory(
            assistantMsg.copyWith(
              content: buffer.toString(),
              toolSteps: List.unmodifiable(executedSteps),
              isStreaming: true,
            ),
          );
        }
        state = state.copyWith(isExecutingTask: false, activeTaskLabel: () => null);
        await _recordActionLog(lastUserText, executedSteps);

        final needsSynthesis = executedSteps.any((s) =>
            (s.toolName == 'web_search' || s.toolName == 'search_kadakstore_catalog' || s.toolName == 'read_screen') &&
            s.status == AiToolStepStatus.completed);
        if (needsSynthesis && !_taskCancelled) {
          final toolSummaryContext = executedSteps
              .map((s) => '[Tool ${s.toolName} (${s.status.name})]: ${s.resultMessage ?? ''}')
              .join('\n\n');
          final followUpHistory = [
            ...userHistory,
            AiChatMessage(
              id: 'tool_ctx',
              conversationId: conversationId,
              role: 'user',
              content: 'Tool execution results:\n$toolSummaryContext\n\nAnswer the user concisely using these verified tool results.',
              createdAt: DateTime.now().millisecondsSinceEpoch,
            ),
          ];
          await for (final ev in _client.streamCompletion(
            provider: provider,
            apiKey: apiKey,
            modelId: modelId,
            history: followUpHistory,
            systemPrompt: systemPrompt,
            temperature: state.settings.temperature,
            enableTools: false,
            enableGoogleSearchGrounding: false,
            cancelToken: _activeCancelToken,
          )) {
            if (_taskCancelled) break;
            if (ev is AiStreamTextDelta) {
              buffer.write(ev.delta);
              _replaceAssistantInMemory(
                assistantMsg.copyWith(
                  content: buffer.toString(),
                  toolSteps: executedSteps,
                  isStreaming: true,
                ),
              );
            } else if (ev is AiStreamError) {
              streamError = ev.message;
            }
          }
        } else if (buffer.isEmpty && executedSteps.isNotEmpty) {
          buffer.write(
            executedSteps
                .map((s) => s.resultMessage ?? '${s.description}: ${s.status.name}')
                .last,
          );
        }

        final completedMsg = assistantMsg.copyWith(
          content: buffer.toString(),
          toolSteps: executedSteps,
          emotion: AiMoodAnalyzer.inferFromAssistantReply(
            buffer.toString(),
            hadError: streamError != null,
            didExecuteTask: executedSteps.any((s) => s.status == AiToolStepStatus.completed),
          ),
          errorMessage: () => streamError,
          isStreaming: false,
        );
        await _persistAssistantMessage(conversationId, completedMsg, fromVoice: fromVoice);
        return;
      }

      final rawBuf = buffer.toString();
      final finalText = rawBuf.trim().isNotEmpty
          ? rawBuf
          : (_taskCancelled ? '[Generation stopped]' : '');

      if (finalText.isEmpty && streamError == null) {
        streamError = 'Model "$modelId" returned an empty response. Check API quota, model ID, or tap Refresh Models.';
      }
      if (streamError != null) {
        RiddhiDiagnosticsService.warn('provider', 'Completion error ($modelId): $streamError');
      }

      final completedMsg = assistantMsg.copyWith(
        content: finalText,
        emotion: AiMoodAnalyzer.inferFromAssistantReply(finalText, hadError: streamError != null),
        errorMessage: () => streamError,
        isStreaming: false,
      );
      await _persistAssistantMessage(conversationId, completedMsg, fromVoice: fromVoice);
    } catch (e) {
      RiddhiDiagnosticsService.error('provider', 'Turn failed: $e');
      final errMsg = assistantMsg.copyWith(
        content: '',
        errorMessage: () => e.toString(),
        emotion: AiEmotion.confused,
        isStreaming: false,
      );
      await _persistAssistantMessage(conversationId, errMsg, fromVoice: fromVoice);
    } finally {
      if (mounted) {
        // Safety guard: ensure no bubble can stay stuck spinning in `isStreaming: true`.
        final cleaned = state.messages.map((m) {
          if (m.id == assistantMsg.id && m.isStreaming) {
            return m.copyWith(
              isStreaming: false,
              errorMessage: () => m.errorMessage ?? 'Request ended before receiving content.',
              emotion: AiEmotion.confused,
            );
          }
          return m;
        }).toList();
        state = state.copyWith(
          messages: cleaned,
          isGenerating: false,
          isExecutingTask: false,
          activeTaskLabel: () => null,
        );
      }
    }
  }

  Future<void> _persistAssistantMessage(
    String conversationId,
    AiChatMessage msg, {
    required bool fromVoice,
  }) async {
    await _db.upsertAiMessage(msg.toDbRow());
    final previewText = msg.content.isNotEmpty ? msg.content : (msg.errorMessage ?? '');
    final conv = state.conversations.where((c) => c.id == conversationId).firstOrNull;
    if (conv != null) {
      final updatedConv = conv.copyWith(
        lastPreview: previewText.replaceAll('\n', ' ').trim(),
        providerId: state.activeProviderId,
        modelId: msg.modelId,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );
      await _db.upsertAiConversation(updatedConv.toDbRow());
      final list = [...state.conversations];
      final idx = list.indexWhere((c) => c.id == conversationId);
      if (idx >= 0) list[idx] = updatedConv;
      state = state.copyWith(conversations: list);
    }

    _replaceAssistantInMemory(msg);
    state = state.copyWith(
      isGenerating: false,
      characterEmotion: msg.emotion,
      liveAiSpeechText: fromVoice ? msg.content : state.liveAiSpeechText,
    );

    if (fromVoice) {
      if (msg.errorMessage != null && msg.content.isEmpty) {
        state = state.copyWith(
          voiceState: VoiceInteractionState.error,
          voiceError: () => msg.errorMessage,
        );
      } else if (state.settings.autoSpeakVoiceReplies && !state.voiceMuted && msg.content.trim().isNotEmpty) {
        await speakText(msg.content);
      } else {
        state = state.copyWith(voiceState: VoiceInteractionState.completed);
      }
    }
  }

  void _replaceAssistantInMemory(AiChatMessage updated) {
    final next = state.messages.map((m) => m.id == updated.id ? updated : m).toList();
    state = state.copyWith(messages: next);
  }

  Future<void> confirmAndRunToolStep(String messageId, AiToolExecutionStep step, bool approve) async {
    final msgIdx = state.messages.indexWhere((m) => m.id == messageId);
    if (msgIdx == -1) return;
    final msg = state.messages[msgIdx];

    if (!approve) {
      final nextSteps = msg.toolSteps
          .map((s) => s.id == step.id
              ? s.copyWith(status: AiToolStepStatus.cancelled, resultMessage: 'Cancelled by user.')
              : s)
          .toList();
      final updated = msg.copyWith(
        toolSteps: nextSteps,
        content: '${msg.content}\n\n_Action cancelled safely._',
        emotion: AiEmotion.calm,
      );
      _replaceAssistantInMemory(updated);
      await _db.upsertAiMessage(updated.toDbRow());
      return;
    }

    state = state.copyWith(isExecutingTask: true, activeTaskLabel: () => step.description);
    final runningSteps = msg.toolSteps
        .map((s) => s.id == step.id ? s.copyWith(status: AiToolStepStatus.running) : s)
        .toList();
    _replaceAssistantInMemory(msg.copyWith(toolSteps: runningSteps));

    final catalogApps = _ref.read(catalogProvider).allKnownApps;
    final done = await _automation.executeToolCall(
      stepId: step.id,
      toolName: step.toolName,
      args: step.args,
      catalogApps: catalogApps,
      confirmSensitiveActions: false,
    );

    final finalSteps = msg.toolSteps.map((s) => s.id == step.id ? done : s).toList();
    final updated = msg.copyWith(
      toolSteps: finalSteps,
      content: done.resultMessage ?? msg.content,
      emotion: done.status == AiToolStepStatus.completed ? AiEmotion.celebrating : AiEmotion.confused,
    );
    state = state.copyWith(isExecutingTask: false, activeTaskLabel: () => null, characterEmotion: updated.emotion);
    _replaceAssistantInMemory(updated);
    await _db.upsertAiMessage(updated.toDbRow());
    await _recordActionLog(step.description, [done]);
  }

  void stopGeneration() {
    _taskCancelled = true;
    _activeCancelToken?.cancel('Stopped by user');
    _activeCancelToken = null;
    final finalized = state.messages.map((m) {
      if (!m.isStreaming) return m;
      final done = m.copyWith(
        isStreaming: false,
        content: m.content.trim().isEmpty ? '[Stopped by user]' : m.content,
        emotion: AiEmotion.calm,
      );
      unawaited(_db.upsertAiMessage(done.toDbRow()));
      return done;
    }).toList();
    state = state.copyWith(
      messages: finalized,
      isGenerating: false,
      isExecutingTask: false,
      activeTaskLabel: () => null,
      characterEmotion: AiEmotion.calm,
    );
  }

  Future<void> regenerateLastResponse({String? assistantMessageId}) async {
    if (state.isGenerating) return;
    final convId = state.activeConversationId;
    if (convId == null) return;
    final target = assistantMessageId != null
        ? state.messages.where((m) => m.id == assistantMessageId).firstOrNull
        : state.messages.where((m) => m.role == 'assistant').lastOrNull;
    if (target == null) return;

    await _db.deleteAiMessagesAfter(convId, target.createdAt - 1);
    final kept = state.messages.where((m) => m.createdAt < target.createdAt).toList();
    final provider = state.activeProvider;
    final freshAssistant = AiChatMessage(
      id: 'msg_a_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: convId,
      role: 'assistant',
      content: '',
      emotion: AiEmotion.thinking,
      isStreaming: true,
      providerLabel: provider.name,
      modelId: provider.selectedChatModel,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.upsertAiMessage(freshAssistant.toDbRow());
    state = state.copyWith(
      messages: [...kept, freshAssistant],
      isGenerating: true,
      characterEmotion: AiEmotion.thinking,
    );
    await _runAssistantTurn(
      conversationId: convId,
      assistantMsg: freshAssistant,
      fromVoice: state.activeSection == AiAssistantSection.voice,
      modelId: provider.selectedChatModel,
    );
  }

  Future<void> editAndResendUserMessage(String userMessageId, String updatedText) async {
    if (state.isGenerating) return;
    final clean = updatedText.trim();
    if (clean.isEmpty) return;
    final idx = state.messages.indexWhere((m) => m.id == userMessageId);
    if (idx == -1) return;
    final original = state.messages[idx];
    final convId = original.conversationId;

    await _db.deleteAiMessagesAfter(convId, original.createdAt - 1);
    final prefix = state.messages.sublist(0, idx);
    state = state.copyWith(messages: prefix);
    await sendMessage(clean, attachments: original.attachments);
  }

  // ---- Voice Live Controls ----

  Future<void> startVoiceListening() async {
    if (state.voiceState == VoiceInteractionState.speaking) {
      await interruptVoiceSpeech();
    }
    var granted = state.permissions.microphone;
    if (!granted) {
      granted = await requestPermission('microphone');
      if (!granted) {
        state = state.copyWith(
          voiceState: VoiceInteractionState.error,
          characterEmotion: AiEmotion.confused,
          voiceError: () => 'Microphone permission is required for voice conversations.',
        );
        return;
      }
    }
    if (state.settings.wakeWordEnabled) {
      await _wakeWordService.pauseForActiveSpeech();
    }
    final locale = state.settings.speechLanguage == 'auto' ? null : state.settings.speechLanguage;
    state = state.copyWith(
      liveTranscript: '',
      voiceError: () => null,
      voicePaused: false,
      voiceState: VoiceInteractionState.listening,
      characterEmotion: AiEmotion.listening,
    );
    final res = await _bridge.startListening(locale: locale);
    if (res['ok'] != true) {
      state = state.copyWith(
        voiceState: VoiceInteractionState.error,
        characterEmotion: AiEmotion.confused,
        voiceError: () => res['error']?.toString() ?? 'Could not start speech recognizer.',
      );
      if (state.settings.wakeWordEnabled) {
        await _wakeWordService.resumeAfterSpeech();
      }
    }
  }

  Future<void> stopVoiceListening() async {
    await _bridge.stopListening();
  }

  Future<void> cancelVoiceSession() async {
    _taskCancelled = true;
    _activeCancelToken?.cancel('Voice session cancelled');
    _activeCancelToken = null;
    await _bridge.cancelListening();
    await _voiceEngine.stop();
    final finalized = state.messages.map((m) {
      if (!m.isStreaming) return m;
      final done = m.copyWith(
        isStreaming: false,
        content: m.content.trim().isEmpty ? '[Voice session stopped]' : m.content,
      );
      unawaited(_db.upsertAiMessage(done.toDbRow()));
      return done;
    }).toList();
    state = state.copyWith(
      messages: finalized,
      isGenerating: false,
      isExecutingTask: false,
      activeTaskLabel: () => null,
      voiceState: VoiceInteractionState.idle,
      characterEmotion: AiEmotion.calm,
      voiceAudioLevel: 0.0,
      liveTranscript: '',
    );
    if (state.settings.wakeWordEnabled) {
      await _wakeWordService.resumeAfterSpeech();
    }
  }

  Future<void> interruptVoiceSpeech() async {
    await _voiceEngine.stop();
    state = state.copyWith(
      voiceState: VoiceInteractionState.interrupted,
      characterEmotion: AiEmotion.surprised,
      voiceAudioLevel: 0.0,
    );
  }

  void toggleVoiceMute() {
    final nextMuted = !state.voiceMuted;
    if (nextMuted) {
      unawaited(_voiceEngine.stop());
    }
    state = state.copyWith(voiceMuted: nextMuted);
  }

  Future<void> togglePauseVoice() async {
    final nextPaused = !state.voicePaused;
    if (nextPaused) {
      await _bridge.cancelListening();
      await _voiceEngine.stop();
      state = state.copyWith(
        voicePaused: true,
        voiceState: VoiceInteractionState.idle,
        voiceAudioLevel: 0.0,
      );
    } else {
      state = state.copyWith(voicePaused: false);
      await startVoiceListening();
    }
  }

  Future<void> _handleVoiceTranscriptCompleted(String text) async {
    await sendMessage(text, fromVoice: true);
  }

  Future<void> speakText(String rawText) async {
    if (state.voiceMuted) return;
    final cleanSpeech = RiddhiVoiceEngine.cleanTextForSpeech(rawText);
    if (cleanSpeech.isEmpty) return;

    if (state.settings.wakeWordEnabled) {
      await _wakeWordService.pauseForActiveSpeech();
    }

    state = state.copyWith(
      liveAiSpeechText: cleanSpeech,
      voiceState: VoiceInteractionState.speaking,
      characterEmotion: AiEmotion.speaking,
      voiceError: () => null,
    );

    final res = await _voiceEngine.speak(
      rawText: rawText,
      settings: state.settings,
    );
    if (!mounted) return;
    if (res.ok) {
      state = state.copyWith(activeVoiceEngineLabel: res.engineUsed);
    } else if (res.engineUsed != 'interrupted') {
      state = state.copyWith(
        voiceState: VoiceInteractionState.error,
        characterEmotion: AiEmotion.confused,
        voiceAudioLevel: 0.0,
        voiceError: () => res.error ?? 'Could not speak reply. Check Media Volume or Voice Packs.',
      );
      if (state.settings.wakeWordEnabled) {
        await _wakeWordService.resumeAfterSpeech();
      }
    }
  }

  Future<void> testVoiceSpeaker() async {
    await speakText(
      'Namaste! Main ${state.settings.assistantName} hoon, aapki JARVIS AI assistant. Meri aawaz bilkul natural aur clear chal rahi hai!',
    );
  }

  Future<void> _recordActionLog(String command, List<AiToolExecutionStep> steps) async {
    final allOk = steps.every((s) => s.status == AiToolStepStatus.completed);
    final entry = AiActionLogEntry(
      id: 'act_${DateTime.now().microsecondsSinceEpoch}',
      commandText: command,
      steps: steps,
      status: allOk ? 'completed' : 'partial',
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.insertAiActionLog(entry.toDbRow());
    state = state.copyWith(actionLogs: [entry, ...state.actionLogs.take(49)]);
  }

  String _buildSystemPrompt({required bool fromVoice}) {
    final s = state.settings;
    final buf = StringBuffer();
    buf.writeln(
      'You are ${s.assistantName} AI (also responds to Riddhi / Ridhi), an intelligent, confident, warm, and slightly witty JARVIS-style personal Android assistant inside KadakStore OSS (by Rohit Saini / TechKadak).',
    );
    buf.writeln(
      'Match the user\'s language naturally (English, Hindi in Devanagari, or Hinglish). If the user speaks Hindi, using clean Devanagari helps Hindi neural voices pronounce every word naturally.',
    );
    switch (s.responseStyle) {
      case RiddhiResponseStyle.concise:
        buf.writeln('Response style: Concise & crisp (1-3 tight sentences by default unless deeper steps are requested).');
        break;
      case RiddhiResponseStyle.balanced:
        buf.writeln('Response style: Balanced conversational detail with helpful clarity.');
        break;
      case RiddhiResponseStyle.detailed:
        buf.writeln('Response style: Comprehensive, structured, thorough explanations.');
        break;
    }
    if (fromVoice) {
      buf.writeln(
        'This turn is a LIVE VOICE conversation: avoid markdown formatting clutter so natural speech flows smoothly.',
      );
    }
    if (s.deviceAutomationEnabled) {
      buf.writeln(
        'You have approved Android JARVIS automation tools: run_jarvis_task (full autonomous UI screen-reader loop to open any app, read buttons, type search queries, tap Play, or configure Alarms/Settings), launch_app, scroll_screen, tap_element, search_in_app, navigate_device, open_settings, set_timer, create_reminder, read_screen, search_kadakstore_catalog, web_search. Use run_jarvis_task whenever a user wants multi-step control inside YouTube, Clock/Alarm, or other apps. Never pretend an action succeeded if permission is missing or a step fails.',
      );
    }
    if (s.memoryEnabled) {
      final activeMems = state.memories.where((m) => m.enabled).take(12).toList();
      if (activeMems.isNotEmpty) {
        buf.writeln('\nUser Preferences & Approved Memory:');
        for (final m in activeMems) {
          buf.writeln('- [${m.category}] ${m.content}');
        }
      }
    }
    if (s.customSystemPrompt.trim().isNotEmpty) {
      buf.writeln('\nCustom Instructions:\n${s.customSystemPrompt.trim()}');
    }
    return buf.toString();
  }

  @override
  void dispose() {
    for (final sub in _packSubs.values) {
      sub.cancel();
    }
    _packSubs.clear();
    _voiceEngine.disposeWorker();
    unawaited(_wakeWordService.stop());
    _voiceSub?.cancel();
    _ttsDecayTimer?.cancel();
    _activeCancelToken?.cancel();
    super.dispose();
  }
}

final aiAssistantProvider = StateNotifierProvider<AiAssistantController, AiAssistantState>((ref) {
  return AiAssistantController(
    ref: ref,
    db: ref.watch(localDbProvider),
  );
});
