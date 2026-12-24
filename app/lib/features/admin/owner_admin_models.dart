import 'dart:convert';

/// Owner Admin Panel ke pure data models + aggregation.
/// Har number asal Firestore query se aata hai — data na ho toh
/// `null` (UI mein "Unavailable") ya asal zero, kabhi andaza nahi.
/// fcmToken kabhi yahan store nahi hota, sirf hai/nahi wala bool.

class AdminUserRecord {
  final String uid;
  final String? email;
  final String displayName;
  final String username;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int currentStreak;
  final int totalXP;
  final int currentLevel;
  final String? timezone;
  final bool hasNotificationToken;

  const AdminUserRecord({
    required this.uid,
    this.email,
    this.displayName = '',
    this.username = '',
    this.createdAt,
    this.updatedAt,
    this.currentStreak = 0,
    this.totalXP = 0,
    this.currentLevel = 1,
    this.timezone,
    this.hasNotificationToken = false,
  });

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return uid.toLowerCase().contains(q) ||
        (email ?? '').toLowerCase().contains(q) ||
        displayName.toLowerCase().contains(q) ||
        username.toLowerCase().contains(q);
  }

  Map<String, Object?> toJson() => {
    'uid': uid,
    'email': email,
    'displayName': displayName,
    'username': username,
    'createdAt': createdAt?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
    'currentStreak': currentStreak,
    'totalXP': totalXP,
    'currentLevel': currentLevel,
    'timezone': timezone,
    'hasNotificationToken': hasNotificationToken,
  };
}

class AdminDownloadRecord {
  final String appId;
  final String version;
  final bool sha256Verified;
  final DateTime? downloadedAt;
  final String userId;
  final String? source;

  const AdminDownloadRecord({
    required this.appId,
    this.version = '',
    this.sha256Verified = false,
    this.downloadedAt,
    this.userId = '',
    this.source,
  });

  Map<String, Object?> toJson() => {
    'appId': appId,
    'version': version,
    'sha256Verified': sha256Verified,
    'downloadedAt': downloadedAt?.toIso8601String(),
    'userId': userId,
    'source': source,
  };
}

class AdminReviewRecord {
  final String appId;
  final String reviewId;
  final String username;
  final String displayName;
  final int rating;
  final String title;
  final String body;
  final DateTime? updatedAt;

  const AdminReviewRecord({
    required this.appId,
    required this.reviewId,
    this.username = '',
    this.displayName = '',
    this.rating = 0,
    this.title = '',
    this.body = '',
    this.updatedAt,
  });

  Map<String, Object?> toJson() => {
    'appId': appId,
    'reviewId': reviewId,
    'username': username,
    'displayName': displayName,
    'rating': rating,
    'title': title,
    'body': body,
    'updatedAt': updatedAt?.toIso8601String(),
  };
}

class AdminAuditRecord {
  final String action;
  final String detail;
  final String actorUid;
  final DateTime? createdAt;

  const AdminAuditRecord({
    required this.action,
    this.detail = '',
    this.actorUid = '',
    this.createdAt,
  });
}

/// Ek din ka asal count (chart ke liye). [label] chhota din naam.
class AdminDayPoint {
  final DateTime day;
  final int count;
  const AdminDayPoint(this.day, this.count);
}

class AdminAppDownloadStat {
  final String appId;
  final int downloads;
  final int uniqueUsers;
  final int shaVerified;
  const AdminAppDownloadStat({
    required this.appId,
    required this.downloads,
    required this.uniqueUsers,
    required this.shaVerified,
  });
}

/// Dashboard ke numbers. `null` = woh data source unavailable hai
/// (query fail / permission / field hi nahi hai) — UI "Unavailable"
/// dikhayegi, jhootha 0 nahi.
class OwnerAdminStats {
  final int? totalUsers;
  final int? newUsers7d;
  final int? activeUsers7d;
  final int? usersWithNotifications;
  final int? totalDownloads;
  final int? downloads7d;
  final int? uniqueDownloaders;
  final double? shaVerifiedRatio;
  final int? totalReviews;
  final double? averageRating;
  final int catalogApps;

  const OwnerAdminStats({
    required this.totalUsers,
    required this.newUsers7d,
    required this.activeUsers7d,
    required this.usersWithNotifications,
    required this.totalDownloads,
    required this.downloads7d,
    required this.uniqueDownloaders,
    required this.shaVerifiedRatio,
    required this.totalReviews,
    required this.averageRating,
    required this.catalogApps,
  });

  Map<String, Object?> toJson() => {
    'totalUsers': totalUsers,
    'newUsers7d': newUsers7d,
    'activeUsers7d': activeUsers7d,
    'usersWithNotifications': usersWithNotifications,
    'totalDownloadsLoggedInOnly': totalDownloads,
    'downloads7dLoggedInOnly': downloads7d,
    'uniqueDownloaders': uniqueDownloaders,
    'shaVerifiedRatio': shaVerifiedRatio,
    'totalReviews': totalReviews,
    'averageRating': averageRating,
    'catalogApps': catalogApps,
  };
}

/// [users]/[downloads]/[reviews] null = woh query unavailable thi.
OwnerAdminStats computeOwnerAdminStats({
  required List<AdminUserRecord>? users,
  required List<AdminDownloadRecord>? downloads,
  required List<AdminReviewRecord>? reviews,
  required int catalogApps,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  final weekAgo = at.subtract(const Duration(days: 7));

  int? newUsers7d;
  int? activeUsers7d;
  if (users != null) {
    // createdAt kisi user par hi na ho toh "naye users" number mat banao.
    if (users.any((u) => u.createdAt != null)) {
      newUsers7d = users
          .where((u) => u.createdAt != null && u.createdAt!.isAfter(weekAgo))
          .length;
    }
    if (users.any((u) => u.updatedAt != null)) {
      activeUsers7d = users
          .where((u) => u.updatedAt != null && u.updatedAt!.isAfter(weekAgo))
          .length;
    }
  }

  return OwnerAdminStats(
    totalUsers: users?.length,
    newUsers7d: newUsers7d,
    activeUsers7d: activeUsers7d,
    usersWithNotifications: users?.where((u) => u.hasNotificationToken).length,
    totalDownloads: downloads?.length,
    downloads7d: downloads
        ?.where(
          (d) => d.downloadedAt != null && d.downloadedAt!.isAfter(weekAgo),
        )
        .length,
    uniqueDownloaders: downloads
        ?.map((d) => d.userId)
        .where((id) => id.isNotEmpty)
        .toSet()
        .length,
    shaVerifiedRatio: (downloads == null || downloads.isEmpty)
        ? null
        : downloads.where((d) => d.sha256Verified).length / downloads.length,
    totalReviews: reviews?.length,
    // Sirf valid 1..5 rating average mein — legacy/kharab 0 ya 9 wala
    // record average ko jhootha na banaye; valid ek bhi na ho toh null.
    averageRating: () {
      if (reviews == null) return null;
      final valid = reviews.where((r) => r.rating >= 1 && r.rating <= 5);
      if (valid.isEmpty) return null;
      return valid.fold<int>(0, (s, r) => s + r.rating) / valid.length;
    }(),
    catalogApps: catalogApps,
  );
}

/// Pichhle [days] din ka asal daily count, purana → naya.
/// Timestamp-less records ginne nahi jate (andaza nahi).
List<AdminDayPoint> dailySeries(
  Iterable<DateTime?> timestamps, {
  int days = 7,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  final today = DateTime(at.year, at.month, at.day);
  // Calendar din ghatao, Duration nahi — DST wale timezone mein
  // Duration(days:) 23:00/01:00 par ja sakta hai aur bucket key
  // timestamp wale DateTime(y,m,d) se match nahi karegi.
  final buckets = <DateTime, int>{
    for (var i = days - 1; i >= 0; i--)
      DateTime(today.year, today.month, today.day - i): 0,
  };
  for (final ts in timestamps) {
    if (ts == null) continue;
    final day = DateTime(ts.year, ts.month, ts.day);
    if (buckets.containsKey(day)) buckets[day] = buckets[day]! + 1;
  }
  final keys = buckets.keys.toList()..sort();
  return [for (final k in keys) AdminDayPoint(k, buckets[k]!)];
}

/// App-wise download table, sabse zyada download pehle.
List<AdminAppDownloadStat> appDownloadStats(
  List<AdminDownloadRecord> downloads,
) {
  final byApp = <String, List<AdminDownloadRecord>>{};
  for (final d in downloads) {
    byApp.putIfAbsent(d.appId, () => []).add(d);
  }
  final stats = [
    for (final e in byApp.entries)
      AdminAppDownloadStat(
        appId: e.key,
        downloads: e.value.length,
        uniqueUsers: e.value
            .map((d) => d.userId)
            .where((id) => id.isNotEmpty)
            .toSet()
            .length,
        shaVerified: e.value.where((d) => d.sha256Verified).length,
      ),
  ]..sort((a, b) => b.downloads.compareTo(a.downloads));
  return stats;
}

String _csvCell(Object? v) {
  var s = v?.toString() ?? '';
  // Spreadsheet formula injection: displayName/username user-controlled
  // hai — '=cmd', '+...', '-...', '@...' se shuru cell Excel/Sheets mein
  // formula ban sakta hai. Aage apostrophe lagakar text bana do.
  if (s.isNotEmpty && '=+-@\t\r'.contains(s[0])) {
    s = "'$s";
  }
  if (s.contains(',') ||
      s.contains('"') ||
      s.contains('\n') ||
      s.contains('\r')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String usersToCsv(List<AdminUserRecord> users) {
  final b = StringBuffer(
    'uid,email,displayName,username,createdAt,updatedAt,currentStreak,totalXP,currentLevel,timezone,hasNotificationToken\n',
  );
  for (final u in users) {
    b.writeln(
      [
        u.uid,
        u.email,
        u.displayName,
        u.username,
        u.createdAt?.toIso8601String(),
        u.updatedAt?.toIso8601String(),
        u.currentStreak,
        u.totalXP,
        u.currentLevel,
        u.timezone,
        u.hasNotificationToken,
      ].map(_csvCell).join(','),
    );
  }
  return b.toString();
}

String downloadsToCsv(List<AdminDownloadRecord> downloads) {
  final b = StringBuffer(
    'appId,version,sha256Verified,downloadedAt,userId,source\n',
  );
  for (final d in downloads) {
    b.writeln(
      [
        d.appId,
        d.version,
        d.sha256Verified,
        d.downloadedAt?.toIso8601String(),
        d.userId,
        d.source,
      ].map(_csvCell).join(','),
    );
  }
  return b.toString();
}

String ownerAdminExportJson({
  required OwnerAdminStats stats,
  required List<AdminUserRecord>? users,
  required List<AdminDownloadRecord>? downloads,
  required List<AdminReviewRecord>? reviews,
  DateTime? exportedAt,
}) {
  return const JsonEncoder.withIndent('  ').convert({
    'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
    'note':
        'Downloads sirf logged-in users ke hain — guest downloads record nahi hote.',
    'stats': stats.toJson(),
    'users': users?.map((u) => u.toJson()).toList(),
    'downloads': downloads?.map((d) => d.toJson()).toList(),
    'reviews': reviews?.map((r) => r.toJson()).toList(),
  });
}
