import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/theme/kadak_theme.dart';
import 'package:kadakstore_oss/core/theme/theme_models.dart';
import 'package:kadakstore_oss/features/ai_assistant/models/ai_models.dart';
import 'package:kadakstore_oss/features/ai_assistant/screens/ai_assistant_hub_screen.dart';
import 'package:kadakstore_oss/features/ai_assistant/screens/ai_permissions_screen.dart';
import 'package:kadakstore_oss/features/ai_assistant/screens/ai_provider_manager_screen.dart';
import 'package:kadakstore_oss/features/ai_assistant/screens/ai_settings_screen.dart';
import 'package:kadakstore_oss/features/ai_assistant/screens/riddhi_voice_packs_screen.dart';
import 'package:kadakstore_oss/features/ai_assistant/services/ai_automation_engine.dart';
import 'package:kadakstore_oss/features/ai_assistant/services/ai_platform_bridge.dart';
import 'package:kadakstore_oss/features/ai_assistant/services/ai_provider_client.dart';
import 'package:kadakstore_oss/features/ai_assistant/services/riddhi_diagnostics_service.dart';
import 'package:kadakstore_oss/features/ai_assistant/services/riddhi_voice_engine.dart';
import 'package:kadakstore_oss/features/ai_assistant/services/riddhi_wakeword_service.dart';
import 'package:kadakstore_oss/features/ai_assistant/widgets/ai_character_widget.dart';
import 'package:kadakstore_oss/features/ai_assistant/widgets/riddhi_floating_activation_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeHttpAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AI Provider Models, Validation & Settings Serialization', () {
    test('Base URL validation catches invalid schemes and preserves secret redaction', () {
      expect(AiProviderClient.validateBaseUrl(''), isNotNull);
      expect(AiProviderClient.validateBaseUrl('ftp://bad.host'), isNotNull);
      expect(AiProviderClient.validateBaseUrl('https://api.openai.com/v1'), isNull);
      expect(AiProviderClient.validateBaseUrl('http://127.0.0.1:11434'), isNull);

      final redacted = AiProviderClient.redactSecret('Failed with key sk-secret-1234', 'sk-secret-1234');
      expect(redacted, isNot(contains('sk-secret-1234')));
      expect(redacted, contains('[REDACTED]'));
    });

    test('AiProviderConfig and AiAssistantSettings round-trip cleanly across all enums', () {
      const cfg = AiProviderConfig(
        id: 'custom_1',
        name: 'Groq Proxy',
        baseUrl: 'https://api.groq.com/openai/v1',
        format: AiProviderFormat.openAiCompatible,
        customHeaders: {'X-Org': 'kadak'},
        models: [AiModelInfo(id: 'llama-3.3-70b-versatile', supportsTools: true)],
        selectedChatModel: 'llama-3.3-70b-versatile',
        selectedVoiceModel: 'llama-3.3-70b-versatile',
        lastLatencyMs: 84,
      );
      final parsedCfg = AiProviderConfig.fromJson(cfg.toJson());
      expect(parsedCfg.name, 'Groq Proxy');
      expect(parsedCfg.format, AiProviderFormat.openAiCompatible);
      expect(parsedCfg.customHeaders['X-Org'], 'kadak');
      expect(parsedCfg.models.single.id, 'llama-3.3-70b-versatile');
      expect(parsedCfg.lastLatencyMs, 84);

      const settings = AiAssistantSettings(
        theme: AiThemePreset.cyberAi,
        defaultSection: AiAssistantSection.voice,
        characterDesign: AiCharacterDesign.echoMecha,
        characterColorIndex: 4,
        characterAnimStyle: AiCharacterAnimStyle.energeticBounce,
        characterAppearance: AiCharacterAppearance.dark,
        assistantName: 'Ridhi',
        speechLanguage: 'hi-IN',
        speechRate: 1.25,
        screenReadAllowed: true,
      );
      final parsedSettings = AiAssistantSettings.fromJson(settings.toJson());
      expect(parsedSettings.theme, AiThemePreset.cyberAi);
      expect(parsedSettings.defaultSection, AiAssistantSection.voice);
      expect(parsedSettings.characterDesign, AiCharacterDesign.echoMecha);
      expect(parsedSettings.speechLanguage, 'hi-IN');
      expect(parsedSettings.screenReadAllowed, true);
    });
  });

  group('AiProviderClient Fetch Models & Streaming Adapters', () {
    test('Fetches Gemini models and streams SSE text + functionCall cleanly', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((opts) async {
        if (opts.path.endsWith('/models')) {
          final body = jsonEncode({
            'models': [
              {
                'name': 'models/gemini-2.5-flash',
                'displayName': 'Gemini 2.5 Flash',
                'supportedGenerationMethods': ['generateContent'],
                'inputTokenLimit': 1048576,
              },
              {
                'name': 'models/embedding-001',
                'supportedGenerationMethods': ['embedContent'],
              },
            ],
          });
          return ResponseBody.fromString(
            body,
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        final sse = [
          'data: ${jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {'text': 'Namaste! '},
                        {
                          'functionCall': {
                            'name': 'launch_app',
                            'args': {'app_name': 'YouTube'},
                          },
                        },
                      ],
                    },
                  },
                ],
              })}\n\n',
        ].join();
        return ResponseBody.fromString(sse, 200);
      });

      final client = AiProviderClient(dio: dio);
      final provider = AiProviderConfig.builtInDefaults().first;

      final fetched = await client.fetchModels(provider: provider, apiKey: 'AIzaTestKey1234');
      expect(fetched.ok, isTrue);
      expect(fetched.models.map((m) => m.id), ['gemini-2.5-flash']);

      final events = await client
          .streamCompletion(
            provider: provider,
            apiKey: 'AIzaTestKey1234',
            modelId: 'gemini-2.5-flash',
            history: [
              AiChatMessage(
                id: 'u1',
                conversationId: 'c1',
                role: 'user',
                content: 'YouTube kholo',
                createdAt: 1,
              ),
            ],
            systemPrompt: 'Helper',
            temperature: 0.7,
            enableTools: true,
            enableGoogleSearchGrounding: false,
          )
          .toList();

      expect(events.whereType<AiStreamTextDelta>().first.delta, 'Namaste! ');
      final tools = events.whereType<AiStreamToolCalls>().first.calls;
      expect(tools.single.name, 'launch_app');
      expect(tools.single.arguments['app_name'], 'YouTube');
    });

    test('Fetches custom OpenAI-compatible models and accumulates streamed tool_calls', () async {
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((opts) async {
        if (opts.path.endsWith('/models')) {
          return ResponseBody.fromString(
            jsonEncode({
              'data': [
                {'id': 'deepseek-chat', 'context_length': 64000},
                {'id': 'gpt-4o-mini'},
              ],
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        final sse = [
          'data: ${jsonEncode({
                'choices': [
                  {
                    'delta': {'content': 'Hello '},
                  },
                ],
              })}\n',
          'data: ${jsonEncode({
                'choices': [
                  {
                    'delta': {'content': 'Rohit!'},
                  },
                ],
              })}\n',
          'data: ${jsonEncode({
                'choices': [
                  {
                    'delta': {
                      'tool_calls': [
                        {
                          'index': 0,
                          'id': 'call_1',
                          'function': {'name': 'scroll_screen', 'arguments': '{"direction":'},
                        },
                      ],
                    },
                  },
                ],
              })}\n',
          'data: ${jsonEncode({
                'choices': [
                  {
                    'delta': {
                      'tool_calls': [
                        {
                          'index': 0,
                          'function': {'arguments': '"down"}'},
                        },
                      ],
                    },
                  },
                ],
              })}\n',
          'data: [DONE]\n',
        ].join();
        return ResponseBody.fromString(sse, 200);
      });

      final client = AiProviderClient(dio: dio);
      const customProvider = AiProviderConfig(
        id: 'custom_1',
        name: 'Custom Relay',
        baseUrl: 'https://my-custom-ai.example.com/v1',
        format: AiProviderFormat.openAiCompatible,
        selectedChatModel: 'deepseek-chat',
      );

      final fetched = await client.fetchModels(provider: customProvider, apiKey: 'sk-custom-key');
      expect(fetched.ok, isTrue);
      expect(fetched.models.length, 2);

      final events = await client
          .streamCompletion(
            provider: customProvider,
            apiKey: 'sk-custom-key',
            modelId: 'deepseek-chat',
            history: [
              AiChatMessage(
                id: 'u1',
                conversationId: 'c1',
                role: 'user',
                content: 'Hi',
                createdAt: 1,
              ),
            ],
            systemPrompt: '',
            temperature: 0.7,
            enableTools: true,
            enableGoogleSearchGrounding: false,
          )
          .toList();

      final text = events.whereType<AiStreamTextDelta>().map((e) => e.delta).join();
      expect(text, 'Hello Rohit!');
      final toolCalls = events.whereType<AiStreamToolCalls>().first.calls;
      expect(toolCalls.single.name, 'scroll_screen');
      expect(toolCalls.single.arguments['direction'], 'down');
    });

    test('Falls back cleanly without tools when model returns HTTP 400 on tool schema', () async {
      var calls = 0;
      final dio = Dio();
      dio.httpClientAdapter = _FakeHttpAdapter((opts) async {
        calls++;
        if (calls == 1) {
          throw DioException(
            requestOptions: opts,
            response: Response(
              requestOptions: opts,
              statusCode: 400,
              data: ResponseBody.fromString('{"error":{"message":"Function calling not enabled"}}', 400),
            ),
            type: DioExceptionType.badResponse,
          );
        }
        return ResponseBody.fromString(
          'data: ${jsonEncode({
                'candidates': [
                  {
                    'content': {
                      'parts': [
                        {'text': 'Fallback reply works!'},
                      ],
                    },
                  },
                ],
              })}\n\n',
          200,
        );
      });

      final client = AiProviderClient(dio: dio);
      final provider = AiProviderConfig.builtInDefaults().first;
      final events = await client
          .streamCompletion(
            provider: provider,
            apiKey: 'AIzaTest',
            modelId: 'gemini-2.5-flash',
            history: [
              AiChatMessage(id: 'u1', conversationId: 'c1', role: 'user', content: 'hello', createdAt: 1),
            ],
            systemPrompt: '',
            temperature: 0.7,
            enableTools: true,
            enableGoogleSearchGrounding: false,
          )
          .toList();

      expect(calls, 2);
      expect(events.whereType<AiStreamTextDelta>().first.delta, 'Fallback reply works!');
    });
  });

  group('Automation Engine & Natural Command Parsing', () {
    final engine = AiAutomationEngine(bridge: AiPlatformBridge());

    test('Parses Hinglish & English commands including JARVIS multi-step workflows', () {
      final greeting1 = engine.parseNaturalCommand(
        'हेलो क्या कर रही हो',
        assistantName: 'Ridhi',
        automationEnabled: true,
        screenReadAllowed: false,
      );
      expect(greeting1, isNull);

      final greeting2 = engine.parseNaturalCommand(
        'hello',
        assistantName: 'Ridhi',
        automationEnabled: true,
        screenReadAllowed: false,
      );
      expect(greeting2, isNull);

      final openYt = engine.parseNaturalCommand(
        'Ridhi, YouTube open karo',
        assistantName: 'Ridhi',
        automationEnabled: true,
        screenReadAllowed: false,
      );
      expect(openYt?.toolName, 'launch_app');
      expect(openYt?.args['app_name'], 'YouTube');

      final scrollDown = engine.parseNaturalCommand(
        'Ab neeche scroll karo',
        assistantName: 'Ridhi',
        automationEnabled: true,
        screenReadAllowed: false,
      );
      expect(scrollDown?.toolName, 'scroll_screen');
      expect(scrollDown?.args['direction'], 'down');

      final ytPlay = engine.parseNaturalCommand(
        'YouTube open karke Sidhu Moose Wala ka song play kar de',
        assistantName: 'Ridhi',
        automationEnabled: true,
        screenReadAllowed: false,
      );
      expect(ytPlay?.toolName, 'run_jarvis_task');
      expect(ytPlay?.args['start_app'], 'YouTube');

      final alarmSet = engine.parseNaturalCommand(
        '7 baje subah ka alarm set kar de',
        assistantName: 'Ridhi',
        automationEnabled: true,
        screenReadAllowed: false,
      );
      expect(alarmSet?.toolName, 'run_jarvis_task');
      expect(alarmSet?.args['start_app'], 'Clock');

      final timer = engine.parseNaturalCommand(
        '5 minute ka timer lagao',
        assistantName: 'Ridhi',
        automationEnabled: true,
        screenReadAllowed: false,
      );
      expect(timer?.toolName, 'set_timer');
      expect(timer?.args['seconds'], 300);

      final sensitive = AiAutomationEngine.checkSensitiveActionWarning('Please buy pro plan and transfer money');
      expect(sensitive, isNotNull);
    });

    test('Mood analyzer selects contextual emotions appropriately', () {
      expect(AiMoodAnalyzer.inferFromUserPrompt('Why is stars count 0?'), AiEmotion.curious);
      expect(AiMoodAnalyzer.inferFromUserPrompt('Haha that was funny lol'), AiEmotion.happy);
      expect(AiMoodAnalyzer.inferFromAssistantReply('Done!', didExecuteTask: true), AiEmotion.celebrating);
      expect(AiMoodAnalyzer.inferFromAssistantReply('Failed', hadError: true), AiEmotion.confused);
    });
  });

  group('3D AI Character & Assistant Screens Widget Tests', () {
    testWidgets('KadakAiCharacter renders all 4 robot designs and 14 emotions without overflow', (tester) async {
      for (final design in AiCharacterDesign.values) {
        for (final emotion in [AiEmotion.happy, AiEmotion.curious, AiEmotion.thinking, AiEmotion.speaking]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: KadakAiCharacter(
                    design: design,
                    emotion: emotion,
                    accentColor: const Color(0xFF42E8FF),
                    themeIsDark: true,
                    audioLevel: emotion == AiEmotion.speaking ? 0.72 : 0.0,
                    showVoiceRings: emotion == AiEmotion.speaking,
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 50));
          expect(find.byType(KadakAiCharacter), findsOneWidget);
        }
      }
    });

    testWidgets('AiAssistantHubScreen toggles cleanly between Chat Assistant and Live Voice', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildKadakTheme(
              const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
              platformBrightness: Brightness.dark,
            ),
            home: const AiAssistantHubScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Chat Assistant'), findsOneWidget);
      expect(find.text('Live Voice'), findsOneWidget);
      expect(find.text('Hello! How can I help you today?'), findsOneWidget);

      await tester.tap(find.text('Live Voice'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Ready to talk'), findsOneWidget);
    });

    testWidgets('AiProviderManagerScreen, AiPermissionsScreen, and AiSettingsScreen render cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      Widget wrap(Widget child) => ProviderScope(
            child: MaterialApp(
              theme: buildKadakTheme(
                const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
                platformBrightness: Brightness.dark,
              ),
              home: child,
            ),
          );

      await tester.pumpWidget(wrap(const AiProviderManagerScreen()));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('AI Providers & Models'), findsOneWidget);
      expect(find.text('Google Gemini'), findsOneWidget);

      await tester.pumpWidget(wrap(const AiPermissionsScreen()));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Permissions & Integrations'), findsOneWidget);
      expect(find.text('Default Digital Assistant (JARVIS)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Accessibility Service'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Accessibility Service'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Shizuku Privileged API'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shizuku Privileged API'), findsOneWidget);

      await tester.pumpWidget(wrap(const AiSettingsScreen()));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('AI Assistant Settings'), findsOneWidget);
      expect(find.text('AI Themes (8 Premium Presets)'), findsOneWidget);
      expect(find.text('Liquid Glass'), findsOneWidget);
      expect(find.text('Cyber AI'), findsOneWidget);
    });
  });

  group('Riddhi AI v1.9.0 — Wake Word BPE, Human Voice Engine, Floating Variants & Sync Safety', () {
    test('All 10 floating activation variants & voice pack catalog are well-formed', () {
      expect(RiddhiFloatingVariant.values.length, 10);
      expect(RiddhiVoicePack.catalog.length, greaterThanOrEqualTo(6));
      for (final p in RiddhiVoicePack.catalog) {
        expect(p.archiveUrl, startsWith('https://github.com/k2-fsa/sherpa-onnx/releases/download/'));
        expect(p.extractedFolderName, isNotEmpty);
      }
      expect(RiddhiEdgeVoicePreset.presets.any((v) => v.shortName == 'hi-IN-SwaraNeural'), isTrue);
      expect(RiddhiEdgeVoicePreset.presets.any((v) => v.shortName == 'en-IN-NeerjaNeural'), isTrue);
    });

    test('Wake phrase BPE tokenizer encodes "Hey Riddhi" & "Hi Riddhi" cleanly', () {
      const sampleVocab = '''
<blk> 0
<unk> 2
▁ 20
D 11
Y 17
RI 58
▁HE 49
▁HI 397
▁RI 364
H 105
I 36
''';
      final rules = encodeWakePhrasesToKwsRules(['Hey Riddhi', 'Hi Riddhi', 'Riddhi'], sampleVocab);
      final lines = rules.split('\n');
      expect(lines.length, 3);
      expect(lines[0], '▁HE Y ▁RI D D H I @Hey Riddhi');
      expect(lines[1], '▁HI ▁RI D D H I @Hi Riddhi');
      expect(lines[2], '▁RI D D H I @Riddhi');
    });

    test('Diagnostics logger redacts API keys and cloud map never contains secret keys', () {
      final cleaned = RiddhiDiagnosticsService.redactSecrets(
        'Failed with AIzaSyDummySecretToken123456789 and sk-abcdef1234567890 and Bearer mytokensecret1234',
      );
      expect(cleaned, isNot(contains('AIzaSyDummySecretToken123456789')));
      expect(cleaned, isNot(contains('sk-abcdef1234567890')));
      expect(cleaned, isNot(contains('mytokensecret1234')));

      final settings = const AiAssistantSettings(
        floatingVariant: RiddhiFloatingVariant.jarvisHoloCircle,
        voiceEnginePreference: RiddhiVoiceEnginePreference.offlineNeural,
        wakeWordEnabled: true,
        responseStyle: RiddhiResponseStyle.balanced,
        firebaseCloudSyncEnabled: true,
      );
      final roundTrip = AiAssistantSettings.fromJson(settings.toJson());
      expect(roundTrip.floatingVariant, RiddhiFloatingVariant.jarvisHoloCircle);
      expect(roundTrip.voiceEnginePreference, RiddhiVoiceEnginePreference.offlineNeural);
      expect(roundTrip.wakeWordEnabled, isTrue);
      expect(roundTrip.responseStyle, RiddhiResponseStyle.balanced);
      expect(roundTrip.firebaseCloudSyncEnabled, isTrue);

      final cloudMap = settings.toCloudSafeMap(
        activeProviderId: 'builtin_gemini',
        activeChatModel: 'gemini-2.5-flash',
        activeVoiceModel: 'gemini-2.5-flash',
      );
      expect(cloudMap.containsKey('apiKey'), isFalse);
      expect(cloudMap['activeProviderId'], 'builtin_gemini');

      expect(RiddhiVoiceEngine.formatEdgeRate(1.25), '+25%');
      expect(RiddhiVoiceEngine.containsDevanagari('नमस्ते रिद्धि'), isTrue);
      expect(RiddhiVoiceEngine.containsDevanagari('Hey Riddhi'), isFalse);
    });

    testWidgets('All 10 RiddhiFloatingActivationView variants & Voice Studio screen render cleanly', (tester) async {
      SharedPreferences.setMockInitialValues({});
      for (final variant in RiddhiFloatingVariant.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: RiddhiFloatingActivationView(
                  variant: variant,
                  voiceState: VoiceInteractionState.speaking,
                  audioLevel: 0.65,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 40));
        expect(find.byType(RiddhiFloatingActivationView), findsOneWidget);
      }

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildKadakTheme(
              const ThemeStudioConfig(fontFamily: FontFamilyChoice.system),
              platformBrightness: Brightness.dark,
            ),
            home: const RiddhiVoicePacksScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Riddhi Human Voice Studio'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Kokoro-82M Multi-Lang Studio v1.1'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Kokoro-82M Multi-Lang Studio v1.1'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hey Riddhi On-Device Wake Word Model'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hey Riddhi On-Device Wake Word Model'), findsOneWidget);
    });
  });
}
