import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/features/assistant/assistant_logic.dart';
import 'package:kadakstore_oss/features/assistant/meeku_face.dart';

void main() {
  group('MEEKU Assistant fix commands', () {
    test('torch on/off', () {
      expect(fixCommandReply('torch jalao')?.action, AssistantAction.torchOn);
      expect(
        fixCommandReply('torch band karo')?.action,
        AssistantAction.torchOff,
      );
    });

    test('payment kabhi khud nahi', () {
      final r = fixCommandReply('upi payment kar do');
      expect(r?.action, AssistantAction.refusedPayment);
    });

    test('alarm aur timer', () {
      final alarm = fixCommandReply('7 baje ka alarm lagao');
      expect(alarm?.action, AssistantAction.alarm);
      expect(alarm?.minutes, 7);
      final timer = fixCommandReply('10 minute ka timer lagao');
      expect(timer?.action, AssistantAction.timer);
      expect(timer?.minutes, 10);
    });

    test('time aur section kholna', () {
      final r = fixCommandReply(
        'time kya hai',
        now: DateTime(2026, 12, 30, 18, 5),
      );
      expect(r?.text, contains('6:05'));
      expect(
        fixCommandReply('browser kholo')?.action,
        AssistantAction.goBrowser,
      );
    });

    test('anjaan baat API ke liye chhodti hai', () {
      expect(fixCommandReply('quantum physics samjhao'), isNull);
    });

    test('16 emotions hain', () {
      expect(Emotion.values.length, 16);
    });
  });

  group('assistant permissions', () {
    test('sirf istemal wali runtime permissions hain', () {
      expect(assistantPermissions.map((p) => p.kind), [
        'mic',
        'notifications',
        'camera',
      ]);
      for (final p in assistantPermissions) {
        expect(p.reason, isNotEmpty);
        expect(p.deniedHelp, isNotEmpty);
      }
    });

    test('phone-control permissions catalogue mein nahi hain', () {
      final kinds = assistantPermissions.map((p) => p.kind).toSet();
      expect(kinds.contains('accessibility'), isFalse);
      expect(kinds.contains('overlay'), isFalse);
      expect(kinds.contains('notificationListener'), isFalse);
      expect(assistantPermissionByKind('accessibility'), isNull);
      expect(assistantPermissionByKind('mic')?.label, 'Mic');
    });
  });
}
