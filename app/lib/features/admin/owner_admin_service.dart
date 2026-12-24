import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'owner_admin_config.dart';
import 'owner_admin_models.dart';

/// Panel ka ek data-source result: ya asal records, ya unavailable + wajah.
/// Query fail ho toh number nahi banta — UI saaf "Unavailable" dikhati hai.
class AdminSourceResult<T> {
  final List<T>? records;
  final String? error;
  final bool truncated;
  const AdminSourceResult.ok(this.records, {this.truncated = false})
    : error = null;
  const AdminSourceResult.unavailable(this.error)
    : records = null,
      truncated = false;
  bool get isAvailable => records != null;
}

class OwnerAdminData {
  final AdminSourceResult<AdminUserRecord> users;
  final AdminSourceResult<AdminDownloadRecord> downloads;
  final AdminSourceResult<AdminReviewRecord> reviews;
  final AdminSourceResult<AdminAuditRecord> audit;
  const OwnerAdminData({
    required this.users,
    required this.downloads,
    required this.reviews,
    required this.audit,
  });
}

/// Firestore se asal panel data. Server-side bharosa rules par hai
/// (`isAdminOwner()` — verified owner email ya admin custom claim);
/// yeh service owner check dobara karti hai taaki galti se bhi
/// non-owner ke liye query na chale.
class OwnerAdminService {
  static const int usersLimit = 1000;
  static const int downloadsLimit = 2000;
  static const int reviewsLimit = 1000;
  static const int auditLimit = 50;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Firebase ready + current user owner hai kya.
  /// Returns (ready, isOwner, email).
  Future<({bool ready, bool isOwner, String? email, String? uid})>
  ownerGate() async {
    // Placeholder lock: Firebase init hi mat karo — har user ke Settings
    // kholne par Firebase jagana bekaar hai, panel band hi rehna hai.
    if (OwnerAdminConfig.isPlaceholder) {
      return (ready: true, isOwner: false, email: null, uid: null);
    }
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    } catch (_) {
      return (ready: false, isOwner: false, email: null, uid: null);
    }
    if (Firebase.apps.isEmpty) {
      return (ready: false, isOwner: false, email: null, uid: null);
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return (ready: true, isOwner: false, email: null, uid: null);
    }
    return (
      ready: true,
      isOwner: OwnerAdminConfig.isOwner(
        email: user.email,
        emailVerified: user.emailVerified,
      ),
      email: user.email,
      uid: user.uid,
    );
  }

  /// Settings entry ke liye sync check (Firebase pehle se init ho toh).
  bool get isCurrentUserOwner {
    try {
      if (Firebase.apps.isEmpty) return false;
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;
      return OwnerAdminConfig.isOwner(
        email: user.email,
        emailVerified: user.emailVerified,
      );
    } catch (_) {
      return false;
    }
  }

  /// Auth badalne par signal (sign-in/out, email verify) — screen/settings
  /// gate dobara check karne ke liye. Firebase init na ho toh khaali.
  Stream<void> authChanges() {
    try {
      if (Firebase.apps.isEmpty) return const Stream.empty();
      return FirebaseAuth.instance.authStateChanges().map((_) {});
    } catch (_) {
      return const Stream.empty();
    }
  }

  /// Har data/write operation se pehle owner re-check. Screen gate ke
  /// bharose nahi — koi bhi caller ho, non-owner (ya placeholder lock)
  /// par query/write chalega hi nahi. Server par rules asal enforcement
  /// hain, yeh client-side defense-in-depth hai.
  Future<bool> _isOwnerNow() async => (await ownerGate()).isOwner;

  Future<OwnerAdminData> fetchAll() async {
    if (!await _isOwnerNow()) {
      const denied = 'permission-denied';
      return const OwnerAdminData(
        users: AdminSourceResult.unavailable(denied),
        downloads: AdminSourceResult.unavailable(denied),
        reviews: AdminSourceResult.unavailable(denied),
        audit: AdminSourceResult.unavailable(denied),
      );
    }
    final results = await Future.wait([
      _fetchUsers(),
      _fetchDownloads(),
      _fetchReviews(),
      _fetchAudit(),
    ]);
    return OwnerAdminData(
      users: results[0] as AdminSourceResult<AdminUserRecord>,
      downloads: results[1] as AdminSourceResult<AdminDownloadRecord>,
      reviews: results[2] as AdminSourceResult<AdminReviewRecord>,
      audit: results[3] as AdminSourceResult<AdminAuditRecord>,
    );
  }

  DateTime? _ts(Object? v) => v is Timestamp ? v.toDate() : null;
  int _int(Object? v) => v is num ? v.toInt() : 0;

  Future<AdminSourceResult<AdminUserRecord>> _fetchUsers() async {
    try {
      final snap = await _db.collection('users').limit(usersLimit).get();
      return AdminSourceResult.ok(
        snap.docs.map((d) {
          final m = d.data();
          final token = m['fcmToken'];
          return AdminUserRecord(
            uid: d.id,
            email: m['email']?.toString(),
            displayName: m['displayName']?.toString() ?? '',
            username: m['username']?.toString() ?? '',
            createdAt: _ts(m['createdAt']),
            updatedAt: _ts(m['updatedAt']),
            currentStreak: _int(m['currentStreak']),
            totalXP: _int(m['totalXP']),
            currentLevel: _int(m['currentLevel']) == 0
                ? 1
                : _int(m['currentLevel']),
            timezone: m['timezone']?.toString(),
            // Token khud kabhi panel mein nahi aata — sirf hai/nahi.
            hasNotificationToken: token is String && token.isNotEmpty,
          );
        }).toList(),
        truncated: snap.docs.length >= usersLimit,
      );
    } catch (e) {
      return AdminSourceResult.unavailable(_shortError(e));
    }
  }

  Future<AdminSourceResult<AdminDownloadRecord>> _fetchDownloads() async {
    try {
      // Sirf logged-in users ke downloads record hote hain
      // (users/{uid}/downloads) — guest downloads ka data exist nahi karta.
      final snap = await _db
          .collectionGroup('downloads')
          .orderBy('downloadedAt', descending: true)
          .limit(downloadsLimit)
          .get();
      return AdminSourceResult.ok(
        snap.docs.map((d) {
          final m = d.data();
          return AdminDownloadRecord(
            appId: m['appId']?.toString() ?? '',
            version: m['version']?.toString() ?? '',
            sha256Verified: m['sha256Verified'] == true,
            downloadedAt: _ts(m['downloadedAt']),
            userId: d.reference.parent.parent?.id ?? '',
            source: m['source']?.toString(),
          );
        }).toList(),
        truncated: snap.docs.length >= downloadsLimit,
      );
    } catch (e) {
      return AdminSourceResult.unavailable(_shortError(e));
    }
  }

  Future<AdminSourceResult<AdminReviewRecord>> _fetchReviews() async {
    try {
      final snap = await _db
          .collectionGroup('reviews')
          .orderBy('updatedAt', descending: true)
          .limit(reviewsLimit)
          .get();
      return AdminSourceResult.ok(
        snap.docs.map((d) {
          final m = d.data();
          return AdminReviewRecord(
            appId: d.reference.parent.parent?.id ?? '',
            reviewId: d.id,
            username: m['username']?.toString() ?? '',
            displayName: m['displayName']?.toString() ?? '',
            rating: _int(m['rating']),
            title: m['title']?.toString() ?? '',
            body: m['body']?.toString() ?? '',
            updatedAt: _ts(m['updatedAt']),
          );
        }).toList(),
        truncated: snap.docs.length >= reviewsLimit,
      );
    } catch (e) {
      return AdminSourceResult.unavailable(_shortError(e));
    }
  }

  Future<AdminSourceResult<AdminAuditRecord>> _fetchAudit() async {
    try {
      final snap = await _db
          .collection('adminAuditLog')
          .orderBy('createdAt', descending: true)
          .limit(auditLimit)
          .get();
      return AdminSourceResult.ok(
        snap.docs.map((d) {
          final m = d.data();
          return AdminAuditRecord(
            action: m['action']?.toString() ?? '',
            detail: m['detail']?.toString() ?? '',
            actorUid: m['actorUid']?.toString() ?? '',
            createdAt: _ts(m['createdAt']),
          );
        }).toList(),
      );
    } catch (e) {
      return AdminSourceResult.unavailable(_shortError(e));
    }
  }

  Map<String, Object?> _auditFields(String action, String detail) => {
    // Rules: action 1..64, detail <=512 — lamba detail truncate karo
    // taaki audit chup-chaap fail na ho.
    'action': action.length > 64 ? action.substring(0, 64) : action,
    'detail': detail.length > 512 ? detail.substring(0, 512) : detail,
    'actorUid': FirebaseAuth.instance.currentUser!.uid,
    'createdAt': FieldValue.serverTimestamp(),
  };

  /// Audit entry — best-effort; fail ho toh panel ka kaam nahi rukta,
  /// lekin jhootha "logged" bhi nahi dikhaya jata (caller result dekhe).
  Future<bool> writeAudit(String action, String detail) async {
    try {
      if (action.trim().isEmpty || !await _isOwnerNow()) return false;
      await _db.collection('adminAuditLog').add(_auditFields(action, detail));
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Broadcast notification queue karta hai. Asal FCM bhejna Cloud Function
  /// `sendAdminBroadcast` ka kaam hai (firebase/functions, deploy owner
  /// karega) — tab tak status 'queued' sach hai, 'sent' jhooth hoga.
  /// Notification + audit ek hi batch mein: audit ke bina queue nahi.
  Future<bool> queueBroadcast({
    required String title,
    required String body,
  }) async {
    final t = title.trim();
    final b = body.trim();
    // Rules wali limits yahi check karo — warna generic fail dikhta hai
    // aur owner ko wajah samajh nahi aati.
    if (t.isEmpty || t.length > 120 || b.isEmpty || b.length > 1000) {
      return false;
    }
    try {
      if (!await _isOwnerNow()) return false;
      final user = FirebaseAuth.instance.currentUser!;
      final batch = _db.batch();
      batch.set(_db.collection('adminNotifications').doc(), {
        'title': t,
        'body': b,
        'status': 'queued',
        'createdBy': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(
        _db.collection('adminAuditLog').doc(),
        _auditFields('notification_queued', t),
      );
      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Review moderation: delete (rules mein owner-admin delete allowed).
  /// Delete + audit ek batch mein — bina audit entry ke delete nahi hoga.
  Future<bool> deleteReview(AdminReviewRecord review) async {
    if (review.appId.isEmpty || review.reviewId.isEmpty) return false;
    try {
      if (!await _isOwnerNow()) return false;
      final batch = _db.batch();
      batch.delete(
        _db
            .collection('apps')
            .doc(review.appId)
            .collection('reviews')
            .doc(review.reviewId),
      );
      batch.set(
        _db.collection('adminAuditLog').doc(),
        _auditFields('review_deleted', '${review.appId}/${review.reviewId}'),
      );
      await batch.commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  String _shortError(Object e) {
    if (e is FirebaseException) return e.code;
    return e.runtimeType.toString();
  }
}
