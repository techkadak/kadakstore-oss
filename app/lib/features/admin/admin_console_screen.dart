// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/widgets/kadak_neon_button.dart';
import '../../core/effects/kadak_loader.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/glass_surface.dart';

class AdminConsoleScreen extends ConsumerStatefulWidget {
  const AdminConsoleScreen({super.key});

  @override
  ConsumerState<AdminConsoleScreen> createState() => _AdminConsoleScreenState();
}

class _AdminConsoleScreenState extends ConsumerState<AdminConsoleScreen> {
  final _repoCtrl = TextEditingController();
  String _selectedCat = 'tools';
  bool _featured = false;
  bool _devPick = true;
  bool _loading = false;
  bool _syncing = false;
  Map<String, dynamic>? _overview;
  String? _statusMsg;

  bool _loadAttempted = false;

  bool get _isAdmin => ref.read(authProvider).user?.isAdmin == true;

  @override
  void initState() {
    super.initState();
    // Route seedha /admin khul sakta hai — Settings entry chhupana kaafi
    // nahi. Non-admin ke liye koi admin API call hi nahi chalegi.
    // (Server par bhi requireAdmin hai, yeh client gate uske upar hai.)
    if (_isAdmin) _loadOverview();
  }

  Future<void> _loadOverview() async {
    _loadAttempted = true;
    if (mounted) setState(() => _loading = true);
    try {
      final data = await ref.read(backendApiProvider).getAdminOverview();
      if (mounted) {
        setState(() {
          _overview = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMsg =
              'Admin overview load nahi hua. Login/backend check karo.';
          _loading = false;
        });
      }
    }
  }

  Future<void> _triggerSync() async {
    setState(() {
      _syncing = true;
      _statusMsg = null;
    });
    try {
      final res = await ref.read(backendApiProvider).triggerAdminSync();
      await ref.read(catalogProvider.notifier).refreshFeed();
      await _loadOverview();
      if (mounted) {
        setState(() {
          _syncing = false;
          _statusMsg =
              'Sync complete: discovered=${res['appsDiscovered']}, updated=${res['appsUpdated']}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _syncing = false;
          _statusMsg = 'Sync failed: $e';
        });
      }
    }
  }

  Future<void> _submitRepo() async {
    final repo = _repoCtrl.text.trim();
    if (!repo.contains('/')) {
      setState(
        () => _statusMsg = 'Enter a valid GitHub repository like owner/repo',
      );
      return;
    }
    setState(() => _statusMsg = 'Syncing $repo from GitHub...');
    try {
      final app = await ref
          .read(backendApiProvider)
          .adminSubmitRepo(
            repo,
            category: _selectedCat,
            featured: _featured,
            devPick: _devPick,
          );
      _repoCtrl.clear();
      await ref.read(catalogProvider.notifier).refreshFeed();
      await _loadOverview();
      if (mounted) {
        setState(
          () => _statusMsg =
              'Indexed ${app.fullName} (APK: ${app.downloadAvailable ? 'Yes' : 'No'})',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _statusMsg = 'Failed to add repo: $e');
    }
  }

  @override
  void dispose() {
    _repoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isAdmin = ref.watch(authProvider).user?.isAdmin == true;
    if (!isAdmin) {
      return KadakGradientScaffold(
        appBar: AppBar(title: const Text('Developer & Admin Console')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Yeh console sirf admin login ke liye hai.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    if (!_loadAttempted && !_loading) {
      // Admin login screen khulne ke baad hua ho toh ab load karo.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isAdmin && !_loadAttempted) _loadOverview();
      });
    }
    final stats = _overview?['stats'] as Map<String, dynamic>?;
    final runs =
        (_overview?['recentSyncRuns'] as List?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        [];

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Developer & Admin Console')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          (MediaQuery.sizeOf(context).width - 760).clamp(
                32.0,
                double.infinity,
              ) /
              2,
          10,
          (MediaQuery.sizeOf(context).width - 760).clamp(
                32.0,
                double.infinity,
              ) /
              2,
          40,
        ),
        children: [
          if (_statusMsg != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: KadakSurface(
                padding: const EdgeInsets.all(12),
                borderColor: tokens.primary.withValues(alpha: 0.5),
                child: Text(_statusMsg!),
              ),
            ),

          KadakSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Automated GitHub Discovery',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Catalog manifests live in ${AppConfig.githubOwner}/${AppConfig.githubRepo}/catalog and auto-sync daily.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (stats != null)
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text('Apps: ${stats['total_apps']}')),
                      Chip(
                        label: Text('APK Ready: ${stats['downloadable_apps']}'),
                      ),
                      Chip(label: Text('Users: ${stats['total_users']}')),
                      Chip(label: Text('Reviews: ${stats['total_reviews']}')),
                    ],
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _syncing ? null : _triggerSync,
                  icon: _syncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync_rounded),
                  label: const Text('Run Full GitHub Sync Now'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          KadakSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add GitHub Repository',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _repoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'owner/repo',
                    hintText: 'e.g., ImranR98/Obtainium',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCat,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: AppConfig.defaultCategories
                      .map(
                        (c) => DropdownMenuItem(
                          value: c['slug'] as String,
                          child: Text(c['name'] as String),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedCat = v ?? 'tools'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Featured Spotlight'),
                  value: _featured,
                  onChanged: (v) => setState(() => _featured = v ?? false),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Developer Pick'),
                  value: _devPick,
                  onChanged: (v) => setState(() => _devPick = v ?? false),
                ),
                KadakNeonButton(
                  label: 'Fetch & Publish Repo',
                  icon: Icons.add_circle_outline_rounded,
                  onPressed: _submitRepo,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          Text(
            'Recent Sync Runs',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: KadakLoader(size: 36),
              ),
            )
          else if (runs.isEmpty)
            KadakSurface(
              padding: const EdgeInsets.all(14),
              child: const Text('No sync runs logged yet.'),
            )
          else
            ...runs.map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KadakSurface(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${r['triggerType']} • ${r['status']}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Discovered: ${r['appsDiscovered']} • Updated: ${r['appsUpdated']}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      if (r['rateLimitRemaining'] != null)
                        Text(
                          'RL: ${r['rateLimitRemaining']}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
