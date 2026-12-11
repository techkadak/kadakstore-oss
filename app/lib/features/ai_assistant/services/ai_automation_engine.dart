import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/models/models.dart';
import '../models/ai_models.dart';
import 'ai_platform_bridge.dart';
import 'ai_provider_client.dart';

class PlannedDeviceCommand {
  final String toolName;
  final Map<String, dynamic> args;
  final String humanSummary;
  final bool requiresConfirmation;
  final String? confirmationReason;

  const PlannedDeviceCommand({
    required this.toolName,
    required this.args,
    required this.humanSummary,
    this.requiresConfirmation = false,
    this.confirmationReason,
  });
}

class AiMoodAnalyzer {
  static AiEmotion inferFromUserPrompt(String text) {
    final q = text.toLowerCase();
    if (q.contains('haha') || q.contains('lol') || q.contains('joke') || q.contains('funny') || q.contains('maza')) {
      return AiEmotion.happy;
    }
    if (q.contains('error') || q.contains('crash') || q.contains('broken') || q.contains('fail') || q.contains('sad')) {
      return AiEmotion.serious;
    }
    if (q.contains('why') || q.contains('how') || q.contains('kya') || q.contains('kaise') || q.contains('?')) {
      return AiEmotion.curious;
    }
    if (q.contains('code') || q.contains('architecture') || q.contains('algorithm') || q.contains('debug')) {
      return AiEmotion.thinking;
    }
    if (q.contains('wow') || q.contains('awesome') || q.contains('amazing') || q.contains('kadak')) {
      return AiEmotion.excited;
    }
    return AiEmotion.focused;
  }

  static AiEmotion inferFromAssistantReply(String reply, {bool hadError = false, bool didExecuteTask = false}) {
    if (hadError) return AiEmotion.confused;
    if (didExecuteTask) return AiEmotion.celebrating;
    final low = reply.toLowerCase();
    if (low.contains('sorry') || low.contains('unfortunately') || low.contains('cannot') || low.contains('disabled')) {
      return AiEmotion.serious;
    }
    if (low.contains('congrat') || low.contains('done!') || low.contains('opened ') || low.contains('completed') || low.contains('playing')) {
      return AiEmotion.celebrating;
    }
    if (low.contains('```') || low.contains('step 1') || low.contains('1.') || low.contains('because')) {
      return AiEmotion.explaining;
    }
    if (low.contains('!') && (low.contains('great') || low.contains('awesome') || low.contains('glad'))) {
      return AiEmotion.happy;
    }
    if (low.contains('?') && low.length < 180) {
      return AiEmotion.curious;
    }
    return AiEmotion.calm;
  }
}

class AiAutomationEngine {
  final AiPlatformBridge _bridge;
  final Dio _dio;

  AiAutomationEngine({
    required AiPlatformBridge bridge,
    Dio? dio,
  })  : _bridge = bridge,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 15),
              ),
            );

  static String? checkSensitiveActionWarning(String input) {
    final q = input.toLowerCase();
    final sensitive = [
      'buy ',
      'purchase',
      'pay ',
      'payment',
      'transfer money',
      'upi',
      'send message',
      'whatsapp bhejo',
      'message bhejo',
      'delete all',
      'uninstall',
      'factory reset',
      'change password',
    ];
    for (final k in sensitive) {
      if (q.contains(k)) {
        return 'Safety confirmation required before running action involving "$k".';
      }
    }
    return null;
  }

  PlannedDeviceCommand? parseNaturalCommand(
    String rawText, {
    required String assistantName,
    required bool automationEnabled,
    required bool screenReadAllowed,
  }) {
    if (!automationEnabled) return null;
    var text = rawText.trim();
    if (text.isEmpty) return null;

    final wakeEscaped = RegExp.escape(assistantName.trim());
    if (wakeEscaped.isNotEmpty) {
      text = text.replaceFirst(RegExp('^$wakeEscaped[,:\\s]+', caseSensitive: false), '').trim();
    }
    final low = text.toLowerCase();
    final safetyReason = checkSensitiveActionWarning(low);

    // 1. Autonomous JARVIS multi-step UI goals:
    //    - "YouTube open karke Sidhu Moose Wala ka song play kar de"
    //    - "Open YouTube and play Arijit Singh song"
    //    - "7 baje ka alarm set kar de" / "Set an alarm for 6:30 AM" / "Clock open karke alarm set kar"
    //    - Any "<App> open karke / kholo aur ... <action>"
    final isYouTubeGoal = low.contains('youtube') &&
        (low.contains('play') ||
            low.contains('baja') ||
            low.contains('chala') ||
            low.contains('sun') ||
            low.contains('search') ||
            low.contains('song') ||
            low.contains('video'));
    if (isYouTubeGoal) {
      return PlannedDeviceCommand(
        toolName: 'run_jarvis_task',
        args: {'goal': text, 'start_app': 'YouTube'},
        humanSummary: 'JARVIS YouTube Task: $text',
        requiresConfirmation: safetyReason != null,
        confirmationReason: safetyReason,
      );
    }

    final isAlarmGoal = low.contains('alarm');
    if (isAlarmGoal) {
      return PlannedDeviceCommand(
        toolName: 'run_jarvis_task',
        args: {'goal': text, 'start_app': 'Clock'},
        humanSummary: 'JARVIS Clock Alarm: $text',
        requiresConfirmation: safetyReason != null,
        confirmationReason: safetyReason,
      );
    }

    final multiStepEn = RegExp(
      r'^(?:open|launch)\s+([a-z0-9\s._-]{2,30}?)\s+(?:and|then)\s+(.+)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (multiStepEn != null) {
      final app = multiStepEn.group(1)!.trim();
      return PlannedDeviceCommand(
        toolName: 'run_jarvis_task',
        args: {'goal': text, 'start_app': app},
        humanSummary: 'JARVIS Multi-Step ($app): $text',
        requiresConfirmation: safetyReason != null,
        confirmationReason: safetyReason,
      );
    }

    final multiStepHi = RegExp(
      r'^([a-z0-9\s._-]{2,30}?)\s+(?:kholo|khol\s*ke|open\s*karke|open\s*karo|chalu\s*karke)\s+(?:aur|or|phir|se|pe|mein|me|ka|ki)?\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (multiStepHi != null) {
      final app = multiStepHi.group(1)!.trim();
      final rest = multiStepHi.group(2)!.trim();
      if (rest.isNotEmpty &&
          !low.contains('kar rahi') &&
          !low.contains('kar rahe') &&
          !low.contains('kya ')) {
        return PlannedDeviceCommand(
          toolName: 'run_jarvis_task',
          args: {'goal': text, 'start_app': app},
          humanSummary: 'JARVIS Multi-Step ($app): $text',
          requiresConfirmation: safetyReason != null,
          confirmationReason: safetyReason,
        );
      }
    }

    // 2. Scroll up/down
    if (RegExp(r'\b(scroll\s*down|neeche\s*scroll|niche\s*scroll|down\s*scroll)\b', caseSensitive: false).hasMatch(low)) {
      return PlannedDeviceCommand(
        toolName: 'scroll_screen',
        args: const {'direction': 'down'},
        humanSummary: 'Scroll screen down',
        requiresConfirmation: safetyReason != null,
        confirmationReason: safetyReason,
      );
    }
    if (RegExp(r'\b(scroll\s*up|upar\s*scroll|oopar\s*scroll|up\s*scroll)\b', caseSensitive: false).hasMatch(low)) {
      return PlannedDeviceCommand(
        toolName: 'scroll_screen',
        args: const {'direction': 'up'},
        humanSummary: 'Scroll screen up',
        requiresConfirmation: safetyReason != null,
        confirmationReason: safetyReason,
      );
    }

    // 3. Global device navigation
    if (RegExp(r'^(?:go\s*)?back(?:\s*(?:jao|karo))?$', caseSensitive: false).hasMatch(low)) {
      return const PlannedDeviceCommand(
        toolName: 'navigate_device',
        args: {'action': 'back'},
        humanSummary: 'Navigate Back',
      );
    }
    if (RegExp(r'^(?:go\s*(?:to\s*)?)?home(?:\s*screen)?(?:\s*(?:jao|pe\s*jao|kholo))?$', caseSensitive: false).hasMatch(low)) {
      return const PlannedDeviceCommand(
        toolName: 'navigate_device',
        args: {'action': 'home'},
        humanSummary: 'Return to Home Screen',
      );
    }
    if (low.contains('recent apps') || low == 'recents') {
      return const PlannedDeviceCommand(
        toolName: 'navigate_device',
        args: {'action': 'recents'},
        humanSummary: 'Open Recent Apps',
      );
    }

    // 4. Settings shortcuts
    final settingsMap = <String, String>{
      'wifi setting': 'wifi',
      'wi-fi setting': 'wifi',
      'bluetooth setting': 'bluetooth',
      'display setting': 'display',
      'sound setting': 'sound',
      'storage setting': 'storage',
      'accessibility setting': 'accessibility',
      'battery setting': 'battery',
      'android setting': 'main',
      'phone setting': 'main',
    };
    for (final entry in settingsMap.entries) {
      if (low.contains(entry.key) || (low.contains('settings') && (low.contains('open') || low.contains('kholo') || low.contains('go to')))) {
        final section = low.contains('wifi')
            ? 'wifi'
            : low.contains('bluetooth')
                ? 'bluetooth'
                : low.contains('accessibility')
                    ? 'accessibility'
                    : low.contains('storage')
                        ? 'storage'
                        : entry.value;
        return PlannedDeviceCommand(
          toolName: 'open_settings',
          args: {'section': section},
          humanSummary: 'Open Android $section settings',
        );
      }
    }

    // 5. Timer
    final timerMatch = RegExp(
      r'(?:set\s*(?:a\s*)?timer\s*(?:for\s*)?|timer\s*(?:lagao|set\s*karo)\s*)(\d+)\s*(second|sec|minute|min|hour|hr)',
      caseSensitive: false,
    ).firstMatch(low);
    final timerHiMatch = RegExp(
      r'(\d+)\s*(second|sec|minute|min|hour|hr)\w*\s*(?:ka\s*)?timer',
      caseSensitive: false,
    ).firstMatch(low);
    final tMatch = timerMatch ?? timerHiMatch;
    if (tMatch != null) {
      final qty = int.tryParse(tMatch.group(1) ?? '1') ?? 1;
      final unit = (tMatch.group(2) ?? 'min').toLowerCase();
      final seconds = unit.startsWith('hour') || unit.startsWith('hr')
          ? qty * 3600
          : unit.startsWith('min')
              ? qty * 60
              : qty;
      return PlannedDeviceCommand(
        toolName: 'set_timer',
        args: {'seconds': seconds, 'label': 'Kadak AI Timer'},
        humanSummary: 'Set Android timer for $qty $unit',
      );
    }

    // 6. Read screen explicitly
    if (low.contains('read screen') || low.contains('read visible screen') || low.contains('screen padho')) {
      return PlannedDeviceCommand(
        toolName: 'read_screen',
        args: const {'max_lines': 40},
        humanSummary: 'Read visible screen text',
        requiresConfirmation: !screenReadAllowed,
        confirmationReason: !screenReadAllowed
            ? 'Screen reading is disabled in AI Settings. Allow this one-time read?'
            : null,
      );
    }

    // 7. Tap element
    final tapMatch = RegExp(r'^(?:tap|click|press)\s+(?:on\s+)?(.+)$', caseSensitive: false).firstMatch(text);
    if (tapMatch != null) {
      final target = tapMatch.group(1)!.trim();
      return PlannedDeviceCommand(
        toolName: 'tap_element',
        args: {'target_text': target},
        humanSummary: 'Tap "$target" on screen',
        requiresConfirmation: safetyReason != null,
        confirmationReason: safetyReason,
      );
    }

    // 8. Open / Launch an app ("Open YouTube", "Instagram open karo", "WhatsApp kholo")
    final openEn = RegExp(r'^(?:open|launch|start)\s+([a-z0-9\s._-]{2,40})$', caseSensitive: false).firstMatch(text);
    final openHi = RegExp(r'^([a-z0-9\s._-]{2,40})\s+(?:open\s*karo|kholo|chalu\s*karo)$', caseSensitive: false).firstMatch(text);
    final appTarget = (openEn ?? openHi)?.group(1)?.trim();
    if (appTarget != null && appTarget.isNotEmpty) {
      return PlannedDeviceCommand(
        toolName: 'launch_app',
        args: {'app_name': appTarget},
        humanSummary: 'Open $appTarget',
        requiresConfirmation: safetyReason != null,
        confirmationReason: safetyReason,
      );
    }

    return null;
  }

  /// Autonomous Observe -> Decide -> Act JARVIS loop using real Android AccessibilityService UI trees.
  Future<List<AiToolExecutionStep>> runJarvisUiLoop({
    required String goal,
    String? startApp,
    required AiProviderConfig provider,
    required String apiKey,
    required String modelId,
    required AiProviderClient client,
    required bool confirmSensitiveActions,
    required bool Function() isCancelled,
    required void Function(List<AiToolExecutionStep> steps, String activeLabel) onProgress,
    CancelToken? cancelToken,
  }) async {
    final steps = <AiToolExecutionStep>[];
    final perms = await _bridge.getPermissionsStatus();
    final ts = DateTime.now().millisecondsSinceEpoch;

    if (!perms.accessibility) {
      // For explicit alarm goals without Accessibility, offer fallback Clock intent too
      if (goal.toLowerCase().contains('alarm') && (startApp?.toLowerCase() == 'clock')) {
        final parsed = _extractHourMinute(goal);
        final res = await _bridge.setAlarmIntent(parsed.$1, parsed.$2, label: 'Kadak AI Alarm');
        steps.add(
          AiToolExecutionStep(
            id: 'jarvis_perm_$ts',
            toolName: 'run_jarvis_task',
            description: 'Clock Alarm fallback (Accessibility is Off)',
            args: {'goal': goal},
            status: res['ok'] == true ? AiToolStepStatus.completed : AiToolStepStatus.failed,
            needsPermission: true,
            resultMessage:
                '${res['message'] ?? 'Clock alarm opened.'} Note: Enable "KadakStore AI Assistant Automation" in Accessibility Settings so JARVIS can inspect and tap buttons autonomously inside any app.',
          ),
        );
        return steps;
      }

      steps.add(
        AiToolExecutionStep(
          id: 'jarvis_need_a11y_$ts',
          toolName: 'run_jarvis_task',
          description: 'Enable Accessibility for JARVIS screen control',
          args: {'goal': goal, 'start_app': startApp},
          status: AiToolStepStatus.failed,
          needsPermission: true,
          resultMessage:
              'Accessibility Service is disabled. Turn ON "KadakStore AI Assistant Automation" in Accessibility Settings so JARVIS can read screen buttons, type queries, and tap Play/Set.',
        ),
      );
      return steps;
    }

    // Step 1: Launch starting app if requested
    if (startApp != null && startApp.trim().isNotEmpty) {
      final step1 = AiToolExecutionStep(
        id: 'jarvis_launch_$ts',
        toolName: 'launch_app',
        description: 'Open $startApp',
        args: {'app_name': startApp},
        status: AiToolStepStatus.running,
      );
      steps.add(step1);
      onProgress(List.unmodifiable(steps), 'Opening $startApp...');

      final launched = await _bridge.launchAppByQuery(startApp);
      final ok = launched['ok'] == true;
      steps[steps.length - 1] = step1.copyWith(
        status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
        resultMessage: ok
            ? 'Opened ${launched['label'] ?? startApp} (${launched['packageName']}).'
            : (launched['error']?.toString() ?? 'Could not open $startApp.'),
      );
      onProgress(List.unmodifiable(steps), 'Waiting for $startApp UI...');
      if (!ok || isCancelled()) return steps;
      await Future<void>.delayed(const Duration(milliseconds: 1450));
    }

    final historyLog = <String>[];
    const maxLoopSteps = 9;

    for (var turn = 1; turn <= maxLoopSteps; turn++) {
      if (isCancelled()) {
        steps.add(
          AiToolExecutionStep(
            id: 'jarvis_cancel_$turn',
            toolName: 'run_jarvis_task',
            description: 'Cancelled by user',
            status: AiToolStepStatus.cancelled,
            resultMessage: 'Task stopped cleanly.',
          ),
        );
        return steps;
      }

      final uiDump = await _bridge.dumpUiTree();
      if (uiDump['ok'] != true) {
        steps.add(
          AiToolExecutionStep(
            id: 'jarvis_ui_err_$turn',
            toolName: 'inspect_screen_ui',
            description: 'Inspect screen UI (Step $turn)',
            status: AiToolStepStatus.failed,
            resultMessage: uiDump['error']?.toString() ?? 'Could not read screen hierarchy.',
          ),
        );
        return steps;
      }

      final pkg = uiDump['packageName']?.toString() ?? '';
      final rawElems = (uiDump['elements'] as List?) ?? const [];
      final elems = rawElems.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();

      onProgress(List.unmodifiable(steps), 'Step $turn: Planning next screen tap ($pkg)...');

      final decision = await _decideNextUiAction(
        goal: goal,
        packageName: pkg,
        screenWidth: (uiDump['screenWidth'] as num?)?.toInt() ?? 1080,
        screenHeight: (uiDump['screenHeight'] as num?)?.toInt() ?? 2400,
        elements: elems,
        historyLog: historyLog,
        provider: provider,
        apiKey: apiKey,
        modelId: modelId,
        client: client,
        cancelToken: cancelToken,
      );

      final action = decision['action']?.toString() ?? 'failed';
      final reason = decision['reason']?.toString() ?? action;

      if (action == 'done') {
        steps.add(
          AiToolExecutionStep(
            id: 'jarvis_done_$turn',
            toolName: 'run_jarvis_task',
            description: 'Completed',
            status: AiToolStepStatus.completed,
            resultMessage: reason,
          ),
        );
        onProgress(List.unmodifiable(steps), 'Done');
        return steps;
      }

      if (action == 'failed') {
        steps.add(
          AiToolExecutionStep(
            id: 'jarvis_fail_$turn',
            toolName: 'run_jarvis_task',
            description: 'Stopped',
            status: AiToolStepStatus.failed,
            resultMessage: reason,
          ),
        );
        onProgress(List.unmodifiable(steps), 'Stopped');
        return steps;
      }

      // Safety check against element labels
      final targetId = (decision['target_id'] as num?)?.toInt();
      final targetMap = targetId != null && targetId >= 0 && targetId < elems.length ? elems[targetId] : null;
      final elemSummary = '${targetMap?['text'] ?? ''} ${targetMap?['desc'] ?? ''} ${decision['text'] ?? ''}';
      if (confirmSensitiveActions && checkSensitiveActionWarning(elemSummary) != null) {
        steps.add(
          AiToolExecutionStep(
            id: 'jarvis_guard_$turn',
            toolName: 'run_jarvis_task',
            description: 'Paused before sensitive action: $reason',
            status: AiToolStepStatus.awaitingConfirmation,
            resultMessage: 'Safety guard stopped before interacting with "$elemSummary".',
          ),
        );
        return steps;
      }

      final runningStep = AiToolExecutionStep(
        id: 'jarvis_step_$turn',
        toolName: action,
        description: reason,
        status: AiToolStepStatus.running,
      );
      steps.add(runningStep);
      onProgress(List.unmodifiable(steps), reason);

      Map<String, dynamic> execRes = const {'ok': false, 'error': 'Unknown action'};
      if (action == 'tap_id' && targetId != null) {
        execRes = await _bridge.tapNodeIndex(targetId);
      } else if (action == 'tap_xy') {
        final x = (decision['x'] as num?)?.toDouble() ?? 0;
        final y = (decision['y'] as num?)?.toDouble() ?? 0;
        execRes = await _bridge.tapCoordinates(x, y);
      } else if (action == 'type_text') {
        final txt = decision['text']?.toString() ?? '';
        final submit = decision['submit'] != false;
        if (targetId != null) {
          execRes = await _bridge.inputAtIndex(targetId, txt, submit: submit);
        } else {
          execRes = await _bridge.accessibilityAction(action: 'input', text: txt, submit: submit);
        }
      } else if (action == 'scroll') {
        final dir = decision['direction']?.toString() ?? 'down';
        execRes = await _bridge.accessibilityAction(action: 'scroll', direction: dir);
      } else if (action == 'back') {
        execRes = await _bridge.accessibilityAction(action: 'global', query: 'back');
      }

      final stepOk = execRes['ok'] == true;
      steps[steps.length - 1] = runningStep.copyWith(
        status: stepOk ? AiToolStepStatus.completed : AiToolStepStatus.failed,
        resultMessage: stepOk ? reason : (execRes['error']?.toString() ?? 'Gesture did not succeed.'),
      );
      historyLog.add('Step $turn: $action ($reason) -> ${stepOk ? 'ok' : 'fail'}');
      onProgress(List.unmodifiable(steps), reason);

      await Future<void>.delayed(const Duration(milliseconds: 1200));
    }

    return steps;
  }

  Future<Map<String, dynamic>> _decideNextUiAction({
    required String goal,
    required String packageName,
    required int screenWidth,
    required int screenHeight,
    required List<Map<String, dynamic>> elements,
    required List<String> historyLog,
    required AiProviderConfig provider,
    required String apiKey,
    required String modelId,
    required AiProviderClient client,
    CancelToken? cancelToken,
  }) async {
    final compactTree = StringBuffer();
    for (final e in elements.take(65)) {
      final idx = e['index'];
      final cls = e['class'];
      final txt = (e['text']?.toString() ?? '').trim();
      final desc = (e['desc']?.toString() ?? '').trim();
      final id = (e['viewId']?.toString() ?? '').trim();
      final cx = e['cx'];
      final cy = e['cy'];
      final flags = [
        if (e['clickable'] == true) 'click',
        if (e['editable'] == true) 'edit',
        if (e['scrollable'] == true) 'scroll',
        if (e['checked'] == true) 'checked',
      ].join(',');
      if (txt.isEmpty && desc.isEmpty && flags.isEmpty) continue;
      compactTree.writeln('[#$idx] $cls ${flags.isEmpty ? '' : '($flags)'} text:"$txt" desc:"$desc" id:"$id" center:($cx,$cy)');
    }

    final hasKey = provider.format == AiProviderFormat.ollama || apiKey.trim().isNotEmpty;
    if (hasKey && modelId.trim().isNotEmpty) {
      try {
        const sys = '''You are JARVIS, an autonomous Android Accessibility UI agent.
Given the user GOAL, active Android packageName, screen size, previous actions, and visible UI elements `[#index]` with their exact `(cx,cy)` centers:
Respond with ONLY a single valid JSON object (no markdown fences) picking the NEXT single step:
Allowed schemas:
- {"action":"tap_id","target_id":12,"reason":"Tap Search button"}
- {"action":"tap_xy","x":540,"y":620,"reason":"Tap exact coordinates"}
- {"action":"type_text","target_id":4,"text":"Sidhu Moose Wala","submit":true,"reason":"Search Sidhu Moose Wala"}
- {"action":"scroll","direction":"down","reason":"Scroll down to find more"}
- {"action":"back","reason":"Go back"}
- {"action":"done","reason":"Short confirmation that the goal is visually complete on screen"}
- {"action":"failed","reason":"Honest explanation why it cannot proceed"}
Rules:
1. For playing a song on YouTube: First open Search (or focus EditText), type the song/artist with submit:true, wait for results, then TAP the actual video result row (a clickable node with long title/description containing artist/song, NEVER tap filter chips like "All" or "Shorts"). Once video player controls (Pause/Like/Share/Subscribe) are visible, return {"action":"done",...}.
2. For setting an Alarm in Clock: Navigate to Alarm tab if not on it, tap Add/+ FAB, adjust hour/minute digits or picker, and tap Save/OK/Checkmark. Only return "done" once the new alarm toggle is visible/saved.''';

        final usr = '''GOAL: $goal
PACKAGE: $packageName (${screenWidth}x$screenHeight)
PREVIOUS STEPS:
${historyLog.isEmpty ? 'None yet' : historyLog.join('\n')}

VISIBLE UI ELEMENTS:
$compactTree''';

        final raw = await client.requestSingleDecision(
          provider: provider,
          apiKey: apiKey,
          modelId: modelId,
          systemPrompt: sys,
          userPrompt: usr,
          cancelToken: cancelToken,
        );
        final jsonStr = _extractJsonObject(raw);
        if (jsonStr != null) {
          final parsed = jsonDecode(jsonStr);
          if (parsed is Map && parsed['action'] != null) {
            return Map<String, dynamic>.from(parsed);
          }
        }
      } catch (_) {
        // Fall through cleanly to local heuristics if AI endpoint fails/times out
      }
    }

    return _heuristicNextUiAction(goal: goal, packageName: packageName, elements: elements, historyLog: historyLog);
  }

  Map<String, dynamic> _heuristicNextUiAction({
    required String goal,
    required String packageName,
    required List<Map<String, dynamic>> elements,
    required List<String> historyLog,
  }) {
    final lowPkg = packageName.toLowerCase();

    if (lowPkg.contains('youtube')) {
      final query = _extractYouTubeSearchQuery(goal);
      // 1. Check if video player is already open
      final hasPlayerControls = elements.any((e) {
        final d = (e['desc']?.toString() ?? '').toLowerCase();
        final id = (e['viewId']?.toString() ?? '').toLowerCase();
        return id.contains('player') || d.contains('pause video') || d.contains('play video') || d.contains('minimize');
      });
      final didTapVideoAlready = historyLog.any((h) => h.contains('Playing top video') || h.contains('tap_id'));
      if (hasPlayerControls && historyLog.any((h) => h.contains('type_text'))) {
        return const {'action': 'done', 'reason': 'YouTube video player opened and playing requested song.'};
      }

      // 2. If search results are visible after typing, tap first rich video result
      if (historyLog.any((h) => h.contains('type_text')) && !didTapVideoAlready) {
        for (final e in elements) {
          final cy = (e['cy'] as num?)?.toInt() ?? 0;
          final txt = e['text']?.toString() ?? '';
          final desc = e['desc']?.toString() ?? '';
          final label = (desc.length > txt.length ? desc : txt).trim();
          final lowLbl = label.toLowerCase();
          if (e['clickable'] == true &&
              e['editable'] != true &&
              cy > 260 &&
              label.length > 18 &&
              !lowLbl.contains('shorts') &&
              !lowLbl.contains('voice search') &&
              !lowLbl.contains('search youtube')) {
            return {
              'action': 'tap_id',
              'target_id': e['index'],
              'reason': 'Playing top video result: ${label.split('\n').first}',
            };
          }
        }
      }

      // 3. If EditText is open, type search query
      final editNode = elements.where((e) => e['editable'] == true).firstOrNull;
      if (editNode != null && !historyLog.any((h) => h.contains('type_text'))) {
        return {
          'action': 'type_text',
          'target_id': editNode['index'],
          'text': query,
          'submit': true,
          'reason': 'Searching YouTube for "$query"',
        };
      }

      // 4. Tap Search icon
      final searchBtn = elements.where((e) {
        final d = (e['desc']?.toString() ?? '').toLowerCase();
        final id = (e['viewId']?.toString() ?? '').toLowerCase();
        return (d == 'search' || id.contains('menu_item_search') || id.contains('search_button')) &&
            e['clickable'] == true;
      }).firstOrNull;
      if (searchBtn != null && !historyLog.any((h) => h.contains('Open YouTube search'))) {
        return {
          'action': 'tap_id',
          'target_id': searchBtn['index'],
          'reason': 'Open YouTube search bar',
        };
      }
    }

    return const {
      'action': 'failed',
      'reason': 'Connect a working AI provider key in AI Providers so JARVIS can analyze unfamiliar app layouts automatically.',
    };
  }

  static String _extractYouTubeSearchQuery(String goal) {
    var q = goal.replaceAll(
      RegExp(
        r'\b(youtube|open|kholo|karke|kar\s*de|karo|play|baja|chala|de|do|aur|and|then|par|pe|ka|ki|please|search|mein|me|type|likho|jarvis|ridhi)\b',
        caseSensitive: false,
      ),
      ' ',
    );
    q = q.replaceAll(RegExp(r'\s+'), ' ').trim();
    return q.isEmpty ? goal : q;
  }

  static (int, int) _extractHourMinute(String text) {
    final m = RegExp(r'(\d{1,2})(?::(\d{2}))?\s*(am|pm|subah|shaam|raat)?', caseSensitive: false).firstMatch(text);
    if (m == null) return (7, 0);
    var hr = (int.tryParse(m.group(1) ?? '7') ?? 7).clamp(0, 23);
    final min = (int.tryParse(m.group(2) ?? '0') ?? 0).clamp(0, 59);
    final meridiem = (m.group(3) ?? '').toLowerCase();
    if ((meridiem == 'pm' || meridiem == 'shaam' || meridiem == 'raat') && hr < 12) {
      hr += 12;
    } else if ((meridiem == 'am' || meridiem == 'subah') && hr == 12) {
      hr = 0;
    }
    return (hr, min);
  }

  static String? _extractJsonObject(String raw) {
    final start = raw.indexOf('{');
    final end = raw.lastIndexOf('}');
    if (start >= 0 && end > start) {
      return raw.substring(start, end + 1);
    }
    return null;
  }

  Future<AiToolExecutionStep> executeToolCall({
    required String stepId,
    required String toolName,
    required Map<String, dynamic> args,
    required List<StoreApp> catalogApps,
    required bool confirmSensitiveActions,
  }) async {
    final argJson = jsonEncode(args).toLowerCase();
    if (confirmSensitiveActions) {
      final warn = checkSensitiveActionWarning('$toolName $argJson');
      if (warn != null) {
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Confirmation needed: $toolName',
          args: args,
          status: AiToolStepStatus.awaitingConfirmation,
          resultMessage: warn,
        );
      }
    }

    switch (toolName) {
      case 'launch_app':
        final name = args['app_name']?.toString() ?? '';
        final res = await _bridge.launchAppByQuery(name);
        final ok = res['ok'] == true;
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Open ${res['label'] ?? name}',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          resultMessage: ok ? 'Opened ${res['label']} (${res['packageName']}).' : (res['error']?.toString() ?? 'App not found.'),
        );

      case 'scroll_screen':
        final dir = args['direction']?.toString() ?? 'down';
        final res = await _bridge.accessibilityAction(action: 'scroll', direction: dir);
        final ok = res['ok'] == true;
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Scroll $dir',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          needsPermission: res['needsAccessibility'] == true,
          resultMessage: ok ? 'Scrolled $dir.' : (res['error']?.toString() ?? 'Scroll failed.'),
        );

      case 'tap_element':
        final target = args['target_text']?.toString() ?? '';
        final res = await _bridge.accessibilityAction(action: 'tap', query: target);
        final ok = res['ok'] == true;
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Tap "$target"',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          needsPermission: res['needsAccessibility'] == true,
          resultMessage: ok ? 'Tapped "$target".' : (res['error']?.toString() ?? 'Element not found.'),
        );

      case 'search_in_app':
        final app = args['app_name']?.toString() ?? '';
        final q = args['query']?.toString() ?? '';
        final res = await _bridge.searchInApp(app, q);
        final ok = res['ok'] == true;
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Open $app -> Search "$q"',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          needsPermission: res['needsAccessibility'] == true,
          resultMessage: ok
              ? 'Opened ${res['label'] ?? app} and submitted "$q".'
              : (res['error']?.toString() ?? 'Multi-step search did not complete.'),
        );

      case 'navigate_device':
        final act = args['action']?.toString() ?? 'back';
        final res = await _bridge.accessibilityAction(action: 'global', query: act);
        final ok = res['ok'] == true;
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Navigate: $act',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          needsPermission: res['needsAccessibility'] == true,
          resultMessage: ok ? 'Performed $act navigation.' : (res['error']?.toString() ?? 'Navigation unavailable.'),
        );

      case 'open_settings':
        final sec = args['section']?.toString() ?? 'main';
        final ok = await _bridge.openAndroidSettings(sec);
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Open $sec settings',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          resultMessage: ok ? 'Opened Android $sec settings.' : 'Could not open settings.',
        );

      case 'set_timer':
        final secs = (args['seconds'] as num?)?.toInt() ?? 60;
        final label = args['label']?.toString() ?? 'Kadak AI Timer';
        final res = await _bridge.setTimer(secs, label: label);
        final ok = res['ok'] == true;
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Set timer (${secs}s)',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          resultMessage: ok ? (res['message']?.toString() ?? 'Timer opened.') : (res['error']?.toString() ?? 'Timer failed.'),
        );

      case 'create_reminder':
        final title = args['title']?.toString() ?? 'Reminder';
        final mins = (args['minutes_from_now'] as num?)?.toInt() ?? 30;
        final res = await _bridge.createReminder(title, minutesFromNow: mins);
        final ok = res['ok'] == true;
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Create reminder "$title"',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          resultMessage: ok ? (res['message']?.toString() ?? 'Reminder created.') : (res['error']?.toString() ?? 'Failed.'),
        );

      case 'read_screen':
        final res = await _bridge.accessibilityAction(action: 'read_screen');
        final ok = res['ok'] == true;
        final lines = (res['lines'] as List?)?.map((e) => e.toString()).toList() ?? const [];
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Read active screen (${res['packageName'] ?? ''})',
          args: args,
          status: ok ? AiToolStepStatus.completed : AiToolStepStatus.failed,
          needsPermission: res['needsAccessibility'] == true,
          resultMessage: ok ? lines.join('\n') : (res['error']?.toString() ?? 'Cannot read active screen.'),
        );

      case 'search_kadakstore_catalog':
        final q = (args['query']?.toString() ?? '').toLowerCase().trim();
        final matches = catalogApps
            .where((a) {
              return a.name.toLowerCase().contains(q) ||
                  a.tagline.toLowerCase().contains(q) ||
                  a.description.toLowerCase().contains(q) ||
                  a.category.toLowerCase().contains(q);
            })
            .take(5)
            .map((a) => '${a.name} (${a.category}, v${a.latestVersion}, ${a.license}) - ${a.tagline}')
            .toList();
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Search KadakStore for "$q"',
          args: args,
          status: AiToolStepStatus.completed,
          resultMessage: matches.isEmpty
              ? 'No matching apps found in KadakStore catalog for "$q".'
              : matches.join('\n'),
        );

      case 'web_search':
        final q = args['query']?.toString() ?? '';
        final summary = await performWebSearch(q);
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Web search: "$q"',
          args: args,
          status: AiToolStepStatus.completed,
          resultMessage: summary,
        );

      default:
        return AiToolExecutionStep(
          id: stepId,
          toolName: toolName,
          description: 'Unknown tool: $toolName',
          args: args,
          status: AiToolStepStatus.failed,
          resultMessage: 'Tool "$toolName" is not implemented.',
        );
    }
  }

  Future<String> performWebSearch(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return 'Empty web query.';
    final snippets = <String>[];
    try {
      final ddg = await _dio.get<dynamic>(
        'https://api.duckduckgo.com/',
        queryParameters: {'q': clean, 'format': 'json', 'no_html': '1', 'skip_disambig': '1'},
      );
      if (ddg.data is Map) {
        final abstractText = ddg.data['AbstractText']?.toString().trim() ?? '';
        if (abstractText.isNotEmpty) snippets.add('DuckDuckGo: $abstractText');
        final related = ddg.data['RelatedTopics'] as List? ?? const [];
        for (final item in related.whereType<Map>().take(3)) {
          final txt = item['Text']?.toString().trim() ?? '';
          if (txt.isNotEmpty) snippets.add('- $txt');
        }
      }
    } catch (_) {}

    if (snippets.isEmpty) {
      try {
        final wiki = await _dio.get<dynamic>(
          'https://en.wikipedia.org/w/api.php',
          queryParameters: {
            'action': 'query',
            'list': 'search',
            'srsearch': clean,
            'format': 'json',
            'srlimit': 3,
          },
        );
        final results = wiki.data?['query']?['search'] as List? ?? const [];
        for (final r in results.whereType<Map>()) {
          final title = r['title']?.toString() ?? '';
          final snip = (r['snippet']?.toString() ?? '').replaceAll(RegExp(r'<[^>]+>'), '');
          if (title.isNotEmpty) snippets.add('• $title: $snip');
        }
      } catch (_) {}
    }

    return snippets.isEmpty
        ? 'No instant web summary returned for "$clean" (provider search / model knowledge will be used).'
        : snippets.join('\n');
  }
}
