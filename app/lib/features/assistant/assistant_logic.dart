import 'meeku_face.dart';

/// MEEKU Assistant ke fix commands — bina API ke, phone par hi.
/// Jo command yahan na mile, woh custom API se jawab lega.
/// Payment/UPI kabhi khud nahi — rule yahin pakka hai.
enum AssistantAction {
  none,
  torchOn,
  torchOff,
  alarm,
  timer,
  battery,
  volumeUp,
  volumeDown,
  openWifiSettings,
  openBluetoothSettings,
  goApps,
  goCategories,
  goBrowser,
  goCleaner,
  needsApi,
  refusedPayment,
}

class AssistantReply {
  final String text;
  final Emotion emotion;
  final AssistantAction action;
  final int minutes;
  const AssistantReply(
    this.text,
    this.emotion, {
    this.action = AssistantAction.none,
    this.minutes = 0,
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
  if (_has(t, ['torch', 'flashlight', 'light jalao', 'light band'])) {
    final off = _has(t, ['band', 'off', 'bujhao']);
    return AssistantReply(
      off
          ? 'Torch band kar di Aaku.'
          : 'Torch jala di Aaku, dekho kitni roshni hai!',
      Emotion.excited,
      action: off ? AssistantAction.torchOff : AssistantAction.torchOn,
    );
  }
  if (_has(t, ['alarm', 'jagana', 'utha dena'])) {
    final m = RegExp(r'(\d{1,2})\s*(baje|:)').firstMatch(t);
    final hour = m == null ? null : int.tryParse(m.group(1)!);
    if (hour == null) {
      return const AssistantReply(
        'Kitne baje ka alarm lagau Aaku? Jaise bolo, 7 baje ka alarm lagao.',
        Emotion.thinking,
      );
    }
    return AssistantReply(
      'Theek hai Aaku, $hour baje ka alarm laga rahi hoon.',
      Emotion.success,
      action: AssistantAction.alarm,
      minutes: hour,
    );
  }
  if (_has(t, ['timer'])) {
    final m = RegExp(r'(\d{1,3})\s*(minute|min)').firstMatch(t);
    final mins = m == null ? 5 : int.tryParse(m.group(1)!) ?? 5;
    return AssistantReply(
      '$mins minute ka timer laga diya Aaku.',
      Emotion.success,
      action: AssistantAction.timer,
      minutes: mins,
    );
  }
  if (_has(t, ['battery', 'charge kitna'])) {
    return const AssistantReply(
      'Battery check kar rahi hoon...',
      Emotion.thinking,
      action: AssistantAction.battery,
    );
  }
  if (_has(t, ['volume badhao', 'awaaz badhao', 'volume up'])) {
    return const AssistantReply(
      'Awaaz badha di Aaku.',
      Emotion.happy,
      action: AssistantAction.volumeUp,
    );
  }
  if (_has(t, ['volume kam', 'awaaz kam', 'volume down'])) {
    return const AssistantReply(
      'Awaaz kam kar di Aaku.',
      Emotion.happy,
      action: AssistantAction.volumeDown,
    );
  }
  if (_has(t, ['wifi', 'wi-fi'])) {
    return const AssistantReply(
      'Wi-Fi settings khol rahi hoon Aaku, wahan se on-off kar lena.',
      Emotion.happy,
      action: AssistantAction.openWifiSettings,
    );
  }
  if (_has(t, ['bluetooth'])) {
    return const AssistantReply(
      'Bluetooth settings khol rahi hoon Aaku.',
      Emotion.happy,
      action: AssistantAction.openBluetoothSettings,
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
      'Main MEEKU hoon Aaku, tumhari apni assistant, KadakStore ke andar rehti hoon.',
      Emotion.shy,
    );
  }
  if (_has(t, ['hello', 'namaste', 'hey meeku', 'hi meeku'])) {
    return const AssistantReply(
      'Hello Aaku! Bolo, kya karna hai aaj?',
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

/// Assistant ko chahiye wali runtime permissions — sirf wahi jo code
/// asal mein istemal karta hai. Accessibility / overlay /
/// notification-listener yahan jaan-boojh kar nahi hain: woh poore
/// phone ka control dete hain aur alag MEEKU app mein rehte hain.
class AssistantPermission {
  final String kind;
  final String label;
  final String reason;
  final String deniedHelp;
  const AssistantPermission(
    this.kind,
    this.label,
    this.reason,
    this.deniedHelp,
  );
}

const assistantPermissions = <AssistantPermission>[
  AssistantPermission(
    'mic',
    'Mic',
    'Tumhari awaaz sunne ke liye',
    'Mic OFF hai Aaku, main sun nahi sakti. Neeche likh ke baat kar '
        'sakte ho, ya Permissions mein Mic ON kar do.',
  ),
  AssistantPermission(
    'notifications',
    'Notifications',
    'Assistant aur download ki khabar dene ke liye',
    'Notifications OFF hain Aaku, khabar nahi milegi. Baaki sab chalega.',
  ),
  AssistantPermission(
    'camera',
    'Camera (torch ke liye)',
    'Kuch phones par torch jalane ke liye',
    'Camera permission OFF hai Aaku, is phone par torch nahi jalegi. '
        'Baaki commands chalenge.',
  ),
];

AssistantPermission? assistantPermissionByKind(String kind) {
  for (final p in assistantPermissions) {
    if (p.kind == kind) return p;
  }
  return null;
}
