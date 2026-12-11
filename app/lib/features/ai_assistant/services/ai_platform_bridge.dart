import 'dart:async';
import 'package:flutter/services.dart';
import '../models/ai_models.dart';

class AiPlatformBridge {
  static const MethodChannel _channel = MethodChannel('com.techkadak.kadakstore/platform');
  static const EventChannel _voiceEvents = EventChannel('com.techkadak.kadakstore/ai_voice_events');

  Stream<Map<String, dynamic>> get voiceEventsStream => _voiceEvents.receiveBroadcastStream().map((e) {
        if (e is Map) return Map<String, dynamic>.from(e);
        return const <String, dynamic>{};
      });

  Future<AiPermissionsSnapshot> getPermissionsStatus() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiGetPermissionsStatus');
      return AiPermissionsSnapshot.fromMap(res);
    } catch (_) {
      return const AiPermissionsSnapshot();
    }
  }

  Future<bool> requestPermission(String type) async {
    try {
      return await _channel.invokeMethod<bool>('aiRequestPermission', {'type': type}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<ShizukuStatusSnapshot> getShizukuStatus() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('shizukuStatus');
      return ShizukuStatusSnapshot.fromMap(res);
    } catch (_) {
      return const ShizukuStatusSnapshot();
    }
  }

  Future<bool> requestShizukuPermission() async {
    try {
      return await _channel.invokeMethod<bool>('shizukuRequestPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openShizukuApp() async {
    try {
      return await _channel.invokeMethod<bool>('shizukuOpenApp') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isVoiceAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('aiVoiceAvailable') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<List<AiVoiceOption>> getAvailableVoices() async {
    try {
      final raw = await _channel.invokeListMethod<dynamic>('aiVoiceGetVoices') ?? const [];
      return raw.whereType<Map>().map((m) => AiVoiceOption.fromMap(m)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> startListening({String? locale}) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiVoiceStartListening', {
        'locale': locale,
      });
      return res ?? const {'ok': false, 'error': 'No response from speech recognizer'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<void> stopListening() async {
    try {
      await _channel.invokeMethod('aiVoiceStopListening');
    } catch (_) {}
  }

  Future<void> cancelListening() async {
    try {
      await _channel.invokeMethod('aiVoiceCancelListening');
    } catch (_) {}
  }

  Future<bool> speak({
    required String text,
    String? locale,
    String? voiceName,
    double rate = 1.0,
    double pitch = 1.0,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('aiVoiceSpeak', {
            'text': text,
            'locale': locale,
            'voiceName': voiceName,
            'rate': rate,
            'pitch': pitch,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _channel.invokeMethod('aiVoiceStopSpeaking');
    } catch (_) {}
  }

  Future<bool> setForegroundVoiceSession(bool enabled, {String? status}) async {
    try {
      return await _channel.invokeMethod<bool>('aiVoiceSetForegroundSession', {
            'enabled': enabled,
            'status': status,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, String>>> listInstalledApps() async {
    try {
      final raw = await _channel.invokeListMethod<dynamic>('aiListInstalledApps') ?? const [];
      return raw
          .whereType<Map>()
          .map((m) => {
                'packageName': m['packageName']?.toString() ?? '',
                'label': m['label']?.toString() ?? '',
              })
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> launchAppByQuery(String query) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiLaunchAppByQuery', {
        'query': query,
      });
      return res ?? const {'ok': false, 'error': 'Platform channel unavailable'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<bool> openAndroidSettings(String section) async {
    try {
      return await _channel.invokeMethod<bool>('aiOpenAndroidSettings', {'section': section}) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> setTimer(int seconds, {String label = 'Kadak AI Timer'}) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiSetTimer', {
        'seconds': seconds,
        'label': label,
      });
      return res ?? const {'ok': false, 'error': 'Could not start timer'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> setAlarmIntent(
    int hour,
    int minute, {
    String label = 'Kadak AI Alarm',
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiSetAlarm', {
        'hour': hour,
        'minute': minute,
        'label': label,
      });
      return res ?? const {'ok': false, 'error': 'Could not open Clock alarm setup'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> createReminder(String title, {int minutesFromNow = 30}) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiCreateReminder', {
        'title': title,
        'minutesFromNow': minutesFromNow,
      });
      return res ?? const {'ok': false, 'error': 'Could not create reminder'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> accessibilityAction({
    required String action,
    String? direction,
    String? query,
    String? text,
    bool submit = false,
    int? index,
    double? x,
    double? y,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiAccessibilityAction', {
        'action': action,
        'direction': direction,
        'query': query,
        'text': text,
        'submit': submit,
        'index': ?index,
        'x': ?x,
        'y': ?y,
      });
      return res ?? const {'ok': false, 'error': 'Accessibility action failed'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<Map<String, dynamic>> dumpUiTree() => accessibilityAction(action: 'dump_ui');

  Future<Map<String, dynamic>> tapNodeIndex(int index) =>
      accessibilityAction(action: 'tap_index', index: index);

  Future<Map<String, dynamic>> tapCoordinates(double x, double y) =>
      accessibilityAction(action: 'tap_xy', x: x, y: y);

  Future<Map<String, dynamic>> inputAtIndex(int index, String text, {bool submit = true}) =>
      accessibilityAction(action: 'input_at_index', index: index, text: text, submit: submit);

  Future<Map<String, dynamic>> searchInApp(String appQuery, String searchText) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiSearchInApp', {
        'appQuery': appQuery,
        'searchText': searchText,
      });
      return res ?? const {'ok': false, 'error': 'In-app search failed'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<AiAttachment?> pickAttachment(String kind) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiPickAttachment', {'kind': kind});
      if (res == null) return null;
      return AiAttachment(
        id: 'att_${DateTime.now().microsecondsSinceEpoch}',
        kind: res['kind']?.toString() ?? kind,
        name: res['name']?.toString() ?? 'file',
        mimeType: res['mimeType']?.toString() ?? 'application/octet-stream',
        sizeBytes: (res['sizeBytes'] as num?)?.toInt() ?? 0,
        base64Data: res['base64Data']?.toString(),
        textPreview: res['textPreview']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> playAudioFile(String path, {double speed = 1.0}) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiVoicePlayFile', {
        'path': path,
        'speed': speed,
      });
      return res ?? const {'ok': false, 'error': 'Audio playback failed'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<void> stopAudioFile() async {
    try {
      await _channel.invokeMethod('aiVoiceStopFile');
    } catch (_) {}
  }

  Future<void> playActivationChime() async {
    try {
      await _channel.invokeMethod('aiVoicePlayChime');
    } catch (_) {}
  }

  Future<Map<String, dynamic>> startPcmCapture() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('aiStartPcmCapture');
      return res ?? const {'ok': false, 'error': 'PCM capture unavailable'};
    } catch (e) {
      return {'ok': false, 'error': e.toString()};
    }
  }

  Future<void> stopPcmCapture() async {
    try {
      await _channel.invokeMethod('aiStopPcmCapture');
    } catch (_) {}
  }

  Future<bool> startFloatingOverlay({
    required int variantIndex,
    required double glowIntensity,
    required double animSpeed,
    required double transparency,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('aiStartFloatingOverlay', {
            'config': {
              'variantIndex': variantIndex,
              'glowIntensity': glowIntensity,
              'animSpeed': animSpeed,
              'transparency': transparency,
            },
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<void> stopFloatingOverlay() async {
    try {
      await _channel.invokeMethod('aiStopFloatingOverlay');
    } catch (_) {}
  }

  Future<void> syncFloatingOverlay({
    required int variantIndex,
    required double glowIntensity,
    required double animSpeed,
    required double transparency,
  }) async {
    try {
      await _channel.invokeMethod('aiSyncFloatingOverlay', {
        'config': {
          'variantIndex': variantIndex,
          'glowIntensity': glowIntensity,
          'animSpeed': animSpeed,
          'transparency': transparency,
        },
      });
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> consumeLaunchIntent() async {
    try {
      return await _channel.invokeMapMethod<String, dynamic>('aiConsumeLaunchIntent');
    } catch (_) {
      return null;
    }
  }
}
