import 'package:cached_network_image/cached_network_image.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/glass_surface.dart';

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
    final seed = _app ?? catalog.allKnownApps.where((a) => a.id == widget.appId).firstOrNull;
    if (seed != null) {
      setState(() => _app = seed);
      final detailed = await ref.read(catalogProvider.notifier).loadFullAppDetails(seed);
      if (mounted && detailed != null) {
        setState(() {
          _app = detailed;
          _loadingDetails = false;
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

  void _openFullscreenScreenshot(List<String> shots, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: PageView.builder(
            controller: PageController(initialPage: initialIndex),
            itemCount: shots.length,
            itemBuilder: (_, idx) => InteractiveViewer(
              child: Center(
                child: CachedNetworkImage(imageUrl: shots[idx], fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openReviewDialog(StoreApp app) async {
    final auth = ref.read(authProvider);
    final fbReady = ref.read(firebaseServiceProvider).isReady;
    if (!auth.isSignedIn || (!fbReady && !ref.read(backendApiProvider).isConfigured)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please sign in first to publish a review.'),
            action: SnackBarAction(label: 'Sign In', onPressed: () => context.push('/auth')),
          ),
        );
      }
      return;
    }

    int rating = 5;
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();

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
                      val <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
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
                decoration: const InputDecoration(labelText: 'Your experience'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await ref.read(catalogProvider.notifier).postAppReview(
                      appId: app.id,
                      rating: rating,
                      title: titleCtrl.text.trim(),
                      body: bodyCtrl.text.trim(),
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
  }

  Future<void> _openAddToCollectionSheet(StoreApp app) async {
    final auth = ref.read(authProvider);
    if (!auth.isSignedIn) {
      context.push('/auth');
      return;
    }
    final collections = ref.read(catalogProvider).collections;
    final nameCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Save to Collection', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            for (final col in collections)
              ListTile(
                leading: const Icon(Icons.folder_special_outlined),
                title: Text(col.name),
                subtitle: Text('${col.appIds.length} apps'),
                onTap: () async {
                  await ref.read(catalogProvider.notifier).addAppToUserCollection(col.id, app.id);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(hintText: 'New collection name'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().length < 2) return;
                    final created = await ref.read(catalogProvider.notifier).createUserCollection(nameCtrl.text.trim());
                    if (created != null) {
                      await ref.read(catalogProvider.notifier).addAppToUserCollection(created.id, app.id);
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
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    final tokens = context.tokens;
    final catalog = ref.watch(catalogProvider);
    final downloads = ref.watch(downloadManagerProvider);

    if (app == null) {
      return KadakGradientScaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final isFav = catalog.favoriteIds.contains(app.id);
    final installed = app.packageName != null ? catalog.installedPackages[app.packageName!] : null;
    final hasUpdate = installed != null &&
        app.latestVersion != null &&
        compareSemVer(app.latestVersion!, installed.versionName) > 0;
    final activeTask = downloads.where((t) => t.appId == app.id).firstOrNull;
    final inspectedPermissions = (activeTask?.detectedPermissions.isNotEmpty == true)
        ? activeTask!.detectedPermissions
        : app.permissions;

    return KadakGradientScaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            title: Text(app.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: 'Save to collection',
                onPressed: () => _openAddToCollectionSheet(app),
                icon: const Icon(Icons.playlist_add_rounded),
              ),
              IconButton(
                tooltip: 'Favorite',
                onPressed: () => ref.read(catalogProvider.notifier).toggleFavorite(app.id),
                icon: Icon(
                  isFav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: isFav ? tokens.primary : null,
                ),
              ),
              IconButton(
                tooltip: 'Share',
                onPressed: () => Share.share('${app.name} — Open-Source Android App\n${app.repoUrl}'),
                icon: const Icon(Icons.share_rounded),
              ),
            ],
          ),
          if (_loadingDetails)
            const SliverToBoxAdapter(child: LinearProgressIndicator(minHeight: 2)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Summary Card
                  KadakSurface(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppIconAvatar(
                              imageUrl: app.iconUrl,
                              name: app.name,
                              size: 74,
                              heroTag: 'app-icon-${app.id}',
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    app.name,
                                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    app.developerName,
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: tokens.primary),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    app.fullName,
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
                            _StatBadge(icon: Icons.star_rounded, label: '${formatCompactCount(app.stars)} Stars', color: tokens.warning),
                            _StatBadge(icon: Icons.call_split_rounded, label: '${formatCompactCount(app.forks)} Forks', color: tokens.secondary),
                            if (app.license != null)
                              _StatBadge(icon: Icons.gavel_rounded, label: app.license!, color: tokens.primary),
                            if (app.apkSizeBytes > 0)
                              _StatBadge(icon: Icons.sd_storage_rounded, label: formatBytes(app.apkSizeBytes), color: tokens.accent),
                            if (app.minSdk != null)
                              _StatBadge(icon: Icons.android_rounded, label: 'API ${app.minSdk}+', color: tokens.success),
                            if (app.latestVersion != null)
                              _StatBadge(icon: Icons.sell_outlined, label: 'v${app.latestVersion}', color: tokens.primary),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Primary Download / Install / Open Action Bar
                        Row(
                          children: [
                            Expanded(
                              child: _buildPrimaryAction(context, app, activeTask, installed, hasUpdate),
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
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: () => launchUrl(Uri.parse(app.repoUrl), mode: LaunchMode.externalApplication),
                              icon: const Icon(Icons.code_rounded, size: 18),
                              label: const Text('GitHub'),
                            ),
                          ],
                        ),
                        if (activeTask != null &&
                            (activeTask.status == DownloadStatus.downloading ||
                                activeTask.status == DownloadStatus.verifying)) ...[
                          const SizedBox(height: 12),
                          LinearProgressIndicator(
                            value: activeTask.status == DownloadStatus.verifying ? null : activeTask.progress,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            activeTask.status == DownloadStatus.verifying
                                ? 'Verifying SHA-256 & APK signature...'
                                : '${(activeTask.progress * 100).toStringAsFixed(0)}% • ${formatBytes(activeTask.speedBytesPerSec.round())}/s',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Screenshots Gallery
                  if (app.screenshots.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('Screenshots', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 250,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: app.screenshots.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, idx) => GestureDetector(
                          onTap: () => _openFullscreenScreenshot(app.screenshots, idx),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(tokens.cardRadius * 0.8),
                            child: CachedNetworkImage(
                              imageUrl: app.screenshots[idx],
                              height: 250,
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) => const SizedBox.shrink(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],

                  // Video Preview when real video exists
                  if (_videoReady && _videoCtrl != null) ...[
                    const SizedBox(height: 20),
                    Text('Video Preview', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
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
                                    _videoCtrl!.value.isPlaying ? _videoCtrl!.pause() : _videoCtrl!.play();
                                  });
                                },
                                icon: Icon(_videoCtrl!.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  // What's New
                  if (app.changelog.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text("What's New", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    KadakSurface(
                      padding: const EdgeInsets.all(14),
                      child: MarkdownBody(data: app.changelog),
                    ),
                  ],

                  // Security, Checksum & Permissions
                  const SizedBox(height: 20),
                  Text('Integrity & Permissions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  KadakSurface(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              app.apkSha256 != null ? Icons.verified_user_rounded : Icons.shield_outlined,
                              color: app.apkSha256 != null ? tokens.success : tokens.warning,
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
                                .map((perm) => Chip(
                                      label: Text(
                                        perm.replaceFirst('android.permission.', ''),
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ))
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Version History
                  if (app.releases.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('Version History', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    KadakSurface(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: Column(
                        children: app.releases.take(6).map((rel) {
                          final primaryAsset = rel.assets.isNotEmpty ? rel.assets.first : null;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text('v${rel.versionName} (${rel.tagName})'),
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
                                      ref.read(downloadManagerProvider.notifier).enqueueAppDownload(
                                            app,
                                            assetOverride: primaryAsset,
                                          );
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Queued ${primaryAsset.name}')),
                                      );
                                    },
                                    icon: Icon(Icons.download_rounded, color: tokens.primary),
                                  )
                                : null,
                          );
                        }).toList(),
                      ),
                    ),
                  ],

                  // About / Full Description
                  if (app.description.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('About', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    KadakSurface(
                      padding: const EdgeInsets.all(14),
                      child: MarkdownBody(
                        data: app.description.length > 4500
                            ? '${app.description.substring(0, 4500)}\n\n*...view full README on GitHub.*'
                            : app.description,
                        onTapLink: (_, href, _) {
                          if (href != null) launchUrl(Uri.parse(href), mode: LaunchMode.externalApplication);
                        },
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
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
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
                      children: app.reviews.map((rev) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: KadakSurface(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(rev.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  Text('${'★' * rev.rating}${'☆' * (5 - rev.rating)}', style: TextStyle(color: tokens.warning)),
                                ],
                              ),
                              if (rev.title.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(rev.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                              ],
                              if (rev.body.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(rev.body, style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ],
                          ),
                        ),
                      )).toList(),
                    ),

                  // Similar Apps
                  if (app.similarApps.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text('Similar Open-Source Apps', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    ...app.similarApps.map(
                      (sim) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          app: sim,
                          compact: true,
                          onTap: () => context.push('/app/${sim.id}', extra: sim),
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
    if (activeTask?.status == DownloadStatus.completed && activeTask?.localPath != null) {
      return FilledButton.icon(
        onPressed: () => ref.read(downloadManagerProvider.notifier).installCompletedTask(activeTask!),
        icon: const Icon(Icons.install_mobile_rounded),
        label: const Text('Install APK'),
      );
    }
    if (activeTask?.status == DownloadStatus.downloading) {
      return FilledButton.tonalIcon(
        onPressed: () => ref.read(downloadManagerProvider.notifier).pauseDownload(activeTask!.id),
        icon: const Icon(Icons.pause_rounded),
        label: const Text('Pause'),
      );
    }
    if (activeTask?.status == DownloadStatus.paused) {
      return FilledButton.icon(
        onPressed: () => ref.read(downloadManagerProvider.notifier).resumeDownload(activeTask!.id),
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Resume'),
      );
    }
    if (installed != null && !hasUpdate) {
      return FilledButton.icon(
        onPressed: () => ref.read(platformServiceProvider).launchApp(installed.packageName),
        icon: const Icon(Icons.open_in_new_rounded),
        label: Text('Open (v${installed.versionName})'),
      );
    }
    if (!app.downloadAvailable) {
      if (app.playStoreUrl != null) {
        return FilledButton.icon(
          onPressed: () => launchUrl(Uri.parse(app.playStoreUrl!), mode: LaunchMode.externalApplication),
          icon: const Icon(Icons.shop_rounded),
          label: const Text('Get on Play Store'),
        );
      }
      return FilledButton.tonalIcon(
        onPressed: () => launchUrl(Uri.parse('${app.repoUrl}/releases'), mode: LaunchMode.externalApplication),
        icon: const Icon(Icons.source_rounded),
        label: const Text('View Releases'),
      );
    }
    return FilledButton.icon(
      onPressed: () {
        ref.read(downloadManagerProvider.notifier).enqueueAppDownload(app);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Started downloading ${app.name}...'),
            action: SnackBarAction(label: 'Queue', onPressed: () => context.go('/downloads')),
          ),
        );
      },
      icon: Icon(hasUpdate ? Icons.system_update_alt_rounded : Icons.download_rounded),
      label: Text(hasUpdate ? 'Update to v${app.latestVersion}' : 'Download APK'),
    );
  }
}

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatBadge({required this.icon, required this.label, required this.color});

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
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
