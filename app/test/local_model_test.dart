import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/features/assistant/assistant_logic.dart';

void main() {
  group('Local Model (bina API) — Qwen2.5 0.5B', () {
    test('teesra provider hai, label saaf hai', () {
      expect(ChatProvider.values, contains(ChatProvider.local));
      expect(ChatProvider.local.label, 'Local Model (bina API)');
      expect(ChatProviderX.fromName('local'), ChatProvider.local);
      // Purani setting waise hi chalegi.
      expect(ChatProviderX.fromName('custom'), ChatProvider.custom);
      expect(ChatProviderX.fromName(null), ChatProvider.gemini);
      expect(ChatProviderX.fromName('kuch-bhi'), ChatProvider.gemini);
    });

    test('model official jagah se hai, size saaf dikhta hai', () {
      expect(localModelName, contains('Qwen2.5'));
      expect(
        localModelUrl,
        startsWith('https://huggingface.co/litert-community/'),
      );
      expect(localModelUrl, endsWith(localModelFile));
      expect(localModelFile, endsWith('.task'));
      // Asal size ~547 MB, label wahi bataye.
      expect(localModelSizeBytes, 546660344);
      expect(localModelSizeLabel, '547 MB');
    });

    test('galti ki asal wajah Hinglish mein', () {
      expect(
        localModelErrorMessage(Exception('User cancelled')),
        contains('rok diya'),
      );
      expect(
        localModelErrorMessage(Exception('No space left on device')),
        contains('jagah kam'),
      );
      expect(
        localModelErrorMessage(Exception('SocketException: failed')),
        contains('internet nahi mila'),
      );
      expect(
        localModelErrorMessage(Exception('out of memory')),
        contains('memory kam'),
      );
      expect(
        localModelErrorMessage(Exception('kuch aur')),
        contains('gadbad'),
      );
    });
  });
}
