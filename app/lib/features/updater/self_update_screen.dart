// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/widgets/kadak_neon_button.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_config.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/widgets/kadak_empty_state.dart';
import 'package:url_launcher/url_launcher.dart';

class SelfUpdateScreen extends ConsumerWidget {
  const SelfUpdateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(selfUpdaterProvider);
    final tokens = context.tokens;

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('In-App Updates')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          (MediaQuery.sizeOf(context).width - 760).clamp(
                32.0,
                double.infinity,
              ) /
              2,
          10,
          (MediaQuery.sizeOf(context).width - 760).clamp(
                32.0,
                double.infinity,
              ) /
              2,
          40,
        ),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.system_security_update_good_rounded,
                      size: 34,
                      color: tokens.secondary,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KadakStore OSS v${state.currentVersion} (${state.currentBuildNumber})',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Channel: ${state.isPlayStoreBuild ? 'Google Play In-App Updates' : 'GitHub Releases (${AppConfig.githubOwner}/${AppConfig.githubRepo})'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Package ID: ${AppConfig.packageId}\nUpdates preserve your signing key and install seamlessly in-place.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  onPressed: state.checking
                      ? null
                      : () => ref
                            .read(selfUpdaterProvider.notifier)
                            .checkForUpdates(force: true),
                  icon: state.checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh_rounded),
                  label: const Text('Check GitHub Releases Now'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (state.isPlayStoreBuild &&
              state.playUpdate?.updateAvailable == true)
            KadakSurface(
              padding: const EdgeInsets.all(18),
              borderColor: tokens.primary.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Google Play Update Available',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Build ${state.playUpdate?.availableVersionCode} is ready via Google Play Store.',
                  ),
                  const SizedBox(height: 12),
                  KadakNeonButton(
                    label: 'Start Play In-App Update',
                    icon: Icons.system_update_rounded,
                    onPressed: () => ref
                        .read(platformServiceProvider)
                        .startPlayUpdate(immediate: false),
                  ),
                ],
              ),
            ),

          if (state.hasGithubUpdate && state.availableUpdate != null)
            KadakSurface(
              padding: const EdgeInsets.all(18),
              borderColor: state.availableUpdate!.isMandatory
                  ? tokens.danger.withValues(alpha: 0.6)
                  : tokens.primary.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Release v${state.availableUpdate!.latestVersion}',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (state.availableUpdate!.isMandatory)
                        Chip(
                          label: const Text('CRITICAL'),
                          backgroundColor: tokens.danger.withValues(alpha: 0.2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${updateSizeLabel(state.availableUpdate!.apkSizeBytes) != null ? 'Size: ${updateSizeLabel(state.availableUpdate!.apkSizeBytes)} • ' : ''}${state.availableUpdate!.apkSha256 != null ? 'SHA-256 published' : 'Signed APK'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Kya Naya Hai 🔥',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (parseWhatsNew(
                    state.availableUpdate!.releaseNotes,
                  ).isEmpty)
                    const Text(
                      'Is release ke notes yahan nahi aaye — asal '
                      'jaankari GitHub release page par hai.',
                    )
                  else
                    MarkdownBody(data: state.availableUpdate!.releaseNotes),
                  const SizedBox(height: 16),
                  if (state.downloading) ...[
                    LinearProgressIndicator(value: state.downloadProgress),
                    const SizedBox(height: 6),
                    Text(
                      '${(state.downloadProgress * 100).toStringAsFixed(0)}% downloading & verifying checksum...',
                    ),
                  ] else
                    SizedBox(
                      width: double.infinity,
                      child: KadakNeonButton(
                        label: 'Download, Verify SHA-256 & Install',
                        icon: Icons.download_for_offline_rounded,
                        variant: KadakNeonButtonVariant.premiumCta,
                        onPressed: () => ref
                            .read(selfUpdaterProvider.notifier)
                            .downloadAndInstallGithubUpdate(),
                      ),
                    ),
                ],
              ),
            )
          else if (!state.checking && state.error == null)
            KadakSurface(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: tokens.success),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'You are running the latest version of KadakStore OSS.',
                    ),
                  ),
                ],
              ),
            ),

          if (state.error != null) ...[
            const SizedBox(height: 12),
            KadakEmptyState(
              kind: KadakEmptyKind.releaseNotFound,
              detail: state.error,
              compact: true,
              actionLabelOverride: 'GitHub Release Page Kholo',
              onAction: () => launchUrl(
                Uri.parse('${AppConfig.githubRepoUrl}/releases/latest'),
                mode: LaunchMode.externalApplication,
              ),
              secondaryLabel: 'Phir Check Karo',
              onSecondary: state.checking
                  ? null
                  : () => ref
                        .read(selfUpdaterProvider.notifier)
                        .checkForUpdates(force: true),
            ),
          ],
        ],
      ),
    );
  }
}
