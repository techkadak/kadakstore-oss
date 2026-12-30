import '../../core/widgets/kadak_neon_button.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/effects/kadak_loader.dart';
import '../../core/widgets/kadak_image_cache.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/kadak_power_features.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/app_poster_sheet.dart';
import '../../core/widgets/download_animations.dart';
import '../../core/widgets/download_state_visual.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/logic/top_apps_logic.dart';
import '../../core/widgets/kadak_empty_state.dart';
import '../../core/widgets/kadak_motion.dart';
import '../../core/widgets/kadak_animation_styles.dart';
import '../../core/widgets/kadak_responsive_grid.dart';
import '../about/credits_screens.dart';
import '../kadak2027/kadak2027_logic.dart';
import '../streak/models/streak_models.dart';
import '../streak/providers/streak_provider.dart';
import '../streak/screens/streak_celebration_screen.dart';
import '../../core/logic/app_icon_logic.dart';
import '../../core/logic/download_resolve_logic.dart';

class AppDetailsScreen extends ConsumerStatefulWidget {
  final String appId;
  final StoreApp? initialApp;

  const AppDetailsScreen({super.key, required this.appId, this.initialApp});

  @override
  ConsumerState<AppDetailsScreen> createState() => _AppDetailsScreenState();
}

class _AppDetailsScreenState extends ConsumerState<AppDetailsScreen> {
  StoreApp? _app;
  bool _loadingDetails = true;

  /// Catalog app ka APK resolve chal raha hai (GitHub/F-Droid) —
  /// button 'APK Dhoondh Rahe Hain…' dikhata hai, dead nahi.
  bool _resolvingDownload = false;
  bool _resolveFailed = false;
  bool _includePrereleases = false;
  VideoPlayerController? _videoCtrl;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _app = widget.initialApp;
    _hydrate();
  }

  Future<void> _hydrate() async {
    final catalog = ref.read(catalogProvider);
    final seed =
        _app ??
        catalog.allKnownApps.where((a) => a.id == widget.appId).firstOrNull;
    if (seed != null) {
      setState(() {
        _app = seed;
        _resolvingDownload =
            !seed.downloadAvailable && canResolveInApp(seed);
      });
      final detailed = await ref
          .read(catalogProvider.notifier)
          .loadFullAppDetails(seed);
      if (mounted && detailed != null) {
        setState(() {
          _app = detailed;
          _loadingDetails = false;
          _resolvingDownload = false;
          _resolveFailed =
              !detailed.downloadAvailable && canResolveInApp(detailed);
        });
        _initVideoIfPresent(detailed.videoUrl);
      }
    } else if (mounted) {
      setState(() => _loadingDetails = false);
    }
  }

  Future<void> _initVideoIfPresent(String? url) async {
    if (url == null || url.isEmpty || _videoCtrl != null) return;
    try {
      final ctrl = VideoPlayerController.networkUrl(Uri.parse(url));
      await ctrl.initialize();
      if (mounted) {
        setState(() {
          _videoCtrl = ctrl;
          _videoReady = true;
        });
      } else {
        await ctrl.dispose();
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _videoCtrl?.dispose();
    super.dispose();
  }

  /// Safety/Phone-Fit badge ki asal wajahen Hinglish mein.
  void _showBadgeReasons(
    BuildContext context,
    String title,
    List<String> reasons,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final r in reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('• $r'),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Theek hai'),
          ),
        ],
      ),
    );
  }

  void _openFullscreenScreenshot(List<String> shots, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            _FullscreenScreenshots(shots: shots, initialIndex: initialIndex),
      ),
    );
  }

  Future<void> _openReviewDialog(StoreApp app) async {
    final auth = ref.read(authProvider);
    final fbReady = ref.read(firebaseServiceProvider).isReady;
    if (!auth.isSignedIn ||
        (!fbReady && !ref.read(backendApiProvider).isConfigured)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please sign in first to publish a review.'),
            action: SnackBarAction(
              label: 'Sign In',
              onPressed: () => context.push('/auth'),
            ),
          ),
        );
      }
      return;
    }

    int rating = 5;
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();

    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: Text('Review ${app.name}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (i) {
                    final val = i + 1;
                    return IconButton(
                      onPressed: () => setDialogState(() => rating = val),
                      icon: Icon(
                        val <= rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: context.tokens.warning,
                      ),
                    );
                  }),
                ),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bodyCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Your experience',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  // Capture before pop: controllers are disposed when
                  // the dialog future completes.
                  final title = titleCtrl.text.trim();
                  final body = bodyCtrl.text.trim();
                  Navigator.pop(ctx);
                  await ref
                      .read(catalogProvider.notifier)
                      .postAppReview(
                        appId: app.id,
                        rating: rating,
                        title: title,
                        body: body,
                        appVersion: app.latestVersion ?? '',
                      );
                  _hydrate();
                },
                child: const Text('Submit'),
              ),
            ],
          ),
        ),
      );
    } finally {
      titleCtrl.dispose();
      bodyCtrl.dispose();
    }
  }

  Future<void> _openAddToCollectionSheet(StoreApp app) async {
    final auth = ref.read(authProvider);
    if (!auth.isSignedIn) {
      context.push('/auth');
      return;
    }
    final collections = ref.read(catalogProvider).collections;
    final nameCtrl = TextEditingController();
    try {
      await showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Save to Collection',
                style: Theme.of(
                  ctx,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              for (final col in collections)
                ListTile(
                  leading: const Icon(Icons.folder_special_outlined),
                  title: Text(col.name),
                  subtitle: Text('${col.appIds.length} apps'),
                  onTap: () async {
                    await ref
                        .read(catalogProvider.notifier)
                        .addAppToUserCollection(col.id, app.id);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              const Divider(),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        hintText: 'New collection name',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      if (nameCtrl.text.trim().length < 2) return;
                      final created = await ref
                          .read(catalogProvider.notifier)
                          .createUserCollection(nameCtrl.text.trim());
                      if (created != null) {
                        await ref
                            .read(catalogProvider.notifier)
                            .addAppToUserCollection(created.id, app.id);
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Create'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } finally {
      nameCtrl.dispose();
    }
  }

  Widget _buildHeroCard(
    BuildContext context, {
    required StoreApp app,
    required KadakDesignTokens tokens,
    required InstalledPackageInfo? installed,
    required bool hasUpdate,
    required DownloadTaskItem? activeTask,
    required ({int sdk, List<String> abis}) device,
  }) {
    return // Hero Summary Card
    KadakSurface(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconAvatar(
                imageUrl: app.iconUrl,
                fallbackUrls: appIconFallbackUrls(app),
                name: app.name,
                emoji: app.emoji,
                size: switch (tokens.premiumColorTheme) {
                  PremiumColorTheme.cupertinoStore => 92,
                  PremiumColorTheme.claymorphism => 88,
                  PremiumColorTheme.paperCraft => 84,
                  _ => 78,
                },
                heroTag: 'app-icon-${app.id}',
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.name,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize:
                            tokens.premiumColorTheme ==
                                PremiumColorTheme.cupertinoStore
                            ? 28
                            : 22,
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                        letterSpacing:
                            tokens.premiumColorTheme ==
                                PremiumColorTheme.cupertinoStore
                            ? -0.4
                            : 0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            app.developerName.isNotEmpty
                                ? app.developerName
                                : (app.categoryLabel ?? app.category),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: tokens.secondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      app.fullName.isNotEmpty
                          ? app.fullName
                          : (app.packageName ??
                                switch (app.sourceType) {
                                  'fdroid' => 'F-Droid',
                                  'play' => 'Google Play Store',
                                  'web' => 'Official Website',
                                  _ => app.categoryLabel ?? app.category,
                                }),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (app.tagline.isNotEmpty)
            Text(app.tagline, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 14),
          // Telemetry Strip
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              if (app.stars > 0)
                _StatBadge(
                  icon: Icons.star_rounded,
                  label: '${formatCompactCount(app.stars)} Stars',
                  color: tokens.warning,
                ),
              if (app.forks > 0)
                _StatBadge(
                  icon: Icons.call_split_rounded,
                  label: '${formatCompactCount(app.forks)} Forks',
                  color: tokens.textSecondary,
                ),
              if (app.categoryLabel != null)
                _StatBadge(
                  icon: Icons.category_outlined,
                  label: app.categoryLabel!,
                  color: tokens.textSecondary,
                ),
              if (app.releaseDate != null)
                _StatBadge(
                  icon: Icons.calendar_month_outlined,
                  label:
                      '${app.releaseDate!.day}/${app.releaseDate!.month}/${app.releaseDate!.year}',
                  color: tokens.textSecondary,
                ),
              if (app.license != null)
                _StatBadge(
                  icon: Icons.gavel_rounded,
                  label: app.license!,
                  color: tokens.textSecondary,
                ),
              if (app.apkSizeBytes > 0)
                _StatBadge(
                  icon: Icons.sd_storage_rounded,
                  label: formatBytes(app.apkSizeBytes),
                  color: tokens.textSecondary,
                ),
              if (app.minSdk != null)
                _StatBadge(
                  icon: Icons.android_rounded,
                  label: 'API ${app.minSdk}+',
                  color: tokens.textSecondary,
                ),
              if (app.latestVersion != null)
                _StatBadge(
                  icon: Icons.sell_outlined,
                  label: 'v${app.latestVersion}',
                  color: tokens.textSecondary,
                ),
              if (app.fullName.isNotEmpty)
                Builder(
                  builder: (_) {
                    final health = evaluateRepoHealth(app);
                    final hColor = health.level == 2
                        ? tokens.success
                        : (health.level == 1
                              ? tokens.secondary
                              : tokens.warning);
                    return _StatBadge(
                      icon: Icons.monitor_heart_outlined,
                      label: '${health.label} • ${health.detail}',
                      color: hColor,
                    );
                  },
                ),
            ],
          ),
          if (app.minSdk != null) ...[
            const SizedBox(height: 12),
            // Compatibility sirf asal minSdk data par; minSdk pata na
            // ho toh koi daava nahi dikhta.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color:
                    (app.minSdk! <= device.sdk ? tokens.success : tokens.danger)
                        .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      (app.minSdk! <= device.sdk
                              ? tokens.success
                              : tokens.danger)
                          .withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    app.minSdk! <= device.sdk
                        ? Icons.check_circle_rounded
                        : Icons.warning_amber_rounded,
                    size: 17,
                    color: app.minSdk! <= device.sdk
                        ? tokens.success
                        : tokens.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      app.minSdk! <= device.sdk
                          ? 'Tumhara phone API ${device.sdk} hai — ye app API ${app.minSdk}+ maangta hai'
                          : 'Ye app Android API ${app.minSdk}+ maangta hai (tumhara phone API ${device.sdk})',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (app.playStoreUrl != null && app.downloadAvailable) ...[
            const SizedBox(height: 8),
            // #17: Play Store vs Direct GitHub Edition Badge
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tokens.border.withValues(alpha: 0.6)),
              ),
              child: Text(
                'FOSS Direct APK vs Play Store: Direct GitHub build has zero Play telemetry & gets upstream patches faster.',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(height: 1.35),
              ),
            ),
          ],
          const SizedBox(height: 16),
          // Primary Download / Install / Open Action Bar
          Row(
            children: [
              Expanded(
                child: _buildPrimaryAction(
                  context,
                  app,
                  activeTask,
                  installed,
                  hasUpdate,
                ),
              ),
              if (app.playStoreUrl != null) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(app.playStoreUrl!),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.shop_outlined, size: 18),
                  label: const Text('Play'),
                ),
              ],
              if (app.repoUrl.isNotEmpty ||
                  (app.officialUrl?.isNotEmpty ?? false)) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    Uri.parse(
                      app.repoUrl.isNotEmpty ? app.repoUrl : app.officialUrl!,
                    ),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: Icon(switch (app.sourceType) {
                    'fdroid' => Icons.storefront_outlined,
                    'web' => Icons.language_rounded,
                    _ => Icons.code_rounded,
                  }, size: 18),
                  label: Text(switch (app.sourceType) {
                    'fdroid' => 'F-Droid',
                    'web' => 'Official',
                    _ => 'GitHub',
                  }),
                ),
              ],
            ],
          ),
          // GitHub/F-Droid app hai par download wala release nahi
          // mila — wajah + official page ka raasta, khaali button nahi.
          if (!app.downloadAvailable &&
              (app.sourceType == 'github' || app.sourceType == 'fdroid')) ...[
            const SizedBox(height: 12),
            KadakEmptyState(
              kind: KadakEmptyKind.releaseNotFound,
              compact: true,
              detail: _resolvingDownload
                  ? 'APK dhoondh rahe hain — milte hi Download button '
                        'app ke andar hi chalega.'
                  : app.sourceType == 'fdroid'
                  ? 'F-Droid par is app ka APK nahi mila. Official '
                        'page par asal jaankari milegi.'
                  : 'GitHub releases mein APK nahi mila. Official '
                        'releases page par asal jaankari milegi.',
              onAction: () => launchUrl(
                Uri.parse(
                  (app.officialUrl?.isNotEmpty ?? false)
                      ? app.officialUrl!
                      : '${app.repoUrl}/releases',
                ),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: tokens.textSecondary,
                ),
                label: const Text('About & Credits'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AppAboutCreditsScreen(app: app),
                  ),
                ),
              ),
              if (app.license != null && app.license!.isNotEmpty)
                Chip(
                  avatar: Icon(
                    Icons.lock_open_rounded,
                    size: 16,
                    color: tokens.success,
                  ),
                  label: Text('Open Source • ${app.license}'),
                  visualDensity: VisualDensity.compact,
                ),
              // 2027 Safety label + Phone-Fit badge (v3.23.0):
              // sirf asal catalog data par, tap par wajah dikhti hai.
              ActionChip(
                label: Text(safetyInfo(app).label),
                visualDensity: VisualDensity.compact,
                onPressed: () => _showBadgeReasons(
                  context,
                  safetyInfo(app).label,
                  safetyInfo(app).reasons,
                ),
              ),
              ActionChip(
                label: Text(
                  phoneFitInfo(
                    app,
                    deviceSdk: ref.read(catalogProvider).deviceSdk,
                  ).label,
                ),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  final fit = phoneFitInfo(
                    app,
                    deviceSdk: ref.read(catalogProvider).deviceSdk,
                  );
                  _showBadgeReasons(context, fit.label, fit.reasons);
                },
              ),
            ],
          ),
          if (app.homepageUrl != null && app.homepageUrl!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  avatar: Icon(
                    Icons.language_rounded,
                    size: 16,
                    color: tokens.textSecondary,
                  ),
                  label: const Text('Official Website'),
                  onPressed: () => launchUrl(
                    Uri.parse(app.homepageUrl!),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
                if (app.githubOwner.isNotEmpty)
                  ActionChip(
                    avatar: Icon(
                      Icons.favorite_outline_rounded,
                      size: 16,
                      color: tokens.secondary,
                    ),
                    label: const Text('Sponsor Dev'),
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://github.com/sponsors/${app.githubOwner}',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
              ],
            ),
          ],
          if (activeTask != null &&
              (activeTask.status == DownloadStatus.downloading ||
                  activeTask.status == DownloadStatus.verifying ||
                  activeTask.status == DownloadStatus.installing ||
                  activeTask.status == DownloadStatus.queued)) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                KadakDownloadStateVisual(
                  status: activeTask.status,
                  waitingForWifi: activeTask.waitingForWifi,
                  progress: activeTask.totalBytes > 0
                      ? activeTask.progress
                      : null,
                  size: 54,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KadakDownloadVisualizer(
                        progress: activeTask.progress,
                        style: tokens.downloadAnimStyle,
                        active: activeTask.status == DownloadStatus.downloading,
                        verifying:
                            activeTask.status == DownloadStatus.verifying,
                      ),
                      const SizedBox(height: 4),
                      Text(switch (activeTask.status) {
                        DownloadStatus.verifying =>
                          'SHA-256 aur APK signature verify ho raha hai…',
                        DownloadStatus.installing =>
                          'Installer khula hai — wahan Install dabao',
                        DownloadStatus.queued =>
                          activeTask.waitingForWifi
                              ? 'Wi-Fi ka intezaar hai — milte hi khud shuru hoga'
                              : 'Queue mein hai…',
                        _ =>
                          '${(activeTask.progress * 100).toStringAsFixed(0)}% • '
                              '${formatBytes(activeTask.downloadedBytes)} / ${formatBytes(activeTask.totalBytes)}'
                              '${activeTask.speedBytesPerSec > 0 ? ' • ${formatBytes(activeTask.speedBytesPerSec.round())}/s' : ''}',
                      }, style: Theme.of(context).textTheme.labelSmall),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScreenshots(
    BuildContext context, {
    required StoreApp app,
    required KadakDesignTokens tokens,
  }) {
    if (app.screenshots.isEmpty) return const SizedBox.shrink();
    final media = MediaQuery.of(context);
    // Landscape phones are short: cap carousel height to the viewport.
    final carouselHeight = media.size.height < 500
        ? (media.size.height * 0.52).clamp(170.0, 256.0)
        : 256.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final decodeWidth =
            (constraints.maxWidth * 0.62 * media.devicePixelRatio)
                .round()
                .clamp(120, 1200);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text(
              'Screenshots',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            KadakCardDeck(
              height: carouselHeight,
              itemCount: app.screenshots.length,
              autoAdvance: const Duration(seconds: 5),
              onTapIndex: (idx) =>
                  _openFullscreenScreenshot(app.screenshots, idx),
              itemBuilder: (_, idx) => Center(
                child: SizedBox(
                  width: constraints.maxWidth * 0.62,
                  height: carouselHeight,
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(
                        tokens.cardRadius * 0.8,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        tokens.cardRadius * 0.8,
                      ),
                      child: CachedNetworkImage(
                        cacheManager: KadakImageCacheManager.instance,
                        imageUrl: app.screenshots[idx],
                        height: carouselHeight,
                        fit: BoxFit.cover,
                        // Decode at display size, not full res.
                        memCacheWidth: decodeWidth,
                        placeholder: (_, _) => SizedBox(
                          height: carouselHeight,
                          child: const Center(child: KadakLoader(size: 36)),
                        ),
                        errorWidget: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    final tokens = context.tokens;
    // Granular: only this app's favorite/installed/download slices.
    // Another app's download progress must not rebuild this screen.
    final isFav = ref.watch(
      catalogProvider.select(
        (c) => app != null && c.favoriteIds.contains(app.id),
      ),
    );
    final installedPackages = ref.watch(
      catalogProvider.select((c) => c.installedPackages),
    );
    final device = ref.watch(
      catalogProvider.select((c) => (sdk: c.deviceSdk, abis: c.deviceAbis)),
    );
    final activeTask = ref.watch(
      downloadManagerProvider.select(
        (tasks) => app == null
            ? null
            : tasks.where((t) => t.appId == app.id).firstOrNull,
      ),
    );

    if (app == null) {
      return KadakGradientScaffold(
        appBar: AppBar(),
        body: const Center(child: KadakLoader(size: 36)),
      );
    }

    final installed = app.packageName != null
        ? installedPackages[app.packageName!]
        : null;
    final hasUpdate =
        installed != null &&
        app.latestVersion != null &&
        compareSemVer(app.latestVersion!, installed.versionName) > 0;
    // Award Arena winner badge: aaj ke top-3 mein ho toh dikhao —
    // wahi automatic ranking jo home par hai, koi manual badge nahi.
    final catalogForRank = ref.watch(
      catalogProvider.select(
        (c) => (
          apps: c.allKnownApps,
          trending: c.feed.trending,
          radar: c.feed.dailyRadar,
          favorites: c.favoriteIds,
          trendingTop3: c.trendingTop3Slugs,
          trendingDate: c.trendingDate,
        ),
      ),
    );
    final winnerRank = catalogForRank.apps.isEmpty
        ? null
        : todaysWinnerRank(
            app.id,
            apps: catalogForRank.apps,
            trendingIds: catalogForRank.trending.map((x) => x.id).toList(),
            dailyRadarIds: catalogForRank.radar.map((x) => x.id).toList(),
            favoriteIds: catalogForRank.favorites,
            // Home arena jaisa hi installed signal, warna badge rank
            // podium se alag ho sakta tha (CODEX QA v3.10.0).
            installedIds: {
              for (final a in catalogForRank.apps)
                if (a.packageName != null &&
                    installedPackages.containsKey(a.packageName))
                  a.id,
            },
            // Daily trending crown bhi arena jaisa hi, warna badge
            // podium se alag rank dikha sakta hai (v3.15.0).
            trendingTop3Slugs: catalogForRank.trendingTop3,
            trendingDate: catalogForRank.trendingDate,
          );
    final inspectedPermissions =
        (activeTask?.detectedPermissions.isNotEmpty == true)
        ? activeTask!.detectedPermissions
        : app.permissions;

    return KadakGradientScaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              Semantics(
                button: true,
                label: 'Save to collection',
                onTap: () => _openAddToCollectionSheet(app),
                child: SpringPress(
                  onTap: () => _openAddToCollectionSheet(app),
                  child: IgnorePointer(
                    child: IconButton(
                      tooltip: 'Save to collection',
                      onPressed: () => _openAddToCollectionSheet(app),
                      icon: const Icon(Icons.playlist_add_rounded),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Favorite',
                onPressed: () =>
                    ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                icon: Icon(
                  isFav
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isFav ? tokens.primary : null,
                ),
              ),
              IconButton(
                tooltip: 'Compare app',
                onPressed: () => context.push('/compare?left=${app.id}'),
                icon: const Icon(Icons.compare_arrows_rounded),
              ),
              IconButton(
                tooltip: 'Share Poster Card',
                onPressed: () => showSharePosterSheet(context, app),
                icon: const Icon(Icons.share_rounded),
              ),
            ],
          ),
          if (_loadingDetails)
            const SliverToBoxAdapter(
              child: LinearProgressIndicator(minHeight: 2),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (winnerRank != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: switch (winnerRank) {
                            1 => const [Color(0xFFFFE08A), Color(0xFFF5B921)],
                            2 => const [Color(0xFFF2F6FA), Color(0xFFB9C7D6)],
                            _ => const [Color(0xFFF0B27A), Color(0xFFC97B3D)],
                          },
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.emoji_events_rounded,
                            size: 17,
                            color: Color(0xFF07182B),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "Today's #$winnerRank App",
                            style: const TextStyle(
                              color: Color(0xFF07182B),
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // Hero + screenshots: two-pane on wide/landscape,
                  // stacked on phones.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final hero = _buildHeroCard(
                        context,
                        app: app,
                        tokens: tokens,
                        installed: installed,
                        hasUpdate: hasUpdate,
                        activeTask: activeTask,
                        device: device,
                      );
                      final screenshots = _buildScreenshots(
                        context,
                        app: app,
                        tokens: tokens,
                      );
                      if (kadakIsWideLayout(constraints.maxWidth) &&
                          app.screenshots.isNotEmpty) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: hero),
                            const SizedBox(width: 16),
                            Expanded(flex: 4, child: screenshots),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [hero, screenshots],
                      );
                    },
                  ),

                  // Hinglish guide + limit (website catalog se asal)
                  if (app.guideSteps.isNotEmpty ||
                      (app.limitText?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Kaise Download / Use Karein',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    KadakSurface(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < app.guideSteps.length; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: tokens.secondary.withValues(
                                        alpha: 0.16,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: tokens.secondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      app.guideSteps[i],
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (app.limitText?.isNotEmpty ?? false) ...[
                            const SizedBox(height: 4),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.warning.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: tokens.warning.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 17,
                                    color: tokens.warning,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Limit / Dhyaan do: ${app.limitText}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(height: 1.35),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // Video Preview when real video exists
                  if (_videoReady && _videoCtrl != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Video Preview',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    KadakSurface(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        children: [
                          AspectRatio(
                            aspectRatio: _videoCtrl!.value.aspectRatio,
                            child: VideoPlayer(_videoCtrl!),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _videoCtrl!.value.isPlaying
                                        ? _videoCtrl!.pause()
                                        : _videoCtrl!.play();
                                  });
                                },
                                icon: Icon(
                                  _videoCtrl!.value.isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  // What's New (#11 Clean Summary + Full Notes)
                  if (app.changelog.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      "What's New",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Builder(
                      builder: (context) {
                        final summary = summarizeChangelog(app.changelog);
                        if (summary.isEmpty) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: KadakSurface(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Quick Release Highlights',
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: tokens.textPrimary,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                ...summary.features.map(
                                  (f) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '✨ Feature: $f',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ),
                                ),
                                ...summary.fixes.map(
                                  (f) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '🛠️ Fix: $f',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ),
                                ),
                                ...summary.security.map(
                                  (f) => Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '🔒 Security: $f',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    KadakSurface(
                      padding: const EdgeInsets.all(14),
                      child: MarkdownBody(data: app.changelog),
                    ),
                  ],

                  // Security, Checksum & Permissions (#C15 Zen Minimal Mode respects toggle)
                  if (!tokens.zenMinimalDetails) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Integrity & Permissions',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    KadakSurface(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                app.apkSha256 != null
                                    ? Icons.verified_user_rounded
                                    : Icons.shield_outlined,
                                color: app.apkSha256 != null
                                    ? tokens.success
                                    : tokens.warning,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  app.apkSha256 != null
                                      ? 'Upstream SHA-256 published: ${app.apkSha256!.substring(0, 16)}...'
                                      : 'No upstream SHA-256 published by developer — Android package signature check still runs before install.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Installation requires Android user confirmation via system package installer.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (inspectedPermissions.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: inspectedPermissions
                                  .map(
                                    (perm) => Chip(
                                      label: Text(
                                        perm.replaceFirst(
                                          'android.permission.',
                                          '',
                                        ),
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // Version History + #1 Rollback Vault + #31 Beta Channel Toggle
                  if (!tokens.zenMinimalDetails && app.releases.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Version History',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Row(
                          children: [
                            FilterChip(
                              label: const Text('Beta'),
                              visualDensity: VisualDensity.compact,
                              selected: _includePrereleases,
                              onSelected: (v) =>
                                  setState(() => _includePrereleases = v),
                            ),
                            const SizedBox(width: 4),
                            TextButton.icon(
                              onPressed: () async {
                                final backups = await ref
                                    .read(localDbProvider)
                                    .listVaultBackups(appId: app.id);
                                if (!context.mounted) return;
                                await showModalBottomSheet<void>(
                                  context: context,
                                  builder: (ctx) => Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'APK Rollback Vault',
                                          style: Theme.of(ctx)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                        const SizedBox(height: 8),
                                        if (backups.isEmpty)
                                          const Text(
                                            'No local rollback backups yet. APKs you install are automatically backed up here.',
                                          )
                                        else
                                          ...backups.map(
                                            (b) => ListTile(
                                              leading: Icon(
                                                Icons.history_rounded,
                                                color: tokens.textSecondary,
                                              ),
                                              title: Text(
                                                '${app.name} v${b['version']}',
                                              ),
                                              subtitle: Text(
                                                formatBytes(
                                                  (b['sizeBytes'] as int?) ?? 0,
                                                ),
                                              ),
                                              trailing: FilledButton.tonal(
                                                onPressed: () {
                                                  Navigator.pop(ctx);
                                                  ref
                                                      .read(
                                                        downloadManagerProvider
                                                            .notifier,
                                                      )
                                                      .installVaultApk(
                                                        b['path'] as String,
                                                      );
                                                },
                                                child: const Text('Rollback'),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.history_rounded, size: 17),
                              label: const Text('Vault'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    KadakSurface(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Column(
                        children: app.releases
                            .where(
                              (r) =>
                                  _includePrereleases ||
                                  !r.tagName.toLowerCase().contains('beta') &&
                                      !r.tagName.toLowerCase().contains(
                                        'alpha',
                                      ),
                            )
                            .take(6)
                            .map((rel) {
                              final primaryAsset = rel.assets.isNotEmpty
                                  ? rel.assets.first
                                  : null;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'v${rel.versionName} (${rel.tagName})',
                                ),
                                subtitle: Text(
                                  primaryAsset != null
                                      ? '${primaryAsset.name} • ${formatBytes(primaryAsset.sizeBytes)}'
                                      : 'Source tag (no APK asset)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: primaryAsset != null
                                    ? IconButton(
                                        tooltip: 'Download ${rel.versionName}',
                                        onPressed: () {
                                          ref
                                              .read(
                                                downloadManagerProvider
                                                    .notifier,
                                              )
                                              .enqueueAppDownload(
                                                app,
                                                assetOverride: primaryAsset,
                                              );
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Queued ${primaryAsset.name}',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: Icon(
                                          Icons.download_rounded,
                                          color: tokens.primary,
                                        ),
                                      )
                                    : null,
                              );
                            })
                            .toList(),
                      ),
                    ),
                  ],

                  // About / Full Description
                  if (app.description.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'About',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    KadakSurface(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          MarkdownBody(
                            data: app.description.length > 4500
                                ? '${app.description.substring(0, 4500)}\n\n*...view full README on GitHub.*'
                                : app.description,
                            onTapLink: (_, href, _) {
                              if (href != null) {
                                launchUrl(
                                  Uri.parse(href),
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          Consumer(
                            builder: (context, ref, _) {
                              final streakCtrl = ref.read(
                                streakProvider.notifier,
                              );
                              final guideId = 'app_guide_${app.id}';
                              final streakSlice = ref.watch(
                                streakProvider.select(
                                  (st) => (
                                    studied: st.profile.completedLessonIds
                                        .contains(guideId),
                                    canFreeze: st
                                        .healthEvaluation()
                                        .canUseFreezeToRecover,
                                  ),
                                ),
                              );
                              final studied = streakSlice.studied;
                              return FilledButton.tonalIcon(
                                onPressed: studied
                                    ? null
                                    : () async {
                                        final out = await streakCtrl
                                            .completeQualifyingActivity(
                                              type: QualifyingActivityType
                                                  .appGuide,
                                              activityId: guideId,
                                              title:
                                                  '${app.name} Detailed Guide',
                                              category: 'Open-Source Apps',
                                              applyFreezeIfMissedOneDay:
                                                  streakSlice.canFreeze,
                                            );
                                        if (!context.mounted ||
                                            out.alreadyCompletedActivity) {
                                          return;
                                        }
                                        await Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                StreakCelebrationScreen(
                                                  outcome: out,
                                                ),
                                          ),
                                        );
                                      },
                                icon: Icon(
                                  studied
                                      ? Icons.check_circle_rounded
                                      : Icons.local_fire_department_rounded,
                                ),
                                label: Text(
                                  studied
                                      ? 'App Guide Studied ✓'
                                      : 'Complete App Guide & Count Toward Daily Streak (+30 XP)',
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Reviews
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Reviews (${app.reviewCount})',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      TextButton.icon(
                        onPressed: () => _openReviewDialog(app),
                        icon: const Icon(Icons.rate_review_outlined, size: 18),
                        label: const Text('Write Review'),
                      ),
                    ],
                  ),
                  if (app.reviews.isEmpty)
                    KadakSurface(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        'No reviews yet. Sign in to share the first review for ${app.name}.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  else
                    Column(
                      children: app.reviews
                          .map(
                            (rev) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: KadakSurface(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          rev.displayName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          '${'★' * rev.rating}${'☆' * (5 - rev.rating)}',
                                          style: TextStyle(
                                            color: tokens.warning,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (rev.title.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        rev.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                    if (rev.body.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        rev.body,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),

                  // Similar Apps
                  if (app.similarApps.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Similar Open-Source Apps',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...app.similarApps.map(
                      (sim) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          app: sim,
                          compact: true,
                          onTap: () =>
                              context.push('/app/${sim.id}', extra: sim),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryAction(
    BuildContext context,
    StoreApp app,
    DownloadTaskItem? activeTask,
    InstalledPackageInfo? installed,
    bool hasUpdate,
  ) {
    final tokens = context.tokens;
    // Same branches/actions as before; only the presentation gains
    // SpringPress spring feedback. The inner button is pointer-ignored
    // so the action fires exactly once, from SpringPress.onTap.
    final (
      IconData icon,
      String label,
      VoidCallback action,
      bool tonal,
    ) = _resolvingDownload &&
            activeTask == null &&
            installed == null &&
            !app.downloadAvailable
        ? (
            Icons.downloading_rounded,
            catalogDownloadButtonLabel(app, resolving: true),
            () {},
            true,
          )
        : switch ((
      activeTask?.status,
      installed != null && !hasUpdate,
      app.downloadAvailable,
    )) {
      (DownloadStatus.completed, _, _) when activeTask?.localPath != null => (
        Icons.install_mobile_rounded,
        'Install APK',
        () => ref
            .read(downloadManagerProvider.notifier)
            .installCompletedTask(activeTask!),
        false,
      ),
      (DownloadStatus.downloading, _, _) => (
        Icons.pause_rounded,
        'Pause',
        () => ref
            .read(downloadManagerProvider.notifier)
            .pauseDownload(activeTask!.id),
        true,
      ),
      (DownloadStatus.installing, _, _) => (
        Icons.install_mobile_rounded,
        'Install Ho Raha Hai…',
        () {},
        true,
      ),
      (DownloadStatus.paused, _, _) => (
        Icons.play_arrow_rounded,
        'Resume',
        () => ref
            .read(downloadManagerProvider.notifier)
            .resumeDownload(activeTask!.id),
        false,
      ),
      (_, true, _) => (
        Icons.open_in_new_rounded,
        'Open (v${installed!.versionName})',
        () =>
            ref.read(platformServiceProvider).launchApp(installed.packageName),
        false,
      ),
      (_, _, false) when app.playStoreUrl != null => (
        Icons.shop_rounded,
        catalogDownloadButtonLabel(app, resolveFailed: _resolveFailed),
        () => launchUrl(
          Uri.parse(app.playStoreUrl!),
          mode: LaunchMode.externalApplication,
        ),
        false,
      ),
      (_, _, false) when (app.officialUrl?.isNotEmpty ?? false) => (
        Icons.open_in_browser_rounded,
        catalogDownloadButtonLabel(app, resolveFailed: _resolveFailed),
        () => launchUrl(
          Uri.parse(app.officialUrl!),
          mode: LaunchMode.externalApplication,
        ),
        false,
      ),
      (_, _, false) when app.repoUrl.isNotEmpty => (
        Icons.source_rounded,
        catalogDownloadButtonLabel(app, resolveFailed: _resolveFailed),
        () => launchUrl(
          Uri.parse('${app.repoUrl}/releases'),
          mode: LaunchMode.externalApplication,
        ),
        true,
      ),
      (_, _, false) => (
        Icons.info_outline_rounded,
        'Guide Neeche Dekho',
        () {},
        true,
      ),
      _ => (
        hasUpdate ? Icons.system_update_alt_rounded : Icons.download_rounded,
        hasUpdate
            ? 'Update to v${app.latestVersion}'
            : tokens.premiumColorTheme == PremiumColorTheme.cupertinoStore
            ? 'GET'
            : tokens.premiumColorTheme == PremiumColorTheme.neonArena
            ? 'Install APK'
            : 'Download APK',
        () async {
          final queued = await ref
              .read(downloadManagerProvider.notifier)
              .enqueueAppDownload(app);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                queued
                    ? 'Started downloading ${app.name}...'
                    : 'Is app ka APK app ke andar nahi mila — '
                          'official page se milega.',
              ),
              action: queued
                  ? SnackBarAction(
                      label: 'Queue',
                      onPressed: () => context.go('/downloads'),
                    )
                  : null,
            ),
          );
        },
        false,
      ),
    };
    // v3.8.0: main Download/Install/Update CTA neon system se.
    final button = KadakNeonButton(
      label: label,
      icon: icon,
      onPressed: action,
      variant: tonal
          ? KadakNeonButtonVariant.softGradient
          : KadakNeonButtonVariant.premiumCta,
    );
    return Semantics(
      button: true,
      label: label,
      onTap: action,
      // Phase 7 Neon Pulse main button par + Elastic Bounce tap.
      // Tonal (Pause jaisi) haalat mein pulse nahi — sirf asal
      // main action chamkega.
      child: tonal
          ? ElasticBouncePress(
              onTap: action,
              child: IgnorePointer(child: button),
            )
          : NeonPulse(
              borderRadius: 999,
              child: ElasticBouncePress(
                onTap: action,
                child: IgnorePointer(child: button),
              ),
            ),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Fullscreen screenshot pager. Owns (and disposes) its PageController
/// and caps image decode to the physical screen width instead of
/// decoding full-resolution screenshots into memory.
class _FullscreenScreenshots extends StatefulWidget {
  final List<String> shots;
  final int initialIndex;
  const _FullscreenScreenshots({
    required this.shots,
    required this.initialIndex,
  });

  @override
  State<_FullscreenScreenshots> createState() => _FullscreenScreenshotsState();
}

class _FullscreenScreenshotsState extends State<_FullscreenScreenshots> {
  late final PageController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final decodeWidth = (media.size.width * media.devicePixelRatio).round();
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: PageView.builder(
        controller: _ctrl,
        itemCount: widget.shots.length,
        itemBuilder: (_, idx) => InteractiveViewer(
          child: Center(
            child: CachedNetworkImage(
              cacheManager: KadakImageCacheManager.instance,
              imageUrl: widget.shots[idx],
              fit: BoxFit.contain,
              memCacheWidth: decodeWidth,
              placeholder: (_, _) => const Center(child: KadakLoader(size: 36)),
              errorWidget: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                color: Colors.white54,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
