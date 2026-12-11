import 'dart:convert';
import 'package:dio/dio.dart';
import '../../../core/models/models.dart';
import '../models/ai_models.dart';
import 'ai_platform_bridge.dart';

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
    if (low.contains('congrat') || low.contains('done!') || low.contains('opened ') || low.contains('completed')) {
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

    // Strip optional wake name prefix like "Ridhi, ..."
    final wakeEscaped = RegExp.escape(assistantName.trim());
    if (wakeEscaped.isNotEmpty) {
      text = text.replaceFirst(RegExp('^$wakeEscaped[,:\\s]+', caseSensitive: false), '').trim();
    }
    final low = text.toLowerCase();

    final safetyReason = checkSensitiveActionWarning(low);

    // 1. Multi-step: "YouTube kholo aur search mein Android apps type karo" / "Open YouTube and search X"
    final multiEn = RegExp(
      r'^(?:open|launch)\s+([a-z0-9\s._-]+?)\s+(?:and|then)\s+(?:search|type)\s+(?:for\s+)?(.+)$',
      caseSensitive: false,
    ).firstMatch(text);
    if (multiEn != null) {
      final app = multiEn.group(1)!.trim();
      final q = multiEn.group(2)!.trim();
      return PlannedDeviceCommand(
        toolName: 'search_in_app',
        args: {'app_name': app, 'query': q},
        humanSummary: 'Open $app and search for "$q"',
        requiresConfirmation: safetyReason != null,
        confirmationReason: safetyReason,
      );
    }

    final multiHi = RegExp(
      r'^([a-z0-9\s._-]+?)\s+(?:kholo|open\s*karo|chalu\s*karo)\s+(?:aur|or|phir)\s+(?:search\s*(?:mein|me)?\s*)?(.+?)\s*(?:type\s*karo|search\s*karo|likho)?$',
      caseSensitive: false,
    ).firstMatch(text);
    if (multiHi != null) {
      final app = multiHi.group(1)!.trim();
      final q = multiHi.group(2)!.trim();
      if (q.isNotEmpty) {
        return PlannedDeviceCommand(
          toolName: 'search_in_app',
          args: {'app_name': app, 'query': q},
          humanSummary: 'Open $app and search "$q"',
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
