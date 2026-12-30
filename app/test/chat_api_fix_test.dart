import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/features/assistant/assistant_logic.dart';

void main() {
  group('base URL se sahi address banta hai (v3.21.1 fix)', () {
    test('Rohit wala case: /v1 pehle se hai, double nahi banta', () {
      expect(
        chatEndpointCandidates('https://api.inceptionlabs.ai/v1'),
        ['https://api.inceptionlabs.ai/v1/chat/completions'],
      );
      expect(
        modelsEndpointCandidates('https://api.inceptionlabs.ai/v1'),
        ['https://api.inceptionlabs.ai/v1/models'],
      );
    });

    test('aakhir mein slash ho toh bhi sahi', () {
      expect(
        chatEndpointCandidates('https://api.inceptionlabs.ai/v1/'),
        ['https://api.inceptionlabs.ai/v1/chat/completions'],
      );
    });

    test('/v1 na ho toh pehle /v1 wala, phir bina wala try hoga', () {
      expect(chatEndpointCandidates('https://api.example.com'), [
        'https://api.example.com/v1/chat/completions',
        'https://api.example.com/chat/completions',
      ]);
      expect(modelsEndpointCandidates('https://api.example.com'), [
        'https://api.example.com/v1/models',
        'https://api.example.com/models',
      ]);
    });

    test('poora endpoint daal diya ho toh wahi, double nahi', () {
      expect(
        chatEndpointCandidates(
          'https://api.inceptionlabs.ai/v1/chat/completions',
        ),
        ['https://api.inceptionlabs.ai/v1/chat/completions'],
      );
      expect(
        modelsEndpointCandidates(
          'https://api.inceptionlabs.ai/v1/chat/completions',
        ),
        ['https://api.inceptionlabs.ai/v1/models'],
      );
    });

    test('scheme na likha ho toh https lag jata hai', () {
      expect(normalizeBaseUrl('api.example.com/v1 '),
          'https://api.example.com/v1');
      expect(normalizeBaseUrl('  '), '');
      expect(chatEndpointCandidates(''), isEmpty);
    });
  });

  group('jawab parse — Mercury jaise format bhi', () {
    test('aam content wala jawab', () {
      expect(
        parseCustomAnswerBody(
          '{"choices":[{"message":{"role":"assistant",'
          '"content":"Hello Aaku!"}}]}',
        ),
        'Hello Aaku!',
      );
    });

    test('reasoning alag, content saath — content hi milega', () {
      expect(
        parseCustomAnswerBody(
          '{"choices":[{"message":{"reasoning_content":"soch...",'
          '"content":"Asal jawab"}}]}',
        ),
        'Asal jawab',
      );
    });

    test('content khaali, sirf reasoning — wahi milega, error nahi', () {
      expect(
        parseCustomAnswerBody(
          '{"choices":[{"message":{"reasoning_content":"jawab yahi",'
          '"content":""}}]}',
        ),
        'jawab yahi',
      );
    });

    test('content tukdo ki list mein', () {
      expect(
        customAnswerText({
          'choices': [
            {
              'message': {
                'content': [
                  {'type': 'text', 'text': 'Hello '},
                  {'type': 'text', 'text': 'Aaku'},
                ],
              },
            },
          ],
        }),
        'Hello Aaku',
      );
    });

    test('stream (data: lines) wala jawab bhi jud jata hai', () {
      expect(
        parseCustomAnswerBody(
          'data: {"choices":[{"delta":{"content":"Hel"}}]}\n'
          'data: {"choices":[{"delta":{"content":"lo"}}]}\n'
          'data: [DONE]\n',
        ),
        'Hello',
      );
    });

    test('khaali/galat jawab par null', () {
      expect(parseCustomAnswerBody(''), isNull);
      expect(parseCustomAnswerBody('{"choices":[]}'), isNull);
      expect(parseCustomAnswerBody('ye json nahi hai'), isNull);
    });
  });

  group('model list parse', () {
    test('data/id wala format', () {
      expect(
        customModelsFromList({
          'data': [
            {'id': 'mercury-3'},
            {'id': 'mercury-coder'},
          ],
        }),
        ['mercury-3', 'mercury-coder'],
      );
    });

    test('models/name aur seedhi list wala format', () {
      expect(
        customModelsFromList({
          'models': [
            {'name': 'b-model'},
            {'name': 'a-model'},
          ],
        }),
        ['a-model', 'b-model'],
      );
      expect(customModelsFromList(['x', 'x', 'y']), ['x', 'y']);
      expect(customModelsFromList(null), isEmpty);
    });
  });

  group('error par asal wajah, generic nahi', () {
    test('401 par key wali baat', () {
      final msg = apiHttpErrorMessage(
        status: 401,
        body: '{"error":{"message":"Invalid API key"}}',
        providerLabel: 'Custom API',
      );
      expect(msg, contains('Key galat'));
      expect(msg, contains('Invalid API key'));
    });

    test('404 par address/model wali baat, model naam ke saath', () {
      final msg = apiHttpErrorMessage(
        status: 404,
        body: '{"error":{"message":"model not found"}}',
        providerLabel: 'Custom API',
        model: 'mercury-3',
      );
      expect(msg, contains('404'));
      expect(msg, contains('model not found'));
    });

    test('429 limit, 500 server wali baat', () {
      expect(
        apiHttpErrorMessage(status: 429, body: '', providerLabel: 'Gemini'),
        contains('limit'),
      );
      expect(
        apiHttpErrorMessage(status: 500, body: '', providerLabel: 'Gemini'),
        contains('server'),
      );
    });

    test('network galti ki wajah', () {
      expect(
        networkErrorMessage(Exception('Failed host lookup: x')),
        contains('address mila hi nahi'),
      );
      expect(
        networkErrorMessage(Exception('CLEARTEXT communication not permitted')),
        contains('https'),
      );
      expect(
        networkErrorMessage(Exception('TimeoutException')),
        contains('der'),
      );
    });
  });

  group('history API ke hisaab se saaf hoti hai', () {
    test('greeting (assistant pehle) hat ti hai, lagataar judte hain', () {
      final out = sanitizeChatHistory(const [
        ChatTurn(false, 'Hello Aaku! Main MEEKU hoon'),
        ChatTurn(true, 'hello'),
        ChatTurn(false, 'Hello Aaku! Bolo'),
        ChatTurn(true, 'kya kr rahi'),
        ChatTurn(true, 'batao na'),
      ]);
      expect(out.length, 3);
      expect(out.first.fromUser, isTrue);
      expect(out.last.text, 'kya kr rahi\nbatao na');
    });

    test('body mein stream band hai', () {
      final body = customChatBody('mercury-3', const [
        ChatTurn(true, 'kya kr rahi'),
      ]);
      expect(body['stream'], isFalse);
      expect(body['model'], 'mercury-3');
    });
  });
}
