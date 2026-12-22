import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/animations/kadak_motion_tokens.dart';
import '../models/cleaner_models.dart';
import '../providers/cleaner_provider.dart';
import '../widgets/cleaner_action_helper.dart';
import '../widgets/cleaner_anime_mascot.dart';
import '../widgets/cleaner_file_tile.dart';
import '../widgets/cleaner_theme.dart';

class CleanerScanScreen extends ConsumerStatefulWidget {
  const CleanerScanScreen({super.key});

  @override
  ConsumerState<CleanerScanScreen> createState() => _CleanerScanScreenState();
}

class _CleanerScanScreenState extends ConsumerState<CleanerScanScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;
  bool _completedOnce = false;

  static const _steps = [
    ('junk', 'Junk Files', Icons.auto_delete_rounded),
    ('duplicate_photos', 'Duplicate Photos', Icons.collections_rounded),
    ('similar_photos', 'Similar Photos', Icons.burst_mode_rounded),
    ('videos', 'Videos', Icons.movie_rounded),
    ('old_downloads', 'Old Downloads', Icons.history_rounded),
    ('large_files', 'Large Files', Icons.sd_storage_rounded),
    ('documents', 'Documents', Icons.description_rounded),
    ('apk_files', 'APK Files', Icons.android_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _kickOffScan();
    });
  }

  Future<void> _kickOffScan() async {
    final notifier = ref.read(cleanerProvider.notifier);
    final perms = ref.read(cleanerProvider).permissions;
    if (!perms.anyMediaGranted && perms.safFolders.isEmpty) {
      await notifier.requestMediaPermissions(['images', 'videos', 'audio']);
    }
    if (!mounted) return;
    final res = await notifier.startQuickScan();
    if (!mounted) return;
    if (res != null) {
      setState(() => _completedOnce = true);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (mounted) {
        context.pushReplacement('/cleaner/results');
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_waveCtrl, context);
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanerProvider);
    final prog = state.scanProgress;
    final pct = _completedOnce ? 100 : (prog.progress * 100).round();

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && state.scanning) {
          ref.read(cleanerProvider.notifier).cancelScan();
        }
      },
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                context.tokens.bgTop,
                context.tokens.surface,
                context.tokens.bgBottom,
              ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Moving Glowing Scanning Wave across the screen
              if (state.scanning)
                IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _waveCtrl,
                    builder: (_, _) => CustomPaint(
                      painter: _ScanLaserWavePainter(
                        progress: _waveCtrl.value,
                        colorA: context.cleanerPalette.cyan,
                        colorB: context.cleanerPalette.mint,
                      ),
                    ),
                  ),
                ),

              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              if (state.scanning) {
                                ref.read(cleanerProvider.notifier).cancelScan();
                              }
                              context.pop();
                            },
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              color: context.tokens.textPrimary,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Deep Storage Scan',
                              style: TextStyle(
                                color: context.tokens.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                context.push('/cleaner/permissions'),
                            icon: Icon(
                              Icons.shield_outlined,
                              color: context.cleanerPalette.cyan,
                              size: 18,
                            ),
                            label: Text(
                              'Access',
                              style: TextStyle(
                                color: context.cleanerPalette.cyan,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Center 3D Ring + Scanning Mascot (Inspired by Ref Image 3)
                    CleanerProgressRing(
                      progress: _completedOnce ? 1.0 : prog.progress,
                      size: 190,
                      strokeWidth: 14,
                      centerChild: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          KadakCleanerMascot(
                            state: _completedOnce
                                ? MascotState.success
                                : state.mascotState,
                            size: 112,
                          ),
                          Text(
                            '$pct%',
                            style: TextStyle(
                              color: context.tokens.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text(
                      _completedOnce ? 'Scan Complete!' : prog.label,
                      style: TextStyle(
                        color: context.tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        '${prog.scannedCount} files inspected • ${prog.currentPath}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.tokens.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 8 Live Category Checkpoints
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        itemCount: _steps.length,
                        itemBuilder: (context, idx) {
                          final (_, label, icon) = _steps[idx];
                          final done = _completedOnce || idx < prog.stepIndex;
                          final active =
                              !_completedOnce && idx == prog.stepIndex;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? context.cleanerPalette.cyan.withValues(
                                      alpha: 0.14,
                                    )
                                  : context.tokens.surface.withValues(alpha: 0.65),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: active
                                    ? context.cleanerPalette.cyan.withValues(alpha: 0.55)
                                    : context.tokens.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  icon,
                                  size: 19,
                                  color: done
                                      ? context.cleanerPalette.mint
                                      : (active
                                            ? context.cleanerPalette.cyan
                                            : context.tokens.textSecondary),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    label,
                                    style: TextStyle(
                                      color: done || active
                                          ? context.tokens.textPrimary
                                          : context.tokens.textSecondary,
                                      fontWeight: active
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                if (done)
                                  Icon(
                                    Icons.check_circle_rounded,
                                    color: context.cleanerPalette.mint,
                                    size: 18,
                                  )
                                else if (active)
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: context.cleanerPalette.cyan,
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.circle_outlined,
                                    color: context.tokens.border,
                                    size: 16,
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: state.scanning
                            ? OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: context.tokens.textPrimary,
                                  side: BorderSide(color: context.tokens.border),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                ),
                                onPressed: () async {
                                  await ref
                                      .read(cleanerProvider.notifier)
                                      .cancelScan();
                                  if (context.mounted) context.pop();
                                },
                                icon: const Icon(Icons.stop_circle_outlined),
                                label: const Text('Cancel Scan'),
                              )
                            : CleanerGradientButton(
                                label: _completedOnce
                                    ? 'View Scan Results'
                                    : 'Retry Scan',
                                icon: Icons.analytics_rounded,
                                onPressed: _completedOnce
                                    ? () => context.pushReplacement(
                                        '/cleaner/results',
                                      )
                                    : _kickOffScan,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanLaserWavePainter extends CustomPainter {
  final double progress;
  final Color colorA;
  final Color colorB;
  const _ScanLaserWavePainter({
    required this.progress,
    required this.colorA,
    required this.colorB,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * progress;
    final band = Rect.fromLTWH(0, y - 48, size.width, 96);
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            colorA.withValues(alpha: 0.10),
            colorB.withValues(alpha: 0.18),
            colorA.withValues(alpha: 0.10),
            Colors.transparent,
          ],
          stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
        ).createShader(band),
    );
  }

  @override
  bool shouldRepaint(covariant _ScanLaserWavePainter old) =>
      old.progress != progress || old.colorA != colorA || old.colorB != colorB;
}

class CleanerResultsScreen extends ConsumerWidget {
  const CleanerResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cleanerProvider);
    final scan = state.scanResult;

    if (scan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Scan Results')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KadakCleanerMascot(state: MascotState.thinking, size: 140),
              const SizedBox(height: 12),
              const Text('No recent scan data yet.'),
              const SizedBox(height: 14),
              CleanerGradientButton(
                label: 'Run Quick Scan',
                icon: Icons.radar_rounded,
                onPressed: () => context.pushReplacement('/cleaner/scan'),
              ),
            ],
          ),
        ),
      );
    }

    // Recommended = sirf KadakStore ka apna safe temp/cache junk.
    // Duplicate copies aur baaki user files khud review karke chunein;
    // woh yahan auto-shamil nahi hote (aur do baar ginne bhi nahi).
    final recommendedItems = scan.safeJunkItems;
    final previewVideosAndShots =
        (scan.largeFiles.where((f) => f.isVisualMedia).toList() +
                scan.screenshots)
            .take(8)
            .toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Top Mint-Cyan Curved Summary Hero (Inspired by Ref Image 3 Right Screen)
          SliverToBoxAdapter(
            child: Container(
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 8,
                16,
                22,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [context.tokens.surfaceAlt, context.tokens.surface],
                ),
                border: Border(
                  bottom: BorderSide(color: context.tokens.border),
                ),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: context.tokens.textPrimary,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Scan Results',
                          style: TextStyle(
                            color: context.tokens.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Rescan',
                        onPressed: () =>
                            context.pushReplacement('/cleaner/scan'),
                        icon: Icon(
                          Icons.refresh_rounded,
                          color: context.tokens.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatCleanerBytes(scan.totalReclaimableBytes),
                              style: TextStyle(
                                color: context.tokens.textPrimary,
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'Reclaimable • ${scan.scannedTotalFiles} files scanned',
                              style: TextStyle(
                                color: context.tokens.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const KadakCleanerMascot(
                        state: MascotState.thinking,
                        size: 92,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _ResultModuleRow(
                  icon: Icons.auto_delete_rounded,
                  color: context.cleanerPalette.coral,
                  title: 'Junk & Residual Files',
                  subtitle:
                      '${scan.uniqueJunkItems.length} items • safe junk ${formatCleanerBytes(scan.safeJunkBytes)} pre-selected, baaki review',
                  sizeLabel: formatCleanerBytes(scan.junkTotalBytes),
                  buttonLabel: 'Review',
                  onTap: () => context.push('/cleaner/junk'),
                ),
                _ResultModuleRow(
                  icon: Icons.collections_rounded,
                  color: context.cleanerPalette.cyan,
                  title: 'Duplicate & Similar Photos',
                  subtitle:
                      '${scan.exactDuplicatePhotoGroups.length} exact • ${scan.similarPhotoGroups.length} similar • ${scan.blurryPhotos.length} blurry',
                  sizeLabel: formatCleanerBytes(
                    scan.photoDuplicateReclaimBytes,
                  ),
                  buttonLabel: 'Inspect',
                  onTap: () => context.push('/cleaner/duplicate-photos'),
                ),
                _ResultModuleRow(
                  icon: Icons.file_copy_rounded,
                  color: context.cleanerPalette.purple,
                  title: 'Duplicate Files (Hash Verified)',
                  subtitle:
                      '${scan.nonPhotoDuplicateFileGroups.length} groups • video, audio & docs (photos alag module mein)',
                  sizeLabel: formatCleanerBytes(
                    scan.duplicateFilesReclaimBytes,
                  ),
                  buttonLabel: 'Inspect',
                  onTap: () => context.push('/cleaner/duplicate-files'),
                ),
                _ResultModuleRow(
                  icon: Icons.sd_storage_rounded,
                  color: context.cleanerPalette.electricBlue,
                  title: 'Large Files Manager',
                  subtitle:
                      '${scan.largeFiles.length} heavy videos, images & documents',
                  sizeLabel: formatCleanerBytes(scan.largeFilesTotalBytes),
                  buttonLabel: 'Manage',
                  onTap: () => context.push('/cleaner/large-files'),
                ),
                _ResultModuleRow(
                  icon: Icons.pie_chart_rounded,
                  color: context.cleanerPalette.mint,
                  title: 'Storage Analyzer & Top Folders',
                  subtitle:
                      '${scan.topFolders.length} accessible folders mapped',
                  sizeLabel: formatCleanerBytes(scan.storageOverview.usedBytes),
                  buttonLabel: 'Analyze',
                  onTap: () => context.push('/cleaner/analyzer'),
                ),

                if (previewVideosAndShots.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Selective Media Preview',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/cleaner/large-files'),
                        child: const Text('See all'),
                      ),
                    ],
                  ),
                  SizedBox(
                    height: 108,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: previewVideosAndShots.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, idx) {
                        final item = previewVideosAndShots[idx];
                        return GestureDetector(
                          onTap: () =>
                              showCleanerFilePreviewSheet(context, ref, item),
                          child: SizedBox(
                            width: 78,
                            child: Column(
                              children: [
                                CleanerThumbnailBox(
                                  item: item,
                                  size: 72,
                                  radius: 16,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatCleanerBytes(item.sizeBytes),
                                  maxLines: 1,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
          child: CleanerGradientButton(
            label: recommendedItems.isEmpty
                ? 'Safe junk nahi mila — duplicates review karo'
                : 'Safe Junk Clean karo (${formatCleanerBytes(scan.safeJunkBytes)})',
            icon: Icons.cleaning_services_rounded,
            onPressed: recommendedItems.isEmpty
                ? () => context.push('/cleaner/duplicate-photos')
                : () => runConfirmedCleanup(
                    context,
                    ref,
                    items: recommendedItems,
                    actionTitle: 'Safe Junk Cleanup',
                  ),
          ),
        ),
      ),
    );
  }
}

class _ResultModuleRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String sizeLabel;
  final String buttonLabel;
  final VoidCallback onTap;

  const _ResultModuleRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.sizeLabel,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CleanerGlassCard(
        onTap: onTap,
        glowColor: color,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(fontSize: 11.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  sizeLabel,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                CleanerGradientButton(
                  label: buttonLabel,
                  icon: Icons.chevron_right_rounded,
                  compact: true,
                  gradient: LinearGradient(
                    colors: [color, color],
                  ),
                  onPressed: onTap,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
