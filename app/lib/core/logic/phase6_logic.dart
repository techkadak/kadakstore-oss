import '../models/models.dart';

/// Phase 6 (2026-12-21) — onboarding, permission setup, update pop-up
/// aur empty/error screens ke shudh (pure) faisle. UI yahi use karti
/// hai taaki har number/daava asal data se aaye aur test ho sake:
/// nakli "Huge Library / Top Rated / Boost +45%" jaisi baat yahan
/// jaan-boojh kar nahi hai (ui-ref-18 ke woh hisse chhode gaye hain).

// ---------------------------------------------------------------------------
// Onboarding — 6 screen (ui-ref-18 andaaz, sach wala text)
// ---------------------------------------------------------------------------

enum OnboardingVisual {
  welcome,
  appLibrary,
  downloadInstall,
  browserCleaner,
  themes,
  allSet,
}

class OnboardingSlideData {
  final OnboardingVisual visual;

  /// Pehli line (safed/textPrimary) aur dusri accent line.
  final String titleLead;
  final String titleAccent;
  final String subtitle;

  /// Chhote sach wale chip — koi rating/boost daava nahi.
  final List<String> chips;

  const OnboardingSlideData({
    required this.visual,
    required this.titleLead,
    required this.titleAccent,
    required this.subtitle,
    required this.chips,
  });
}

/// 6 onboarding slide asal ginti ke saath. Ginti pata na ho (0) toh
/// number wala daava hi nahi banta — generic sach wala text aata hai.
/// Theme/nav ginti caller enum se deta hai taaki purana "16-theme"
/// jaisa stale daava dobara na bane.
List<OnboardingSlideData> buildOnboardingSlides({
  required int catalogAppCount,
  required int directDownloadCount,
  required int colorThemeCount,
  required int animeThemeCount,
  required int navDesignCount,
}) {
  final hasCount = catalogAppCount > 0;
  final hasDirect = directDownloadCount > 0;
  return [
    const OnboardingSlideData(
      visual: OnboardingVisual.welcome,
      titleLead: 'Welcome to',
      titleAccent: 'Kadak Store',
      subtitle:
          'Tumhara all-in-one Android hub — free aur open-source apps, '
          'browser aur phone cleaner, sab ek hi jagah.',
      chips: ['Apps', 'Browser', 'Cleaner'],
    ),
    OnboardingSlideData(
      visual: OnboardingVisual.appLibrary,
      titleLead: 'Explore',
      titleAccent: hasCount
          ? '$catalogAppCount Apps ki Library'
          : 'App Library',
      subtitle: hasCount
          ? 'Tech Kadak catalog ke $catalogAppCount apps — har app ke saath '
                'asal jaankari, Hinglish guide aur source link.'
          : 'Open-source apps ki library — har app ke saath asal jaankari, '
                'Hinglish guide aur source link.',
      chips: [
        if (hasDirect) '$directDownloadCount direct download',
        'GitHub • F-Droid source',
        'Hinglish guide',
      ],
    ),
    const OnboardingSlideData(
      visual: OnboardingVisual.downloadInstall,
      titleLead: 'Download & Install',
      titleAccent: 'Ek Tap Mein',
      subtitle:
          'APK background mein download hota hai, upstream checksum mile '
          'toh SHA-256 verify hota hai, phir Android installer khulta hai.',
      chips: ['Background download', 'Pause / Resume', 'SHA-256 check'],
    ),
    const OnboardingSlideData(
      visual: OnboardingVisual.browserCleaner,
      titleLead: 'Sirf App Store',
      titleAccent: 'Nahi Hai',
      subtitle:
          'Miku Browser se web ghumo, Phone Cleaner se junk aur duplicate '
          'files saaf karo — delete se pehle hamesha preview aur confirm.',
      chips: ['Miku Browser', 'Phone Cleaner', 'Delete preview'],
    ),
    OnboardingSlideData(
      visual: OnboardingVisual.themes,
      titleLead: 'Themes &',
      titleAccent: 'Customize',
      subtitle:
          '$colorThemeCount complete UI theme, $animeThemeCount anime '
          'video theme aur $navDesignCount '
          'bottom-nav style — neeche rang dabakar abhi apna theme chuno, '
          'baad mein Settings > Appearance se kabhi bhi badlo.',
      chips: [
        '$colorThemeCount UI themes',
        '$animeThemeCount anime themes 🎬',
        '$navDesignCount nav styles',
        'Light / Dark / AMOLED',
      ],
    ),
    const OnboardingSlideData(
      visual: OnboardingVisual.allSet,
      titleLead: "You're",
      titleAccent: 'All Set!',
      subtitle:
          'Bas ek chhota permission setup bacha hai — phir Kadak Store '
          'tumhara. Permission baad mein bhi de sakte ho, zabardasti nahi.',
      chips: ['Apps', 'Browser', 'Cleaner'],
    ),
  ];
}

// ---------------------------------------------------------------------------
// Permission setup — sirf asal zaroori permission, asal wajah ke saath
// ---------------------------------------------------------------------------

/// Setup screen par dikhne wali permission. Storage Access jaan-boojh
/// kar NAHI hai: download app ke apne folder / Downloads/KadakStore
/// mein jaata hai, uske liye storage permission chahiye hi nahi
/// (ui-ref-17 ka "Storage Required" nakli tha). Background download
/// bhi koi permission nahi hai — woh foreground service se chalta
/// hai, notification sirf progress dikhati hai.
enum KadakSetupPermission { installUnknownApps, notifications, mediaLibrary }

class SetupPermissionInfo {
  final KadakSetupPermission kind;
  final String title;

  /// 'Install ke liye zaroori' / 'Recommended' — asal zaroorat se.
  final String levelLabel;
  final bool isRequired;

  /// Kyun chahiye — Hinglish mein, sach wali wajah.
  final String reason;

  /// Na do toh kya hoga — daraana nahi, sach batana hai.
  final String deniedNote;

  const SetupPermissionInfo({
    required this.kind,
    required this.title,
    required this.levelLabel,
    required this.isRequired,
    required this.reason,
    required this.deniedNote,
  });
}

const List<SetupPermissionInfo> setupPermissionInfos = [
  SetupPermissionInfo(
    kind: KadakSetupPermission.installUnknownApps,
    title: 'Install Unknown Apps',
    levelLabel: 'Install ke liye zaroori',
    isRequired: true,
    reason:
        'Kadak Store se download kiye APK install karne ke liye Android '
        'ye ijaazat maangta hai. Bina iske installer khulega hi nahi.',
    deniedNote:
        'Abhi na do toh koi baat nahi — pehle install par Android khud '
        'yehi screen khol dega.',
  ),
  SetupPermissionInfo(
    kind: KadakSetupPermission.notifications,
    title: 'Notifications',
    levelLabel: 'Recommended',
    isRequired: false,
    reason:
        'Download progress, download poora hone aur naye update ki '
        'khabar notification mein dikhti hai. Background download '
        'wahi se Pause/Resume bhi hota hai.',
    deniedNote:
        'Bina iske download phir bhi chalega, bas progress notification '
        'nahi dikhegi.',
  ),
  SetupPermissionInfo(
    kind: KadakSetupPermission.mediaLibrary,
    title: 'Photos, Videos & Audio',
    levelLabel: 'Cleaner ke liye recommended',
    isRequired: false,
    reason:
        'Phone Cleaner duplicate photo/video aur badi media files '
        'dhoondhne ke liye ye dekhta hai. Sirf Cleaner ke kaam ki hai.',
    deniedNote:
        'Abhi na do toh Cleaner kholne par wahan maangi jayegi — '
        'baaki app bina iske poora chalega.',
  ),
];

enum PermissionGrantState {
  granted,

  /// Kuch mila, sab nahi (Android 14+ selected photos jaisa).
  partial,
  denied,

  /// User ne mana kiya aur Android ab prompt bhi nahi dikhayega —
  /// sirf App Settings se milegi.
  permanentlyDenied,

  /// Is Android version par ye permission hai hi nahi / pehle se mili
  /// hui maani jati hai (jaise Android 12- par notifications).
  notApplicable,

  /// Native taraf se haalat pata nahi chali (test/desktop).
  unknown,
}

/// Android ke sanketon se asal haalat. Permanent deny tabhi bolte
/// hain jab pehle maanga gaya ho, mila na ho, aur Android rationale
/// bhi na dikhaye — pehli baar rationale false hota hai, woh
/// permanent nahi hai.
PermissionGrantState resolveGrantState({
  required bool granted,
  bool partial = false,
  bool applicable = true,
  bool shouldShowRationale = false,
  bool askedBefore = false,
}) {
  if (!applicable) return PermissionGrantState.notApplicable;
  if (granted && partial) return PermissionGrantState.partial;
  if (granted) return PermissionGrantState.granted;
  if (partial) return PermissionGrantState.partial;
  if (askedBefore && !shouldShowRationale) {
    return PermissionGrantState.permanentlyDenied;
  }
  return PermissionGrantState.denied;
}

enum PermissionNextAction {
  /// Mil gayi hai — kuch karna nahi.
  none,

  /// App ke andar se Android runtime prompt maango.
  requestInApp,

  /// Android ki khaas system screen kholo (Install Unknown Apps).
  openSystemScreen,

  /// Prompt band ho chuka hai — App Settings bhejo.
  openAppSettings,
}

PermissionNextAction permissionNextAction(
  KadakSetupPermission kind,
  PermissionGrantState state,
) {
  switch (state) {
    case PermissionGrantState.granted:
    case PermissionGrantState.notApplicable:
      return PermissionNextAction.none;
    case PermissionGrantState.partial:
      // Aadhi mili hai — poori maangna abhi bhi prompt se ho sakta hai.
      return kind == KadakSetupPermission.installUnknownApps
          ? PermissionNextAction.openSystemScreen
          : PermissionNextAction.requestInApp;
    case PermissionGrantState.permanentlyDenied:
      return kind == KadakSetupPermission.installUnknownApps
          ? PermissionNextAction.openSystemScreen
          : PermissionNextAction.openAppSettings;
    case PermissionGrantState.denied:
    case PermissionGrantState.unknown:
      return kind == KadakSetupPermission.installUnknownApps
          ? PermissionNextAction.openSystemScreen
          : PermissionNextAction.requestInApp;
  }
}

/// Native bridge ke map se teeno permission ki asal haalat.
class SetupPermissionStatus {
  final PermissionGrantState installUnknownApps;
  final PermissionGrantState notifications;
  final PermissionGrantState mediaLibrary;
  final int sdkInt;

  const SetupPermissionStatus({
    this.installUnknownApps = PermissionGrantState.unknown,
    this.notifications = PermissionGrantState.unknown,
    this.mediaLibrary = PermissionGrantState.unknown,
    this.sdkInt = 0,
  });

  PermissionGrantState stateFor(KadakSetupPermission kind) => switch (kind) {
    KadakSetupPermission.installUnknownApps => installUnknownApps,
    KadakSetupPermission.notifications => notifications,
    KadakSetupPermission.mediaLibrary => mediaLibrary,
  };

  /// [askedNotifications]/[askedMedia] Dart taraf persist hote hain —
  /// permanent-deny pehchan ke liye "pehle maanga tha" jaanna zaroori
  /// hai, Android akela ye nahi batata.
  factory SetupPermissionStatus.fromNativeMap(
    Map<String, dynamic> map, {
    bool askedNotifications = false,
    bool askedMedia = false,
  }) {
    Map<String, dynamic> sub(String key) {
      final v = map[key];
      return v is Map ? Map<String, dynamic>.from(v) : const {};
    }

    final install = sub('installUnknownApps');
    final notif = sub('notifications');
    final media = sub('mediaLibrary');
    return SetupPermissionStatus(
      sdkInt: (map['sdkInt'] as num?)?.toInt() ?? 0,
      installUnknownApps: resolveGrantState(
        granted: install['granted'] == true,
        applicable: install['applicable'] != false,
      ),
      notifications: resolveGrantState(
        granted: notif['granted'] == true,
        applicable: notif['applicable'] != false,
        shouldShowRationale: notif['shouldShowRationale'] == true,
        askedBefore: askedNotifications,
      ),
      mediaLibrary: resolveGrantState(
        granted: media['granted'] == true,
        partial: media['partial'] == true,
        applicable: media['applicable'] != false,
        shouldShowRationale: media['shouldShowRationale'] == true,
        askedBefore: askedMedia,
      ),
    );
  }
}

/// Toggle/Allow ke paas dikhne wala sach wala status shabd.
String permissionStateLabel(PermissionGrantState state) => switch (state) {
  PermissionGrantState.granted => 'Mil gayi ✓',
  PermissionGrantState.partial => 'Aadhi mili hai',
  PermissionGrantState.denied => 'Abhi nahi mili',
  PermissionGrantState.permanentlyDenied => 'Settings se milegi',
  PermissionGrantState.notApplicable => 'Is Android par zaroorat nahi',
  PermissionGrantState.unknown => 'Haalat pata nahi',
};

// ---------------------------------------------------------------------------
// Update pop-up — asal changelog se What's New (ui-ref-19 andaaz)
// ---------------------------------------------------------------------------

enum WhatsNewCategory {
  newFeature('New Feature'),
  uiUpgrade('UI Upgrade'),
  performance('Performance'),
  bugFix('Bug Fixes'),
  security('Security'),
  general('Update');

  final String label;
  const WhatsNewCategory(this.label);
}

class WhatsNewItem {
  final WhatsNewCategory category;

  /// "LEAD — rest" / "LEAD: rest" ka lead hissa, ho toh.
  final String? lead;
  final String rest;

  const WhatsNewItem({required this.category, this.lead, required this.rest});
}

class WhatsNewSection {
  final String title;
  final List<WhatsNewItem> items;
  const WhatsNewSection({required this.title, required this.items});
}

String _cleanChangelogLine(String line) {
  return line
      .replaceAllMapped(
        RegExp(r'!\[([^\]]*)\]\([^)]*\)'),
        (m) => '', // markdown image pop-up mein nahi
      )
      .replaceAllMapped(
        RegExp(r'\[([^\]]+)\]\([^)]*\)'),
        (m) => m.group(1) ?? '',
      )
      .replaceAll('**', '')
      .replaceAll('__', '')
      .replaceAll('`', '')
      .trim();
}

/// Changelog ki woh line jo user ke kaam ki nahi hai: mandatory
/// nishaan, ya GitHub web-fallback ki bani-banayi line.
bool _isChangelogJunk(String line) {
  final l = line.toLowerCase();
  if (l.contains('[critical]') || l.contains('mandatory:')) return true;
  if (RegExp(r'^signed release .+ on github\.?$').hasMatch(l)) return true;
  return false;
}

WhatsNewCategory classifyWhatsNew(String heading, String line) {
  final h = heading.toLowerCase();
  final l = line.toLowerCase();
  bool has(List<String> words, String s) => words.any(s.contains);
  // Line ke pakke sanket pehle — "Sudhaar" jaise aam heading ke
  // neeche speed wali line performance hi rahegi, bug-fix nahi.
  if (has(['fix', 'bug', 'crash'], l)) return WhatsNewCategory.bugFix;
  if (has(['sha-256', 'signing', 'security', 'suraksha'], l)) {
    return WhatsNewCategory.security;
  }
  if (has(['performance', 'faster', 'speed', 'halka', 'tez'], l)) {
    return WhatsNewCategory.performance;
  }
  if (has(['theme', 'design', 'ui ', 'pop-up', 'popup', 'layout'], l)) {
    return WhatsNewCategory.uiUpgrade;
  }
  if (has(['new ', 'naya', 'added', 'feature'], l)) {
    return WhatsNewCategory.newFeature;
  }
  if (has(['fix', 'bug'], h)) return WhatsNewCategory.bugFix;
  if (has(['security', 'suraksha'], h)) return WhatsNewCategory.security;
  if (has(['performance', 'speed', 'tez'], h)) {
    return WhatsNewCategory.performance;
  }
  if (has(['ui', 'design', 'theme', 'look'], h)) {
    return WhatsNewCategory.uiUpgrade;
  }
  if (has(['new', 'naya', 'added', 'feature'], h)) {
    return WhatsNewCategory.newFeature;
  }
  return WhatsNewCategory.general;
}

/// Asal release notes ko section + item mein todo. Notes khaali/junk
/// hi hon toh khaali list — UI tab sach bolti hai ki notes GitHub par
/// hain, nakli "bug fixes and improvements" nahi banati.
List<WhatsNewSection> parseWhatsNew(String notes) {
  final sections = <String, List<WhatsNewItem>>{};
  var current = 'Kya Naya Hai ✨';
  for (final raw in notes.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      final heading = _cleanChangelogLine(
        line.replaceFirst(RegExp(r'^#+\s*'), ''),
      );
      if (heading.isNotEmpty && !_isChangelogJunk(heading)) {
        current = heading;
      }
      continue;
    }
    final item = _cleanChangelogLine(
      line.replaceFirst(RegExp(r'^[-*•]\s*'), ''),
    );
    if (item.isEmpty || _isChangelogJunk(item)) continue;
    String? lead;
    var rest = item;
    for (final sep in const [' — ', ': ']) {
      final at = item.indexOf(sep);
      if (at > 0 && at <= 48) {
        lead = item.substring(0, at).trim();
        rest = item.substring(at + sep.length).trim();
        break;
      }
    }
    sections
        .putIfAbsent(current, () => [])
        .add(
          WhatsNewItem(
            category: classifyWhatsNew(current, item),
            lead: lead,
            rest: rest,
          ),
        );
  }
  return [
    for (final e in sections.entries)
      if (e.value.isNotEmpty) WhatsNewSection(title: e.key, items: e.value),
  ];
}

/// Size asal ho tabhi label; 0/unknown par null (chip hi nahi dikhegi,
/// "Unknown" ya nakli MB nahi).
String? updateSizeLabel(int apkSizeBytes) =>
    apkSizeBytes > 0 ? formatBytes(apkSizeBytes) : null;

// ---------------------------------------------------------------------------
// Empty / error screens — wajah + recovery action, har haalat mein
// ---------------------------------------------------------------------------

enum KadakEmptyKind {
  offline,
  noSearchResults,
  downloadFailed,
  releaseNotFound,
  permissionDenied,
  emptyBookmarks,
  emptyDownloads,
  emptySection,
}

class KadakEmptyCopy {
  final String title;

  /// Kyun khaali/error hai — sach wali wajah.
  final String reason;

  /// Recovery button ka label; null ho toh button nahi (jhootha
  /// action nahi dikhate).
  final String? actionLabel;

  const KadakEmptyCopy({
    required this.title,
    required this.reason,
    this.actionLabel,
  });
}

/// Har empty/error haalat ki copy. [detail] asal error/query naam ho
/// toh wajah mein judta hai; na ho toh generic sach.
KadakEmptyCopy kadakEmptyCopy(KadakEmptyKind kind, {String? detail}) {
  final d = detail?.trim();
  final hasDetail = d != null && d.isNotEmpty;
  return switch (kind) {
    KadakEmptyKind.offline => KadakEmptyCopy(
      title: 'Internet nahi mil raha',
      reason: hasDetail
          ? '$d\nSaved apps aur downloads bina internet ke bhi dikhenge; '
                'nayi jaankari ke liye connection chahiye.'
          : 'Connection check karo. Saved apps aur downloads bina '
                'internet ke bhi dikhenge; nayi jaankari ke liye '
                'connection chahiye.',
      actionLabel: 'Phir Try Karo',
    ),
    KadakEmptyKind.noSearchResults => KadakEmptyCopy(
      title: 'Kuch nahi mila',
      reason: hasDetail
          ? '"$d" ke liye koi app nahi mila. Naam ki spelling badal kar '
                'ya chhota shabd likh kar dekho.'
          : 'Is search ke liye koi app nahi mila. Naam ki spelling '
                'badal kar ya chhota shabd likh kar dekho.',
      actionLabel: 'Search Saaf Karo',
    ),
    KadakEmptyKind.downloadFailed => KadakEmptyCopy(
      title: 'Download fail ho gaya',
      reason: hasDetail
          ? d
          : 'Download poora nahi ho paya. Internet aur phone ki khaali '
                'jagah check karke phir try karo — aadha download wahi '
                'se resume hoga jahan server support kare.',
      actionLabel: 'Phir Try Karo',
    ),
    KadakEmptyKind.releaseNotFound => KadakEmptyCopy(
      title: 'Release nahi mila',
      reason: hasDetail
          ? d
          : 'GitHub par is app ka download wala release nahi mila. '
                'Ho sakta hai developer ne APK asset diya hi na ho — '
                'official page par asal jaankari milegi.',
      actionLabel: 'Official Page Kholo',
    ),
    KadakEmptyKind.permissionDenied => KadakEmptyCopy(
      title: 'Permission nahi mili',
      reason: hasDetail
          ? d
          : 'Ye kaam bina permission ke nahi hoga. Settings se '
                'permission dekar wapas aao, ya bina is feature ke '
                'aage badho — baaki app chalega.',
      actionLabel: 'Settings Kholo',
    ),
    KadakEmptyKind.emptyBookmarks => const KadakEmptyCopy(
      title: 'Abhi koi bookmark nahi hai',
      reason:
          'Jo app ya page pasand aaye, uspar bookmark dabao — woh '
          'yahan save ho jayega.',
      actionLabel: 'Apps Dekho',
    ),
    KadakEmptyKind.emptyDownloads => const KadakEmptyCopy(
      title: 'Abhi koi download nahi hai',
      reason:
          'Library se koi app download karo, uski progress aur APK '
          'yahan dikhega.',
      actionLabel: 'Apps Dekho',
    ),
    KadakEmptyKind.emptySection => const KadakEmptyCopy(
      title: 'Is section mein abhi kuch nahi hai',
      reason:
          'Jaise hi naye apps aayenge, ye section bhar jayega. '
          'Tab tak poori library dekho.',
      actionLabel: 'Apps Dekho',
    ),
  };
}
