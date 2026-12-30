// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/core/logic/nav_logic.dart';
import 'package:kadakstore_oss/features/assistant/assistant_logic.dart';
import 'package:kadakstore_oss/features/assistant/chat_screen.dart';
import 'package:kadakstore_oss/features/assistant/meeku_face.dart';

void main() {
  group('MEEKU Chat fix jawab (voice system hata diya)', () {
    test('payment kabhi khud nahi', () {
      final r = fixCommandReply('upi payment kar do');
      expect(r?.action, AssistantAction.refusedPayment);
    });

    test('torch/alarm jaise voice commands ab nahi hain', () {
      expect(fixCommandReply('torch jalao'), isNull);
      expect(fixCommandReply('7 baje ka alarm lagao'), isNull);
      expect(fixCommandReply('battery kitni hai'), isNull);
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
      // "chahiye" mein "hi" hai, greeting nahi banna chahiye.
      expect(fixCommandReply('camera app chahiye'), isNull);
    });

    test('16 emotions hain', () {
      expect(Emotion.values.length, 16);
    });
  });

  group('chat provider — custom API aur Gemini free', () {
    test('provider naam se pehchana jata hai', () {
      expect(ChatProviderX.fromName('gemini'), ChatProvider.gemini);
      expect(ChatProviderX.fromName('custom'), ChatProvider.custom);
      expect(ChatProviderX.fromName(null), ChatProvider.gemini);
    });

    test('custom body mein system + history jati hai', () {
      final body = customChatBody('koi-model', const [
        ChatTurn(true, 'hello'),
        ChatTurn(false, 'hello Aaku'),
        ChatTurn(true, 'kaise ho'),
      ]);
      expect(body['model'], 'koi-model');
      final messages = body['messages'] as List;
      expect(messages.length, 4);
      expect((messages.first as Map)['role'], 'system');
      expect((messages.last as Map)['content'], 'kaise ho');
    });

    test('gemini body aur jawab parse hota hai', () {
      final body = geminiChatBody(const [ChatTurn(true, 'hello')]);
      final contents = body['contents'] as List;
      expect((contents.first as Map)['role'], 'user');
      final text = geminiAnswerText({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': 'Hello Aaku!'},
              ],
            },
          },
        ],
      });
      expect(text, 'Hello Aaku!');
      expect(geminiAnswerText({'candidates': []}), isNull);
    });

    test('gemini model list se sirf chat wale, flash pehle', () {
      final models = geminiModelsFromList({
        'models': [
          {
            'name': 'models/gemini-2.5-pro',
            'supportedGenerationMethods': ['generateContent'],
          },
          {
            'name': 'models/text-embedding-004',
            'supportedGenerationMethods': ['embedContent'],
          },
          {
            'name': 'models/gemini-2.5-flash',
            'supportedGenerationMethods': ['generateContent'],
          },
        ],
      });
      expect(models, ['gemini-2.5-flash', 'gemini-2.5-pro']);
    });
  });

  group('chat tab navigation ke last mein', () {
    test('Chat last tab hai aur branch se judta hai', () {
      expect(KadakNavTabs.labels.last, 'Chat');
      expect(KadakNavTabs.chat, KadakNavTabs.count - 1);
      expect(kadakBranchForNavTab(KadakNavTabs.chat), KadakBranches.chat);
      expect(kadakNavTabForBranch(KadakBranches.chat), KadakNavTabs.chat);
      expect(KadakBranches.routes.last, '/chat');
      expect(kadakStartupRouteForIndex(KadakBranches.chat), '/chat');
      // Purane tab waisi hi order mein.
      expect(KadakNavTabs.labels.sublist(0, 5), [
        'Apps',
        'Categories',
        'Browser',
        'Cleaner',
        'More',
      ]);
    });
  });

  group('typing animation', () {
    test('5 animation andaaz hain', () {
      expect(MeekuTypingIndicator.styleCount, 5);
    });

    testWidgets('typing indicator dikhta aur badalta hai', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: MeekuTypingIndicator(
                color: Colors.pink,
                textColor: Colors.grey,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(MeekuTypingIndicator), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1800));
      expect(find.byType(MeekuTypingIndicator), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
