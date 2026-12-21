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

class CleanerJunkScreen extends ConsumerStatefulWidget {
  const CleanerJunkScreen({super.key});

  @override
  ConsumerState<CleanerJunkScreen> createState() => _CleanerJunkScreenState();
}

class _CleanerJunkScreenState extends ConsumerState<CleanerJunkScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanerProvider);
    final scan = state.scanResult;
    final items = scan == null
        ? const <CleanerFileItem>[]
        : [...scan.junkItems, ...scan.emptyFolders]
              .fold<Map<String, CleanerFileItem>>({}, (m, e) {
                m[e.id] = e;
                return m;
              })
              .values
              .toList();

    final filtered = items.where((item) {
      switch (_filter) {
        case 'app':
          return item.source == 'app_file';
        case 'empty':
          return item.isFolder;
        case 'residual':
          // User files found in authorised folders (.bak/.old/.log):
          // review-only, never pre-selected. APKs live in APK Finder.
          return !item.isSafeAutoSelectJunk && !item.isFolder;
        default:
          return true;
      }
    }).toList();

    final selectedItems = filtered
        .where((i) => state.selectedIds.contains(i.id))
        .toList();
    final selectedBytes = selectedItems.fold<int>(0, (s, e) => s + e.sizeBytes);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Junk & Residual Cleaner'),
        actions: [
          if (filtered.isNotEmpty)
            TextButton(
              onPressed: () {
                final notifier = ref.read(cleanerProvider.notifier);
                if (selectedItems.length == filtered.length) {
                  notifier.deselectMany(filtered.map((e) => e.id));
                } else {
                  notifier.selectMany(filtered.map((e) => e.id));
                }
              },
              child: Text(
                selectedItems.length == filtered.length
                    ? 'Deselect'
                    : 'Select All',
              ),
            ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                CleanerGlassCard(
                  glowColor: context.cleanerPalette.coral,
                  child: Row(
                    children: [
                      const KadakCleanerMascot(
                        state: MascotState.cleaning,
                        size: 76,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              scan == null
                                  ? 'Scan Needed'
                                  : '${items.length} Junk Items (${scan.safeJunkItems.length} safe)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Sirf KadakStore ka apna temp/cache junk pre-selected hai. .bak/.old jaisi user files aur empty folders khud review karke chunein — APKs APK Finder mein milenge. Dusre apps ke private cache Android surakshit rakhta hai.',
                              style: Theme.of(
                                context,
                              ).textTheme.bodySmall?.copyWith(fontSize: 11.5),
                            ),
                            if (state.permissions.safFolders.isEmpty) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  await ref
                                      .read(cleanerProvider.notifier)
                                      .pickSafFolder();
                                },
                                icon: const Icon(
                                  Icons.create_new_folder_outlined,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Authorize Download/Docs Folder',
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in const [
                        ('all', 'All'),
                        ('app', 'App Staging'),
                        ('residual', 'Review wali files'),
                        ('empty', 'Empty Folders'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(entry.$2),
                            selected: _filter == entry.$1,
                            onSelected: (_) =>
                                setState(() => _filter = entry.$1),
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
                else if (filtered.isEmpty)
                  CleanerGlassCard(
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: context.cleanerPalette.mint,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'No junk files found in this filter! Try authorizing Downloads or Documents folder in Permissions to inspect residual files and empty directories.',
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...filtered.map(
                    (item) => CleanerSelectableFileTile(
                      item: item,
                      selected: state.selectedIds.contains(item.id),
                      onToggle: () => ref
                          .read(cleanerProvider.notifier)
                          .toggleSelection(item.id),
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
                      'Clean ${selectedItems.length} (${formatCleanerBytes(selectedBytes)})',
                  icon: Icons.delete_sweep_rounded,
                  gradient: LinearGradient(
                    colors: [
                      context.cleanerPalette.coral,
                      context.cleanerPalette.indigo,
                    ],
                  ),
                  onPressed: () => runConfirmedCleanup(
                    context,
                    ref,
                    items: selectedItems,
                    actionTitle: 'Junk Cleanup',
                  ),
                ),
              ),
            ),
    );
  }
}

class CleanerToolkitScreen extends ConsumerWidget {
  final CleanerToolkitType toolType;

  const CleanerToolkitScreen({super.key, required this.toolType});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cleanerProvider);
    final scan = state.scanResult;

    final (title, desc, color, items) = switch (toolType) {
      CleanerToolkitType.emptyFolders => (
        'Empty Folder Finder',
        'Real 0-child empty directories discovered inside your SAF-authorized folders.',
        context.cleanerPalette.amber,
        scan?.emptyFolders ?? const <CleanerFileItem>[],
      ),
      CleanerToolkitType.oldDownloads => (
        'Old Downloads Manager',
        'Files inside Downloads untouched for over 30 days.',
        context.cleanerPalette.cyan,
        scan?.oldDownloads ?? const <CleanerFileItem>[],
      ),
      CleanerToolkitType.screenshots => (
        'Screenshots Organizer',
        'Screenshots detected across MediaStore so you can review and prune clutter.',
        context.cleanerPalette.electricBlue,
        scan?.screenshots ?? const <CleanerFileItem>[],
      ),
      CleanerToolkitType.blurryPhotos => (
        'Blurry Photo Suggestions',
        'Photos flagged with low Laplacian focus sharpness — inspect before removing.',
        context.cleanerPalette.coral,
        scan?.blurryPhotos ?? const <CleanerFileItem>[],
      ),
      CleanerToolkitType.unusedMedia => (
        'Purani Media (6+ mahine)',
        '6 mahine se purani badi media — asal mein use hui ya nahi, ye hum nahi jaante; khud review karo.',
        context.cleanerPalette.indigo,
        scan?.unusedMedia ?? const <CleanerFileItem>[],
      ),
      CleanerToolkitType.apkFinder => (
        'APK File Finder',
        'Downloaded .apk / .apks / .xapk installer packages stored on your device.',
        context.cleanerPalette.mint,
        scan?.apkFiles ?? const <CleanerFileItem>[],
      ),
    };

    final selectedItems = items
        .where((i) => state.selectedIds.contains(i.id))
        .toList();
    final selectedBytes = selectedItems.fold<int>(0, (s, e) => s + e.sizeBytes);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () {
                final notifier = ref.read(cleanerProvider.notifier);
                if (selectedItems.length == items.length) {
                  notifier.deselectMany(items.map((e) => e.id));
                } else {
                  notifier.selectMany(items.map((e) => e.id));
                }
              },
              child: Text(
                selectedItems.length == items.length ? 'Clear' : 'Select All',
              ),
            ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                CleanerGlassCard(
                  glowColor: color,
                  child: Row(
                    children: [
                      const KadakCleanerMascot(
                        state: MascotState.searching,
                        size: 72,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$title • ${items.length} items',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              desc,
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
                else if (items.isEmpty)
                  CleanerGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Nothing flagged in this tool right now.',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (toolType == CleanerToolkitType.emptyFolders &&
                            state.permissions.safFolders.isEmpty) ...[
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () =>
                                context.push('/cleaner/permissions'),
                            icon: const Icon(Icons.folder_open_rounded),
                            label: const Text('Grant Folder Access (SAF)'),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  ...items.map(
                    (item) => CleanerSelectableFileTile(
                      item: item,
                      selected: state.selectedIds.contains(item.id),
                      onToggle: () => ref
                          .read(cleanerProvider.notifier)
                          .toggleSelection(item.id),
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
                      'Clean ${selectedItems.length} (${formatCleanerBytes(selectedBytes)})',
                  icon: Icons.delete_sweep_rounded,
                  gradient: LinearGradient(
                    colors: [color, context.cleanerPalette.electricBlue],
                  ),
                  onPressed: () => runConfirmedCleanup(
                    context,
                    ref,
                    items: selectedItems,
                    actionTitle: title,
                  ),
                ),
              ),
            ),
    );
  }
}
