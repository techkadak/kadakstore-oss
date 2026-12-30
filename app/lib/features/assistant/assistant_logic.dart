import 'meeku_face.dart';

/// MEEKU Chat ke fix jawab — bina API ke, phone par hi.
/// v3.21.0 (Rohit ka order 2026-12-30): AI voice system hata diya,
/// sirf chatting system rakha. Jo baat yahan na mile, woh custom
/// API ya Gemini free API se jawab legi.
/// Payment/UPI kabhi khud nahi — rule yahin pakka hai.
enum AssistantAction {
  none,
  goApps,
  goCategories,
  goBrowser,
  goCleaner,
  refusedPayment,
}

class AssistantReply {
  final String text;
  final Emotion emotion;
  final AssistantAction action;
  const AssistantReply(
    this.text,
    this.emotion, {
    this.action = AssistantAction.none,
  });
}

bool _has(String t, List<String> words) => words.any(t.contains);

AssistantReply? fixCommandReply(String raw, {DateTime? now}) {
  final t = raw.toLowerCase().trim();
  if (t.isEmpty) return null;
  final at = now ?? DateTime.now();

  // Payment/UPI kabhi khud nahi karegi.
  if (_has(t, ['upi', 'payment', 'paise bhej', 'paisa bhej', 'pay kar'])) {
    return const AssistantReply(
      'Payment main khud kabhi nahi karungi Aaku, ye suraksha ka rule hai. '
      'Tum khud apne haath se karna.',
      Emotion.nakhre,
      action: AssistantAction.refusedPayment,
    );
  }
  if (_has(t, ['time kya', 'samay kya', 'kitne baje'])) {
    final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final min = at.minute.toString().padLeft(2, '0');
    final ap = at.hour < 12 ? 'subah' : (at.hour < 17 ? 'dopahar' : 'shaam');
    return AssistantReply('Abhi $ap ke $h:$min baje hain Aaku.', Emotion.happy);
  }
  if (_has(t, ['aaj ki date', 'tarikh', 'taarikh', 'date kya'])) {
    return AssistantReply(
      'Aaj ${at.day}/${at.month}/${at.year} hai Aaku.',
      Emotion.happy,
    );
  }
  if (_has(t, ['apps kholo', 'home kholo', 'store kholo'])) {
    return const AssistantReply(
      'Apps wala hissa khol diya Aaku.',
      Emotion.happy,
      action: AssistantAction.goApps,
    );
  }
  if (_has(t, ['categories kholo', 'category kholo'])) {
    return const AssistantReply(
      'Categories khol di Aaku.',
      Emotion.happy,
      action: AssistantAction.goCategories,
    );
  }
  if (_has(t, ['browser kholo'])) {
    return const AssistantReply(
      'Browser khol diya Aaku.',
      Emotion.happy,
      action: AssistantAction.goBrowser,
    );
  }
  if (_has(t, ['cleaner kholo', 'saaf karo phone'])) {
    return const AssistantReply(
      'Cleaner khol diya Aaku.',
      Emotion.happy,
      action: AssistantAction.goCleaner,
    );
  }
  if (_has(t, ['joke', 'chutkula', 'hasao'])) {
    return const AssistantReply(
      'Ek phone doosre se bola, tu itna slow kyun hai? Doosra bola, '
      'kyunki mere andar KadakStore ke apps bhar gaye hain! Haha.',
      Emotion.laugh,
    );
  }
  if (_has(t, ['shayari', 'sher sunao'])) {
    return const AssistantReply(
      'Chaandni raat mein teri yaad aayi, dil ne kaha bas yahi to hai '
      'meri duniya saari.',
      Emotion.love,
    );
  }
  if (_has(t, ['kaun ho', 'tumhara naam', 'apna naam'])) {
    return const AssistantReply(
      'Main MEEKU hoon Aaku, tumhari apni chat dost, KadakStore ke '
      'andar rehti hoon.',
      Emotion.shy,
    );
  }
  if (_has(t, ['hello', 'namaste', 'hey meeku', 'hi meeku']) ||
      t == 'hi' ||
      t == 'hii' ||
      t == 'hey') {
    return const AssistantReply(
      'Hello Aaku! Bolo, kya baat karni hai aaj?',
      Emotion.excited,
    );
  }
  return null;
}

Emotion emotionForAnswer(String text) {
  final t = text.toLowerCase();
  if (_has(t, ['haha', 'hehe', 'mazedaar', 'funny'])) return Emotion.laugh;
  if (_has(t, ['pyaar', 'dil', 'cute'])) return Emotion.love;
  if (_has(t, ['sorry', 'maaf', 'udaas', 'dukh'])) return Emotion.sad;
  if (_has(t, ['wah', 'badhiya', 'shandaar', 'ho gaya'])) {
    return Emotion.excited;
  }
  if (t.contains('?')) return Emotion.thinking;
  return Emotion.happy;
}

/// Chat kahan se chalegi — Rohit ki apni custom API ya Gemini
/// free wali. Key hamesha user khud settings mein daalta hai,
/// code mein kabhi hardcode nahi hoti.
enum ChatProvider { custom, gemini }

extension ChatProviderX on ChatProvider {
  String get label => switch (this) {
    ChatProvider.custom => 'Custom API',
    ChatProvider.gemini => 'Gemini Free',
  };

  /// Pehli baar Gemini Free hi chuna rehta hai (Rohit ka order).
  static ChatProvider fromName(String? name) =>
      name == 'custom' ? ChatProvider.custom : ChatProvider.gemini;
}

/// Gemini free ke aam model — "Model lao" dabane par asal list
/// Google se khud aa jati hai, ye sirf shuruaat ke liye hain.
const geminiDefaultModels = <String>[
  'gemini-2.5-flash',
  'gemini-2.5-flash-lite',
  'gemini-2.0-flash',
];

const meekuSystemPrompt =
    'Tum MEEKU ho, Rohit ki cute AI chat dost, KadakStore app ke '
    'andar. Hamesha natural Hinglish mein chhota, pyaara aur saaf '
    'jawab do. 2-4 line se zyada mat bolo jab tak zaroori na ho. '
    'User ko Aaku bulao.';

/// Ek chat message — history API ko bhejne aur save karne ke liye.
class ChatTurn {
  final bool fromUser;
  final String text;
  const ChatTurn(this.fromUser, this.text);

  Map<String, dynamic> toJson() => {'u': fromUser, 't': text};

  static ChatTurn? fromJson(Object? raw) {
    if (raw is Map && raw['t'] is String) {
      return ChatTurn(raw['u'] == true, raw['t'] as String);
    }
    return null;
  }
}

/// Custom (OpenAI-compatible) API ka request body.
Map<String, dynamic> customChatBody(String model, List<ChatTurn> history) {
  return {
    'model': model,
    'messages': [
      {'role': 'system', 'content': meekuSystemPrompt},
      for (final turn in history)
        {'role': turn.fromUser ? 'user' : 'assistant', 'content': turn.text},
    ],
    'temperature': 0.8,
  };
}

/// Gemini generateContent ka request body.
Map<String, dynamic> geminiChatBody(List<ChatTurn> history) {
  return {
    'systemInstruction': {
      'parts': [
        {'text': meekuSystemPrompt},
      ],
    },
    'contents': [
      for (final turn in history)
        {
          'role': turn.fromUser ? 'user' : 'model',
          'parts': [
            {'text': turn.text},
          ],
        },
    ],
    'generationConfig': {'temperature': 0.8},
  };
}

/// Gemini jawab se text nikalo; na mile toh null.
String? geminiAnswerText(Object? decoded) {
  if (decoded is! Map) return null;
  final candidates = decoded['candidates'] as List?;
  if (candidates == null || candidates.isEmpty) return null;
  final content = (candidates.first as Map?)?['content'] as Map?;
  final parts = content?['parts'] as List?;
  if (parts == null) return null;
  final text = parts
      .whereType<Map>()
      .map((p) => p['text'] as String? ?? '')
      .join()
      .trim();
  return text.isEmpty ? null : text;
}

/// Gemini model list se sirf woh model jo generateContent kar
/// sakte hain; "models/" aage se hata kar, flash wale pehle.
List<String> geminiModelsFromList(Object? decoded) {
  if (decoded is! Map) return const [];
  final models = decoded['models'] as List? ?? const [];
  final out = <String>[];
  for (final m in models) {
    if (m is! Map) continue;
    final name = m['name'] as String? ?? '';
    final methods = (m['supportedGenerationMethods'] as List? ?? const [])
        .whereType<String>();
    if (!methods.contains('generateContent')) continue;
    final id = name.startsWith('models/') ? name.substring(7) : name;
    if (id.isNotEmpty && !out.contains(id)) out.add(id);
  }
  out.sort((a, b) {
    final af = a.contains('flash') ? 0 : 1;
    final bf = b.contains('flash') ? 0 : 1;
    if (af != bf) return af - bf;
    return a.compareTo(b);
  });
  return out;
}
