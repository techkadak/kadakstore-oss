import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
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
    final fallbackName = email != null && email.contains('@')
        ? email.split('@').first
        : 'kadak_user';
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
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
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
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final mapped = _mapFirebaseUser(cred.user!);
    await _ensureUserDoc(mapped);
    return mapped;
  }

  Future<StoreUser> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..addScope('email')
      ..addScope('profile');
    final cred = await _auth.signInWithProvider(provider);
    final mapped = _mapFirebaseUser(cred.user!);
    await _ensureUserDoc(mapped);
    return mapped;
  }

  Future<StoreUser> signInWithGithub() async {
    final provider = GithubAuthProvider()
      ..addScope('read:user')
      ..addScope('user:email');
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
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .get();
    return snap.docs.map((d) => d.id).toSet();
  }

  Future<void> setFavorite(String uid, String appId, bool isFavorite) async {
    if (!_ready) return;
    final doc = _db
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(appId);
    if (isFavorite) {
      await doc.set({
        'appId': appId,
        'createdAt': FieldValue.serverTimestamp(),
      });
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
        appIds:
            (data['appIds'] as List?)?.map((e) => e.toString()).toList() ??
            const [],
      );
    }).toList();
  }

  Future<UserCollection> createCollection(
    String uid,
    String name, {
    String description = '',
  }) async {
    final ref = await _db
        .collection('users')
        .doc(uid)
        .collection('collections')
        .add({
          'name': name,
          'description': description,
          'appIds': <String>[],
          'createdAt': FieldValue.serverTimestamp(),
        });
    return UserCollection(
      id: ref.id,
      name: name,
      description: description,
      appIds: const [],
    );
  }

  Future<void> addAppToCollection(
    String uid,
    String collectionId,
    String appId,
  ) async {
    if (!_ready) return;
    await _db
        .collection('users')
        .doc(uid)
        .collection('collections')
        .doc(collectionId)
        .update({
          'appIds': FieldValue.arrayUnion([appId]),
        });
  }

  Future<void> deleteCollection(String uid, String collectionId) async {
    if (!_ready) return;
    await _db
        .collection('users')
        .doc(uid)
        .collection('collections')
        .doc(collectionId)
        .delete();
  }

  /// Theme ke saath uska change-timestamp bhi laata hai taaki caller
  /// stale cloud ko nayi local pasand par overwrite na kare.
  Future<({ThemeStudioConfig theme, int? updatedAtMs})?> fetchThemePreferences(
    String uid,
  ) async {
    if (!_ready) return null;
    final doc = await _db
        .collection('users')
        .doc(uid)
        .collection('meta')
        .doc('preferences')
        .get();
    final data = doc.data();
    final themeMap = data?['theme'];
    if (themeMap is Map<String, dynamic> && themeMap.isNotEmpty) {
      final ms = (data?['updatedAtMs'] as num?)?.toInt();
      final ts = data?['updatedAt'];
      return (
        theme: ThemeStudioConfig.fromJson(themeMap),
        updatedAtMs: ms ?? (ts is Timestamp ? ts.millisecondsSinceEpoch : null),
      );
    }
    return null;
  }

  Future<void> saveThemePreferences(
    String uid,
    ThemeStudioConfig theme, {
    int? updatedAtMs,
  }) async {
    if (!_ready) return;
    await _db
        .collection('users')
        .doc(uid)
        .collection('meta')
        .doc('preferences')
        .set({
          'theme': theme.toJson(),
          // Client change-time: server receipt time hota toh dheere
          // land hua purana sync naya lag sakta tha.
          'updatedAtMs': updatedAtMs ?? DateTime.now().millisecondsSinceEpoch,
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
    await _db
        .collection('apps')
        .doc(appId)
        .collection('reviews')
        .doc(user.id)
        .set({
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

  /// Download event hook (Owner Admin Panel analytics ke liye).
  /// Sirf logged-in user ka event record hota hai — guest download ka
  /// data exist nahi karta, panel mein label bhi waisa hi hai.
  Future<void> recordDownload(
    String uid,
    String appId,
    String version,
    bool sha256Verified, {
    String source = 'in_app_download',
    String platform = 'android',
  }) async {
    if (!_ready) return;
    await _db.collection('users').doc(uid).collection('downloads').add({
      'appId': appId,
      'version': version,
      'sha256Verified': sha256Verified,
      'source': source,
      'platform': platform,
      'downloadedAt': FieldValue.serverTimestamp(),
    });
  }

  // ---- Tech Kadak Daily Streak, Learning & Rewards Backend Sync ----

  Future<String?> syncFcmTokenIfPermitted(String uid) async {
    if (!_ready || uid.trim().isEmpty) return null;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _db.collection('users').doc(uid).set({
          'fcmToken': token,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      return token;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> fetchUserStreakProfile(String uid) async {
    if (!_ready || uid.trim().isEmpty) return null;
    try {
      final userDoc = await _db.collection('users').doc(uid).get();
      final historySnap = await _db
          .collection('users')
          .doc(uid)
          .collection('streakHistory')
          .orderBy('completedAt', descending: true)
          .limit(366)
          .get();
      final achSnap = await _db
          .collection('users')
          .doc(uid)
          .collection('achievements')
          .get();
      final rewardsSnap = await _db
          .collection('users')
          .doc(uid)
          .collection('rewards')
          .get();

      return {
        'user': userDoc.data() ?? <String, dynamic>{},
        'history': {for (final d in historySnap.docs) d.id: d.data()},
        'achievements': {for (final d in achSnap.docs) d.id: d.data()},
        'rewards': {for (final d in rewardsSnap.docs) d.id: d.data()},
      };
    } catch (_) {
      return null;
    }
  }

  /// Atomically commits a qualified daily activity to Firestore using `runTransaction`
  /// so a calendar date `YYYY-MM-DD` can never receive duplicate streak increments or rewards.
  Future<bool> commitStreakActivityAtomic({
    required String uid,
    required String dateYmd,
    required String activityType,
    required String activityId,
    required int awardedXp,
    required Map<String, dynamic> updatedUserFields,
    required Map<String, dynamic>? publicProfileFields,
    Map<String, Map<String, dynamic>> unlockedAchievements = const {},
    Map<String, Map<String, dynamic>> newlyCreatedRewards = const {},
  }) async {
    if (!_ready || uid.trim().isEmpty) return false;
    final userRef = _db.collection('users').doc(uid);
    final dayRef = userRef.collection('streakHistory').doc(dateYmd);

    try {
      await _db.runTransaction((tx) async {
        final daySnap = await tx.get(dayRef);
        final alreadyCompletedDay =
            daySnap.exists && (daySnap.data()?['completed'] == true);

        final mergedUser = <String, dynamic>{
          ...updatedUserFields,
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (alreadyCompletedDay) {
          // Ensure another device's completed day isn't downgraded
          mergedUser.remove('currentStreak');
          mergedUser.remove('totalLearningDays');
        }
        tx.set(userRef, mergedUser, SetOptions(merge: true));

        if (!alreadyCompletedDay) {
          tx.set(dayRef, {
            'completed': true,
            'activityType': activityType,
            'activityId': activityId,
            'earnedXP': awardedXp.clamp(0, 500),
            'completedAt': FieldValue.serverTimestamp(),
          });
        }

        for (final entry in unlockedAchievements.entries) {
          final achRef = userRef.collection('achievements').doc(entry.key);
          tx.set(achRef, {
            ...entry.value,
            'unlockedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        for (final entry in newlyCreatedRewards.entries) {
          final rewardRef = userRef.collection('rewards').doc(entry.key);
          tx.set(rewardRef, {
            ...entry.value,
            'createdAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        if (publicProfileFields != null) {
          tx.set(_db.collection('publicProfiles').doc(uid), {
            ...publicProfileFields,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Atomically marks a reward chest claimed in Firestore so double-tapping cannot duplicate loot.
  Future<bool> claimRewardChestAtomic({
    required String uid,
    required String rewardId,
    required Map<String, dynamic> rewardPatch,
    required Map<String, dynamic> userPatch,
    Map<String, dynamic>? publicProfileFields,
  }) async {
    if (!_ready || uid.trim().isEmpty) return false;
    final userRef = _db.collection('users').doc(uid);
    final rewardRef = userRef.collection('rewards').doc(rewardId);

    try {
      await _db.runTransaction((tx) async {
        final snap = await tx.get(rewardRef);
        if (snap.exists && snap.data()?['claimed'] == true) {
          return;
        }
        tx.set(rewardRef, {
          ...rewardPatch,
          'claimed': true,
          'claimedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        tx.set(userRef, {
          ...userPatch,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        if (publicProfileFields != null) {
          tx.set(_db.collection('publicProfiles').doc(uid), {
            ...publicProfileFields,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> syncStreakSettingsAndCustomization({
    required String uid,
    required Map<String, dynamic> fields,
    Map<String, dynamic>? publicProfileFields,
  }) async {
    if (!_ready || uid.trim().isEmpty) return;
    try {
      await _db.collection('users').doc(uid).set({
        ...fields,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (publicProfileFields != null) {
        await _db.collection('publicProfiles').doc(uid).set({
          ...publicProfileFields,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {}
  }

  Future<List<Map<String, dynamic>>> fetchPublicCommunityStreaks({
    int limit = 20,
  }) async {
    if (!_ready) return const [];
    try {
      final snap = await _db
          .collection('publicProfiles')
          .where('streakPublicVisible', isEqualTo: true)
          .orderBy('currentStreak', descending: true)
          .limit(limit)
          .get();
      return snap.docs.map((d) => {'uid': d.id, ...d.data()}).toList();
    } catch (_) {
      return const [];
    }
  }
}
