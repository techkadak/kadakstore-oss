// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/kadak_power_features.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/download_animations.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/kadak_motion.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../../core/widgets/lan_share_sheet.dart';

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  List<Map<String, dynamic>> _vaultBackups = [];

  /// Multi-select state for the Updates tab (app ids ticked for
  /// "Install Selected"). Pruned against live updates on every build.
  final Set<String> _selectedUpdateIds = {};

  /// History cards swiped away; hidden immediately while the
  /// async removeTask() finishes deleting the APK / DB row.
  final Set<String> _dismissedHistoryIds = {};

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _loadVault();
  }

  Future<void> _loadVault() async {
    final list = await ref.read(localDbProvider).listVaultBackups();
    if (mounted) setState(() => _vaultBackups = list);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  String _formatEta(DownloadTaskItem t) {
    if (t.speedBytesPerSec <= 0 || t.totalBytes <= t.downloadedBytes) return '';
    final sec = ((t.totalBytes - t.downloadedBytes) / t.speedBytesPerSec)
        .round();
    if (sec < 60) return '${sec}s left';
    return '${(sec / 60).floor()}m ${sec % 60}s left';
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
            'Please allow "Install unknown apps" permission, then tap Install again.',
          ),
        ),
      );
    } else if (res['started'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Installer status: ${res['reason']}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Progress ticks only rebuild the Queue tab (Consumer below);
    // header counts and catalog slices are granular selects.
    final taskCount = ref.watch(
      downloadManagerProvider.select((t) => t.length),
    );
    final allKnownApps = ref.watch(
      catalogProvider.select((c) => c.allKnownApps),
    );
    final installedPackages = ref.watch(
      catalogProvider.select((c) => c.installedPackages),
    );
    final appsWithUpdates = ref.watch(
      catalogProvider.select((c) => c.appsWithUpdates),
    );
    final tokens = context.tokens;
    final textScaler = MediaQuery.textScalerOf(context);

    final installedUpdates = allKnownApps.where((app) {
      if (app.packageName == null) return false;
      return installedPackages.containsKey(app.packageName);
    }).toList();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Download Manager',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: '12 Download Animations',
                      onPressed: () {
                        final styles = DownloadAnimStyle.values;
                        final prefs = ref.read(settingsProvider);
                        final next =
                            styles[(prefs.theme.downloadAnimStyle.index + 1) %
                                styles.length];
                        ref
                            .read(settingsProvider.notifier)
                            .updateTheme(
                              prefs.theme.copyWith(downloadAnimStyle: next),
                            );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Download Animation: ${next.label}'),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.animation_rounded,
                        color: tokens.primary,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh installed & vault',
                      onPressed: () {
                        ref
                            .read(catalogProvider.notifier)
                            .refreshInstalledPackages();
                        _loadVault();
                      },
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TabBar(
            controller: _tabCtrl,
            tabs: [
              Tab(text: 'Queue ($taskCount)'),
              Tab(text: 'Installed (${installedUpdates.length})'),
              Tab(text: 'Vault (${_vaultBackups.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // Queue & History — isolated Consumer so per-tick
                // download progress never rebuilds header/other tabs.
                Consumer(
                  builder: (context, ref, _) {
                    final tasks = ref.watch(downloadManagerProvider);
                    return tasks.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: KadakSurface(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.downloading_rounded,
                                      size: 48,
                                      color: tokens.primary,
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      'No active or past APK downloads yet.',
                                    ),
                                    const SizedBox(height: 8),
                                    FilledButton.tonal(
                                      onPressed: () => context.go('/discover'),
                                      child: const Text(
                                        'Discover Open-Source Apps',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : Builder(
                            builder: (context) {
                              // One card builder shared by active list and the
                              // stacked completed/failed history group.
                              Widget cardFor(DownloadTaskItem t) {
                                final pct = (t.progress * 100).toStringAsFixed(
                                  0,
                                );
                                return KadakSurface(
                                  key: ValueKey('download-${t.id}'),
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          AppIconAvatar(
                                            imageUrl: t.iconUrl,
                                            name: t.appName,
                                            size: 46,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  t.appName,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                Text(
                                                  '${t.fileName} • v${t.version}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: Theme.of(
                                                    context,
                                                  ).textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          _StatusChip(status: t.status),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      if (t.status ==
                                              DownloadStatus.downloading ||
                                          t.status == DownloadStatus.paused ||
                                          t.status ==
                                              DownloadStatus.verifying) ...[
                                        KadakDownloadVisualizer(
                                          progress: t.progress,
                                          style: tokens.downloadAnimStyle,
                                          active:
                                              t.status ==
                                              DownloadStatus.downloading,
                                          verifying:
                                              t.status ==
                                              DownloadStatus.verifying,
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '$pct% • ${formatBytes(t.downloadedBytes)} / ${formatBytes(t.totalBytes)}',
                                              style: Theme.of(
                                                context,
                                              ).textTheme.labelSmall,
                                            ),
                                            Text(
                                              t.status ==
                                                      DownloadStatus.downloading
                                                  ? '${formatBytes(t.speedBytesPerSec.round())}/s ${_formatEta(t)}'
                                                  : (t.supportsRange
                                                        ? 'Resumable (Range)'
                                                        : 'Paused'),
                                              style: Theme.of(
                                                context,
                                              ).textTheme.labelSmall,
                                            ),
                                          ],
                                        ),
                                      ],
                                      if (t.status ==
                                          DownloadStatus.completed) ...[
                                        Row(
                                          children: [
                                            Icon(
                                              t.checksumStatus == 'verified'
                                                  ? Icons.verified_user_rounded
                                                  : Icons.info_outline_rounded,
                                              size: 16,
                                              color:
                                                  t.checksumStatus == 'verified'
                                                  ? tokens.success
                                                  : tokens.warning,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                t.checksumStatus == 'verified'
                                                    ? 'SHA-256 Verified (${t.actualSha256?.substring(0, 12)}...)'
                                                    : 'Downloaded • No upstream SHA-256 published',
                                                style: Theme.of(
                                                  context,
                                                ).textTheme.bodySmall,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (t.signatureConflict)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 6,
                                            ),
                                            child: Text(
                                              'Warning: Signing key differs from currently installed package.',
                                              style: TextStyle(
                                                color: tokens.danger,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        const SizedBox(height: 6),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            Chip(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              avatar: Icon(
                                                t.detectedTrackers.isEmpty
                                                    ? Icons.verified_rounded
                                                    : Icons.analytics_outlined,
                                                size: 14,
                                                color:
                                                    t.detectedTrackers.isEmpty
                                                    ? tokens.success
                                                    : tokens.warning,
                                              ),
                                              label: Text(
                                                t.detectedTrackers.isEmpty
                                                    ? 'Zero Trackers Found'
                                                    : '${t.detectedTrackers.length} SDK(s): ${t.detectedTrackers.join(', ')}',
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                ),
                                              ),
                                            ),
                                            if (t.bundledAbis.isNotEmpty)
                                              Chip(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                label: Text(
                                                  'ABIs: ${t.bundledAbis.join(', ')}',
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                  ),
                                                ),
                                              ),
                                            if (extractSensitivePermissions(
                                              t.detectedPermissions,
                                            ).isNotEmpty)
                                              Chip(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                label: Text(
                                                  'Sensitive: ${extractSensitivePermissions(t.detectedPermissions).take(3).join(', ')}',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    color: tokens.warning,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                      if (t.errorMessage != null)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 6,
                                          ),
                                          child: Text(
                                            t.errorMessage!,
                                            style: TextStyle(
                                              color: tokens.danger,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          if (t.status ==
                                              DownloadStatus.downloading) ...[
                                            TextButton.icon(
                                              onPressed: () => ref
                                                  .read(
                                                    downloadManagerProvider
                                                        .notifier,
                                                  )
                                                  .pauseDownload(t.id),
                                              icon: const Icon(
                                                Icons.pause_rounded,
                                                size: 18,
                                              ),
                                              label: const Text('Pause'),
                                            ),
                                            TextButton(
                                              onPressed: () => ref
                                                  .read(
                                                    downloadManagerProvider
                                                        .notifier,
                                                  )
                                                  .cancelDownload(t.id),
                                              child: const Text('Cancel'),
                                            ),
                                          ] else if (t.status ==
                                                  DownloadStatus.paused ||
                                              t.status ==
                                                  DownloadStatus.failed) ...[
                                            TextButton.icon(
                                              onPressed: () => ref
                                                  .read(
                                                    downloadManagerProvider
                                                        .notifier,
                                                  )
                                                  .resumeDownload(t.id),
                                              icon: const Icon(
                                                Icons.refresh_rounded,
                                                size: 18,
                                              ),
                                              label: Text(
                                                t.status ==
                                                        DownloadStatus.failed
                                                    ? 'Retry'
                                                    : 'Resume',
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: () => ref
                                                  .read(
                                                    downloadManagerProvider
                                                        .notifier,
                                                  )
                                                  .removeTask(t.id),
                                              child: const Text('Remove'),
                                            ),
                                          ] else if (t.status ==
                                              DownloadStatus.completed) ...[
                                            if (t.localPath != null)
                                              IconButton(
                                                tooltip: 'Wi-Fi P2P APK Beam',
                                                onPressed: () =>
                                                    showLanShareApkSheet(
                                                      context,
                                                      t.localPath!,
                                                      t.appName,
                                                    ),
                                                icon: Icon(
                                                  Icons.wifi_tethering_rounded,
                                                  color: tokens.primary,
                                                ),
                                              ),
                                            TextButton(
                                              onPressed: () => ref
                                                  .read(
                                                    downloadManagerProvider
                                                        .notifier,
                                                  )
                                                  .removeTask(t.id),
                                              child: const Text('Delete APK'),
                                            ),
                                            const SizedBox(width: 8),
                                            FilledButton.icon(
                                              onPressed: () => _installTask(t),
                                              icon: const Icon(
                                                Icons.install_mobile_rounded,
                                                size: 18,
                                              ),
                                              label: const Text('Install'),
                                            ),
                                          ] else ...[
                                            TextButton(
                                              onPressed: () => ref
                                                  .read(
                                                    downloadManagerProvider
                                                        .notifier,
                                                  )
                                                  .removeTask(t.id),
                                              child: const Text('Clear'),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }

                              bool isHistory(DownloadTaskItem t) =>
                                  t.status == DownloadStatus.completed ||
                                  t.status == DownloadStatus.failed;
                              // Active/queued/paused/verifying/cancelled stay
                              // plain (never swipe-dismissed); completed/failed
                              // group into a tap-to-expand stack.
                              final active = tasks
                                  .where((t) => !isHistory(t))
                                  .toList();
                              final history = tasks
                                  .where(
                                    (t) =>
                                        isHistory(t) &&
                                        !_dismissedHistoryIds.contains(t.id),
                                  )
                                  .toList();
                              return ListView(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  110,
                                ),
                                children: [
                                  for (final t in active) ...[
                                    cardFor(t),
                                    const SizedBox(height: 10),
                                  ],
                                  if (history.isNotEmpty) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: 4,
                                        bottom: 8,
                                      ),
                                      child: Text(
                                        'Completed / Failed (${history.length}) — tap karke expand karo, swipe karke hatao',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    KadakStackedCards(
                                      children: [
                                        for (final t in history)
                                          KadakSwipeDismiss(
                                            dismissKey: ValueKey(
                                              'dismiss-download-${t.id}',
                                            ),
                                            label: 'Hataya gaya',
                                            onDismissed: () {
                                              setState(
                                                () => _dismissedHistoryIds.add(
                                                  t.id,
                                                ),
                                              );
                                              ref
                                                  .read(
                                                    downloadManagerProvider
                                                        .notifier,
                                                  )
                                                  .removeTask(t.id);
                                            },
                                            child: cardFor(t),
                                          ),
                                      ],
                                    ),
                                  ],
                                ],
                              );
                            },
                          );
                  },
                ),

                // Installed Apps & Updates
                installedUpdates.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No catalog apps detected installed on this device yet.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: tokens.textSecondary),
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          if (appsWithUpdates.isNotEmpty)
                            Builder(
                              builder: (context) {
                                // Drop selections whose update vanished
                                // (installed meanwhile / catalog changed).
                                final liveIds = appsWithUpdates
                                    .map((a) => a.id)
                                    .toSet();
                                final selected = appsWithUpdates
                                    .where(
                                      (a) => _selectedUpdateIds.contains(a.id),
                                    )
                                    .toList();
                                final allSelected =
                                    selected.length == appsWithUpdates.length;
                                return Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    16,
                                    4,
                                  ),
                                  child: KadakSurface(
                                    padding: const EdgeInsets.all(12),
                                    borderColor: tokens.primary,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.auto_awesome_rounded,
                                              color: tokens.primary,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                '${appsWithUpdates.length} update(s) ready from GitHub',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                            FilledButton(
                                              onPressed: () {
                                                ref
                                                    .read(
                                                      downloadManagerProvider
                                                          .notifier,
                                                    )
                                                    .enqueueManyApps(
                                                      appsWithUpdates,
                                                    );
                                                _tabCtrl.animateTo(0);
                                              },
                                              child: const Text('Update All'),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Checkbox(
                                              value: allSelected
                                                  ? true
                                                  : (selected.isEmpty
                                                        ? false
                                                        : null),
                                              tristate: true,
                                              onChanged: (_) => setState(() {
                                                _selectedUpdateIds
                                                  ..removeWhere(
                                                    (id) =>
                                                        !liveIds.contains(id),
                                                  )
                                                  ..clear();
                                                if (!allSelected) {
                                                  _selectedUpdateIds.addAll(
                                                    liveIds,
                                                  );
                                                }
                                              }),
                                            ),
                                            const Text('Select All'),
                                            const Spacer(),
                                            FilledButton.tonalIcon(
                                              onPressed: selected.isEmpty
                                                  ? null
                                                  : () {
                                                      ref
                                                          .read(
                                                            downloadManagerProvider
                                                                .notifier,
                                                          )
                                                          .enqueueManyApps(
                                                            selected,
                                                          );
                                                      setState(
                                                        _selectedUpdateIds
                                                            .clear,
                                                      );
                                                      _tabCtrl.animateTo(0);
                                                    },
                                              icon: const Icon(
                                                Icons
                                                    .download_for_offline_rounded,
                                                size: 18,
                                              ),
                                              label: Text(
                                                'Install Selected (${selected.length})',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          Expanded(
                            child: GridView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                16,
                                110,
                              ),
                              itemCount: installedUpdates.length,
                              gridDelegate:
                                  SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: 440,
                                    mainAxisSpacing: 10,
                                    crossAxisSpacing: 10,
                                    mainAxisExtent: kadakScaledRailHeight(
                                      88,
                                      textScaler,
                                    ),
                                  ),
                              itemBuilder: (context, idx) {
                                final app = installedUpdates[idx];
                                final inst =
                                    installedPackages[app.packageName!]!;
                                final hasUpdate =
                                    app.latestVersion != null &&
                                    compareSemVer(
                                          app.latestVersion!,
                                          inst.versionName,
                                        ) >
                                        0;
                                return KadakSurface(
                                  key: ValueKey('installed-${app.id}'),
                                  padding: const EdgeInsets.all(14),
                                  onTap: () => context.push(
                                    '/app/${app.id}',
                                    extra: app,
                                  ),
                                  child: Row(
                                    children: [
                                      if (hasUpdate && app.downloadAvailable)
                                        Checkbox(
                                          value: _selectedUpdateIds.contains(
                                            app.id,
                                          ),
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
                                        name: app.name,
                                        size: 48,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              app.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              'Installed: v${inst.versionName} • Latest: v${app.latestVersion ?? inst.versionName}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(
                                                context,
                                              ).textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (hasUpdate && app.downloadAvailable)
                                        FilledButton(
                                          onPressed: () {
                                            ref
                                                .read(
                                                  downloadManagerProvider
                                                      .notifier,
                                                )
                                                .enqueueAppDownload(app);
                                            _tabCtrl.animateTo(0);
                                          },
                                          child: const Text('Update'),
                                        )
                                      else
                                        OutlinedButton(
                                          onPressed: () => ref
                                              .read(platformServiceProvider)
                                              .launchApp(inst.packageName),
                                          child: const Text('Open'),
                                        ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),

                // #1: APK Rollback Vault
                _vaultBackups.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: KadakSurface(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.history_toggle_off_rounded,
                                  size: 46,
                                  color: tokens.primary,
                                ),
                                const SizedBox(height: 12),
                                const Text('APK Rollback Vault is empty.'),
                                const SizedBox(height: 6),
                                Text(
                                  'Whenever you install an app, its APK is archived here so you can roll back anytime.',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
                        itemCount: _vaultBackups.length,
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 440,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: kadakScaledRailHeight(88, textScaler),
                        ),
                        itemBuilder: (context, idx) {
                          final item = _vaultBackups[idx];
                          final path = item['path'] as String;
                          final appId = item['appId'] as String;
                          final ver = item['version'] as String;
                          final size = (item['sizeBytes'] as int?) ?? 0;
                          return KadakSurface(
                            key: ValueKey('vault-$path'),
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  color: tokens.primary,
                                  size: 30,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        appId,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'Version v$ver • ${formatBytes(size)}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Wi-Fi P2P Beam',
                                  onPressed: () => showLanShareApkSheet(
                                    context,
                                    path,
                                    appId,
                                  ),
                                  icon: Icon(
                                    Icons.wifi_tethering_rounded,
                                    color: tokens.primary,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Delete backup',
                                  onPressed: () async {
                                    await ref
                                        .read(localDbProvider)
                                        .deleteVaultBackup(path);
                                    _loadVault();
                                  },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color: tokens.danger,
                                  ),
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
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final DownloadStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (label, color) = switch (status) {
      DownloadStatus.queued => ('QUEUED', tokens.textSecondary),
      DownloadStatus.downloading => ('ACTIVE', tokens.primary),
      DownloadStatus.paused => ('PAUSED', tokens.warning),
      DownloadStatus.verifying => ('VERIFYING', tokens.accent),
      DownloadStatus.completed => ('READY', tokens.success),
      DownloadStatus.failed => ('FAILED', tokens.danger),
      DownloadStatus.cancelled => ('CANCELLED', tokens.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
