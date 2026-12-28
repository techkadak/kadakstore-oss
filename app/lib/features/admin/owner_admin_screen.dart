import '../../core/widgets/kadak_neon_button.dart';
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/glass_surface.dart';
import 'owner_admin_charts.dart';
import 'owner_admin_config.dart';
import 'owner_admin_models.dart';
import 'owner_admin_service.dart';

enum _Gate { loading, firebaseUnavailable, placeholder, rejected, owner }

/// OWNER CONTROL CENTER — sirf verified owner Gmail ke liye.
/// Route guard yahi hai: non-owner ko koi data nahi dikhta, query bhi
/// nahi chalti. Server-side bharosa Firestore rules par hai.
class OwnerAdminScreen extends ConsumerStatefulWidget {
  const OwnerAdminScreen({super.key});

  @override
  ConsumerState<OwnerAdminScreen> createState() => _OwnerAdminScreenState();
}

class _OwnerAdminScreenState extends ConsumerState<OwnerAdminScreen> {
  final _service = OwnerAdminService();
  _Gate _gate = _Gate.loading;
  OwnerAdminData? _data;
  bool _refreshing = false;
  String _userQuery = '';
  final _notifTitle = TextEditingController();
  final _notifBody = TextEditingController();
  bool _sendingNotif = false;
  StreamSubscription<void>? _authSub;

  @override
  void initState() {
    super.initState();
    _checkGate();
  }

  // Sign-out / account switch ho toh gate dobara check karo aur purana
  // data saaf karo — owner data band session ke baad screen par na rahe.
  // Firebase init ke baad hi subscribe hota hai; pehla emit current state
  // hai jo _checkGate pehle hi dekh chuka hai, isliye skip.
  void _watchAuth() {
    _authSub ??= _service.authChanges().skip(1).listen((_) {
      if (mounted) _checkGate();
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _notifTitle.dispose();
    _notifBody.dispose();
    super.dispose();
  }

  Future<void> _checkGate() async {
    if (OwnerAdminConfig.isPlaceholder) {
      // Asli owner Gmail set hi nahi hai — panel sab ke liye band.
      if (mounted) {
        setState(() {
          _gate = _Gate.placeholder;
          _data = null;
        });
      }
      return;
    }
    final gate = await _service.ownerGate();
    if (!mounted) return;
    if (gate.ready) _watchAuth();
    if (!gate.ready) {
      setState(() {
        _gate = _Gate.firebaseUnavailable;
        _data = null;
      });
      return;
    }
    if (!gate.isOwner) {
      setState(() {
        _gate = _Gate.rejected;
        _data = null;
      });
      return;
    }
    final firstOpen = _gate != _Gate.owner;
    setState(() => _gate = _Gate.owner);
    await _load();
    // Audit best-effort hai; fail ho toh panel nahi rukta. Auth stream
    // dobara emit kare toh har baar panel_opened entry na bane.
    if (firstOpen) {
      await _service.writeAudit('panel_opened', 'Owner Control Center');
    }
  }

  Future<void> _load() async {
    // Refresh par bhi owner re-check — session badal gaya ho toh purana
    // data hata kar locked screen dikhao, naya data mat lao.
    final gate = await _service.ownerGate();
    if (!mounted) return;
    if (!gate.isOwner) {
      setState(() {
        _gate = gate.ready ? _Gate.rejected : _Gate.firebaseUnavailable;
        _data = null;
        _refreshing = false;
      });
      return;
    }
    if (mounted) setState(() => _refreshing = true);
    final data = await _service.fetchAll();
    if (!mounted) return;
    setState(() {
      _data = data;
      _refreshing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return KadakGradientScaffold(
      appBar: AppBar(
        title: const Text('OWNER CONTROL CENTER'),
        actions: [
          if (_gate == _Gate.owner)
            IconButton(
              icon: _refreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
              onPressed: _refreshing ? null : _load,
            ),
        ],
      ),
      body: switch (_gate) {
        _Gate.loading => const Center(child: CircularProgressIndicator()),
        _Gate.placeholder => _locked(
          context,
          icon: Icons.lock_rounded,
          title: 'Owner Gmail abhi set nahi hai',
          body:
              'Panel band hai. Asli owner Gmail code mein '
              '(owner_admin_config.dart) aur Firestore rules mein daalne '
              'ke baad hi yeh khulega. Tab tak kisi ko access nahi.',
        ),
        _Gate.firebaseUnavailable => _locked(
          context,
          icon: Icons.cloud_off_rounded,
          title: 'Firebase available nahi hai',
          body:
              'Is build mein Firebase config nahi mili, isliye owner '
              'check aur data dono unavailable hain. Koi number nahi '
              'dikhaya jayega.',
        ),
        _Gate.rejected => _locked(
          context,
          icon: Icons.shield_rounded,
          title: 'Yeh panel sirf owner ke liye hai',
          body:
              'Tumhara login verified owner Gmail se match nahi karta. '
              'Data ka koi hissa nahi dikhega.',
        ),
        _Gate.owner => _dashboard(context, tokens),
      },
    );
  }

  Widget _locked(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String body,
  }) {
    final tokens = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: KadakSurface(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: tokens.glowColor),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dashboard(BuildContext context, KadakDesignTokens tokens) {
    final data = _data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final catalogApps = ref.watch(catalogProvider).catalogApps.length;
    final stats = computeOwnerAdminStats(
      users: data.users.records,
      downloads: data.downloads.records,
      reviews: data.reviews.records,
      catalogApps: catalogApps,
    );
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          _header(context, tokens),
          TabBar(
            isScrollable: true,
            tabs: const [
              Tab(text: 'Overview'),
              Tab(text: 'Users'),
              Tab(text: 'Downloads'),
              Tab(text: 'Reviews'),
              Tab(text: 'Control'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _overviewTab(context, tokens, data, stats),
                _usersTab(context, tokens, data),
                _downloadsTab(context, tokens, data),
                _reviewsTab(context, tokens, data),
                _controlTab(context, tokens, data, stats),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, KadakDesignTokens tokens) {
    final art = tokens.characterArtAsset;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [tokens.gradientStart, tokens.gradientEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: tokens.glowColor.withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '👑 OWNER CONTROL CENTER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tokens.characterTheme == null
                      ? 'KadakStore OSS • asal Firestore data, zero fake number'
                      : '${tokens.characterTheme!.displayName} theme • asal Firestore data, zero fake number',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          if (art != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                art,
                width: 64,
                height: 64,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            )
          else
            const Icon(
              Icons.admin_panel_settings_rounded,
              color: Colors.white,
              size: 40,
            ),
        ],
      ),
    );
  }

  String _fmt(int? v) => v == null ? 'Unavailable' : '$v';

  Widget _statCard(
    BuildContext context,
    KadakDesignTokens tokens, {
    required IconData icon,
    required String label,
    required String value,
    String? note,
  }) {
    return KadakSurface(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: tokens.glowColor, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
          if (note != null)
            Text(
              note,
              style: TextStyle(fontSize: 10, color: tokens.textSecondary),
            ),
        ],
      ),
    );
  }

  Widget _sourceNote(
    KadakDesignTokens tokens,
    String name,
    AdminSourceResult<dynamic> r,
  ) {
    if (r.isAvailable && !r.truncated) return const SizedBox.shrink();
    final msg = r.isAvailable
        ? '$name: pehle ${r.records!.length} records dikh rahe hain (limit) — kul ginti isse zyada ho sakti hai.'
        : '$name unavailable (${r.error ?? 'error'}) — number nahi dikhaya gaya.';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(msg, style: TextStyle(fontSize: 12, color: tokens.warning)),
    );
  }

  Widget _overviewTab(
    BuildContext context,
    KadakDesignTokens tokens,
    OwnerAdminData data,
    OwnerAdminStats stats,
  ) {
    final downloads = data.downloads.records;
    final users = data.users.records;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sourceNote(tokens, 'Users', data.users),
        _sourceNote(tokens, 'Downloads', data.downloads),
        _sourceNote(tokens, 'Reviews', data.reviews),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
          children: [
            _statCard(
              context,
              tokens,
              icon: Icons.people_rounded,
              label: 'Registered users',
              value: _fmt(stats.totalUsers),
              note: stats.newUsers7d == null
                  ? 'naye users: createdAt data nahi'
                  : 'pichhle 7 din: +${stats.newUsers7d}',
            ),
            _statCard(
              context,
              tokens,
              icon: Icons.download_rounded,
              label: 'Downloads (sirf logged-in)',
              value: _fmt(stats.totalDownloads),
              note: 'guest downloads record nahi hote',
            ),
            _statCard(
              context,
              tokens,
              icon: Icons.star_rounded,
              label: 'Reviews',
              value: _fmt(stats.totalReviews),
              note: stats.averageRating == null
                  ? null
                  : 'avg ${stats.averageRating!.toStringAsFixed(1)} ★',
            ),
            _statCard(
              context,
              tokens,
              icon: Icons.apps_rounded,
              label: 'Catalog apps (device par loaded)',
              value: '${stats.catalogApps}',
            ),
            _statCard(
              context,
              tokens,
              icon: Icons.notifications_active_rounded,
              label: 'Notification token wale users',
              value: _fmt(stats.usersWithNotifications),
              note: 'token khud kabhi nahi dikhta',
            ),
            _statCard(
              context,
              tokens,
              icon: Icons.verified_rounded,
              label: 'SHA-256 verified downloads',
              value: stats.shaVerifiedRatio == null
                  ? 'Unavailable'
                  : '${(stats.shaVerifiedRatio! * 100).toStringAsFixed(0)}%',
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (downloads != null) ...[
          Text(
            'Downloads — pichhle 7 din (sirf logged-in)',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: downloads.isEmpty
                ? const Text('Abhi koi download record nahi hai.')
                : AdminDailyBarChart(
                    points: dailySeries(downloads.map((d) => d.downloadedAt)),
                    barColor: tokens.glowColor,
                    labelColor: tokens.textSecondary,
                  ),
          ),
          const SizedBox(height: 16),
        ],
        if (users != null && users.any((u) => u.createdAt != null)) ...[
          Text(
            'Naye users — pichhle 7 din',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: AdminDailyBarChart(
              points: dailySeries(users.map((u) => u.createdAt)),
              barColor: tokens.primary,
              labelColor: tokens.textSecondary,
            ),
          ),
        ],
      ],
    );
  }

  Widget _usersTab(
    BuildContext context,
    KadakDesignTokens tokens,
    OwnerAdminData data,
  ) {
    final users = data.users.records;
    if (users == null) {
      return _unavailable(
        context,
        'Users list unavailable (${data.users.error ?? 'error'}). '
        'Firestore rules mein owner read deploy hua hai ya nahi, check karo.',
      );
    }
    final filtered = users.where((u) => u.matches(_userQuery)).toList()
      ..sort(
        (a, b) =>
            (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)),
      );
    // Device/installation: Firestore mein device model ya install record
    // exist hi nahi karta — jo hai (timezone, notification token hai/nahi,
    // last updated) wahi sach label ke saath dikhta hai.
    final timezones = <String, int>{};
    for (final u in users) {
      final tz = u.timezone;
      if (tz != null && tz.isNotEmpty) {
        timezones[tz] = (timezones[tz] ?? 0) + 1;
      }
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            labelText: 'Naam / username / email / UID se search',
          ),
          onChanged: (v) => setState(() => _userQuery = v),
        ),
        const SizedBox(height: 10),
        Text(
          'Device/installation data Firestore mein record nahi hota — '
          'neeche sirf timezone, notification-token hai/nahi aur '
          'last-updated hai, jo asal mein stored hai.',
          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
        ),
        if (timezones.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final e in timezones.entries)
                Chip(label: Text('${e.key}: ${e.value}')),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          const Text('Koi user match nahi hua.')
        else
          for (final u in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: KadakSurface(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            u.displayName.isEmpty ? u.username : u.displayName,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Icon(
                          u.hasNotificationToken
                              ? Icons.notifications_active_rounded
                              : Icons.notifications_off_rounded,
                          size: 18,
                          color: tokens.textSecondary,
                        ),
                      ],
                    ),
                    Text(
                      [
                        if (u.email != null) u.email!,
                        if (u.username.isNotEmpty) '@${u.username}',
                        '🔥 ${u.currentStreak} • ${u.totalXP} XP • Lvl ${u.currentLevel}',
                        if (u.timezone != null) u.timezone!,
                        if (u.updatedAt != null)
                          'updated ${_date(u.updatedAt!)}',
                      ].join('  •  '),
                      style: TextStyle(
                        fontSize: 12,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _downloadsTab(
    BuildContext context,
    KadakDesignTokens tokens,
    OwnerAdminData data,
  ) {
    final downloads = data.downloads.records;
    if (downloads == null) {
      return _unavailable(
        context,
        'Download analytics unavailable (${data.downloads.error ?? 'error'}).',
      );
    }
    final table = appDownloadStats(downloads);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Sirf logged-in users ke downloads — guest downloads record '
          'nahi hote, isliye yeh kul ginti nahi hai.',
          style: TextStyle(fontSize: 12, color: tokens.warning),
        ),
        const SizedBox(height: 12),
        if (table.isEmpty)
          const Text('Abhi koi download record nahi hai.')
        else
          KadakSurface(
            padding: const EdgeInsets.all(8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('App')),
                  DataColumn(label: Text('Downloads'), numeric: true),
                  DataColumn(label: Text('Users'), numeric: true),
                  DataColumn(label: Text('SHA ✓'), numeric: true),
                ],
                rows: [
                  for (final s in table)
                    DataRow(
                      cells: [
                        DataCell(Text(s.appId)),
                        DataCell(Text('${s.downloads}')),
                        DataCell(Text('${s.uniqueUsers}')),
                        DataCell(Text('${s.shaVerified}')),
                      ],
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          'Recent downloads',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final d in downloads.take(30))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: KadakSurface(
              padding: const EdgeInsets.all(10),
              child: Text(
                '${d.appId} ${d.version}'
                '${d.sha256Verified ? ' • SHA ✓' : ''}'
                '${d.downloadedAt != null ? ' • ${_date(d.downloadedAt!)}' : ''}',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }

  Widget _reviewsTab(
    BuildContext context,
    KadakDesignTokens tokens,
    OwnerAdminData data,
  ) {
    final reviews = data.reviews.records;
    if (reviews == null) {
      return _unavailable(
        context,
        'Reviews unavailable (${data.reviews.error ?? 'error'}).',
      );
    }
    if (reviews.isEmpty) {
      return const Center(child: Text('Abhi koi review nahi hai.'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final r in reviews)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KadakSurface(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${r.appId} • ${'★' * r.rating.clamp(0, 5)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: tokens.danger,
                        ),
                        tooltip: 'Review delete karo (moderation)',
                        onPressed: () => _confirmDeleteReview(r),
                      ),
                    ],
                  ),
                  if (r.title.isNotEmpty) Text(r.title),
                  if (r.body.isNotEmpty)
                    Text(r.body, style: TextStyle(color: tokens.textSecondary)),
                  Text(
                    '@${r.username}'
                    '${r.updatedAt != null ? ' • ${_date(r.updatedAt!)}' : ''}',
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmDeleteReview(AdminReviewRecord review) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Review delete karein?'),
        content: Text(
          '${review.appId} par @${review.username} ka review hamesha ke '
          'liye delete ho jayega. Audit log mein entry banegi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          KadakNeonButton(
            label: 'Delete',
            icon: Icons.delete_rounded,
            variant: KadakNeonButtonVariant.danger,
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final done = await _service.deleteReview(review);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          done
              ? 'Review delete ho gaya.'
              : 'Delete fail — rules deploy check karo.',
        ),
      ),
    );
    if (done) await _load();
  }

  Widget _controlTab(
    BuildContext context,
    KadakDesignTokens tokens,
    OwnerAdminData data,
    OwnerAdminStats stats,
  ) {
    final audit = data.audit.records;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Featured/sponsored app + custom headline (v3.15.0) —
        // bina backend: local save + catalog export/share.
        KadakSurface(
          padding: const EdgeInsets.all(14),
          borderColor: tokens.glowColor.withValues(alpha: 0.55),
          onTap: () => context.push('/owner-admin/promo'),
          child: Row(
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                color: tokens.glowColor,
                size: 28,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Featured App + Headline 👑',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'Sponsored app home top par, custom headline '
                      'ticker mein — link daalo, preview dekho, din set karo',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Broadcast notification',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'Yeh notification queue hogi. Asal FCM bhejna Cloud Function '
          'sendAdminBroadcast karega — function deploy hone tak status '
          '"queued" rahega, jhootha "sent" nahi dikhega.',
          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _notifTitle,
          maxLength: 120,
          decoration: const InputDecoration(labelText: 'Title'),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _notifBody,
          maxLines: 3,
          maxLength: 1000,
          decoration: const InputDecoration(labelText: 'Message'),
        ),
        const SizedBox(height: 10),
        KadakNeonButton(
          label: 'Queue notification',
          icon: Icons.campaign_rounded,
          loading: _sendingNotif,
          onPressed: _sendingNotif ? null : _queueNotification,
        ),
        const SizedBox(height: 24),
        Text(
          'Export (asal data)',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.table_chart_rounded),
              label: const Text('Users CSV'),
              onPressed: data.users.records == null
                  ? null
                  : () => _export('users.csv', usersToCsv(data.users.records!)),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.table_chart_rounded),
              label: const Text('Downloads CSV'),
              onPressed: data.downloads.records == null
                  ? null
                  : () => _export(
                      'downloads.csv',
                      downloadsToCsv(data.downloads.records!),
                    ),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.data_object_rounded),
              label: const Text('Full JSON'),
              onPressed: () => _export(
                'owner-admin-export.json',
                ownerAdminExportJson(
                  stats: stats,
                  users: data.users.records,
                  downloads: data.downloads.records,
                  reviews: data.reviews.records,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          'Audit log',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (audit == null)
          Text(
            'Audit log unavailable (${data.audit.error ?? 'error'}) — '
            'rules deploy ke baad dikhega.',
            style: TextStyle(color: tokens.textSecondary),
          )
        else if (audit.isEmpty)
          const Text('Abhi koi audit entry nahi hai.')
        else
          for (final a in audit)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: KadakSurface(
                padding: const EdgeInsets.all(10),
                child: Text(
                  '${a.action}'
                  '${a.detail.isNotEmpty ? ' • ${a.detail}' : ''}'
                  '${a.createdAt != null ? ' • ${_date(a.createdAt!)}' : ''}',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),
      ],
    );
  }

  Future<void> _queueNotification() async {
    final title = _notifTitle.text.trim();
    final body = _notifBody.text.trim();
    if (title.isEmpty || body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title aur message dono likho.')),
      );
      return;
    }
    if (title.length > 120 || body.length > 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Title max 120 aur message max 1000 akshar rakho.'),
        ),
      );
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Notification queue karein?'),
        content: Text('$title\n\n$body'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          KadakNeonButton(
            label: 'Queue karo',
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _sendingNotif = true);
    final done = await _service.queueBroadcast(title: title, body: body);
    if (!mounted) return;
    setState(() => _sendingNotif = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          done
              ? 'Notification queue ho gayi (function deploy par jayegi).'
              : 'Queue fail — rules deploy check karo.',
        ),
      ),
    );
    if (done) {
      _notifTitle.clear();
      _notifBody.clear();
      await _load();
    }
  }

  Future<void> _export(String name, String content) async {
    // Export mein users ke email/UID hote hain (PII) — pehle confirm,
    // phir audit, phir share sheet. Clipboard par chup-chaap copy nahi:
    // clipboard dusre apps/history mein reh sakta hai.
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export share karein?'),
        content: Text(
          '$name mein users ke email aur UID jaise private data hain. '
          'Sirf apne bharose wali jagah bhejo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          KadakNeonButton(
            label: 'Share karo',
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final logged = await _service.writeAudit('export', name);
    if (!mounted) return;
    if (!logged) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Audit log fail hua — export roka gaya.')),
      );
      return;
    }
    await Share.share(content, subject: name);
  }

  Widget _unavailable(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}
