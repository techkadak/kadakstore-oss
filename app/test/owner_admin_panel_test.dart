import 'package:flutter_test/flutter_test.dart';
import 'package:kadakstore_oss/features/admin/owner_admin_config.dart';
import 'package:kadakstore_oss/features/admin/owner_admin_models.dart';

void main() {
  group('OwnerAdminConfig', () {
    test('sirf owner Gmail owner banta hai', () {
      expect(OwnerAdminConfig.isPlaceholder, isFalse);
      expect(
        OwnerAdminConfig.isOwner(
          email: 'koi.bhi@gmail.com',
          emailVerified: true,
        ),
        isFalse,
      );
      expect(
        OwnerAdminConfig.isOwner(
          email: OwnerAdminConfig.ownerGmail,
          emailVerified: true,
        ),
        isTrue,
      );
      expect(
        OwnerAdminConfig.isOwner(
          email: OwnerAdminConfig.ownerGmail,
          emailVerified: false,
        ),
        isFalse,
      );
      expect(
        OwnerAdminConfig.isOwner(email: null, emailVerified: true),
        isFalse,
      );
    });
  });

  group('computeOwnerAdminStats — fake number kabhi nahi', () {
    final now = DateTime(2026, 12, 24, 12);

    test('unavailable sources null rehte hain, zero nahi bante', () {
      final stats = computeOwnerAdminStats(
        users: null,
        downloads: null,
        reviews: null,
        catalogApps: 278,
        now: now,
      );
      expect(stats.totalUsers, isNull);
      expect(stats.totalDownloads, isNull);
      expect(stats.totalReviews, isNull);
      expect(stats.averageRating, isNull);
      expect(stats.shaVerifiedRatio, isNull);
      expect(stats.catalogApps, 278);
    });

    test('khaali asal data par zero aata hai', () {
      final stats = computeOwnerAdminStats(
        users: const [],
        downloads: const [],
        reviews: const [],
        catalogApps: 0,
        now: now,
      );
      expect(stats.totalUsers, 0);
      expect(stats.totalDownloads, 0);
      expect(stats.newUsers7d, isNull); // createdAt data hi nahi
      expect(stats.averageRating, isNull);
    });

    test('asal records se sahi ginti', () {
      final users = [
        AdminUserRecord(
          uid: 'a',
          createdAt: now.subtract(const Duration(days: 1)),
          updatedAt: now,
          hasNotificationToken: true,
        ),
        AdminUserRecord(
          uid: 'b',
          createdAt: now.subtract(const Duration(days: 30)),
          updatedAt: now.subtract(const Duration(days: 30)),
        ),
      ];
      final downloads = [
        AdminDownloadRecord(
          appId: 'x',
          userId: 'a',
          sha256Verified: true,
          downloadedAt: now,
        ),
        AdminDownloadRecord(
          appId: 'x',
          userId: 'b',
          downloadedAt: now.subtract(const Duration(days: 10)),
        ),
        AdminDownloadRecord(appId: 'y', userId: 'a', downloadedAt: now),
      ];
      final reviews = [
        const AdminReviewRecord(appId: 'x', reviewId: 'a', rating: 5),
        const AdminReviewRecord(appId: 'x', reviewId: 'b', rating: 3),
      ];
      final stats = computeOwnerAdminStats(
        users: users,
        downloads: downloads,
        reviews: reviews,
        catalogApps: 10,
        now: now,
      );
      expect(stats.totalUsers, 2);
      expect(stats.newUsers7d, 1);
      expect(stats.activeUsers7d, 1);
      expect(stats.usersWithNotifications, 1);
      expect(stats.totalDownloads, 3);
      expect(stats.downloads7d, 2);
      expect(stats.uniqueDownloaders, 2);
      expect(stats.shaVerifiedRatio, closeTo(1 / 3, 0.001));
      expect(stats.averageRating, 4.0);
    });
  });

  group('dailySeries + appDownloadStats', () {
    test('7 din ke buckets, timestamp-less ginna nahi', () {
      final now = DateTime(2026, 12, 24, 12);
      final series = dailySeries([now, now, null, DateTime(2020)], now: now);
      expect(series.length, 7);
      expect(series.last.count, 2);
      expect(series.fold<int>(0, (s, p) => s + p.count), 2);
    });

    test('app-wise table sorted, unique users sahi', () {
      final stats = appDownloadStats(const [
        AdminDownloadRecord(appId: 'a', userId: 'u1', sha256Verified: true),
        AdminDownloadRecord(appId: 'a', userId: 'u1'),
        AdminDownloadRecord(appId: 'b', userId: 'u2'),
      ]);
      expect(stats.first.appId, 'a');
      expect(stats.first.downloads, 2);
      expect(stats.first.uniqueUsers, 1);
      expect(stats.first.shaVerified, 1);
    });
  });

  group('export', () {
    test('CSV escaping aur header', () {
      final csv = usersToCsv(const [
        AdminUserRecord(uid: 'u1', displayName: 'Naam, "Test"'),
      ]);
      expect(csv, contains('uid,email,displayName'));
      expect(csv, contains('"Naam, ""Test"""'));
      expect(csv, isNot(contains('fcmToken')));
    });

    test('JSON mein logged-in label aur null unavailable', () {
      final stats = computeOwnerAdminStats(
        users: null,
        downloads: const [],
        reviews: null,
        catalogApps: 5,
      );
      final json = ownerAdminExportJson(
        stats: stats,
        users: null,
        downloads: const [],
        reviews: null,
      );
      expect(json, contains('guest downloads record nahi hote'));
      expect(json, contains('"totalUsers": null'));
    });

    test('user search naam/email/uid se', () {
      const u = AdminUserRecord(
        uid: 'abc123',
        email: 'test@example.com',
        displayName: 'Rohit',
        username: 'rohit',
      );
      expect(u.matches('rohit'), isTrue);
      expect(u.matches('EXAMPLE'), isTrue);
      expect(u.matches('abc'), isTrue);
      expect(u.matches('nahi'), isFalse);
      expect(u.matches(''), isTrue);
    });
  });

  group('QA regression — export privacy + stats sach', () {
    test('CSV formula injection neutralize hota hai', () {
      final csv = usersToCsv(const [
        AdminUserRecord(uid: 'u1', displayName: '=HYPERLINK("x")'),
        AdminUserRecord(uid: 'u2', displayName: '+cmd'),
        AdminUserRecord(uid: 'u3', username: '@evil'),
        AdminUserRecord(uid: 'u4', displayName: '-2+2'),
      ]);
      expect(csv, contains("'=HYPERLINK"));
      expect(csv, contains("'+cmd"));
      expect(csv, contains("'@evil"));
      expect(csv, contains("'-2+2"));
      // Koi cell seedha formula se shuru nahi hona chahiye.
      for (final line in csv.split('\n').skip(1)) {
        expect(line.startsWith('='), isFalse);
      }
    });

    test('CSV mein CR wala cell quoted rehta hai (row split nahi)', () {
      final csv = usersToCsv(const [
        AdminUserRecord(uid: 'u1', displayName: 'a\rb'),
      ]);
      expect(csv, contains('"a\rb"'));
      expect(csv.trim().split('\n').length, 2);
    });

    test('averageRating sirf valid 1..5 ginata hai', () {
      final stats = computeOwnerAdminStats(
        users: null,
        downloads: null,
        reviews: const [
          AdminReviewRecord(appId: 'x', reviewId: 'a', rating: 5),
          AdminReviewRecord(appId: 'x', reviewId: 'b', rating: 0),
          AdminReviewRecord(appId: 'x', reviewId: 'c', rating: 9),
        ],
        catalogApps: 0,
      );
      expect(stats.averageRating, 5.0);
      expect(stats.totalReviews, 3);
    });

    test('saare rating invalid hon toh average null, jhootha 0 nahi', () {
      final stats = computeOwnerAdminStats(
        users: null,
        downloads: null,
        reviews: const [
          AdminReviewRecord(appId: 'x', reviewId: 'a', rating: 0),
        ],
        catalogApps: 0,
      );
      expect(stats.averageRating, isNull);
    });

    test('dailySeries mahina badalne par sahi buckets', () {
      final now = DateTime(2027, 1, 2, 12);
      final series = dailySeries([
        DateTime(2026, 12, 31, 10),
        DateTime(2027, 1, 2, 9),
      ], now: now);
      expect(series.length, 7);
      expect(series.first.day, DateTime(2026, 12, 27));
      expect(series.last.day, DateTime(2027, 1, 2));
      expect(series.fold<int>(0, (s, p) => s + p.count), 2);
    });

    test('export JSON/CSV mein fcmToken kabhi nahi', () {
      const users = [
        AdminUserRecord(
          uid: 'u1',
          email: 'a@b.com',
          hasNotificationToken: true,
        ),
      ];
      final stats = computeOwnerAdminStats(
        users: users,
        downloads: const [],
        reviews: const [],
        catalogApps: 1,
      );
      final json = ownerAdminExportJson(
        stats: stats,
        users: users,
        downloads: const [],
        reviews: const [],
      );
      expect(json, isNot(contains('fcmToken')));
      expect(usersToCsv(users), isNot(contains('fcmToken')));
    });
  });
}
