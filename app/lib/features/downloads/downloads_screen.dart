// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/widgets/kadak_neon_button.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/logic/download_logic.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/kadak_power_features.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/download_state_visual.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/lan_share_sheet.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/widgets/kadak_empty_state.dart';
import '../../core/logic/app_icon_logic.dart';

/// Phase 3 — My Downloads (ui-ref-16): All / Downloaded / Installing /
/// Updates / Installed asal count ke saath, search/sort/filter, phone
/// storage asal number, har button asal kaam. Rang premium theme
/// palette (tokens) se aate hain — har theme mein alag andaaz.
class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  DownloadsTab _tab = DownloadsTab.all;
  DownloadsSort _sort = DownloadsSort.recent;
  DownloadsFilter _filter = DownloadsFilter.all;
  String _query = '';
  final TextEditingController _searchCtrl = TextEditingController();
  final Set<String> _selectedUpdateIds = {};
  List<Map<String, dynamic>> _vaultBackups = [];
  int _storageTotal = 0;
  int _storageFree = 0;
  int _apkStorageBytes = 0;

  @override
  void initState() {
    super.initState();
    _loadVault();
    _loadStorage();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadVault() async {
    final list = await ref.read(localDbProvider).listVaultBackups();
    if (mounted) setState(() => _vaultBackups = list);
  }

  Future<void> _loadStorage() async {
    final info = await ref.read(platformServiceProvider).getStorageInfo();
    final apkBytes = await ref.read(localDbProvider).getApkStorageBytes();
    if (!mounted) return;
    setState(() {
      _storageTotal = (info['totalBytes'] as num?)?.toInt() ?? 0;
      _storageFree = (info['freeBytes'] as num?)?.toInt() ?? 0;
      _apkStorageBytes = apkBytes;
    });
  }

  String _formatEta(DownloadTaskItem t) {
    if (t.speedBytesPerSec <= 0 || t.totalBytes <= t.downloadedBytes) {
      return '';
    }
    final sec = ((t.totalBytes - t.downloadedBytes) / t.speedBytesPerSec)
        .round();
    if (sec < 60) return ' • ${sec}s bache';
    return ' • ${(sec / 60).floor()}m ${sec % 60}s bache';
  }

  Future<void> _installTask(DownloadTaskItem task) async {
    final res = await ref
        .read(downloadManagerProvider.notifier)
        .installCompletedTask(task);
    if (!mounted) return;
    if (res['reason'] == 'permission_required') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '"Install unknown apps" permission do, phir Install dabao.',
          ),
        ),
      );
    } else if (res['started'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Installer status: ${res['reason']}')),
      );
    }
    _loadVault();
  }

  Future<void> _confirmClearAll(int count) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All karein?'),
        content: Text(
          '$count poori ho chuki / fail / cancelled entries aur unki '
          'APK files hat jayengi. Chal raha download aur installed '
          'apps nahi chhutenge. Rollback Vault bhi waisa rahega.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Rehne Do'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear Karo'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final removed = await ref
        .read(downloadManagerProvider.notifier)
        .clearFinishedDownloads();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$removed entries saaf ho gayi')));
    _loadStorage();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final allKnownApps = ref.watch(
      catalogProvider.select((c) => c.allKnownApps),
    );
    final installedPackages = ref.watch(
      catalogProvider.select((c) => c.installedPackages),
    );
    final installed = installedCatalogApps(allKnownApps, installedPackages);
    final appById = {for (final app in allKnownApps) app.id: app};

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _buildHeader(context, tokens),
          _buildSearchRow(context, tokens),
          // Tabs + list alag Consumer mein: progress tick (250ms) par
          // sirf yahi hissa dobara banta hai, header/storage nahi.
          Expanded(
            child: Consumer(
              builder: (context, ref, _) {
                final tasks = ref.watch(downloadManagerProvider);
                final counts = downloadsTabCounts(
                  tasks: tasks,
                  installed: installed,
                );
                return Column(
                  children: [
                    _buildTabs(context, tokens, counts),
                    if (_tab != DownloadsTab.updates &&
                        _tab != DownloadsTab.installed)
                      _buildFilterChips(context, tokens),
                    Expanded(
                      child: _buildTabBody(
                        context,
                        tokens,
                        tasks: tasks,
                        installed: installed,
                        appById: appById,
                        installedPackages: installedPackages,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          _buildStorageCard(context, tokens),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, KadakDesignTokens tokens) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tokens.surfaceAlt, tokens.surface],
        ),
        border: Border.all(color: tokens.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: tokens.primary,
              boxShadow: tokens.useGlow
                  ? [
                      BoxShadow(
                        color: tokens.primary.withValues(alpha: 0.22),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              Icons.cloud_download_rounded,
              color: tokens.bgBottom,
              size: 30,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                    children: [
                      TextSpan(
                        text: 'My ',
                        style: TextStyle(color: tokens.textPrimary),
                      ),
                      TextSpan(
                        text: 'Downloads',
                        style: TextStyle(color: tokens.primary),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Download hue aur installed apps — sab ek jagah',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Download animation style badlo',
            onPressed: () {
              final styles = DownloadAnimStyle.values;
              final prefs = ref.read(settingsProvider);
              final next =
                  styles[(prefs.theme.downloadAnimStyle.index + 1) %
                      styles.length];
              ref
                  .read(settingsProvider.notifier)
                  .updateThemeTransform(
                    (c) => c.copyWith(downloadAnimStyle: next),
                  );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Download Animation: ${next.label}')),
              );
            },
            icon: Icon(Icons.animation_rounded, color: tokens.textSecondary),
          ),
          IconButton(
            tooltip: 'Refresh installed, vault aur storage',
            onPressed: () {
              ref.read(catalogProvider.notifier).refreshInstalledPackages();
              _loadVault();
              _loadStorage();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchRow(BuildContext context, KadakDesignTokens tokens) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'App khojo…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Search saaf karo',
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                isDense: true,
                filled: true,
                fillColor: tokens.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(switch (tokens.premiumColorTheme) {
                    PremiumColorTheme.cupertinoStore => 14,
                    PremiumColorTheme.playMaterial => 28,
                    PremiumColorTheme.neonArena => 16,
                    PremiumColorTheme.softCloud => 22,
                    PremiumColorTheme.paperCraft => 10,
                    PremiumColorTheme.claymorphism => 999,
                    _ => tokens.premiumColorTheme.searchRadius,
                  }),
                  borderSide: BorderSide(color: tokens.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(switch (tokens.premiumColorTheme) {
                    PremiumColorTheme.cupertinoStore => 14,
                    PremiumColorTheme.playMaterial => 28,
                    PremiumColorTheme.neonArena => 16,
                    PremiumColorTheme.softCloud => 22,
                    PremiumColorTheme.paperCraft => 10,
                    PremiumColorTheme.claymorphism => 999,
                    _ => tokens.premiumColorTheme.searchRadius,
                  }),
                  borderSide: BorderSide(color: tokens.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: tokens.primary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<DownloadsSort>(
            tooltip: 'Sort karo',
            initialValue: _sort,
            onSelected: (value) => setState(() => _sort = value),
            itemBuilder: (context) => DownloadsSort.values
                .map(
                  (sort) => PopupMenuItem(
                    value: sort,
                    child: Row(
                      children: [
                        Icon(
                          sort == _sort
                              ? Icons.check_rounded
                              : Icons.sort_rounded,
                          size: 18,
                          color: sort == _sort ? tokens.primary : null,
                        ),
                        const SizedBox(width: 8),
                        Text(sort.label),
                      ],
                    ),
                  ),
                )
                .toList(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: tokens.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.sort_rounded,
                    size: 18,
                    color: tokens.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _sort.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(
    BuildContext context,
    KadakDesignTokens tokens,
    Map<DownloadsTab, int> counts,
  ) {
    final icons = {
      DownloadsTab.all: Icons.grid_view_rounded,
      DownloadsTab.downloaded: Icons.check_circle_outline_rounded,
      DownloadsTab.installing: Icons.downloading_rounded,
      DownloadsTab.updates: Icons.system_update_alt_rounded,
      DownloadsTab.installed: Icons.phone_android_rounded,
    };
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final tab in DownloadsTab.values) ...[
            _TabPill(
              icon: icons[tab]!,
              label: '${tab.label} (${counts[tab] ?? 0})',
              selected: _tab == tab,
              tokens: tokens,
              onTap: () => setState(() => _tab = tab),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChips(BuildContext context, KadakDesignTokens tokens) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        children: [
          for (final filter in DownloadsFilter.values) ...[
            ChoiceChip(
              label: Text(filter.label),
              selected: _filter == filter,
              onSelected: (_) => setState(() => _filter = filter),
              selectedColor: tokens.primary.withValues(alpha: 0.16),
              side: BorderSide(
                color: _filter == filter
                    ? tokens.primary.withValues(alpha: 0.55)
                    : tokens.border,
              ),
              labelStyle: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _filter == filter
                    ? tokens.textPrimary
                    : tokens.textSecondary,
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildStorageCard(BuildContext context, KadakDesignTokens tokens) {
    final fraction = storageUsedFraction(
      totalBytes: _storageTotal,
      freeBytes: _storageFree,
    );
    final used = _storageTotal - _storageFree;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: KadakSurface(
        padding: const EdgeInsets.all(14),
        onTap: () => context.go('/cleaner'),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: tokens.surfaceAlt,
                border: Border.all(color: tokens.border),
              ),
              child: Icon(
                Icons.storage_rounded,
                color: tokens.secondary,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Phone Storage',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      if (fraction != null)
                        Flexible(
                          child: Text(
                            'Used ${formatBytes(used)} (${(fraction * 100).round()}%) • Free ${formatBytes(_storageFree)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: tokens.textSecondary),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _storageTotal > 0
                        ? '${formatBytes(_storageTotal)} total • KadakStore APKs ${formatBytes(_apkStorageBytes)}'
                        : 'Storage jaankari nahi mili — Cleaner khol kar dekho',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                  if (fraction != null) ...[
                    const SizedBox(height: 8),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: fraction),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 9,
                          backgroundColor: tokens.surfaceAlt,
                          valueColor: AlwaysStoppedAnimation(tokens.primary),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: tokens.textSecondary),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------
  // Tab bodies
  // -------------------------------------------------------------------

  Widget _buildTabBody(
    BuildContext context,
    KadakDesignTokens tokens, {
    required List<DownloadTaskItem> tasks,
    required List<InstalledCatalogApp> installed,
    required Map<String, StoreApp> appById,
    required Map<String, InstalledPackageInfo> installedPackages,
  }) {
    final visibleTasks = visibleDownloadTasks(
      tasks,
      query: _query,
      filter: _filter,
      sort: _sort,
    );
    switch (_tab) {
      case DownloadsTab.all:
        final active = visibleTasks
            .where((t) => isActiveDownloadStatus(t.status))
            .toList();
        final finished = visibleTasks
            .where((t) => isFinishedDownloadStatus(t.status))
            .toList();
        final taskAppIds = tasks.map((t) => t.appId).toSet();
        final installedRows = _filter == DownloadsFilter.all
            ? visibleInstalledApps(
                installed.where((e) => !taskAppIds.contains(e.app.id)).toList(),
                query: _query,
                sort: _sort,
              )
            : const <InstalledCatalogApp>[];
        if (active.isEmpty && finished.isEmpty && installedRows.isEmpty) {
          return _emptyState(
            context,
            tokens,
            icon: Icons.cloud_download_outlined,
            title: _query.isNotEmpty
                ? '"$_query" ke liye kuch nahi mila'
                : 'Abhi koi download nahi hai',
            subtitle:
                'Discover se koi app download karo — background mein bhi chalega.',
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            if (active.isNotEmpty) ...[
              _sectionHeader(context, tokens, 'Chal Raha Hai', active.length),
              for (var i = 0; i < active.length; i++)
                _stagger(
                  i,
                  _taskCard(
                    context,
                    tokens,
                    active[i],
                    appById,
                    installedPackages,
                  ),
                ),
            ],
            if (finished.isNotEmpty) ...[
              _sectionHeader(
                context,
                tokens,
                'Recently Downloaded',
                finished.length,
                trailing: TextButton.icon(
                  onPressed: () => _confirmClearAll(finished.length),
                  icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                  label: const Text('Clear All'),
                ),
              ),
              for (var i = 0; i < finished.length; i++)
                _stagger(
                  i,
                  _taskCard(
                    context,
                    tokens,
                    finished[i],
                    appById,
                    installedPackages,
                  ),
                ),
            ],
            if (installedRows.isNotEmpty) ...[
              _sectionHeader(
                context,
                tokens,
                'Installed Apps',
                installedRows.length,
              ),
              for (var i = 0; i < installedRows.length; i++)
                _stagger(i, _installedCard(context, tokens, installedRows[i])),
            ],
          ],
        );
      case DownloadsTab.downloaded:
        final downloaded = visibleTasks
            .where((t) => isDownloadedStatus(t.status))
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            if (downloaded.isEmpty)
              _emptyState(
                context,
                tokens,
                icon: Icons.folder_open_rounded,
                title: 'Koi APK taiyaar nahi hai',
                subtitle:
                    'Download poora hone par APK yahan milega, Install dabane ke liye taiyaar.',
              )
            else ...[
              _sectionHeader(
                context,
                tokens,
                'Downloaded APKs',
                downloaded.length,
              ),
              for (var i = 0; i < downloaded.length; i++)
                _stagger(
                  i,
                  _taskCard(
                    context,
                    tokens,
                    downloaded[i],
                    appById,
                    installedPackages,
                  ),
                ),
            ],
            _vaultSection(context, tokens),
          ],
        );
      case DownloadsTab.installing:
        final active = visibleTasks
            .where((t) => isActiveDownloadStatus(t.status))
            .toList();
        if (active.isEmpty) {
          return _emptyState(
            context,
            tokens,
            icon: Icons.downloading_rounded,
            title: 'Abhi kuch nahi chal raha',
            subtitle:
                'Download shuru karte hi asal progress, speed aur Pause yahan dikhega — app band karne par bhi download chalega.',
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            _sectionHeader(context, tokens, 'Installing', active.length),
            for (var i = 0; i < active.length; i++)
              _stagger(
                i,
                _taskCard(
                  context,
                  tokens,
                  active[i],
                  appById,
                  installedPackages,
                ),
              ),
          ],
        );
      case DownloadsTab.updates:
        final updates = visibleInstalledApps(
          installed,
          query: _query,
          sort: _sort,
          updatesOnly: true,
        );
        if (updates.isEmpty) {
          return _emptyState(
            context,
            tokens,
            icon: Icons.verified_rounded,
            title: 'Sab up to date hai',
            subtitle:
                'Installed catalog apps ke liye koi naya version nahi mila.',
          );
        }
        final liveIds = updates.map((e) => e.app.id).toSet();
        final selected = updates
            .where((e) => _selectedUpdateIds.contains(e.app.id))
            .toList();
        final allSelected = selected.length == updates.length;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            KadakSurface(
              padding: const EdgeInsets.all(12),
              borderColor: tokens.primary.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: tokens.primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${updates.length} update taiyaar hain',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      FilledButton(
                        onPressed: () {
                          ref
                              .read(downloadManagerProvider.notifier)
                              .enqueueManyApps(
                                updates.map((e) => e.app).toList(),
                              );
                          setState(() => _tab = DownloadsTab.installing);
                        },
                        child: const Text('Update All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: allSelected
                                ? true
                                : (selected.isEmpty ? false : null),
                            tristate: true,
                            onChanged: (_) => setState(() {
                              _selectedUpdateIds
                                ..removeWhere((id) => !liveIds.contains(id))
                                ..clear();
                              if (!allSelected) {
                                _selectedUpdateIds.addAll(liveIds);
                              }
                            }),
                          ),
                          const Text('Select All'),
                        ],
                      ),
                      FilledButton.tonalIcon(
                        onPressed: selected.isEmpty
                            ? null
                            : () {
                                ref
                                    .read(downloadManagerProvider.notifier)
                                    .enqueueManyApps(
                                      selected.map((e) => e.app).toList(),
                                    );
                                setState(() {
                                  _selectedUpdateIds.clear();
                                  _tab = DownloadsTab.installing;
                                });
                              },
                        icon: const Icon(
                          Icons.download_for_offline_rounded,
                          size: 18,
                        ),
                        label: Text('Install Selected (${selected.length})'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < updates.length; i++)
              _stagger(
                i,
                _installedCard(context, tokens, updates[i], selectable: true),
              ),
          ],
        );
      case DownloadsTab.installed:
        final rows = visibleInstalledApps(
          installed,
          query: _query,
          sort: _sort,
        );
        if (rows.isEmpty) {
          return _emptyState(
            context,
            tokens,
            icon: Icons.phone_android_rounded,
            title: _query.isNotEmpty
                ? '"$_query" ke liye kuch nahi mila'
                : 'Koi catalog app installed nahi mila',
            subtitle:
                'KadakStore se install kiye apps yahan dikhenge, update ke saath.',
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            _sectionHeader(context, tokens, 'Installed', rows.length),
            for (var i = 0; i < rows.length; i++)
              _stagger(i, _installedCard(context, tokens, rows[i])),
          ],
        );
    }
  }

  Widget _sectionHeader(
    BuildContext context,
    KadakDesignTokens tokens,
    String title,
    int count, {
    Widget? trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 10, 2, 8),
      child: Row(
        children: [
          Icon(Icons.history_rounded, size: 19, color: tokens.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$title ($count)',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _emptyState(
    BuildContext context,
    KadakDesignTokens tokens, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    // Phase 6: shared premium empty state — wajah + recovery action.
    // Search query par no-results, warna empty-downloads andaaz;
    // title/subtitle screen ki asal copy hi rehti hai.
    return KadakEmptyState(
      kind: _query.isNotEmpty
          ? KadakEmptyKind.noSearchResults
          : KadakEmptyKind.emptyDownloads,
      detail: _query.isEmpty ? null : _query,
      titleOverride: title,
      reasonOverride: subtitle,
      actionLabelOverride: _query.isNotEmpty
          ? 'Search Saaf Karo'
          : 'Apps Dekho',
      onAction: _query.isNotEmpty
          ? () => setState(() {
              _query = '';
              _searchCtrl.clear();
            })
          : () => context.go('/discover'),
    );
  }

  /// Halki staggered entry — animation intensity band ho toh seedha.
  Widget _stagger(int index, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + (index.clamp(0, 8) * 45)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - value) * 14),
          child: child,
        ),
      ),
      child: Padding(padding: const EdgeInsets.only(bottom: 10), child: child),
    );
  }

  // -------------------------------------------------------------------
  // Rows
  // -------------------------------------------------------------------

  Widget _taskCard(
    BuildContext context,
    KadakDesignTokens tokens,
    DownloadTaskItem task,
    Map<String, StoreApp> appById,
    Map<String, InstalledPackageInfo> installedPackages,
  ) {
    final manager = ref.read(downloadManagerProvider.notifier);
    final catalogApp = appById[task.appId];
    final installedInfo = task.detectedPackageName == null
        ? null
        : installedPackages[task.detectedPackageName!];
    final pct = task.totalBytes > 0 ? (task.progress * 100).round() : null;

    return KadakSurface(
      key: ValueKey('download-${task.id}'),
      padding: const EdgeInsets.all(12),
      onTap: catalogApp == null
          ? null
          : () => context.push('/app/${catalogApp.id}', extra: catalogApp),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconAvatar(
                imageUrl: task.iconUrl,
                fallbackUrls: catalogApp == null
                    ? const []
                    : appIconFallbackUrls(catalogApp),
                name: task.appName,
                size: 48,
                emoji: catalogApp?.emoji,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.appName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                      ),
                    ),
                    Text(
                      'v${task.version}${task.totalBytes > 0 ? ' • ${formatBytes(task.totalBytes)}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              KadakDownloadStateVisual(
                status: task.status,
                waitingForWifi: task.waitingForWifi,
                progress: task.totalBytes > 0 ? task.progress : null,
                size: 52,
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._taskStateLines(context, tokens, task, pct, installedInfo),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 6,
            children: _taskActions(
              context,
              tokens,
              task,
              manager,
              installedInfo,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _taskStateLines(
    BuildContext context,
    KadakDesignTokens tokens,
    DownloadTaskItem task,
    int? pct,
    InstalledPackageInfo? installedInfo,
  ) {
    final small = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: tokens.textSecondary,
      fontWeight: FontWeight.w700,
    );
    switch (task.status) {
      case DownloadStatus.queued:
        return [
          Text(
            task.waitingForWifi
                ? 'Wi-Fi ka intezaar hai — Wi-Fi milte hi download khud shuru hoga'
                : 'Queue mein hai — number aate hi shuru hoga',
            style: small,
          ),
        ];
      case DownloadStatus.downloading:
        return [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: task.totalBytes > 0 ? task.progress : null,
              minHeight: 8,
              backgroundColor: tokens.surfaceAlt,
              valueColor: AlwaysStoppedAnimation(tokens.primary),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            pct != null
                ? '$pct% • ${formatBytes(task.downloadedBytes)} / ${formatBytes(task.totalBytes)}'
                      '${task.speedBytesPerSec > 0 ? ' • ${formatBytes(task.speedBytesPerSec.round())}/s' : ''}'
                      '${_formatEta(task)}'
                : '${formatBytes(task.downloadedBytes)} download hua'
                      '${task.speedBytesPerSec > 0 ? ' • ${formatBytes(task.speedBytesPerSec.round())}/s' : ''}',
            style: small,
          ),
        ];
      case DownloadStatus.paused:
        return [
          Text(
            'Paused${pct != null ? ' • $pct% • ${formatBytes(task.downloadedBytes)} / ${formatBytes(task.totalBytes)}' : ''}'
            '${task.supportsRange ? ' • Resume wahi se hoga' : ''}',
            style: small,
          ),
          if (task.errorMessage != null) ...[
            const SizedBox(height: 4),
            Text(
              task.errorMessage!,
              style: TextStyle(color: tokens.warning, fontSize: 12),
            ),
          ],
        ];
      case DownloadStatus.verifying:
        return [
          const LinearProgressIndicator(minHeight: 6),
          const SizedBox(height: 6),
          Text('SHA-256 aur APK signature verify ho raha hai…', style: small),
        ];
      case DownloadStatus.installing:
        return [
          const LinearProgressIndicator(minHeight: 6),
          const SizedBox(height: 6),
          Text(
            'Installer khula hai — wahan Install dabao, phir yahan wapas aao',
            style: small,
          ),
        ];
      case DownloadStatus.completed:
        return [
          Row(
            children: [
              Icon(
                task.checksumStatus == 'verified'
                    ? Icons.verified_user_rounded
                    : Icons.info_outline_rounded,
                size: 16,
                color: task.checksumStatus == 'verified'
                    ? tokens.success
                    : tokens.warning,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  installedInfo != null
                      ? 'Installed v${installedInfo.versionName} • APK taiyaar hai'
                      : task.checksumStatus == 'verified'
                      ? 'SHA-256 Verified — install ke liye taiyaar'
                      : 'Downloaded — upstream ne SHA-256 nahi diya tha',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          if (task.signatureConflict)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Warning: Signing key installed package se alag hai.',
                style: TextStyle(color: tokens.danger, fontSize: 12),
              ),
            ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  task.detectedTrackers.isEmpty
                      ? Icons.verified_rounded
                      : Icons.analytics_outlined,
                  size: 14,
                  color: task.detectedTrackers.isEmpty
                      ? tokens.success
                      : tokens.warning,
                ),
                label: Text(
                  task.detectedTrackers.isEmpty
                      ? 'Zero Trackers Found'
                      : '${task.detectedTrackers.length} SDK(s): ${task.detectedTrackers.join(', ')}',
                  style: const TextStyle(fontSize: 10.5),
                ),
              ),
              if (task.bundledAbis.isNotEmpty)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    'ABIs: ${task.bundledAbis.join(', ')}',
                    style: const TextStyle(fontSize: 10.5),
                  ),
                ),
              if (extractSensitivePermissions(
                task.detectedPermissions,
              ).isNotEmpty)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    'Sensitive: ${extractSensitivePermissions(task.detectedPermissions).take(3).join(', ')}',
                    style: TextStyle(fontSize: 10.5, color: tokens.warning),
                  ),
                ),
            ],
          ),
        ];
      case DownloadStatus.failed:
        return [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.cloud_off_rounded, size: 17, color: tokens.danger),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  // Wajah asal error se; Retry neeche asal action hai.
                  '${kadakEmptyCopy(KadakEmptyKind.downloadFailed, detail: task.errorMessage).title} — '
                  '${task.errorMessage ?? 'internet aur khaali jagah check karke Retry dabao.'}',
                  style: TextStyle(
                    color: tokens.danger,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ];
      case DownloadStatus.cancelled:
        return [Text('Download cancel kiya gaya tha', style: small)];
    }
  }

  List<Widget> _taskActions(
    BuildContext context,
    KadakDesignTokens tokens,
    DownloadTaskItem task,
    DownloadManagerController manager,
    InstalledPackageInfo? installedInfo,
  ) {
    switch (task.status) {
      case DownloadStatus.downloading:
        return [
          FilledButton.tonalIcon(
            onPressed: () => manager.pauseDownload(task.id),
            icon: const Icon(Icons.pause_rounded, size: 18),
            label: const Text('Pause'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => manager.cancelDownload(task.id),
            child: const Text('Cancel'),
          ),
        ];
      case DownloadStatus.queued:
        return [
          if (task.waitingForWifi) ...[
            FilledButton.tonalIcon(
              onPressed: () => manager.forceStartDownload(task.id),
              icon: const Icon(Icons.play_arrow_rounded, size: 18),
              label: const Text('Abhi Chalao'),
            ),
            const SizedBox(width: 8),
          ],
          OutlinedButton(
            onPressed: () => manager.cancelDownload(task.id),
            child: const Text('Cancel'),
          ),
        ];
      case DownloadStatus.paused:
        return [
          FilledButton.icon(
            onPressed: () => manager.resumeDownload(task.id),
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: const Text('Resume'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => manager.removeTask(task.id),
            child: const Text('Remove'),
          ),
        ];
      case DownloadStatus.verifying:
      case DownloadStatus.installing:
        return [
          Text(
            task.status == DownloadStatus.verifying
                ? 'Verify ho raha hai…'
                : 'Install ho raha hai…',
            style: TextStyle(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
            ),
          ),
        ];
      case DownloadStatus.completed:
        return [
          if (task.localPath != null)
            IconButton(
              tooltip: 'Wi-Fi P2P APK Beam',
              onPressed: () =>
                  showLanShareApkSheet(context, task.localPath!, task.appName),
              icon: Icon(
                Icons.wifi_tethering_rounded,
                color: tokens.textSecondary,
              ),
            ),
          IconButton(
            tooltip: 'APK delete karo',
            onPressed: () async {
              await manager.removeTask(task.id);
              _loadStorage();
            },
            icon: Icon(Icons.delete_outline_rounded, color: tokens.danger),
          ),
          const SizedBox(width: 4),
          if (installedInfo != null) ...[
            OutlinedButton.icon(
              onPressed: () => ref
                  .read(platformServiceProvider)
                  .launchApp(installedInfo.packageName),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Open'),
            ),
            const SizedBox(width: 8),
          ],
          KadakNeonButton(
            label: installedInfo != null ? 'Reinstall' : 'Install',
            icon: Icons.install_mobile_rounded,
            onPressed: () => _installTask(task),
          ),
        ];
      case DownloadStatus.failed:
        return [
          KadakNeonButton(
            label: 'Retry',
            icon: Icons.refresh_rounded,
            onPressed: () => manager.resumeDownload(task.id),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => manager.removeTask(task.id),
            child: const Text('Remove'),
          ),
        ];
      case DownloadStatus.cancelled:
        return [
          FilledButton.tonalIcon(
            onPressed: () => manager.resumeDownload(task.id),
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Phir Download'),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => manager.removeTask(task.id),
            child: const Text('Remove'),
          ),
        ];
    }
  }

  Widget _installedCard(
    BuildContext context,
    KadakDesignTokens tokens,
    InstalledCatalogApp entry, {
    bool selectable = false,
  }) {
    final app = entry.app;
    final inst = entry.installed;
    return KadakSurface(
      key: ValueKey('installed-${app.id}'),
      padding: const EdgeInsets.all(12),
      onTap: () => context.push('/app/${app.id}', extra: app),
      child: Row(
        children: [
          if (selectable)
            Checkbox(
              value: _selectedUpdateIds.contains(app.id),
              onChanged: (checked) => setState(() {
                if (checked ?? false) {
                  _selectedUpdateIds.add(app.id);
                } else {
                  _selectedUpdateIds.remove(app.id);
                }
              }),
            ),
          AppIconAvatar(
            imageUrl: app.iconUrl,
            fallbackUrls: appIconFallbackUrls(app),
            name: app.name,
            size: 48,
            emoji: app.emoji,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  app.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                  ),
                ),
                Text(
                  entry.hasUpdate
                      ? 'Installed v${inst.versionName} • Naya v${app.latestVersion}'
                            '${app.apkSizeBytes > 0 ? ' (${formatBytes(app.apkSizeBytes)})' : ''}'
                      : 'Installed v${inst.versionName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: entry.hasUpdate
                        ? tokens.primary
                        : tokens.textSecondary,
                    fontWeight: entry.hasUpdate
                        ? FontWeight.w700
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (entry.hasUpdate)
            FilledButton.icon(
              onPressed: () {
                ref
                    .read(downloadManagerProvider.notifier)
                    .enqueueAppDownload(app);
                setState(() => _tab = DownloadsTab.installing);
              },
              icon: const Icon(Icons.system_update_alt_rounded, size: 18),
              label: const Text('Update'),
            )
          else
            OutlinedButton.icon(
              onPressed: () =>
                  ref.read(platformServiceProvider).launchApp(inst.packageName),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Open'),
            ),
        ],
      ),
    );
  }

  Widget _vaultSection(BuildContext context, KadakDesignTokens tokens) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          context,
          tokens,
          'APK Rollback Vault',
          _vaultBackups.length,
        ),
        if (_vaultBackups.isEmpty)
          KadakSurface(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  Icons.history_toggle_off_rounded,
                  color: tokens.textSecondary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Vault khaali hai. Jab bhi app install karoge, uska APK yahan archive ho jayega taaki kabhi bhi roll back kar sako.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          for (var i = 0; i < _vaultBackups.length; i++)
            _stagger(i, _vaultCard(context, tokens, _vaultBackups[i])),
      ],
    );
  }

  Widget _vaultCard(
    BuildContext context,
    KadakDesignTokens tokens,
    Map<String, dynamic> item,
  ) {
    final path = item['path'] as String;
    final appId = item['appId'] as String;
    final ver = item['version'] as String;
    final size = (item['sizeBytes'] as int?) ?? 0;
    return KadakSurface(
      key: ValueKey('vault-$path'),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            Icons.inventory_2_outlined,
            color: tokens.textSecondary,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  'Version v$ver • ${formatBytes(size)}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Wi-Fi P2P Beam',
            onPressed: () => showLanShareApkSheet(context, path, appId),
            icon: Icon(
              Icons.wifi_tethering_rounded,
              color: tokens.textSecondary,
            ),
          ),
          IconButton(
            tooltip: 'Backup delete karo',
            onPressed: () async {
              await ref.read(localDbProvider).deleteVaultBackup(path);
              _loadVault();
              _loadStorage();
            },
            icon: Icon(Icons.delete_outline_rounded, color: tokens.danger),
          ),
          FilledButton.tonal(
            onPressed: () => ref
                .read(downloadManagerProvider.notifier)
                .installVaultApk(path),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final KadakDesignTokens tokens;
  final VoidCallback onTap;

  const _TabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: selected ? tokens.primary : tokens.surface,
        border: Border.all(color: selected ? tokens.primary : tokens.border),
        boxShadow: selected && tokens.useGlow
            ? [
                BoxShadow(
                  color: tokens.primary.withValues(alpha: 0.20),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? tokens.bgBottom : tokens.textSecondary,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: selected ? tokens.bgBottom : tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
