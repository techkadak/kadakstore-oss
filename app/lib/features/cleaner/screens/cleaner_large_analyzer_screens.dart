// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/cleaner_models.dart';
import '../providers/cleaner_provider.dart';
import '../widgets/cleaner_action_helper.dart';
import '../widgets/cleaner_anime_mascot.dart';
import '../widgets/cleaner_file_tile.dart';
import '../widgets/cleaner_theme.dart';

class CleanerLargeFilesScreen extends ConsumerStatefulWidget {
  const CleanerLargeFilesScreen({super.key});

  @override
  ConsumerState<CleanerLargeFilesScreen> createState() =>
      _CleanerLargeFilesScreenState();
}

class _CleanerLargeFilesScreenState
    extends ConsumerState<CleanerLargeFilesScreen> {
  String _cat = 'all';
  LargeFileSort _sort = LargeFileSort.largestFirst;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanerProvider);
    final scan = state.scanResult;
    final items = scan == null
        ? const <CleanerFileItem>[]
        : sortLargeFilesList(scan.largeFiles, _sort, categoryFilter: _cat);

    final selectedItems = items
        .where((i) => state.selectedIds.contains(i.id))
        .toList();
    final selectedBytes = selectedItems.fold<int>(0, (s, e) => s + e.sizeBytes);
    final usedTotal = state.overview.usedBytes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Large Files Manager'),
        actions: [
          PopupMenuButton<LargeFileSort>(
            initialValue: _sort,
            icon: const Icon(Icons.sort_rounded),
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: LargeFileSort.largestFirst,
                child: Text('Largest First'),
              ),
              PopupMenuItem(
                value: LargeFileSort.smallestFirst,
                child: Text('Smallest First'),
              ),
              PopupMenuItem(
                value: LargeFileSort.newestFirst,
                child: Text('Newest First'),
              ),
              PopupMenuItem(
                value: LargeFileSort.oldestFirst,
                child: Text('Oldest First'),
              ),
            ],
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final c in const [
                        ('all', 'All'),
                        ('videos', 'Videos'),
                        ('images', 'Images'),
                        ('documents', 'Documents'),
                        ('downloads', 'Downloads'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(c.$2),
                            selected: _cat == c.$1,
                            onSelected: (_) => setState(() => _cat = c.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                if (scan == null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: CleanerGradientButton(
                        label: 'Scan Large Files',
                        icon: Icons.radar_rounded,
                        onPressed: () => context.push('/cleaner/scan'),
                      ),
                    ),
                  )
                else if (items.isEmpty)
                  const CleanerGlassCard(
                    child: Text('No large files matched this filter.'),
                  )
                else
                  ...items.map((item) {
                    final sharePct = usedTotal > 0
                        ? ((item.sizeBytes / usedTotal) * 100)
                        : 0.0;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CleanerSelectableFileTile(
                          item: item,
                          selected: state.selectedIds.contains(item.id),
                          onToggle: () => ref
                              .read(cleanerProvider.notifier)
                              .toggleSelection(item.id),
                        ),
                        if (sharePct >= 0.05)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                minHeight: 3,
                                value: (sharePct / 10.0).clamp(0.03, 1.0),
                                color: context.cleanerPalette.electricBlue,
                                backgroundColor: Colors.grey.withValues(
                                  alpha: 0.16,
                                ),
                              ),
                            ),
                          ),
                      ],
                    );
                  }),
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: selectedItems.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: CleanerGradientButton(
                  label:
                      'Clean ${selectedItems.length} (${formatCleanerBytes(selectedBytes)})',
                  icon: Icons.delete_sweep_rounded,
                  onPressed: () => runConfirmedCleanup(
                    context,
                    ref,
                    items: selectedItems,
                    actionTitle: 'Large Files Cleanup',
                  ),
                ),
              ),
            ),
    );
  }
}

class CleanerAnalyzerScreen extends ConsumerWidget {
  const CleanerAnalyzerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cleanerProvider);
    final ov = state.overview;
    final scan = state.scanResult;

    final slices = [
      StorageSegmentSlice(
        label: 'Images (${ov.imagesCount})',
        bytes: ov.imagesBytes,
        color: context.cleanerPalette.cyan,
      ),
      StorageSegmentSlice(
        label: 'Videos (${ov.videosCount})',
        bytes: ov.videosBytes,
        color: context.cleanerPalette.purple,
      ),
      StorageSegmentSlice(
        label: 'Audio (${ov.audioCount})',
        bytes: ov.audioBytes,
        color: context.cleanerPalette.indigo,
      ),
      StorageSegmentSlice(
        label: 'Downloads (${ov.downloadsCount})',
        bytes: ov.downloadsBytes,
        color: context.cleanerPalette.mint,
      ),
      StorageSegmentSlice(
        label: 'Apps & System',
        bytes: ov.systemAndOtherBytes,
        color: context.cleanerPalette.electricBlue,
      ),
    ];

    final topFolders = scan?.topFolders ?? const <FolderUsageItem>[];
    final maxFolderBytes = topFolders.isNotEmpty
        ? topFolders.first.sizeBytes.clamp(1, 1 << 60)
        : 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Storage Analyzer'),
        actions: [
          IconButton(
            tooltip: 'Refresh Storage Stats',
            onPressed: () => ref
                .read(cleanerProvider.notifier)
                .refreshOverviewAndPermissions(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                CleanerGlassCard(
                  glowColor: context.cleanerPalette.cyan,
                  child: Row(
                    children: [
                      CleanerCategoryDonut(
                        slices: slices,
                        totalBytes: ov.totalBytes > 0 ? ov.totalBytes : 1,
                        size: 146,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${formatCleanerBytes(ov.freeBytes)} Available',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              'Total: ${formatCleanerBytes(ov.totalBytes)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            ...slices.map(
                              (s) => Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: BoxDecoration(
                                        color: s.color,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Expanded(
                                      child: Text(
                                        s.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                    ),
                                    Text(
                                      formatCleanerBytes(s.bytes),
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                CleanerGlassCard(
                  glowColor: context.cleanerPalette.purple,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          KadakCleanerMascot(
                            state: MascotState.thinking,
                            size: 56,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Storage Usage History',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                  ),
                                ),
                                Text(
                                  'Tracks live snapshots across scans and cleanups.',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      CleanerStorageWaveChart(
                        points: state.storageHistory,
                        fallbackOverview: ov,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                Text(
                  'Largest Accessible Folders',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),

                if (topFolders.isEmpty)
                  CleanerGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Run a Quick Scan or authorize SAF folders to rank your heaviest accessible folders.',
                        ),
                        const SizedBox(height: 10),
                        CleanerGradientButton(
                          label: 'Run Quick Scan',
                          icon: Icons.radar_rounded,
                          compact: true,
                          onPressed: () => context.push('/cleaner/scan'),
                        ),
                      ],
                    ),
                  )
                else
                  CleanerGlassCard(
                    child: Column(
                      children: topFolders.map((folder) {
                        final ratio = (folder.sizeBytes / maxFolderBytes).clamp(
                          0.04,
                          1.0,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      folder.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    formatCleanerBytes(folder.sizeBytes),
                                    style: TextStyle(
                                      color: context.cleanerPalette.cyan,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 7,
                                  color: context.cleanerPalette.cyan,
                                  backgroundColor: context
                                      .cleanerPalette
                                      .electricBlue
                                      .withValues(alpha: 0.14),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                if (scan != null && scan.largeFiles.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Top Heavy Files',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      TextButton(
                        onPressed: () => context.push('/cleaner/large-files'),
                        child: const Text('Manage All'),
                      ),
                    ],
                  ),
                  ...scan.largeFiles
                      .take(5)
                      .map(
                        (f) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: CleanerGlassCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            borderRadius: 16,
                            onTap: () =>
                                showCleanerFilePreviewSheet(context, ref, f),
                            child: Row(
                              children: [
                                CleanerThumbnailBox(
                                  item: f,
                                  size: 44,
                                  radius: 11,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    f.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Text(
                                  formatCleanerBytes(f.sizeBytes),
                                  style: TextStyle(
                                    color: context.cleanerPalette.purple,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
