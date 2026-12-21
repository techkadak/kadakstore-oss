// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/character/character_engine.dart';
import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/anime_character_hero.dart';
import '../../core/widgets/app_icon_avatar.dart';
import '../../core/widgets/glass_surface.dart';

Future<void> _open(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// Credits & Developer page (ui-ref-05): Rohit Saini prominent,
/// Founder & Developer, asal social links, asal version/license.
/// Mockup ke number (v1.0.0 / nakli daave) yahan nahi aate — version
/// PackageInfo se asal installed version hai, na mile toh row hi nahi.
class CreditsDeveloperScreen extends ConsumerWidget {
  const CreditsDeveloperScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final character = ref.watch(characterProvider).currentVariant();
    final anime = tokens.animeTheme;

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('Credits & Developer')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          // Hero: theme scene gradient + character (pin wala hi).
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
                  image: anime?.heroDecorationImage,
                  gradient:
                  anime?.sceneGradient ??
                  LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      tokens.secondary.withValues(alpha: 0.55),
                      tokens.surface,
                      tokens.primary.withValues(alpha: 0.35),
                    ],
                  ),
              border: Border.all(
                color: tokens.primary.withValues(alpha: 0.55),
                width: 1.3,
              ),
              boxShadow: tokens.useGlow
                  ? [
                      BoxShadow(
                        color: tokens.primary.withValues(alpha: 0.28),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : null,
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/images/kadakstore_logo.webp',
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.bolt_rounded,
                                color: tokens.primary,
                                size: 36,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Kadak Store',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        AppConfig.founderName,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w900,
                              height: 1.05,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppConfig.founderRole,
                        style: TextStyle(
                          color: tokens.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tech Kadak — free AI tools, apps aur tech hacks '
                        'simple Hinglish mein.',
                        style: TextStyle(color: tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
                AnimeCharacterHero(variant: character, size: 128),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionTitle('Follow Tech Kadak'),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              children: [
                _LinkTile(
                  icon: Icons.camera_alt_outlined,
                  title: 'Instagram',
                  subtitle: '@techkadak',
                  onTap: () => _open(AppConfig.instagramUrl),
                ),
                _LinkTile(
                  icon: Icons.play_circle_outline_rounded,
                  title: 'YouTube',
                  subtitle: 'Tech Kadak',
                  onTap: () => _open(AppConfig.youtubeUrl),
                ),
                _LinkTile(
                  icon: Icons.send_outlined,
                  title: 'Telegram',
                  subtitle: 'Tech Kadak Official',
                  onTap: () => _open(AppConfig.telegramUrl),
                ),
                _LinkTile(
                  icon: Icons.language_rounded,
                  title: 'Website',
                  subtitle: 'techkadak.github.io',
                  onTap: () => _open(AppConfig.websiteUrl),
                ),
                _LinkTile(
                  icon: Icons.code_rounded,
                  title: 'Source Code',
                  subtitle: 'github.com/techkadak/kadakstore-oss',
                  onTap: () => _open(AppConfig.githubRepoUrl),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionTitle('About KadakStore'),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    final info = snapshot.data;
                    if (info == null || info.version.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return _InfoRow(
                      label: 'Version',
                      value:
                          'v${info.version}'
                          '${info.buildNumber.isNotEmpty ? ' (${info.buildNumber})' : ''}',
                    );
                  },
                ),
                const _InfoRow(label: 'Package', value: AppConfig.packageId),
                const _InfoRow(label: 'License', value: AppConfig.licenseName),
                const _InfoRow(
                  label: 'Developer',
                  value: '${AppConfig.founderName} — ${AppConfig.founderRole}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          KadakSurface(
            padding: const EdgeInsets.all(16),
            borderColor: tokens.success.withValues(alpha: 0.6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_open_rounded, color: tokens.success),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'KadakStore khud open source hai (${AppConfig.licenseName}). '
                    'Har app ka asal developer aur license uski apni '
                    'detail page par dikhta hai — credit hamesha asal '
                    'banane wale ko.',
                    style: TextStyle(color: tokens.textSecondary, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Made with ❤️ by Rohit Saini',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

/// Per-app About & Credits page (ui-ref-04): App Information, Credits
/// aur Acknowledgements sirf asal catalog data se. Jo field confirm
/// nahi (package/version/size/license/developer/source), uski row
/// banti hi nahi.
class AppAboutCreditsScreen extends StatelessWidget {
  final StoreApp app;

  const AppAboutCreditsScreen({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final sourceLabel = switch (app.sourceType) {
      'github' => 'GitHub',
      'fdroid' => 'F-Droid',
      'play' => 'Google Play Store',
      'web' => 'Official Website',
      _ => app.repoUrl.isNotEmpty ? 'GitHub' : null,
    };
    final sourceUrl = app.repoUrl.isNotEmpty
        ? app.repoUrl
        : (app.officialUrl ?? app.homepageUrl ?? app.playStoreUrl);

    final infoRows = <({String label, String value})>[
      if (app.packageName != null && app.packageName!.isNotEmpty)
        (label: 'Package', value: app.packageName!),
      if (app.latestVersion != null && app.latestVersion!.isNotEmpty)
        (label: 'Version', value: 'v${app.latestVersion}'),
      if (app.apkSizeBytes > 0)
        (label: 'APK Size', value: formatBytes(app.apkSizeBytes)),
      if (app.license != null && app.license!.isNotEmpty)
        (label: 'License', value: app.license!),
      if (app.developerName.isNotEmpty)
        (label: 'Developer', value: app.developerName),
      if (sourceLabel != null) (label: 'Source', value: sourceLabel),
      if (app.categoryLabel != null && app.categoryLabel!.isNotEmpty)
        (label: 'Category', value: app.categoryLabel!),
      if (app.releaseDate != null)
        (
          label: 'Release Date',
          value:
              '${app.releaseDate!.day}/${app.releaseDate!.month}/${app.releaseDate!.year}',
        ),
      if (app.minSdk != null)
        (label: 'Minimum Android', value: 'API ${app.minSdk}+'),
      if (app.apkSha256 != null && app.apkSha256!.isNotEmpty)
        (label: 'SHA-256', value: app.apkSha256!),
    ];

    return KadakGradientScaffold(
      appBar: AppBar(title: const Text('About & Credits')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          KadakSurface(
            padding: const EdgeInsets.all(18),
            borderColor: tokens.primary.withValues(alpha: 0.5),
            child: Row(
              children: [
                AppIconAvatar(
                  imageUrl: app.iconUrl,
                  name: app.name,
                  emoji: app.emoji,
                  size: 68,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (app.developerName.isNotEmpty)
                        Text(
                          app.developerName,
                          style: TextStyle(
                            color: tokens.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (app.tagline.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          app.tagline,
                          style: TextStyle(color: tokens.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (infoRows.isNotEmpty) ...[
            const SizedBox(height: 20),
            _SectionTitle('App Information'),
            KadakSurface(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  for (final row in infoRows)
                    _InfoRow(label: row.label, value: row.value),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          _SectionTitle('Credits'),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              children: [
                if (app.developerName.isNotEmpty)
                  _LinkTile(
                    icon: Icons.person_outline_rounded,
                    title: app.developerName,
                    subtitle: 'App developer',
                    onTap: app.developerUrl.isNotEmpty
                        ? () => _open(app.developerUrl)
                        : null,
                  ),
                if (sourceUrl != null && sourceUrl.isNotEmpty)
                  _LinkTile(
                    icon: Icons.code_rounded,
                    title: sourceLabel ?? 'Source',
                    subtitle: sourceUrl,
                    onTap: () => _open(sourceUrl),
                  ),
                _LinkTile(
                  icon: Icons.storefront_outlined,
                  title: 'KadakStore listing',
                  subtitle: 'Tech Kadak dwara chuna aur list kiya gaya',
                  onTap: null,
                ),
              ],
            ),
          ),
          if (app.license != null && app.license!.isNotEmpty) ...[
            const SizedBox(height: 16),
            KadakSurface(
              padding: const EdgeInsets.all(16),
              borderColor: tokens.success.withValues(alpha: 0.6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_open_rounded, color: tokens.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Ye app ${app.license} license ke under open source '
                      'hai. Asal shartein source page par padh sakte ho.',
                      style: TextStyle(
                        color: tokens.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (app.topics.isNotEmpty) ...[
            const SizedBox(height: 20),
            _SectionTitle('Acknowledgements'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final topic in app.topics.take(12))
                  Chip(
                    label: Text(topic),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(
              label,
              style: TextStyle(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _LinkTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            color: tokens.primary.withValues(alpha: 0.14),
            border: Border.all(color: tokens.primary.withValues(alpha: 0.4)),
          ),
          child: Icon(icon, color: tokens.primary, size: 21),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: onTap == null
            ? null
            : Icon(
                Icons.open_in_new_rounded,
                size: 17,
                color: tokens.textSecondary,
              ),
        onTap: onTap,
      ),
    );
  }
}
