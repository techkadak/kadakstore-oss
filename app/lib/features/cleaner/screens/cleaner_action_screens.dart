import 'dart:math' as math;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/animations/kadak_motion_tokens.dart';
import '../../../core/logic/phase6_logic.dart';
import '../../../core/widgets/kadak_empty_state.dart';
import '../../../core/widgets/kadak_animation_styles.dart';
import '../../streak/models/streak_sound_models.dart';
import '../../streak/services/streak_sound_manager.dart';
import '../models/cleaner_models.dart';
import '../providers/cleaner_provider.dart';
import '../widgets/cleaner_anime_mascot.dart';
import '../widgets/cleaner_theme.dart';

// ---------------------------------------------------------------------------
// Screen 9: Cleaning Progress Screen
// ---------------------------------------------------------------------------
class CleanerProgressScreen extends ConsumerStatefulWidget {
  const CleanerProgressScreen({super.key});

  @override
  ConsumerState<CleanerProgressScreen> createState() =>
      _CleanerProgressScreenState();
}

class _CleanerProgressScreenState extends ConsumerState<CleanerProgressScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _vortexCtrl;

  @override
  void initState() {
    super.initState();
    _vortexCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    KadakMotion.syncRepeat(_vortexCtrl, context);
  }

  @override
  void dispose() {
    _vortexCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanerProvider);
    final pct = (state.cleanProgress * 100).round();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              context.tokens.bgBottom,
              context.tokens.surface,
              context.tokens.bgTop,
            ],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedBuilder(
              animation: _vortexCtrl,
              builder: (_, _) => CustomPaint(
                painter: _DigitalCleanupParticlesPainter(
                  t: _vortexCtrl.value,
                  colorA: context.cleanerPalette.cyan,
                  colorB: context.cleanerPalette.mint,
                ),
              ),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CleanerProgressRing(
                        progress: state.cleanProgress,
                        size: 210,
                        strokeWidth: 15,
                        colors: [
                          context.cleanerPalette.mint,
                          context.cleanerPalette.cyan,
                          context.cleanerPalette.purple,
                        ],
                        centerChild: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const KadakCleanerMascot(
                              state: MascotState.cleaning,
                              size: 122,
                            ),
                            Text(
                              '$pct%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Digital Cleanup Running...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.cleanStatusLabel.isEmpty
                            ? 'Confirm system dialog if prompted...'
                            : state.cleanStatusLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DigitalCleanupParticlesPainter extends CustomPainter {
  final double t;
  final Color colorA;
  final Color colorB;
  const _DigitalCleanupParticlesPainter({
    required this.t,
    required this.colorA,
    required this.colorB,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 30;
    for (int i = 0; i < 16; i++) {
      final p = (t + i / 16.0) % 1.0;
      final theta = i * (math.pi * 2 / 16) + p * 2.2;
      final radius = (1.0 - p) * (size.width * 0.45);
      final pos = Offset(
        cx + math.cos(theta) * radius,
        cy + math.sin(theta) * radius,
      );
      canvas.drawCircle(
        pos,
        3.5 * p + 1.5,
        Paint()
          ..color = (i.isEven ? colorA : colorB).withValues(
            alpha: (1 - p) * 0.85,
          ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DigitalCleanupParticlesPainter old) =>
      old.t != t || old.colorA != colorA || old.colorB != colorB;
}

// ---------------------------------------------------------------------------
// Screen 10: Cleaning Complete Screen
// ---------------------------------------------------------------------------
class CleanerCompleteScreen extends ConsumerStatefulWidget {
  const CleanerCompleteScreen({super.key});

  @override
  ConsumerState<CleanerCompleteScreen> createState() =>
      _CleanerCompleteScreenState();
}

class _CleanerCompleteScreenState extends ConsumerState<CleanerCompleteScreen> {
  bool _soundPlayed = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cleanerProvider);
    final res = state.lastCleanResult ?? const CleanExecutionResult();
    final hasFreed = res.deletedIds.isNotEmpty;
    // Phase 7 clean complete sound asal safai par hi, ek baar.
    if (hasFreed && !res.cancelled && !_soundPlayed) {
      _soundPlayed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(streakSoundProvider.notifier)
            .playEvent(KadakSoundEvent.cleanComplete);
      });
    }

    return Scaffold(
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
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ),
                const Spacer(),
                // Phase 7 Particle Burst clean complete par.
                ParticleBurst(
                  fireOnMount: hasFreed && !res.cancelled,
                  particleCount: 30,
                  child: KadakCleanerMascot(
                    state: res.cancelled
                        ? MascotState.idle
                        : (hasFreed
                              ? MascotState.success
                              : MascotState.warning),
                    size: 168,
                    badgeText: res.cancelled
                        ? 'CANCELLED'
                        : (hasFreed ? 'CLEANED!' : 'NO CHANGES'),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  hasFreed
                      ? (res.trashed
                            ? '${res.deletedIds.length} item trash mein'
                            : '${formatCleanerBytes(res.freedBytes)} Freed!')
                      : (res.cancelled
                            ? 'Cleanup Cancelled'
                            : 'Nothing Deleted'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  hasFreed
                      ? (res.trashed
                            ? 'Android system trash mein gaye — lagbhag 30 din tak Files/Gallery trash se wapas mil sakte hain. Jagah trash khaali hone par hi free hogi.${res.failedIds.isNotEmpty ? ' (${res.failedIds.length} trash mein nahi ja paye)' : ''}'
                            : 'Removed ${res.deletedIds.length} item${res.deletedIds.length == 1 ? '' : 's'} safely.${res.failedIds.isNotEmpty ? ' (${res.failedIds.length} skipped by OS)' : ''}')
                      : (res.cancelled
                            ? 'Android delete prompt was dismissed — your files remain untouched.'
                            : 'Selected files could not be removed without folder permission.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 22),

                CleanerGlassCard(
                  glowColor: context.cleanerPalette.mint,
                  tintColors: [
                    Colors.white.withValues(alpha: 0.14),
                    Colors.white.withValues(alpha: 0.08),
                  ],
                  child: Column(
                    children: [
                      _MetricRow(label: 'Action', value: res.cleanedTitle),
                      const Divider(color: Colors.white24),
                      _MetricRow(
                        label: 'Actual Storage Released',
                        value: formatCleanerBytes(res.freedBytes),
                      ),
                      const Divider(color: Colors.white24),
                      _MetricRow(
                        label: 'Updated Free Storage',
                        value: formatCleanerBytes(
                          res.afterFreeBytes > 0
                              ? res.afterFreeBytes
                              : state.overview.freeBytes,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white38),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () =>
                            context.pushReplacement('/cleaner/history'),
                        icon: const Icon(Icons.history_rounded),
                        label: const Text('History'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CleanerGradientButton(
                        label: 'Done',
                        icon: Icons.check_circle_rounded,
                        gradient: context.cleanerPalette.mintHeroGradient,
                        onPressed: () => context.pop(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;
  const _MetricRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Screen 11: Permission Management Screen (Android 13-16 Scoped Access)
// ---------------------------------------------------------------------------
class CleanerPermissionsScreen extends ConsumerWidget {
  const CleanerPermissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cleanerProvider);
    final perms = state.permissions;
    final notifier = ref.read(cleanerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions & SAF Access'),
        actions: [
          IconButton(
            tooltip: 'Open Android App Settings',
            onPressed: () =>
                ref.read(cleanerPlatformProvider).openAppStorageSettings(),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          CleanerGlassCard(
            glowColor: context.cleanerPalette.purple,
            child: Row(
              children: [
                KadakCleanerMascot(
                  state: perms.allMediaGranted
                      ? MascotState.success
                      : MascotState.permission,
                  size: 86,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Android API ${perms.sdkInt} Scoped Access',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Only grant the media or folder scopes you want analyzed. No unrestricted storage permission is abused.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          _PermCard(
            icon: Icons.photo_library_rounded,
            color: context.cleanerPalette.cyan,
            title: 'Photos & Screenshots (MediaStore)',
            reason:
                'Required for Duplicate Photos, Similar Photos, Blurry Checks, Large Images, and Screenshots Organizer.',
            statusText: perms.visualPartial
                ? 'Partial Selection (Android 14+)'
                : (perms.imagesGranted ? 'Granted' : 'Not Granted'),
            granted: perms.imagesGranted,
            onRequest: () => notifier.requestMediaPermissions(['images']),
          ),
          _PermCard(
            icon: Icons.video_library_rounded,
            color: context.cleanerPalette.purple,
            title: 'Videos (MediaStore)',
            reason:
                'Required to find Large Videos and SHA-256 Duplicate Video files.',
            statusText: perms.visualPartial
                ? 'Partial Selection (Android 14+)'
                : (perms.videosGranted ? 'Granted' : 'Not Granted'),
            granted: perms.videosGranted,
            onRequest: () => notifier.requestMediaPermissions(['videos']),
          ),
          _PermCard(
            icon: Icons.library_music_rounded,
            color: context.cleanerPalette.indigo,
            title: 'Audio Files (MediaStore)',
            reason: 'Required to identify Duplicate Audio recordings & songs.',
            statusText: perms.audioGranted ? 'Granted' : 'Not Granted',
            granted: perms.audioGranted,
            onRequest: () => notifier.requestMediaPermissions(['audio']),
          ),

          if (!perms.allMediaGranted)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: CleanerGradientButton(
                label: 'Grant All Media Permissions',
                icon: Icons.verified_user_rounded,
                onPressed: () => notifier.requestMediaPermissions([
                  'images',
                  'videos',
                  'audio',
                ]),
              ),
            ),

          if (!perms.anyMediaGranted)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: KadakEmptyState(
                kind: KadakEmptyKind.permissionDenied,
                compact: true,
                detail:
                    'Media permission ke bina Cleaner duplicate aur '
                    'badi files nahi dhoondh payega. Upar se permission '
                    'do, ya Android Settings se dekar wapas aao — '
                    'baaki Kadak Store bina iske chalega.',
                onAction: () =>
                    ref.read(cleanerPlatformProvider).openAppStorageSettings(),
                secondaryLabel: 'Permission Maango',
                onSecondary: () => notifier.requestMediaPermissions([
                  'images',
                  'videos',
                  'audio',
                ]),
              ),
            ),

          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SAF Authorized Folders',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              TextButton.icon(
                onPressed: () => notifier.pickSafFolder(),
                icon: const Icon(Icons.create_new_folder_rounded, size: 18),
                label: const Text('Add Folder'),
              ),
            ],
          ),
          Text(
            'Pick Downloads or Documents via Android Storage Access Framework to inspect temp junk, APKs, duplicate documents, and empty folders.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),

          if (perms.safFolders.isEmpty)
            CleanerGlassCard(
              glowColor: context.cleanerPalette.amber,
              child: Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    color: context.cleanerPalette.amber,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'No SAF folders authorized yet. Tap "Add Folder" to authorize Downloads or custom folders.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            )
          else
            ...perms.safFolders.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CleanerGlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  borderRadius: 16,
                  child: Row(
                    children: [
                      Icon(
                        Icons.folder_rounded,
                        color: context.cleanerPalette.mint,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              f.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              f.canWrite
                                  ? 'Read & Safe Delete enabled'
                                  : 'Read only',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => notifier.revokeSafFolder(f.uri),
                        child: const Text('Revoke'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 12),
          CleanerGlassCard(
            padding: const EdgeInsets.all(14),
            glowColor: context.cleanerPalette.indigo,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'System Limitations Notice',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  perms.androidLimitationNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => ref
                      .read(cleanerPlatformProvider)
                      .openAppStorageSettings(),
                  icon: const Icon(
                    Icons.settings_applications_rounded,
                    size: 18,
                  ),
                  label: const Text('Open Android App Permission Settings'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PermCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String reason;
  final String statusText;
  final bool granted;
  final VoidCallback onRequest;

  const _PermCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.reason,
    required this.statusText,
    required this.granted,
    required this.onRequest,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: CleanerGlassCard(
        glowColor: color,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    reason,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(fontSize: 11.5),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (granted
                                      ? context.cleanerPalette.mint
                                      : context.cleanerPalette.amber)
                                  .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: granted
                                ? context.cleanerPalette.mint
                                : context.cleanerPalette.amber,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onRequest,
                        child: Text(granted ? 'Recheck' : 'Grant'),
                      ),
                    ],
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

// ---------------------------------------------------------------------------
// Screen 12: Cleaning History Screen
// ---------------------------------------------------------------------------
class CleanerHistoryScreen extends ConsumerWidget {
  const CleanerHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(cleanerProvider);
    final entries = state.history;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan & Cleaning History'),
        actions: [
          if (entries.isNotEmpty)
            IconButton(
              tooltip: 'Clear History',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear Cleaner History?'),
                    content: const Text(
                      'Removes recorded scan and cleanup logs from this device.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(cleanerProvider.notifier).clearHistory();
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          CleanerGlassCard(
            glowColor: context.cleanerPalette.mint,
            child: Row(
              children: [
                const KadakCleanerMascot(state: MascotState.welcome, size: 72),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Space Recovered',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        formatCleanerBytes(state.totalBytesFreedAllTime),
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: context.cleanerPalette.mint,
                        ),
                      ),
                      Text(
                        '${entries.length} logged activity events',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          CleanerGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Storage Usage Over Time',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                CleanerStorageWaveChart(
                  points: state.storageHistory,
                  fallbackOverview: state.overview,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          if (entries.isEmpty)
            const CleanerGlassCard(
              child: Text(
                'No completed scans or cleanups yet. Run Quick Scan from the Cleaner dashboard!',
              ),
            )
          else
            ...entries.map((entry) {
              final isClean = entry.actionType == 'clean';
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: CleanerGlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  borderRadius: 18,
                  glowColor: isClean
                      ? context.cleanerPalette.mint
                      : context.cleanerPalette.cyan,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color:
                              (isClean
                                      ? context.cleanerPalette.mint
                                      : context.cleanerPalette.cyan)
                                  .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isClean
                              ? Icons.cleaning_services_rounded
                              : Icons.radar_rounded,
                          color: isClean
                              ? context.cleanerPalette.mint
                              : context.cleanerPalette.cyan,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${formatCleanerDate(entry.createdAt.millisecondsSinceEpoch)} • ${isClean ? '${entry.itemsAffected} items cleaned' : '${entry.scannedCount} files scanned'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        isClean
                            ? '+${formatCleanerBytes(entry.bytesFreed)}'
                            : '${entry.itemsAffected} flagged',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isClean
                              ? context.cleanerPalette.mint
                              : context.cleanerPalette.cyan,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
