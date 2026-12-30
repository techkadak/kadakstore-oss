import 'dart:convert';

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

/// Chat kahan se chalegi — Rohit ki apni custom API, Gemini
/// free wali, ya phone ke andar download hua local model
/// (bina API, bina internet). Key hamesha user khud settings
/// mein daalta hai, code mein kabhi hardcode nahi hoti.
enum ChatProvider { custom, gemini, local }

extension ChatProviderX on ChatProvider {
  String get label => switch (this) {
    ChatProvider.custom => 'Custom API',
    ChatProvider.gemini => 'Gemini Free',
    ChatProvider.local => 'Local Model (bina API)',
  };

  /// Pehli baar Gemini Free hi chuna rehta hai (Rohit ka order).
  static ChatProvider fromName(String? name) => switch (name) {
    'custom' => ChatProvider.custom,
    'local' => ChatProvider.local,
    _ => ChatProvider.gemini,
  };
}

/// Local model — Qwen2.5 0.5B Instruct, phone ke andar chalta
/// hai. Ek baar download, phir bina internet/API key chat.
/// Model Apache-2.0 licence ka hai, official litert-community
/// jagah se aata hai, koi token/gated rukawat nahi.
/// Chalane wala engine flutter_gemma (MIT) + MediaPipe hai.
const localModelName = 'Qwen2.5 0.5B Instruct';
const localModelFile =
    'Qwen2.5-0.5B-Instruct_multi-prefill-seq_q8_ekv1280.task';
const localModelUrl =
    'https://huggingface.co/litert-community/Qwen2.5-0.5B-Instruct'
    '/resolve/main/$localModelFile';

/// Asal download size (bytes) — download se pehle user ko
/// saaf dikhaya jata hai.
const localModelSizeBytes = 546660344;

String get localModelSizeLabel =>
    '${(localModelSizeBytes / 1000000).round()} MB';

/// Local model wali galti ki asal wajah Hinglish mein.
String localModelErrorMessage(Object error) {
  final s = error.toString().toLowerCase();
  if (s.contains('cancel')) {
    return 'Download rok diya Aaku. Jab man kare, phir se '
        '"Download karo" dabaa dena.';
  }
  if (s.contains('no space') ||
      s.contains('enospc') ||
      s.contains('storage')) {
    return 'Phone mein jagah kam pad gayi Aaku. Model ko '
        '$localModelSizeLabel jagah chahiye, kuch saaf karke '
        'phir try karo.';
  }
  if (s.contains('socket') ||
      s.contains('connection') ||
      s.contains('network') ||
      s.contains('host lookup')) {
    return 'Download ke liye internet nahi mila Aaku. Wi-Fi '
        'par download karna sabse badhiya rahega, phir chat '
        'bina internet chalegi.';
  }
  if (s.contains('memory') || s.contains('oom') || s.contains('alloc')) {
    return 'Phone ki memory kam pad gayi Aaku. Kuch apps band '
        'karke phir try karo, ya Custom API/Gemini wala option '
        'use karo.';
  }
  return 'Local model mein gadbad ho gayi Aaku. Settings mein '
      '"Test karo" dabaa ke dekho, ya model delete karke phir '
      'download karo.';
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
    // Kuch API bina kahe stream (tukdo mein) jawab bhej deti hain,
    // woh parse nahi hota tha — saaf bol do stream nahi chahiye.
    'stream': false,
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

/// API wali galti — message seedha user ko dikhaya jata hai,
/// isliye Hinglish mein asal wajah likhi hoti hai. Key kabhi
/// is message mein nahi aati.
class ChatApiException implements Exception {
  final String message;
  const ChatApiException(this.message);
  @override
  String toString() => message;
}

/// Base URL saaf karo: aage-peeche ki khaali jagah, aakhir ke
/// slash hatao, scheme na ho toh https:// lagao.
/// "api.example.com/v1/" -> "https://api.example.com/v1"
String normalizeBaseUrl(String raw) {
  var s = raw.trim().replaceAll(RegExp(r'\s+'), '');
  if (s.isEmpty) return '';
  if (!s.contains('://')) s = 'https://$s';
  s = s.replaceAll(RegExp(r'/+$'), '');
  return s;
}

bool _endsWithVersion(String base) =>
    RegExp(r'/v\d+[a-z]*$', caseSensitive: false).hasMatch(base);

/// Chat request kin address par try hogi, pehle sabse sahi wala.
/// v3.21.0 ki gadbad yahi thi: code seedha "$base/chat/completions"
/// jodta tha — base mein /v1 na ho toh address galat ban ke 404
/// aata tha aur user ko sirf "check karo" dikhta tha.
/// Ab: base "https://api.example.com" ho toh pehle
/// /v1/chat/completions, woh 404 de toh /chat/completions.
/// Base pehle se poora endpoint ho toh wahi, double nahi banta.
List<String> chatEndpointCandidates(String rawBase) {
  final base = normalizeBaseUrl(rawBase);
  if (base.isEmpty) return const [];
  if (base.toLowerCase().endsWith('/chat/completions')) return [base];
  if (_endsWithVersion(base)) return ['$base/chat/completions'];
  return ['$base/v1/chat/completions', '$base/chat/completions'];
}

/// Model list kin address par try hogi — chat wale hi niyam.
List<String> modelsEndpointCandidates(String rawBase) {
  var base = normalizeBaseUrl(rawBase);
  if (base.isEmpty) return const [];
  if (base.toLowerCase().endsWith('/chat/completions')) {
    base = base.substring(0, base.length - '/chat/completions'.length);
  }
  if (base.toLowerCase().endsWith('/models')) return [base];
  if (_endsWithVersion(base)) return ['$base/models'];
  return ['$base/v1/models', '$base/models'];
}

/// Custom API jawab se text nikalo — aam format ke saath woh
/// format bhi jo kuch API deti hain: content tukdo ki list,
/// delta, seedha text, output_text. Na mile toh null.
String? customAnswerText(Object? decoded) {
  if (decoded is! Map) return null;
  final choices = decoded['choices'] as List?;
  final first = choices?.firstOrNull;
  if (first is Map) {
    final message = first['message'];
    if (message is Map) {
      final content = _contentText(message['content']);
      if (content != null) return content;
      final reasoning = _contentText(message['reasoning_content']);
      if (reasoning != null) return reasoning;
    }
    final delta = first['delta'];
    if (delta is Map) {
      final content = _contentText(delta['content']);
      if (content != null) return content;
    }
    final text = _contentText(first['text']);
    if (text != null) return text;
  }
  return _contentText(decoded['output_text']) ??
      _contentText(decoded['response']) ??
      _contentText(decoded['content']);
}

String? _contentText(Object? raw) {
  if (raw is String) {
    final t = raw.trim();
    return t.isEmpty ? null : t;
  }
  if (raw is List) {
    final t = raw
        .whereType<Map>()
        .map((p) => p['text'] as String? ?? p['content'] as String? ?? '')
        .join()
        .trim();
    return t.isEmpty ? null : t;
  }
  return null;
}

/// Poora jawab body parse karo — JSON bhi, aur agar server ne
/// phir bhi stream (data: wali lines) bhej diya ho toh woh bhi.
String? parseCustomAnswerBody(String body) {
  final trimmed = body.trim();
  if (trimmed.isEmpty) return null;
  try {
    return customAnswerText(jsonDecode(trimmed));
  } catch (_) {
    // Stream wala jawab: har "data: {...}" line se tukda jodo.
    final buf = StringBuffer();
    for (final line in trimmed.split('\n')) {
      final l = line.trim();
      if (!l.startsWith('data:')) continue;
      final payload = l.substring(5).trim();
      if (payload.isEmpty || payload == '[DONE]') continue;
      try {
        final piece = customAnswerText(jsonDecode(payload));
        if (piece != null) buf.write(piece);
      } catch (_) {}
    }
    final t = buf.toString().trim();
    return t.isEmpty ? null : t;
  }
}

/// Model list ke aam format: {"data":[{"id":...}]},
/// {"models":[{"name":...}]}, ya seedhi naam wali list.
List<String> customModelsFromList(Object? decoded) {
  final out = <String>[];
  void add(String? id) {
    final v = id?.trim() ?? '';
    if (v.isNotEmpty && !out.contains(v)) out.add(v);
  }

  List? list;
  if (decoded is Map) {
    list = (decoded['data'] ?? decoded['models'] ?? decoded['items'])
        as List?;
  } else if (decoded is List) {
    list = decoded;
  }
  for (final m in list ?? const []) {
    if (m is Map) {
      add(m['id'] as String? ?? m['name'] as String?);
    } else if (m is String) {
      add(m);
    }
  }
  out.sort();
  return out;
}

/// Server ke error jawab se asal wajah wali line nikalo.
/// Key ismein kabhi nahi hoti — server ka apna message hai,
/// phir bhi lamba ho toh kaat do.
String? serverErrorDetail(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final err = decoded['error'];
      String? msg;
      if (err is Map) msg = err['message'] as String?;
      if (err is String) msg = err;
      msg ??= decoded['message'] as String? ?? decoded['detail'] as String?;
      final t = msg?.trim() ?? '';
      if (t.isEmpty) return null;
      return t.length > 160 ? '${t.substring(0, 160)}…' : t;
    }
  } catch (_) {}
  return null;
}

/// HTTP status ke hisaab se asal wajah Hinglish mein —
/// generic "check karo" nahi chalega.
String apiHttpErrorMessage({
  required int status,
  required String body,
  required String providerLabel,
  String model = '',
}) {
  final detail = serverErrorDetail(body);
  final tail = detail == null ? '' : ' Server ne kaha: "$detail"';
  return switch (status) {
    400 =>
      '$providerLabel ne request nahi maani Aaku (400). Model ka '
          'naam${model.isEmpty ? '' : ' "$model"'} sahi likha hai '
          'kya, woh dekho.$tail',
    401 || 403 =>
      'Key galat lag rahi hai Aaku ($status). $providerLabel ki '
          'key phir se copy karke daalo, aage-peeche khaali jagah '
          'na ho.$tail',
    404 =>
      'Address ya model nahi mila Aaku (404). Base URL aur model '
          'ka naam check karo — "Model lao" dabaa ke list se chuno, '
          'ya model haath se sahi likho.$tail',
    408 || 504 =>
      '$providerLabel ka server jawab dene mein der kar raha hai '
          'Aaku ($status). Thodi der baad phir try karo.$tail',
    429 =>
      '$providerLabel ki limit khatam ho gayi lagti hai Aaku (429). '
          'Thoda ruk ke try karo, ya doosra model chuno.$tail',
    >= 500 =>
      '$providerLabel ka server abhi gadbad mein hai Aaku '
          '($status). Ye tumhari setting ki galti nahi lagti, '
          'thodi der baad try karo.$tail',
    _ => '$providerLabel se jawab nahi aaya Aaku (HTTP $status).$tail',
  };
}

/// Network wali galti ki asal wajah — internet, address,
/// certificate, http wala address, ya der.
String networkErrorMessage(Object error) {
  final s = error.toString().toLowerCase();
  if (s.contains('cleartext') || s.contains('not permitted by network')) {
    return 'Ye http wala (bina s) address hai Aaku, Android use '
        'rok raha hai. https wala base URL daalo.';
  }
  if (s.contains('handshake') || s.contains('certificate')) {
    return 'Server ka https certificate theek nahi laga Aaku, '
        'isliye connection ruk gaya. Base URL sahi hai kya dekho.';
  }
  if (s.contains('timeout') || s.contains('timed out')) {
    return 'Server jawab dene mein bahut der kar raha hai Aaku. '
        'Internet check karke phir try karo.';
  }
  if (s.contains('failed host lookup') ||
      s.contains('no address associated') ||
      s.contains('name or service not known')) {
    return 'Base URL wala address mila hi nahi Aaku. Internet '
        'chalu hai kya, aur address sahi likha hai kya — dono dekho.';
  }
  if (s.contains('connection refused') ||
      s.contains('connection reset') ||
      s.contains('socket')) {
    return 'Server se connection nahi bana Aaku. Internet aur '
        'base URL check karo, server band bhi ho sakta hai.';
  }
  return 'API se jawab nahi aaya Aaku. Internet check karke '
      '"Test karo" dabaa ke dekho, asal wajah wahi bata dega.';
}

/// API ko bhejne se pehle history saaf karo: shuruaat user se ho
/// (Gemini pehle model wala turn nahi maanta), ek hi taraf ke
/// lagataar message jud jayein, khaali message hatein.
List<ChatTurn> sanitizeChatHistory(List<ChatTurn> turns) {
  final out = <ChatTurn>[];
  for (final turn in turns) {
    final text = turn.text.trim();
    if (text.isEmpty) continue;
    if (out.isEmpty && !turn.fromUser) continue;
    if (out.isNotEmpty && out.last.fromUser == turn.fromUser) {
      final last = out.removeLast();
      out.add(ChatTurn(last.fromUser, '${last.text}\n$text'));
    } else {
      out.add(ChatTurn(turn.fromUser, text));
    }
  }
  return out;
}
