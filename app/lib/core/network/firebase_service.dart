import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/models.dart';
import '../theme/theme_models.dart';

class FirebaseService {
  bool _ready = false;

  bool get isReady => _ready;

  Future<bool> ensureInitialized() async {
    if (_ready) return true;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _ready = Firebase.apps.isNotEmpty;
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  StoreUser? currentStoreUser() {
    if (!_ready) return null;
    final u = _auth.currentUser;
    if (u == null) return null;
    return _mapFirebaseUser(u);
  }

  StoreUser _mapFirebaseUser(User u) {
    final email = u.email;
    final fallbackName = email != null && email.contains('@') ? email.split('@').first : 'kadak_user';
    final display = (u.displayName != null && u.displayName!.trim().isNotEmpty)
        ? u.displayName!.trim()
        : fallbackName;
    final username = fallbackName.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return StoreUser(
      id: u.uid,
      email: email,
      username: username,
      displayName: display,
      avatarUrl: u.photoURL,
      role: 'user',
    );
  }

  Future<StoreUser> signUpWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    final user = cred.user!;
    if (fullName.trim().isNotEmpty) {
      await user.updateDisplayName(fullName.trim());
      await user.reload();
    }
    final refreshed = _auth.currentUser ?? user;
    final mapped = _mapFirebaseUser(refreshed);
    await _ensureUserDoc(mapped);
    return mapped;
  }

  Future<StoreUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(email: email, password: password);
    final mapped = _mapFirebaseUser(cred.user!);
    await _ensureUserDoc(mapped);
    return mapped;
  }

  Future<StoreUser> signInWithGoogle() async {
    final provider = GoogleAuthProvider()..addScope('email')..addScope('profile');
    final cred = await _auth.signInWithProvider(provider);
    final mapped = _mapFirebaseUser(cred.user!);
    await _ensureUserDoc(mapped);
    return mapped;
  }

  Future<StoreUser> signInWithGithub() async {
    final provider = GithubAuthProvider()..addScope('read:user')..addScope('user:email');
    final cred = await _auth.signInWithProvider(provider);
    final mapped = _mapFirebaseUser(cred.user!);
    await _ensureUserDoc(mapped);
    return mapped;
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signOut() async {
    if (_ready) {
      await _auth.signOut();
    }
  }

  Future<void> _ensureUserDoc(StoreUser user) async {
    await _db.collection('users').doc(user.id).set({
      'uid': user.id,
      'email': user.email,
      'displayName': user.displayName,
      'username': user.username,
      'avatarUrl': user.avatarUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<Set<String>> fetchFavoriteIds(String uid) async {
    if (!_ready) return {};
    final snap = await _db.collection('users').doc(uid).collection('favorites').get();
    return snap.docs.map((d) => d.id).toSet();
  }

  Future<void> setFavorite(String uid, String appId, bool isFavorite) async {
    if (!_ready) return;
    final doc = _db.collection('users').doc(uid).collection('favorites').doc(appId);
    if (isFavorite) {
      await doc.set({'appId': appId, 'createdAt': FieldValue.serverTimestamp()});
    } else {
      await doc.delete();
    }
  }

  Future<List<UserCollection>> fetchCollections(String uid) async {
    if (!_ready) return [];
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('collections')
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs.map((d) {
      final data = d.data();
      return UserCollection(
        id: d.id,
        name: data['name']?.toString() ?? 'Collection',
        description: data['description']?.toString() ?? '',
        appIds: (data['appIds'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );
    }).toList();
  }

  Future<UserCollection> createCollection(String uid, String name, {String description = ''}) async {
    final ref = await _db.collection('users').doc(uid).collection('collections').add({
      'name': name,
      'description': description,
      'appIds': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
    return UserCollection(id: ref.id, name: name, description: description, appIds: const []);
  }

  Future<void> addAppToCollection(String uid, String collectionId, String appId) async {
    if (!_ready) return;
    await _db.collection('users').doc(uid).collection('collections').doc(collectionId).update({
      'appIds': FieldValue.arrayUnion([appId]),
    });
  }

  Future<void> deleteCollection(String uid, String collectionId) async {
    if (!_ready) return;
    await _db.collection('users').doc(uid).collection('collections').doc(collectionId).delete();
  }

  Future<ThemeStudioConfig?> fetchThemePreferences(String uid) async {
    if (!_ready) return null;
    final doc = await _db.collection('users').doc(uid).collection('meta').doc('preferences').get();
    final data = doc.data();
    final themeMap = data?['theme'];
    if (themeMap is Map<String, dynamic> && themeMap.isNotEmpty) {
      return ThemeStudioConfig.fromJson(themeMap);
    }
    return null;
  }

  Future<void> saveThemePreferences(String uid, ThemeStudioConfig theme) async {
    if (!_ready) return;
    await _db.collection('users').doc(uid).collection('meta').doc('preferences').set({
      'theme': theme.toJson(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<List<AppReview>> fetchAppReviews(String appId) async {
    if (!_ready) return [];
    final snap = await _db
        .collection('apps')
        .doc(appId)
        .collection('reviews')
        .orderBy('updatedAt', descending: true)
        .limit(50)
        .get();
    return snap.docs.map((d) {
      final m = d.data();
      final ts = m['updatedAt'];
      return AppReview(
        id: d.id,
        userId: m['userId']?.toString() ?? d.id,
        username: m['username']?.toString() ?? 'user',
        displayName: m['displayName']?.toString() ?? 'User',
        avatarUrl: m['avatarUrl']?.toString(),
        rating: (m['rating'] as num?)?.toInt() ?? 5,
        title: m['title']?.toString() ?? '',
        body: m['body']?.toString() ?? '',
        appVersion: m['appVersion']?.toString() ?? '',
        createdAt: ts is Timestamp ? ts.toDate() : null,
      );
    }).toList();
  }

  Future<void> postAppReview({
    required String appId,
    required StoreUser user,
    required int rating,
    required String title,
    required String body,
    required String appVersion,
  }) async {
    if (!_ready) return;
    await _db.collection('apps').doc(appId).collection('reviews').doc(user.id).set({
      'userId': user.id,
      'username': user.username,
      'displayName': user.displayName,
      'avatarUrl': user.avatarUrl,
      'rating': rating,
      'title': title,
      'body': body,
      'appVersion': appVersion,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> recordDownload(String uid, String appId, String version, bool sha256Verified) async {
    if (!_ready) return;
    await _db.collection('users').doc(uid).collection('downloads').add({
      'appId': appId,
      'version': version,
      'sha256Verified': sha256Verified,
      'downloadedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Persists non-secret Riddhi Assistant configuration under `users/{uid}/riddhi/config`.
  /// Strips sensitive secret keys defensively so API credentials never leave device secure storage.
  Future<void> saveRiddhiConfig(String uid, Map<String, dynamic> data) async {
    if (!_ready || uid.trim().isEmpty) return;
    final sanitized = <String, dynamic>{};
    data.forEach((key, value) {
      final lower = key.toLowerCase();
      if (!lower.contains('apikey') && !lower.contains('secret') && !lower.contains('password')) {
        sanitized[key] = value;
      }
    });
    sanitized['updatedAt'] = FieldValue.serverTimestamp();
    await _db
        .collection('users')
        .doc(uid)
        .collection('riddhi')
        .doc('config')
        .set(sanitized, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> fetchRiddhiConfig(String uid) async {
    if (!_ready || uid.trim().isEmpty) return null;
    try {
      final snap = await _db.collection('users').doc(uid).collection('riddhi').doc('config').get();
      if (!snap.exists) return null;
      return snap.data();
    } catch (_) {
      return null;
    }
  }

  Future<void> syncRiddhiMemories(String uid, List<Map<String, dynamic>> memories) async {
    if (!_ready || uid.trim().isEmpty) return;
    await _db
        .collection('users')
        .doc(uid)
        .collection('riddhi')
        .doc('memory')
        .set({
          'items': memories.take(60).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Future<List<Map<String, dynamic>>> fetchRiddhiMemories(String uid) async {
    if (!_ready || uid.trim().isEmpty) return const [];
    try {
      final snap = await _db.collection('users').doc(uid).collection('riddhi').doc('memory').get();
      final raw = snap.data()?['items'];
      if (raw is! List) return const [];
      return raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> syncRiddhiConversations(String uid, List<Map<String, dynamic>> threads) async {
    if (!_ready || uid.trim().isEmpty) return;
    await _db
        .collection('users')
        .doc(uid)
        .collection('riddhi')
        .doc('conversations')
        .set({
          'threads': threads.take(25).toList(),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Future<List<Map<String, dynamic>>> fetchRiddhiConversations(String uid) async {
    if (!_ready || uid.trim().isEmpty) return const [];
    try {
      final snap = await _db.collection('users').doc(uid).collection('riddhi').doc('conversations').get();
      final raw = snap.data()?['threads'];
      if (raw is! List) return const [];
      return raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    } catch (_) {
      return const [];
    }
  }
}
