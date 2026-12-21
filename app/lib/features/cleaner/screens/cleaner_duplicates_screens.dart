// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/widgets/kadak_responsive_grid.dart';
import '../models/cleaner_models.dart';
import '../providers/cleaner_provider.dart';
import '../widgets/cleaner_action_helper.dart';
import '../widgets/cleaner_anime_mascot.dart';
import '../widgets/cleaner_file_tile.dart';
import '../widgets/cleaner_theme.dart';

class CleanerDuplicatePhotosScreen extends ConsumerStatefulWidget {
  final String? initialTab;
  const CleanerDuplicatePhotosScreen({super.key, this.initialTab});

  @override
  ConsumerState<CleanerDuplicatePhotosScreen> createState() =>
      _CleanerDuplicatePhotosScreenState();
}

class _CleanerDuplicatePhotosScreenState
    extends ConsumerState<CleanerDuplicatePhotosScreen> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = switch (widget.initialTab) {
      'similar' => 1,
      'blurry' => 2,
      _ => 0,
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanerProvider);
    final scan = state.scanResult;

    final exactGroups = scan?.exactDuplicatePhotoGroups ?? const [];
    final similarGroups = scan?.similarPhotoGroups ?? const [];
    final blurryItems = scan?.blurryPhotos ?? const [];

    final visibleItems = <CleanerFileItem>[];
    if (_tabIndex == 0) {
      for (final g in exactGroups) {
        visibleItems.addAll(g.items);
      }
    } else if (_tabIndex == 1) {
      for (final g in similarGroups) {
        visibleItems.addAll(g.items);
      }
    } else {
      visibleItems.addAll(blurryItems);
    }

    final selectedItems = visibleItems
        .where((i) => state.selectedIds.contains(i.id))
        .toList();
    final selectedBytes = selectedItems.fold<int>(0, (s, e) => s + e.sizeBytes);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Duplicate & Similar Photos'),
        actions: [
          if (_tabIndex < 2 &&
              (_tabIndex == 0 ? exactGroups : similarGroups).isNotEmpty)
            TextButton(
              onPressed: () {
                ref
                    .read(cleanerProvider.notifier)
                    .selectDuplicateCopiesOnly(
                      _tabIndex == 0 ? exactGroups : similarGroups,
                    );
              },
              child: const Text('Keep Best'),
            ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Mascot Banner + Permission hint if needed
                CleanerGlassCard(
                  glowColor: context.cleanerPalette.cyan,
                  child: Row(
                    children: [
                      const KadakCleanerMascot(
                        state: MascotState.searching,
                        size: 70,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tabIndex == 0
                                  ? 'Exact Photo Hashes (${exactGroups.length} groups)'
                                  : (_tabIndex == 1
                                        ? 'Visually Similar (${similarGroups.length} groups)'
                                        : 'Blurry Photo Check (${blurryItems.length} flagged)'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _tabIndex == 0
                                  ? 'Byte-for-byte SHA-256 identical photos detected in MediaStore.'
                                  : (_tabIndex == 1
                                        ? 'Grouped by 64-bit visual perceptual similarity hash (dHash). Tap any photo to inspect full size.'
                                        : 'Detected via Laplacian sharpness variance — always review manually before deletion.'),
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(
                      value: 0,
                      label: Text('Exact (${exactGroups.length})'),
                    ),
                    ButtonSegment(
                      value: 1,
                      label: Text('Similar (${similarGroups.length})'),
                    ),
                    ButtonSegment(
                      value: 2,
                      label: Text('Blurry (${blurryItems.length})'),
                    ),
                  ],
                  selected: {_tabIndex},
                  onSelectionChanged: (s) =>
                      setState(() => _tabIndex = s.first),
                ),
                const SizedBox(height: 14),

                if (scan == null)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: CleanerGradientButton(
                        label: 'Scan Photos Now',
                        icon: Icons.radar_rounded,
                        onPressed: () => context.push('/cleaner/scan'),
                      ),
                    ),
                  )
                else if (_tabIndex == 2) ...[
                  if (blurryItems.isEmpty)
                    const CleanerGlassCard(
                      child: Text(
                        'No overly blurry photos flagged among your recent shots!',
                      ),
                    )
                  else
                    ...blurryItems.map(
                      (item) => CleanerSelectableFileTile(
                        item: item,
                        selected: state.selectedIds.contains(item.id),
                        onToggle: () => ref
                            .read(cleanerProvider.notifier)
                            .toggleSelection(item.id),
                      ),
                    ),
                ] else ...[
                  if ((_tabIndex == 0 ? exactGroups : similarGroups).isEmpty)
                    CleanerGlassCard(
                      child: Text(
                        _tabIndex == 0
                            ? 'Zero exact duplicate photos found on your phone!'
                            : 'No visually similar burst groups found.',
                      ),
                    )
                  else
                    ...(_tabIndex == 0 ? exactGroups : similarGroups).map(
                      (group) => _DuplicatePhotoGroupCard(
                        group: group,
                        selectedIds: state.selectedIds,
                        onToggle: (id) => ref
                            .read(cleanerProvider.notifier)
                            .toggleSelection(id),
                      ),
                    ),
                ],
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
                      'Clean ${selectedItems.length} Photo${selectedItems.length == 1 ? '' : 's'} (${formatCleanerBytes(selectedBytes)})',
                  icon: Icons.delete_sweep_rounded,
                  gradient: LinearGradient(
                    colors: [
                      context.cleanerPalette.cyan,
                      context.cleanerPalette.electricBlue,
                    ],
                  ),
                  onPressed: () => runConfirmedCleanup(
                    context,
                    ref,
                    items: selectedItems,
                    actionTitle: 'Photo Cleanup',
                  ),
                ),
              ),
            ),
    );
  }
}

class _DuplicatePhotoGroupCard extends ConsumerWidget {
  final DuplicateGroup group;
  final Set<String> selectedIds;
  final ValueChanged<String> onToggle;

  const _DuplicatePhotoGroupCard({
    required this.group,
    required this.selectedIds,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: CleanerGlassCard(
        glowColor: group.kind == 'exact'
            ? context.cleanerPalette.cyan
            : context.cleanerPalette.purple,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${group.items.length} ${group.kind == 'exact' ? 'Identical' : 'Similar'} Shots',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  'Save up to ${formatCleanerBytes(group.reclaimableBytes)}',
                  style: TextStyle(
                    color: context.cleanerPalette.cyan,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: group.items.length,
              gridDelegate: kadakResponsiveGridDelegate(
                maxCrossAxisExtent: 200,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.92,
                textScale: MediaQuery.textScalerOf(context).scale(1),
              ),
              itemBuilder: (context, idx) {
                final item = group.items[idx];
                final selected = selectedIds.contains(item.id);
                return GestureDetector(
                  key: ValueKey('dup-${item.id}'),
                  onTap: () => onToggle(item.id),
                  onLongPress: () =>
                      showCleanerFilePreviewSheet(context, ref, item),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected
                            ? context.cleanerPalette.coral
                            : context.cleanerPalette.cyan.withValues(
                                alpha: 0.25,
                              ),
                        width: selected ? 2.2 : 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(4),
                                child: CleanerThumbnailBox(
                                  item: item,
                                  size: 130,
                                  radius: 12,
                                ),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? context.cleanerPalette.coral
                                        : Colors.black.withValues(alpha: 0.55),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white),
                                  ),
                                  child: Icon(
                                    selected
                                        ? Icons.check_rounded
                                        : Icons.circle_outlined,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                ),
                              ),
                              if (idx == 0)
                                Positioned(
                                  left: 8,
                                  bottom: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: context.cleanerPalette.mint,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: const Text(
                                      'KEEP',
                                      style: TextStyle(
                                        color: Colors.black,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${formatCleanerBytes(item.sizeBytes)} • ${formatCleanerDate(item.modifiedMillis)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (item.resolutionLabel.isNotEmpty)
                                Text(
                                  item.resolutionLabel,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(fontSize: 9.5),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class CleanerDuplicateFilesScreen extends ConsumerStatefulWidget {
  const CleanerDuplicateFilesScreen({super.key});

  @override
  ConsumerState<CleanerDuplicateFilesScreen> createState() =>
      _CleanerDuplicateFilesScreenState();
}

class _CleanerDuplicateFilesScreenState
    extends ConsumerState<CleanerDuplicateFilesScreen> {
  String _cat = 'all';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanerProvider);
    final scan = state.scanResult;
    final groups = (scan?.nonPhotoDuplicateFileGroups ?? const []).where((g) {
      if (_cat == 'all') return true;
      return g.category == _cat;
    }).toList();

    final allItems = [for (final g in groups) ...g.items];
    final selectedItems = allItems
        .where((i) => state.selectedIds.contains(i.id))
        .toList();
    final selectedBytes = selectedItems.fold<int>(0, (s, e) => s + e.sizeBytes);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Duplicate Files (SHA-256)'),
        actions: [
          if (groups.isNotEmpty)
            TextButton(
              onPressed: () => ref
                  .read(cleanerProvider.notifier)
                  .selectDuplicateCopiesOnly(groups),
              child: const Text('Select Copies'),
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
                        ('all', 'All Types'),
                        ('video', 'Videos'),
                        ('audio', 'Audio'),
                        ('document', 'Documents'),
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
                        label: 'Run Quick Scan First',
                        icon: Icons.radar_rounded,
                        onPressed: () => context.push('/cleaner/scan'),
                      ),
                    ),
                  )
                else if (groups.isEmpty)
                  const CleanerGlassCard(
                    child: Text(
                      'No byte-identical duplicate files found in this category!',
                    ),
                  )
                else
                  ...groups.map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: CleanerGlassCard(
                        glowColor: context.cleanerPalette.purple,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${g.category.toUpperCase()} • ${g.items.length} copies',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'Hash ${g.hash.substring(0, g.hash.length >= 8 ? 8 : g.hash.length)} • Save ${formatCleanerBytes(g.reclaimableBytes)}',
                                  style: TextStyle(
                                    color: context.cleanerPalette.cyan,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ...g.items.map(
                              (item) => CleanerSelectableFileTile(
                                item: item,
                                selected: state.selectedIds.contains(item.id),
                                onToggle: () => ref
                                    .read(cleanerProvider.notifier)
                                    .toggleSelection(item.id),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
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
                      'Clean ${selectedItems.length} Copies (${formatCleanerBytes(selectedBytes)})',
                  icon: Icons.delete_sweep_rounded,
                  gradient: LinearGradient(
                    colors: [
                      context.cleanerPalette.purple,
                      context.cleanerPalette.electricBlue,
                    ],
                  ),
                  onPressed: () => runConfirmedCleanup(
                    context,
                    ref,
                    items: selectedItems,
                    actionTitle: 'Duplicate Files Cleanup',
                  ),
                ),
              ),
            ),
    );
  }
}
