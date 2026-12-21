import '../../../core/widgets/kadak_pull_refresh.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/responsive/kadak_responsive_tokens.dart';
import '../../../core/responsive/kadak_safe_area.dart';
import '../models/cleaner_models.dart';
import '../providers/cleaner_provider.dart';
import '../widgets/cleaner_anime_mascot.dart';
import '../widgets/cleaner_theme.dart';

class CleanerDashboardScreen extends ConsumerStatefulWidget {
  const CleanerDashboardScreen({super.key});

  @override
  ConsumerState<CleanerDashboardScreen> createState() =>
      _CleanerDashboardScreenState();
}

class _CleanerDashboardScreenState
    extends ConsumerState<CleanerDashboardScreen> {
  String _mascotTip =
      'Tap Quick Scan to inspect MediaStore, temp junk & duplicates.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cleanerProvider.notifier).init();
    });
  }

  void _cycleMascotReaction() {
    final cleaner = ref.read(cleanerProvider);
    final nextState = cleaner.permissions.anyMediaGranted
        ? (cleaner.scanResult != null
              ? MascotState.welcome
              : MascotState.thinking)
        : MascotState.permission;
    ref.read(cleanerProvider.notifier).setMascotState(nextState);
    setState(() {
      _mascotTip = !cleaner.permissions.anyMediaGranted
          ? 'Grant Photos/Videos or SAF folders so I can scan real device files!'
          : (cleaner.scanResult == null
                ? 'Ready to scan! Every byte count comes straight from your phone.'
                : 'Found ${formatCleanerBytes(cleaner.scanResult!.totalReclaimableBytes)} safe to review!');
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanerProvider);
    final ov = state.overview;
    final scan = state.scanResult;
    final lastScan = state.lastScanEntry;
    final perms = state.permissions;

    // SafeArea policy: top/sides protected here; the bottom inset is
    // owned by the shell nav and cleared via KadakInsets below.
    return KadakSafeArea(
      child: KadakPullRefresh(
        onRefresh: () =>
            ref.read(cleanerProvider.notifier).refreshOverviewAndPermissions(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                KadakInsets.bottomContentPadding(context),
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Top Header Bar
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: context.cleanerPalette.heroGradient,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: context.cleanerPalette.cyan.withValues(
                                alpha: 0.35,
                              ),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.cleaning_services_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kira Phone Cleaner',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            Text(
                              lastScan != null
                                  ? 'Last scan: ${formatCleanerDate(lastScan.createdAt.millisecondsSinceEpoch)} • ${lastScan.scannedCount} files'
                                  : 'Android ${ov.sdkInt >= 36
                                        ? '16'
                                        : ov.sdkInt == 35
                                        ? '15'
                                        : ov.sdkInt == 34
                                        ? '14'
                                        : '13+'} Safe Storage Engine',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        key: const Key('cleaner_history_btn'),
                        tooltip: 'Cleaning History',
                        onPressed: () => context.push('/cleaner/history'),
                        icon: const Icon(Icons.history_rounded, size: 20),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        key: const Key('cleaner_permissions_btn'),
                        tooltip: 'Permission Manager',
                        onPressed: () => context.push('/cleaner/permissions'),
                        icon: Icon(
                          perms.allMediaGranted
                              ? Icons.verified_user_rounded
                              : Icons.shield_outlined,
                          color: perms.allMediaGranted
                              ? context.cleanerPalette.mint
                              : context.cleanerPalette.amber,
                          size: 20,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Hero Liquid Wave Stage + 3D Mascot + Animated Storage Ring
                  CleanerLiquidWaveBox(
                    fillLevel: ov.usedRatio, // asal ratio, nakli minimum nahi
                    height: 256,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: context.tokens.surface
                                            .withValues(alpha: 0.55),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        border: Border.all(
                                          color: context.cleanerPalette.cyan
                                              .withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Text(
                                        scan != null
                                            ? '${formatCleanerBytes(scan.totalReclaimableBytes)} RECLAIMABLE'
                                            : (perms.anyMediaGranted
                                                  ? 'READY TO SCAN'
                                                  : 'SETUP STORAGE ACCESS'),
                                        style: TextStyle(
                                          color: context.cleanerPalette.cyan,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      ov.totalBytes > 0
                                          ? '${formatCleanerBytes(ov.freeBytes)} Free'
                                          : 'Inspecting storage...',
                                      style: TextStyle(
                                        color: context.tokens.textPrimary,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Used: ${formatCleanerBytes(ov.usedBytes)} / ${formatCleanerBytes(ov.totalBytes)}',
                                      style: TextStyle(
                                        color: context.tokens.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _mascotTip,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: context.tokens.textSecondary,
                                        fontSize: 11,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                children: [
                                  CleanerProgressRing(
                                    progress: ov.usedRatio,
                                    size: 132,
                                    strokeWidth: 10,
                                    centerChild: KadakCleanerMascot(
                                      state: state.mascotState,
                                      size: 104,
                                      onTap: _cycleMascotReaction,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    ov.totalBytes > 0
                                        ? '${ov.usedPercent}% Used'
                                        : 'Storage jaanch…',
                                    style: TextStyle(
                                      color: context.tokens.textPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: CleanerGradientButton(
                                  key: const Key('cleaner_quick_scan_btn'),
                                  label: scan == null
                                      ? 'Quick Scan'
                                      : 'Rescan Device',
                                  icon: Icons.radar_rounded,
                                  onPressed: () =>
                                      context.push('/cleaner/scan'),
                                ),
                              ),
                              if (scan != null) ...[
                                const SizedBox(width: 10),
                                CleanerGradientButton(
                                  label: 'Results',
                                  icon: Icons.analytics_outlined,
                                  gradient:
                                      context.cleanerPalette.mintHeroGradient,
                                  onPressed: () =>
                                      context.push('/cleaner/results'),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Storage Quick Metrics Strip (Images / Videos / Audio / Junk)
                  Row(
                    children: [
                      _MiniMetricPill(
                        label: 'Photos',
                        value: formatCleanerBytes(ov.imagesBytes),
                        icon: Icons.photo_library_rounded,
                        color: context.cleanerPalette.cyan,
                      ),
                      const SizedBox(width: 8),
                      _MiniMetricPill(
                        label: 'Videos',
                        value: formatCleanerBytes(ov.videosBytes),
                        icon: Icons.movie_rounded,
                        color: context.cleanerPalette.purple,
                      ),
                      const SizedBox(width: 8),
                      _MiniMetricPill(
                        label: 'Junk',
                        value: formatCleanerBytes(
                          scan?.junkTotalBytes ?? ov.appTempBytes,
                        ),
                        icon: Icons.auto_delete_rounded,
                        color: context.cleanerPalette.coral,
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  Text(
                    'Cleaning Modules',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 6 Main Feature Modules Grid
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.24,
                    children: [
                      _ModuleCard(
                        title: 'Junk Cleaner',
                        subtitle: scan != null
                            ? '${scan.uniqueJunkItems.length} items • ${formatCleanerBytes(scan.junkTotalBytes)} • safe ${formatCleanerBytes(scan.safeJunkBytes)}'
                            : 'Temp, empty folders & cache',
                        icon: Icons.cleaning_services_rounded,
                        color: context.cleanerPalette.coral,
                        onTap: () => context.push('/cleaner/junk'),
                      ),
                      _ModuleCard(
                        title: 'Duplicate Photos',
                        subtitle: scan != null
                            ? '${scan.exactDuplicatePhotoGroups.length + scan.similarPhotoGroups.length} groups'
                            : 'Exact & visually similar',
                        icon: Icons.collections_rounded,
                        color: context.cleanerPalette.cyan,
                        onTap: () => context.push('/cleaner/duplicate-photos'),
                      ),
                      _ModuleCard(
                        title: 'Duplicate Files',
                        subtitle: scan != null
                            ? '${scan.nonPhotoDuplicateFileGroups.length} hash groups'
                            : 'Docs, videos & audio hashes',
                        icon: Icons.file_copy_rounded,
                        color: context.cleanerPalette.purple,
                        onTap: () => context.push('/cleaner/duplicate-files'),
                      ),
                      _ModuleCard(
                        title: 'Large Files',
                        subtitle: scan != null
                            ? '${scan.largeFiles.length} items • ${formatCleanerBytes(scan.largeFilesTotalBytes)}'
                            : 'Videos, archives & PDFs',
                        icon: Icons.sd_storage_rounded,
                        color: context.cleanerPalette.electricBlue,
                        onTap: () => context.push('/cleaner/large-files'),
                      ),
                      _ModuleCard(
                        title: 'Storage Analyzer',
                        subtitle: 'Categories, folders & trends',
                        icon: Icons.pie_chart_rounded,
                        color: context.cleanerPalette.mint,
                        onTap: () => context.push('/cleaner/analyzer'),
                      ),
                      _ModuleCard(
                        title: 'Permissions & SAF',
                        subtitle: perms.safFolders.isEmpty
                            ? 'Authorize Media & Folders'
                            : '${perms.safFolders.length} SAF folder${perms.safFolders.length == 1 ? '' : 's'} active',
                        icon: Icons.admin_panel_settings_rounded,
                        color: context.cleanerPalette.amber,
                        onTap: () => context.push('/cleaner/permissions'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // Storage History Bezier Wave Chart Card (Inspired by Ref Image 2)
                  CleanerGlassCard(
                    onTap: () => context.push('/cleaner/analyzer'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Storage Overview Trend',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: context.cleanerPalette.mint.withValues(
                                  alpha: 0.15,
                                ),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Freed Total: ${formatCleanerBytes(state.totalBytesFreedAllTime)}',
                                style: TextStyle(
                                  color: context.cleanerPalette.mint,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (state.storageHistory.length >= 2)
                          CleanerStorageWaveChart(
                            points: state.storageHistory,
                            fallbackOverview: ov,
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            child: Text(
                              ov.totalBytes > 0
                                  ? 'Abhi ${formatCleanerBytes(ov.usedBytes)} used / ${formatCleanerBytes(ov.totalBytes)} — trend ke liye kuch din ke asal snapshot chahiye, nakli graph nahi dikhayenge.'
                                  : 'Storage jaanch ho rahi hai…',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Section 3F: Useful Utilities Toolkit
                  Text(
                    'Smart Cleanup Toolkit',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _ToolkitChip(
                        icon: Icons.folder_off_rounded,
                        label:
                            'Empty Folders (${scan?.emptyFolders.length ?? 0})',
                        color: context.cleanerPalette.amber,
                        onTap: () => context.push('/cleaner/tool/emptyFolders'),
                      ),
                      _ToolkitChip(
                        icon: Icons.history_toggle_off_rounded,
                        label:
                            'Old Downloads (${scan?.oldDownloads.length ?? 0})',
                        color: context.cleanerPalette.cyan,
                        onTap: () => context.push('/cleaner/tool/oldDownloads'),
                      ),
                      _ToolkitChip(
                        icon: Icons.screenshot_rounded,
                        label: 'Screenshots (${scan?.screenshots.length ?? 0})',
                        color: context.cleanerPalette.electricBlue,
                        onTap: () => context.push('/cleaner/tool/screenshots'),
                      ),
                      _ToolkitChip(
                        icon: Icons.blur_on_rounded,
                        label:
                            'Blurry Photos (${scan?.blurryPhotos.length ?? 0})',
                        color: context.cleanerPalette.coral,
                        onTap: () => context.push('/cleaner/tool/blurryPhotos'),
                      ),
                      _ToolkitChip(
                        icon: Icons.auto_awesome_motion_rounded,
                        label:
                            'Similar Photos (${scan?.similarPhotoGroups.length ?? 0})',
                        color: context.cleanerPalette.purple,
                        onTap: () => context.push(
                          '/cleaner/duplicate-photos?tab=similar',
                        ),
                      ),
                      _ToolkitChip(
                        icon: Icons.hourglass_bottom_rounded,
                        label:
                            'Purani Media 6+ mahine (${scan?.unusedMedia.length ?? 0})',
                        color: context.cleanerPalette.indigo,
                        onTap: () => context.push('/cleaner/tool/unusedMedia'),
                      ),
                      _ToolkitChip(
                        icon: Icons.android_rounded,
                        label: 'APK Finder (${scan?.apkFiles.length ?? 0})',
                        color: context.cleanerPalette.mint,
                        onTap: () => context.push('/cleaner/tool/apkFinder'),
                      ),
                      _ToolkitChip(
                        icon: Icons.folder_open_rounded,
                        label: 'Open Downloads',
                        color: context.cleanerPalette.cyan,
                        onTap: () => ref
                            .read(cleanerPlatformProvider)
                            .openSystemDownloads(),
                      ),
                      _ToolkitChip(
                        icon: Icons.settings_system_daydream_rounded,
                        label: 'System Storage',
                        color: context.cleanerPalette.indigo,
                        onTap: () => ref
                            .read(cleanerPlatformProvider)
                            .openSystemStorageScreen(),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Honest Android Limitation Notice (Section 6)
                  CleanerGlassCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 18,
                    glowColor: context.cleanerPalette.indigo,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 20,
                          color: context.cleanerPalette.cyan,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            perms.androidLimitationNote,
                            style: Theme.of(
                              context,
                            ).textTheme.bodySmall?.copyWith(height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniMetricPill extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MiniMetricPill({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: CleanerGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        borderRadius: 18,
        glowColor: color,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(fontSize: 10),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CleanerGlassCard(
      onTap: onTap,
      glowColor: color,
      padding: const EdgeInsets.all(14),
      borderRadius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withValues(alpha: 0.65)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.32),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: color.withValues(alpha: 0.8),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToolkitChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ToolkitChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
      side: BorderSide(color: color.withValues(alpha: 0.35)),
      onPressed: onTap,
    );
  }
}
