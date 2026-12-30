/// Phase 4 navigation mapping (pure, unit-testable).
///
/// Bottom nav ab 6 tab hai — Apps, Categories, Browser (beech, ubhra),
/// Cleaner, More, Chat (last mein, slide karke dikhta hai) — par purane
/// 7 StatefulShell branch apni purani order mein hi bache hain,
/// Categories aathvaan aur Chat nauvaan branch bankar judta hai.
/// Isse koi feature nahi khoya: Search/Downloads/Settings/Streak
/// More (drawer) se milte hain, aur purani saved startupTabIndex
/// (0–6) bilkul wahi screen kholti hai jo pehle kholti thi — migration
/// mein koi remap hi nahi chahiye, isliye galat screen par jaane ka
/// koi chance nahi.
abstract final class KadakBranches {
  static const int apps = 0; // /discover (purana Discover)
  static const int search = 1; // /search
  static const int downloads = 2; // /downloads
  static const int settings = 3; // /settings (purana Hub)
  static const int cleaner = 4; // /cleaner
  static const int streak = 5; // /streak
  static const int browser = 6; // /browser
  static const int categories = 7; // /categories (Phase 4 naya)
  static const int chat = 8; // /chat (v3.21.0 MEEKU Chat, last)

  static const int count = 9;

  /// Branch index -> route. Order purani startupTabIndex wali hi hai,
  /// Categories aakhir mein juda hai.
  static const List<String> routes = [
    '/discover',
    '/search',
    '/downloads',
    '/settings',
    '/cleaner',
    '/streak',
    '/browser',
    '/categories',
    '/chat',
  ];
}

/// Bottom-nav tab index (0–5): Apps, Categories, Browser, Cleaner,
/// More, Chat. Chat last mein hai — nav slide karke dikhta hai.
abstract final class KadakNavTabs {
  static const int apps = 0;
  static const int categories = 1;
  static const int browser = 2;
  static const int cleaner = 3;
  static const int more = 4;
  static const int chat = 5;
  static const int count = 6;

  static const List<String> labels = [
    'Apps',
    'Categories',
    'Browser',
    'Cleaner',
    'More',
    'Chat',
  ];
}

/// Kaunsa bottom-nav tab highlight hoga jab [branchIndex] khula hai.
/// Jo branch nav mein seedha nahi hai (Search/Downloads/Settings/
/// Streak) woh More ke neeche aata hai, isliye More highlight hota hai.
int kadakNavTabForBranch(int branchIndex) {
  return switch (branchIndex) {
    KadakBranches.apps => KadakNavTabs.apps,
    KadakBranches.categories => KadakNavTabs.categories,
    KadakBranches.browser => KadakNavTabs.browser,
    KadakBranches.cleaner => KadakNavTabs.cleaner,
    KadakBranches.chat => KadakNavTabs.chat,
    _ => KadakNavTabs.more,
  };
}

/// Bottom-nav tab -> branch. More ka koi branch nahi (drawer khulta
/// hai), isliye null.
int? kadakBranchForNavTab(int tabIndex) {
  return switch (tabIndex) {
    KadakNavTabs.apps => KadakBranches.apps,
    KadakNavTabs.categories => KadakBranches.categories,
    KadakNavTabs.browser => KadakBranches.browser,
    KadakNavTabs.cleaner => KadakBranches.cleaner,
    KadakNavTabs.chat => KadakBranches.chat,
    _ => null,
  };
}

/// Saved startupTabIndex -> startup route. Purane 0–6 bilkul wahi
/// screen jo pehle thi; 7 = Categories, 8 = Chat (naye); usse bahar ki koi bhi
/// value (purani share-code / kharab prefs) safe Apps par girti hai.
String kadakStartupRouteForIndex(int? startupTabIndex) {
  final index = startupTabIndex ?? 0;
  if (index < 0 || index >= KadakBranches.routes.length) {
    return KadakBranches.routes[KadakBranches.apps];
  }
  return KadakBranches.routes[index];
}

/// Drawer/Home quick-tile section -> app-list route kind.
abstract final class KadakAppListKind {
  static const String editorsPicks = 'editors-picks';
  static const String trending = 'trending';
  static const String todaysPick = 'todays-pick';
  static const String newReleases = 'new-releases';
  static const String allApps = 'all-apps';
  static const String bookmarks = 'bookmarks';

  static const List<String> all = [
    editorsPicks,
    trending,
    todaysPick,
    newReleases,
    allApps,
    bookmarks,
  ];

  static String route(String kind) => '/apps-list/$kind';
}
