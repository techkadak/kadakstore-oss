// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../character/character_engine.dart';
import '../config/app_config.dart';
import '../logic/nav_logic.dart';
import '../theme/kadak_theme.dart';
import 'anime_character_hero.dart';
import 'kadak_animation_styles.dart';

class KadakDrawerAction {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const KadakDrawerAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

/// Side drawer (ui-ref-14, Phase 4). Sirf asal section ke item hain:
/// Security/Language/Pro card nahi hai kyunki woh feature asal mein
/// nahi hain. Purane expandable dock ke saare action "Aur Features"
/// mein bache hain, isliye kuch khoya nahi.
class KadakDrawer extends ConsumerWidget {
  final int currentBranch;
  final int activeDownloadCount;
  final ValueChanged<int> onSelectBranch;
  final ValueChanged<String> onOpenList;
  final ValueChanged<String> onOpenRoute;
  final List<KadakDrawerAction> extraActions;

  const KadakDrawer({
    super.key,
    required this.currentBranch,
    required this.activeDownloadCount,
    required this.onSelectBranch,
    required this.onOpenList,
    required this.onOpenRoute,
    this.extraActions = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final character = ref.watch(characterProvider).currentVariant();
    final anime = tokens.animeTheme;
    final width = MediaQuery.sizeOf(context).width;

    void closeThen(VoidCallback action) {
      Navigator.of(context).pop();
      action();
    }

    Widget menuItem({
      required IconData icon,
      required String label,
      required VoidCallback onTap,
      bool selected = false,
      int badgeCount = 0,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        child: Material(
          color: selected
              ? tokens.primary.withValues(alpha: 0.20)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => closeThen(onTap),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: selected
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: tokens.primary.withValues(alpha: 0.65),
                      ),
                    )
                  : null,
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 23,
                    color: selected ? tokens.primary : tokens.textPrimary,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: selected
                            ? FontWeight.w900
                            : FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  if (badgeCount > 0)
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 22,
                        minHeight: 20,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tokens.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeCount > 99 ? '99+' : '$badgeCount',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: tokens.accent.computeLuminance() > 0.55
                              ? Colors.black
                              : Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Drawer(
      width: width < 400 ? width * 0.88 : 350,
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tokens.bgTop, tokens.surface, tokens.bgBottom],
          ),
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
          border: Border(
            right: BorderSide(color: tokens.primary.withValues(alpha: 0.45)),
          ),
        ),
        child: SafeArea(
          // Phase 7 Smooth Slide drawer khulne par.
          child: SmoothSlide(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                // Header: logo + naam + hero character.
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 10, 6),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Image.asset(
                          'assets/images/kadakstore_logo.webp',
                          width: 46,
                          height: 46,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.bolt_rounded,
                            color: tokens.primary,
                            size: 38,
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kadak Store',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            Text(
                              'by Tech Kadak',
                              style: TextStyle(color: tokens.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      AnimeCharacterHero(variant: character, size: 62),
                      IconButton(
                        tooltip: 'Band karo',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                // Founder card -> Credits & Developer page.
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => closeThen(() => onOpenRoute('/credits')),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          image: anime?.heroDecorationImage,
                          gradient:
                              anime?.sceneGradient ??
                              LinearGradient(
                                colors: [
                                  tokens.secondary.withValues(alpha: 0.45),
                                  tokens.surfaceAlt,
                                  tokens.primary.withValues(alpha: 0.28),
                                ],
                              ),
                          border: Border.all(
                            color: tokens.primary.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: tokens.primary.withValues(
                                alpha: 0.25,
                              ),
                              child: Text(
                                'R',
                                style: TextStyle(
                                  color: tokens.primary,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    AppConfig.founderName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                  Text(
                                    AppConfig.founderRole,
                                    style: TextStyle(
                                      color: tokens.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: tokens.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                menuItem(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  selected: currentBranch == KadakBranches.apps,
                  onTap: () => onSelectBranch(KadakBranches.apps),
                ),
                menuItem(
                  icon: Icons.grid_view_rounded,
                  label: 'All Apps',
                  onTap: () => onOpenList(KadakAppListKind.allApps),
                ),
                menuItem(
                  icon: Icons.layers_outlined,
                  label: 'Categories',
                  selected: currentBranch == KadakBranches.categories,
                  onTap: () => onSelectBranch(KadakBranches.categories),
                ),
                menuItem(
                  icon: Icons.star_outline_rounded,
                  label: "Editor's Picks",
                  onTap: () => onOpenList(KadakAppListKind.editorsPicks),
                ),
                menuItem(
                  icon: Icons.local_fire_department_outlined,
                  label: 'Trending Apps',
                  onTap: () => onOpenList(KadakAppListKind.trending),
                ),
                menuItem(
                  icon: Icons.search_rounded,
                  label: 'Search',
                  selected: currentBranch == KadakBranches.search,
                  onTap: () => onSelectBranch(KadakBranches.search),
                ),
                menuItem(
                  icon: Icons.download_outlined,
                  label: 'Downloads',
                  selected: currentBranch == KadakBranches.downloads,
                  badgeCount: activeDownloadCount,
                  onTap: () => onSelectBranch(KadakBranches.downloads),
                ),
                menuItem(
                  icon: Icons.language_rounded,
                  label: 'Miku Browser',
                  selected: currentBranch == KadakBranches.browser,
                  onTap: () => onSelectBranch(KadakBranches.browser),
                ),
                menuItem(
                  icon: Icons.cleaning_services_outlined,
                  label: 'Phone Cleaner',
                  selected: currentBranch == KadakBranches.cleaner,
                  onTap: () => onSelectBranch(KadakBranches.cleaner),
                ),
                menuItem(
                  icon: Icons.bookmark_border_rounded,
                  label: 'Bookmarks',
                  onTap: () => onOpenList(KadakAppListKind.bookmarks),
                ),
                menuItem(
                  icon: Icons.local_fire_department_rounded,
                  label: 'Streak & Learn',
                  selected: currentBranch == KadakBranches.streak,
                  onTap: () => onSelectBranch(KadakBranches.streak),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    'More',
                    style: TextStyle(
                      color: tokens.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: _MoreTile(
                          icon: Icons.settings_outlined,
                          label: 'Settings',
                          selected: currentBranch == KadakBranches.settings,
                          onTap: () => closeThen(
                            () => onSelectBranch(KadakBranches.settings),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MoreTile(
                          icon: Icons.info_outline_rounded,
                          label: 'About',
                          onTap: () => closeThen(() => onOpenRoute('/credits')),
                        ),
                      ),
                    ],
                  ),
                ),
                if (extraActions.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Text(
                      'Aur Features',
                      style: TextStyle(
                        color: tokens.primary,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  for (final action in extraActions)
                    menuItem(
                      icon: action.icon,
                      label: action.label,
                      onTap: action.onTap,
                    ),
                ],
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    'Follow Us',
                    style: TextStyle(
                      color: tokens.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FollowChip(
                        icon: Icons.camera_alt_outlined,
                        label: 'Instagram',
                        onTap: () => _openExternal(AppConfig.instagramUrl),
                      ),
                      _FollowChip(
                        icon: Icons.play_circle_outline_rounded,
                        label: 'YouTube',
                        onTap: () => _openExternal(AppConfig.youtubeUrl),
                      ),
                      _FollowChip(
                        icon: Icons.send_outlined,
                        label: 'Telegram',
                        onTap: () => _openExternal(AppConfig.telegramUrl),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Theme row: asal chuna theme, tap par Settings.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Material(
                    color: tokens.surfaceAlt.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => closeThen(
                        () => onSelectBranch(KadakBranches.settings),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.palette_outlined,
                              color: tokens.secondary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Theme',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    anime != null
                                        ? '${anime.label} • ${tokens.premiumColorTheme.label}'
                                        : tokens.premiumColorTheme.label,
                                    style: TextStyle(
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 30,
                              height: 30,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(9),
                                gradient: LinearGradient(
                                  colors: [tokens.primary, tokens.secondary],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: tokens.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Center(
                  child: Text(
                    'Made with ❤️ by Rohit Saini',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openExternal(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class _MoreTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _MoreTile({
    required this.icon,
    required this.label,
    this.selected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: selected
          ? tokens.primary.withValues(alpha: 0.20)
          : tokens.surfaceAlt.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? tokens.primary.withValues(alpha: 0.65)
                  : tokens.border.withValues(alpha: 0.6),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? tokens.primary : tokens.textPrimary),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FollowChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _FollowChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ActionChip(
      avatar: Icon(icon, size: 17, color: tokens.primary),
      label: Text(label),
      onPressed: onTap,
    );
  }
}
