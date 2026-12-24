/// Owner Admin Panel ki chaabi.
///
/// [ownerGmail] abhi PLACEHOLDER hai — asli owner Gmail yahan owner khud
/// daalega. Tab tak koi bhi login owner match nahi karega aur panel band
/// rahega (yeh jaan-bujh kar hai: galat email hardcode karne se behtar hai
/// panel locked rahe). Asli email daalte hi Settings entry + route dono
/// sirf usi verified Gmail ko khulenge.
///
/// Server-side enforcement Firestore rules + Cloud Functions mein bhi hai
/// (firebase/firestore.rules `isAdminOwner()`, docs/OWNER_ADMIN_PANEL.md) —
/// sirf UI chhupana security nahi hai.
abstract final class OwnerAdminConfig {
  /// TODO(owner): apna asli Gmail yahan daalo, phir rules file mein bhi
  /// wahi email badlo aur rules deploy karo (docs/OWNER_ADMIN_PANEL.md).
  static const String ownerGmail = 'ridhirohit0@gmail.com';

  /// Placeholder abhi bhi laga hai kya (asli email set nahi hua).
  static bool get isPlaceholder =>
      ownerGmail.startsWith('[') || !ownerGmail.contains('@');

  /// Owner check: email exact match (case-insensitive) + email_verified.
  /// Placeholder ke saath hamesha false — koi asli email match nahi karega.
  static bool isOwner({required String? email, required bool emailVerified}) {
    if (isPlaceholder || !emailVerified) return false;
    final e = email?.trim().toLowerCase();
    if (e == null || e.isEmpty) return false;
    return e == ownerGmail.trim().toLowerCase();
  }
}
