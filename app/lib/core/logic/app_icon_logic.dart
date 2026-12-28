import '../models/models.dart';

/// Tagda icon system (v3.15.0): har app ke liye official icon
/// sources ki chain, taaki letter placeholder sirf aakhri option
/// ho. Rohit ke screenshot mein GitHub snapshot apps (iconUrl
/// null) sirf B/A/C/S/D letter dikha rahe the — ab unke liye bhi
/// asal official icon try hota hai.
///
/// Chain order:
/// 1. Catalog ka asal `iconUrl` (real official icon).
/// 2. Wahi icon jsDelivr CDN mirror se (raw.githubusercontent
///    slow/block ho toh dusra host) — ya ulta.
/// 3. F-Droid ka official repo icon (packageName ho toh):
///    f-droid.org/repo/PKG/en-US/icon.png — app F-Droid par
///    hai toh asal icon milega, nahi hai toh 404 aur agla try.
/// 4. GitHub repo ke andar ke official icon paths (fullName ho
///    toh): fastlane metadata icon, Play Store launcher icon,
///    mipmap launcher — repo mein jo asal file hai wahi load
///    hogi, baaki 404 hokar agla try hoga.
///
/// Developer avatar kabhi icon nahi banta (purana niyam): iconUrl
/// avatar ke barabar ho toh use chain se bahar rakha jata hai.
/// Koi guess kiya hua dusre app ka icon kabhi nahi — har URL
/// usi app ke package/repo se banta hai.

/// GitHub repo ke andar aam official icon paths (HEAD = default
/// branch, main/master jo bhi ho).
const List<String> githubRepoIconPaths = [
  'fastlane/metadata/android/en-US/images/icon.png',
  'app/src/main/ic_launcher-playstore.png',
  'app/src/main/res/mipmap-xxxhdpi/ic_launcher.png',
  'metadata/en-US/images/icon.png',
];

/// raw.githubusercontent URL ka jsDelivr mirror (ya ulta), warna
/// null. Ek host fail ho toh dusra wahi asal file deta hai.
String? iconCdnMirrorUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null) return null;
  final parts = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (uri.host == 'raw.githubusercontent.com' && parts.length >= 4) {
    // /owner/repo/branch/path... -> cdn.jsdelivr.net/gh/owner/repo@branch/path...
    final owner = parts[0];
    final repo = parts[1];
    final branch = parts[2];
    final path = parts.sublist(3).join('/');
    return 'https://cdn.jsdelivr.net/gh/$owner/$repo@$branch/$path';
  }
  if (uri.host == 'cdn.jsdelivr.net' &&
      parts.length >= 3 &&
      parts[0] == 'gh' &&
      parts[2].contains('@')) {
    final owner = parts[1];
    final repoBranch = parts[2].split('@');
    if (repoBranch.length != 2) return null;
    final path = parts.sublist(3).join('/');
    if (path.isEmpty) return null;
    return 'https://raw.githubusercontent.com/$owner/${repoBranch[0]}/${repoBranch[1]}/$path';
  }
  return null;
}

/// App ke saare official icon URL chain order mein (dedupe ke
/// saath, max 7). Khaali list = koi asal source hi nahi, tabhi
/// letter/emoji placeholder dikhega.
List<String> appIconChain(StoreApp app) {
  final chain = <String>[];
  void add(String? url) {
    final u = url?.trim();
    if (u == null || u.isEmpty) return;
    if (!chain.contains(u)) chain.add(u);
  }

  final icon = app.iconUrl?.trim();
  final isAvatar =
      icon != null &&
      app.developerAvatarUrl != null &&
      icon == app.developerAvatarUrl!.trim();
  if (!isAvatar) {
    add(icon);
    if (icon != null) add(iconCdnMirrorUrl(icon));
  }

  final pkg = app.packageName?.trim();
  if (pkg != null && pkg.isNotEmpty && pkg.contains('.')) {
    add('https://f-droid.org/repo/$pkg/en-US/icon.png');
  }

  final full = app.fullName.trim();
  if (full.contains('/')) {
    for (final path in githubRepoIconPaths) {
      add('https://raw.githubusercontent.com/$full/HEAD/$path');
    }
  }

  return chain.take(7).toList();
}

/// Primary `iconUrl` ke baad wale fallback URL — AppIconAvatar
/// ko `imageUrl: app.iconUrl` ke saath ye diye jaate hain.
/// Primary khaali/avatar ho toh poori chain hi fallback hai,
/// taaki snapshot apps ka bhi asal icon try ho.
List<String> appIconFallbackUrls(StoreApp app) {
  final chain = appIconChain(app);
  final icon = app.iconUrl?.trim();
  if (icon != null && chain.isNotEmpty && chain.first == icon) {
    return chain.sublist(1);
  }
  return chain;
}
