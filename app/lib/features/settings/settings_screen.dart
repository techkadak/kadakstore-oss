import '../../core/widgets/kadak_neon_button.dart';
import 'dart:async';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/config/app_config.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/responsive/kadak_performance_mode.dart';
import '../../core/responsive/kadak_responsive_tokens.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import '../../core/widgets/headline_ticker.dart';
import '../../core/widgets/kadak_bottom_nav.dart';
import '../../core/theme/theme_models.dart';
import '../../core/widgets/glass_surface.dart';
import '../../core/widgets/social_promo_popup.dart';
import '../admin/owner_admin_service.dart';
import '../font_picker/font_picker_screen.dart';
import '../member_card/dp_provider.dart';
import '../member_card/member_card.dart';
import '../streak/models/streak_models.dart';
import '../streak/providers/streak_provider.dart';
import '../streak/widgets/kadak_mascot_widget.dart';
import '../../core/widgets/kadak_animation_styles.dart';
import 'animation_sound_settings.dart';
import 'effects_settings.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  int _apkStorageBytes = 0;
  Map<String, dynamic>? _shizukuStatus;
  bool _showOwnerPanel = false;
  StreamSubscription<void>? _ownerAuthSub;

  @override
  void initState() {
    super.initState();
    _refreshStorage();
    _refreshShizuku();
    _watchOwnerPanel();
  }

  @override
  void dispose() {
    _ownerAuthSub?.cancel();
    super.dispose();
  }

  // Owner entry Firebase auth par hai, backend authProvider par nahi —
  // Firebase init + auth change dono par entry dobara decide karo,
  // warna owner ko entry dikhegi hi nahi (ya sign-out ke baad bhi dikhegi).
  Future<void> _watchOwnerPanel() async {
    final service = OwnerAdminService();
    await service.ownerGate();
    if (!mounted) return;
    void refresh() {
      final show = service.isCurrentUserOwner;
      if (mounted && show != _showOwnerPanel) {
        setState(() => _showOwnerPanel = show);
      }
    }

    refresh();
    _ownerAuthSub ??= service.authChanges().skip(1).listen((_) => refresh());
  }

  Future<void> _refreshShizuku() async {
    final status = await ref.read(platformServiceProvider).shizukuStatus();
    if (mounted) setState(() => _shizukuStatus = status);
  }

  Future<void> _refreshStorage() async {
    final bytes = await ref.read(localDbProvider).getApkStorageBytes();
    if (mounted) setState(() => _apkStorageBytes = bytes);
  }

  Future<void> _editBackendUrlDialog(String current) async {
    final ctrl = TextEditingController(text: current);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend Server URL'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'https://your-kadakstore-api.onrender.com',
            labelText: 'API Base URL',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await ref
                  .read(settingsProvider.notifier)
                  .updateSettings(backendBaseUrl: ctrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              ref.read(catalogProvider.notifier).refreshFeed();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _editGithubPatDialog() async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('GitHub Personal Access Token'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Stored encrypted in Android Keystore. Increases GitHub API limit from 60 to 5,000 req/hr.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'ghp_... / github_pat_...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(settingsProvider.notifier).setGithubPat(null);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Clear Token'),
          ),
          KadakNeonButton(
            label: 'Save Token',
            icon: Icons.key_rounded,
            onPressed: () async {
              await ref
                  .read(settingsProvider.notifier)
                  .setGithubPat(ctrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              ref.read(catalogProvider.notifier).refreshFeed();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(settingsProvider);
    final auth = ref.watch(authProvider);
    final updater = ref.watch(selfUpdaterProvider);
    final ghRate = ref.watch(githubApiProvider).rateLimit;
    final tokens = context.tokens;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          KadakInsets.bottomContentPadding(context),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(
              'Settings & Hub',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),

          // v3.8.0 R5: OWNER ADMIN PANEL sabse upar — sirf verified
          // owner ko dikhta hai; non-owner/guest ko koi nishaan nahi.
          // Gate/auth logic bilkul nahi badla (_watchOwnerPanel wahi).
          if (_showOwnerPanel || auth.user?.isAdmin == true) ...[
            KadakSurface(
              padding: const EdgeInsets.all(14),
              borderColor: tokens.glowColor.withValues(alpha: 0.55),
              child: Column(
                children: [
                  if (_showOwnerPanel)
                    Semantics(
                      button: true,
                      label: 'OWNER ADMIN PANEL, Owner Control Center',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context.push('/owner-admin'),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      tokens.gradientStart,
                                      tokens.gradientEnd,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.workspace_premium_rounded,
                                  color: tokens.onAccent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'OWNER ADMIN PANEL',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                          ),
                                    ),
                                    Text(
                                      'Owner Control Center',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_showOwnerPanel)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.workspace_premium_rounded,
                        color: tokens.glowColor,
                      ),
                      title: const Text('Featured App + Headline 👑'),
                      subtitle: const Text(
                        'Sponsored app + custom ticker headline',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/owner-admin/promo'),
                    ),
                  if (auth.user?.isAdmin == true)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.admin_panel_settings_rounded,
                        color: tokens.textSecondary,
                      ),
                      title: const Text('Developer / Admin Console'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/admin'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Account Card
          KadakSurface(
            padding: const EdgeInsets.all(14),
            onTap: () => context.push('/auth'),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => showDpPicker(context, ref),
                  child: Stack(
                    children: [
                      KadakAvatar(
                        radius: 24,
                        avatarUrl: auth.user?.avatarUrl,
                        backgroundColor: tokens.secondary.withValues(
                          alpha: 0.18,
                        ),
                        iconColor: tokens.secondary,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: tokens.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.camera_alt_rounded,
                            size: 11,
                            color: tokens.bgTop,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.isSignedIn
                            ? auth.user!.displayName
                            : 'Guest Mode (Tap to Sign In)',
                        maxLines: 2,
                        softWrap: true,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        auth.isSignedIn
                            ? '@${auth.user!.username} • Cloud Sync Active'
                            : 'Sync favorites, collections, reviews & theme settings',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),

          const SizedBox(height: 14),
          // Kadak Member Card (ID section) — tap for 3D preview
          Builder(
            builder: (context) {
              final card = ref.watch(memberCardProvider);
              if (card == null) {
                // First visit: guest card banta hai, naam baad mein badal sakte ho.
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  ref
                      .read(memberCardProvider.notifier)
                      .ensureCard(
                        name: auth.isSignedIn
                            ? auth.user!.displayName
                            : 'Guest',
                        isGuest: !auth.isSignedIn,
                      );
                });
                return const SizedBox.shrink();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.badge_rounded, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Mera Kadak Card',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      Text(
                        card.memberId,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MemberCardPreviewScreen(),
                      ),
                    ),
                    child: KadakMemberCard3D(data: card, interactive: false),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Card par tap karo — 3D mein ghuma kar preview dekho 🎴',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 14),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ListTile(
              leading: Icon(
                Icons.font_download_rounded,
                color: tokens.textSecondary,
              ),
              title: const Text('App Font'),
              subtitle: Text(
                '${prefs.theme.fontFamily.label} • ${FontFamilyChoice.values.length} fonts, preview ke saath',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FontPickerScreen()),
              ),
            ),
          ),

          const SizedBox(height: 10),
          Builder(
            builder: (context) {
              final st = ref.watch(streakProvider);
              final p = st.profile;
              final eval = st.healthEvaluation();
              final badge = StreakAchievementDef.all
                  .where((b) => b.id == p.selectedBadge)
                  .firstOrNull;
              return KadakSurface(
                padding: const EdgeInsets.all(14),
                onTap: () => context.push('/streak/profile'),
                child: Row(
                  children: [
                    KadakMascotWidget(
                      variant: p.mascotVariant,
                      animState: KadakMascotAnimState.idleBreathing,
                      skinId: p.activeSkin,
                      frameId: p.activeFrame,
                      size: 52,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${eval.displayStreak}d Streak • ${p.currentTitle} • Lvl ${p.currentLevel}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            '${p.totalXP} XP • ${p.unlockedAchievementCount} Badges${badge != null ? ' • ${badge.title}' : ''}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: Color(0xFFFF7A00),
                    ),
                  ],
                ),
              );
            },
          ),

          const SizedBox(height: 16),
          _SectionTitle('Appearance & Motion'),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.auto_awesome_rounded,
                    color: tokens.glowColor,
                  ),
                  title: const Text('Character Themes — poora UI'),
                  subtitle: Text(
                    prefs.theme.characterTheme == null
                        ? 'Purple • Red • Silver • Blue — character chuno'
                        : '${prefs.theme.characterTheme!.displayName} on hai ✨',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/character-themes'),
                ),
                ListTile(
                  leading: Icon(
                    Icons.palette_rounded,
                    color: tokens.textSecondary,
                  ),
                  title: const Text('Theme Studio'),
                  subtitle: Text(
                    '${PremiumColorTheme.values.length} colour theme + 4 frozen winter look • ${prefs.theme.premiumColorTheme.label}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/theme-studio'),
                ),
                ListTile(
                  leading: Icon(
                    Icons.face_retouching_natural_rounded,
                    color: tokens.textSecondary,
                  ),
                  title: const Text('Character Center'),
                  subtitle: const Text('Daily anime hero • 7 din, 7 style'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/character-center'),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.motion_photos_off_rounded),
                  title: const Text('Reduce Animations'),
                  subtitle: const Text(
                    'Accessibility & battery-saving motion mode',
                  ),
                  value:
                      prefs.theme.animationIntensity ==
                      AnimationIntensity.reduced,
                  onChanged: (v) {
                    ref
                        .read(settingsProvider.notifier)
                        .updateThemeTransform(
                          (c) => c.copyWith(
                            animationIntensity: v
                                ? AnimationIntensity.reduced
                                : AnimationIntensity.expressive,
                          ),
                        );
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.play_circle_outline_rounded),
                  title: const Text('Intro Animation'),
                  subtitle: const Text(
                    'K Morph opening animation — awaaz sirf Sound ON ho tab',
                  ),
                  value: prefs.showIntroAnimation,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .updateSettings(showIntroAnimation: v),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.vibration_rounded),
                  title: const Text('Haptic Feedback'),
                  value: prefs.hapticFeedback,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .updateSettings(hapticFeedback: v),
                ),
                ListTile(
                  leading: Icon(
                    Icons.speed_rounded,
                    color: tokens.textSecondary,
                  ),
                  title: const Text('Performance Mode'),
                  subtitle: Text(prefs.performanceMode.description),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: KadakPerformanceMode.values.map((mode) {
                        return ChoiceChip(
                          label: Text(mode.label),
                          selected: prefs.performanceMode == mode,
                          onSelected: (_) => ref
                              .read(settingsProvider.notifier)
                              .updateSettings(performanceMode: mode),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                ListTile(
                  leading: Icon(
                    Icons.volume_up_rounded,
                    color: tokens.textSecondary,
                  ),
                  title: const Text('Streak Sound & Audio Settings'),
                  subtitle: const Text(
                    'UI SFX, Mascot voices, BGM & sound library preview',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/streak/sound'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _SectionTitle('Themes & Designs'),
          KadakSurface(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Winter Frozen ❄️',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${prefs.theme.winterVariant.label} — ${prefs.theme.winterVariant.description}. '
                  'Chunte hi winter theme on ho jayega.',
                  style: TextStyle(color: tokens.textSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: WinterVariant.values.map((variant) {
                    return ChoiceChip(
                      label: Text('❄️ ${variant.label}'),
                      selected:
                          prefs.theme.premiumColorTheme ==
                              PremiumColorTheme.winterWonderland &&
                          prefs.theme.winterVariant == variant,
                      onSelected: (_) => ref
                          .read(settingsProvider.notifier)
                          .updateThemeTransform(
                            (c) => c.copyWith(
                              premiumColorTheme:
                                  PremiumColorTheme.winterWonderland,
                              winterVariant: variant,
                              characterTheme: () => null,
                            ),
                          ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Card Animation ✨',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${prefs.theme.cardAnimationStyle.label} — '
                  '${prefs.theme.cardAnimationStyle.description}. '
                  'Chunte hi saare app cards par laagu, restart ke '
                  'baad bhi wahi rahega.',
                  style: TextStyle(color: tokens.textSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: CardAnimationStyle.values.map((style) {
                    return ChoiceChip(
                      label: Text(style.label),
                      selected: prefs.theme.cardAnimationStyle == style,
                      onSelected: (_) => ref
                          .read(settingsProvider.notifier)
                          .updateThemeTransform(
                            (c) => c.copyWith(cardAnimationStyle: style),
                          ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Navigation Design (${NavDesign.values.length})',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  '${prefs.theme.navDesign.label} — ${prefs.theme.navDesign.description}. '
                  'Chunte hi turant laagu hoga.',
                  style: TextStyle(color: tokens.textSecondary),
                ),
                const SizedBox(height: 8),
                // Live preview: asal bottom nav, chuna design mein.
                // Theme badalte hi Particle Burst yahin phootta hai.
                ParticleBurst(
                  trigger:
                      '${prefs.theme.premiumColorTheme.name}-${prefs.theme.animeTheme?.name}-${prefs.theme.navDesign.name}',
                  child: IgnorePointer(
                    child: KadakBottomNav(
                      currentIndex: 0,
                      onSelect: (_) {},
                      destinations: const [
                        KadakNavDestination(
                          icon: Icons.home_outlined,
                          activeIcon: Icons.home_rounded,
                          label: 'Apps',
                        ),
                        KadakNavDestination(
                          icon: Icons.grid_view_outlined,
                          activeIcon: Icons.grid_view_rounded,
                          label: 'Categories',
                        ),
                        KadakNavDestination(
                          icon: Icons.language_outlined,
                          activeIcon: Icons.language_rounded,
                          label: 'Browser',
                        ),
                        KadakNavDestination(
                          icon: Icons.cleaning_services_outlined,
                          activeIcon: Icons.cleaning_services_rounded,
                          label: 'Cleaner',
                        ),
                        KadakNavDestination(
                          icon: Icons.more_horiz_rounded,
                          activeIcon: Icons.more_horiz_rounded,
                          label: 'More',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: NavDesign.values.map((design) {
                    return ChoiceChip(
                      label: Text(
                        design.isWinter ? '❄️ ${design.label}' : design.label,
                      ),
                      selected: prefs.theme.navDesign == design,
                      onSelected: (_) => ref
                          .read(settingsProvider.notifier)
                          .updateThemeTransform(
                            (c) => c.copyWith(
                              navDesign: design,
                              navDesignChosen: true,
                            ),
                          ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Headline Design (${HeadlineDesign.values.length})',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                HeadlineTicker(
                  design: prefs.theme.headlineDesign,
                  headlines: const [
                    'Open Source apps, bina paise',
                    'Kadak Store by Tech Kadak',
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: HeadlineDesign.values.map((design) {
                    return ChoiceChip(
                      label: Text(design.label),
                      selected: prefs.theme.headlineDesign == design,
                      onSelected: (_) => ref
                          .read(settingsProvider.notifier)
                          .updateThemeTransform(
                            (c) => c.copyWith(headlineDesign: design),
                          ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _SectionTitle('Liquid Glass Effects'),
          const EffectsSettingsSection(),

          const SizedBox(height: 16),
          _SectionTitle('Animation Settings'),
          const AnimationSettingsSection(),

          const SizedBox(height: 16),
          _SectionTitle('Sound Settings'),
          const SoundSettingsSection(),

          const SizedBox(height: 16),
          _SectionTitle('Downloads & Updates'),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.system_update_rounded,
                    color: tokens.textSecondary,
                  ),
                  title: const Text('In-App Updates'),
                  subtitle: Text(
                    updater.hasGithubUpdate
                        ? 'Update v${updater.availableUpdate!.latestVersion} available!'
                        : 'Installed: v${updater.currentVersion}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/self-update'),
                ),
                ListTile(
                  leading: Icon(
                    Icons.auto_awesome_rounded,
                    color: tokens.secondary,
                  ),
                  title: const Text("App Tour & What's Inside"),
                  subtitle: const Text(
                    'Replay intro animation & detailed feature guide',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go('/onboarding'),
                ),
                ListTile(
                  leading: Icon(
                    Icons.layers_rounded,
                    color: tokens.textSecondary,
                  ),
                  title: const Text('3D Community Promo Banners'),
                  subtitle: const Text(
                    'Preview Instagram & YouTube 3D flip pop-up cards',
                  ),
                  trailing: const Icon(Icons.play_circle_outline_rounded),
                  onTap: () => showSocialPromoSequence(
                    context,
                    enableHaptics: prefs.hapticFeedback,
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.campaign_outlined),
                  title: const Text('Show Startup Promo Banners'),
                  subtitle: const Text(
                    'Show 3D Instagram & YouTube cards on app open',
                  ),
                  value: prefs.showStartupBanners,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .updateSettings(showStartupBanners: v),
                ),
                const ListTile(
                  leading: Icon(Icons.verified_user_outlined),
                  title: Text('SHA-256 Verification — Hamesha ON'),
                  subtitle: Text(
                    'Upstream checksum mile toh har download verify hota hai; '
                    'mismatch par install ruk jata hai. Checksum na mile toh '
                    'download screen par saaf dikhta hai.',
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.wifi_rounded),
                  title: const Text('Wi-Fi Only Downloads'),
                  subtitle: const Text(
                    'ON ho toh download sirf Wi-Fi/Ethernet par chalega; '
                    'Wi-Fi na ho toh intezaar karega, beech mein gaya toh pause ho jayega',
                  ),
                  value: prefs.wifiOnlyDownloads,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .updateSettings(wifiOnlyDownloads: v),
                ),
                ListTile(
                  leading: const Icon(Icons.speed_rounded),
                  title: const Text('Max Concurrent Downloads'),
                  trailing: DropdownButton<int>(
                    value: prefs.maxConcurrentDownloads,
                    items: [1, 2, 3]
                        .map(
                          (n) => DropdownMenuItem(value: n, child: Text('$n')),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        ref
                            .read(settingsProvider.notifier)
                            .updateSettings(maxConcurrentDownloads: v);
                      }
                    },
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('Download Notifications'),
                  subtitle: const Text(
                    'Poora/fail hone ki khabar. Background download chalte '
                    'time progress notification Android ke niyam se hamesha dikhti hai',
                  ),
                  value: prefs.downloadNotifications,
                  onChanged: (v) async {
                    if (v) {
                      await ref
                          .read(platformServiceProvider)
                          .requestNotificationPermission();
                    }
                    await ref
                        .read(settingsProvider.notifier)
                        .updateSettings(downloadNotifications: v);
                  },
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.cleaning_services_outlined),
                  title: const Text('Auto-Clean APK After Install'),
                  subtitle: const Text(
                    'Saves phone storage (keeps Rollback Vault backups intact)',
                  ),
                  value: prefs.autoCleanInstallerApks,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .updateSettings(autoCleanInstallerApks: v),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.system_update_rounded),
                  title: const Text('App Khulte Hi Update Check Karo'),
                  subtitle: const Text(
                    'KadakStore ka naya version aate hi pop-up dikhega. '
                    '"Baad Mein" dabao toh wahi version 24 ghante tak dobara nahi aayega',
                  ),
                  value: prefs.autoCheckSelfUpdates,
                  onChanged: (v) async {
                    await ref
                        .read(settingsProvider.notifier)
                        .updateSettings(autoCheckSelfUpdates: v);
                    if (v) {
                      // ON karte hi asal check — toggle jhootha nahi.
                      ref.read(selfUpdaterProvider.notifier).initAndCheck();
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.verified_user_rounded),
                  title: const Text('Permission Setup'),
                  subtitle: const Text(
                    'Install, notification aur Cleaner media permission '
                    'ki asal haalat dekho aur badlo',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/permission-setup?from=settings'),
                ),
                _ShizukuStatusTile(
                  status: _shizukuStatus,
                  onRefresh: _refreshShizuku,
                ),
                ListTile(
                  leading: const Icon(Icons.bolt_rounded),
                  title: const Text('Download Speed Mirror'),
                  subtitle: const Text(
                    'Mirror teesri-party hai — speed ki guarantee nahi, SHA-256 mile toh verify hoga',
                  ),
                  trailing: DropdownButton<String>(
                    value: prefs.downloadMirror,
                    items: const [
                      DropdownMenuItem(
                        value: 'direct',
                        child: Text('Direct GitHub'),
                      ),
                      DropdownMenuItem(
                        value: 'ghproxy',
                        child: Text('GHProxy (third-party)'),
                      ),
                      DropdownMenuItem(
                        value: 'kkgithub',
                        child: Text('KKGitHub (third-party)'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref
                            .read(settingsProvider.notifier)
                            .updateSettings(downloadMirror: v);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _SectionTitle('GitHub & Backend Integration'),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.track_changes_rounded),
                  title: const Text('Tracked GitHub Repos'),
                  subtitle: Text(
                    '${ref.watch(catalogProvider).watchedRepos.length} custom repo(s) watched',
                  ),
                  trailing: const Icon(Icons.add_circle_outline_rounded),
                  onTap: () async {
                    final ctrl = TextEditingController();
                    await showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Track Any GitHub Repo'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Paste any GitHub repository URL or owner/repo to monitor its APK releases.',
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: ctrl,
                              decoration: const InputDecoration(
                                hintText: 'e.g. ImranR98/Obtainium',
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
                              final app = await ref
                                  .read(catalogProvider.notifier)
                                  .trackGithubRepo(ctrl.text);
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      app != null
                                          ? 'Tracking ${app.fullName}!'
                                          : 'Could not load repo. Check name.',
                                    ),
                                  ),
                                );
                              }
                            },
                            child: const Text('Track'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.vpn_key_outlined),
                  title: const Text('GitHub Personal Access Token'),
                  subtitle: Text(
                    prefs.hasGithubPat
                        ? 'Configured (${prefs.githubPatMasked})'
                        : 'Optional — raises GitHub limit to 5,000 req/hr',
                  ),
                  trailing: Text(
                    ghRate.remaining != null
                        ? '${ghRate.remaining}/${ghRate.limit ?? 60}'
                        : 'API',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  onTap: _editGithubPatDialog,
                ),
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Online Backend API URL'),
                  subtitle: Text(
                    prefs.backendBaseUrl.isEmpty
                        ? 'Not configured (using direct GitHub APIs)'
                        : prefs.backendBaseUrl,
                  ),
                  onTap: () => _editBackendUrlDialog(prefs.backendBaseUrl),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _SectionTitle('Storage & Privacy'),
          KadakSurface(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.folder_delete_outlined),
                  title: const Text('Clear Downloaded APKs'),
                  subtitle: Text(
                    'Currently using ${formatBytes(_apkStorageBytes)}',
                  ),
                  onTap: () async {
                    await ref.read(localDbProvider).clearDownloadedApks();
                    await _refreshStorage();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Cleared downloaded APK files.'),
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.cached_rounded),
                  title: const Text('Clear Cached Catalog & Search History'),
                  onTap: () async {
                    final db = ref.read(localDbProvider);
                    await db.clearCachedApps();
                    await db.clearSearchHistory();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Cache & search history cleared.'),
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('Export "My App Setup"'),
                  subtitle: const Text(
                    'Backup favorites & tracked repos for a new phone',
                  ),
                  onTap: () async {
                    final json = ref
                        .read(catalogProvider.notifier)
                        .exportSetupBackup();
                    await Clipboard.setData(ClipboardData(text: json));
                    await Share.share(
                      json,
                      subject: 'KadakStore OSS App Setup Backup',
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.restore_page_outlined),
                  title: const Text('Restore "My App Setup"'),
                  subtitle: const Text(
                    'Paste exported setup JSON to restore apps',
                  ),
                  onTap: () async {
                    final ctrl = TextEditingController();
                    await showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Restore App Setup'),
                        content: TextField(
                          controller: ctrl,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText: 'Paste setup JSON...',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () async {
                              final count = await ref
                                  .read(catalogProvider.notifier)
                                  .restoreSetupBackup(ctrl.text);
                              if (ctx.mounted) Navigator.pop(ctx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      count >= 0
                                          ? 'Restored $count item(s)!'
                                          : 'Invalid setup JSON.',
                                    ),
                                  ),
                                );
                              }
                            },
                            child: const Text('Restore'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const ListTile(
                  leading: Icon(Icons.privacy_tip_outlined),
                  title: Text('Privacy Commitment'),
                  subtitle: Text(
                    'Zero hidden analytics, zero trackers, direct GitHub release downloads.',
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),
          _SectionTitle('Open Source & About'),
          KadakSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/images/kadakstore_logo.webp',
                        width: 54,
                        height: 54,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => CircleAvatar(
                          radius: 27,
                          backgroundColor: tokens.secondary.withValues(
                            alpha: 0.18,
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            color: tokens.secondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rohit Saini',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            'Founder & Developer • TechKadak',
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: tokens.secondary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Building fast, transparent, and design-forward open-source Android experiences. KadakStore OSS is crafted so anyone can discover, verify, and install trustworthy FOSS apps directly from GitHub without ads or trackers.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => launchUrl(
                        Uri.parse(AppConfig.youtubeUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(
                        Icons.play_circle_fill_rounded,
                        size: 18,
                        color: Color(0xFFFF0000),
                      ),
                      label: const Text('YouTube'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => launchUrl(
                        Uri.parse(AppConfig.instagramUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(
                        Icons.camera_alt_rounded,
                        size: 18,
                        color: Color(0xFFE1306C),
                      ),
                      label: const Text('Instagram'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => launchUrl(
                        Uri.parse(AppConfig.telegramUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(
                        Icons.send_rounded,
                        size: 18,
                        color: Color(0xFF229ED9),
                      ),
                      label: const Text('Telegram'),
                    ),
                  ],
                ),
                const Divider(height: 22),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.emoji_events_outlined),
                  title: const Text('Credits & Developer'),
                  subtitle: const Text('Rohit Saini — Founder & Developer'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/credits'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.bug_report_outlined),
                  title: const Text(
                    'Report Bug / Feedback (Auto Device Specs)',
                  ),
                  onTap: () {
                    final cat = ref.read(catalogProvider);
                    final body = Uri.encodeComponent(
                      'App: KadakStore OSS v${updater.currentVersion}\nAndroid API: ${cat.deviceSdk}\nABIs: ${cat.deviceAbis.join(', ')}\n\nDescribe issue:\n',
                    );
                    launchUrl(
                      Uri.parse(
                        '${AppConfig.githubRepoUrl}/issues/new?body=$body',
                      ),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Open-Source Licenses'),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: AppConfig.appName,
                    applicationVersion: 'v${updater.currentVersion}',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.code_rounded),
                  title: const Text('Source Repository'),
                  subtitle: const Text(
                    '${AppConfig.githubOwner}/${AppConfig.githubRepo} (MIT License)',
                  ),
                  onTap: () => launchUrl(
                    Uri.parse(AppConfig.githubRepoUrl),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: context.tokens.textSecondary,
        ),
      ),
    );
  }
}

/// Phase 3 — Shizuku ki asal haalat. Sach ye hai: abhi sirf status aur
/// permission check hota hai; install standard Android installer se hi
/// hota hai, bina-tap (unattended) install nahi hota — isliye switch
/// ki jagah ye status tile hai, jhootha daava nahi.
class _ShizukuStatusTile extends ConsumerWidget {
  final Map<String, dynamic>? status;
  final VoidCallback onRefresh;

  const _ShizukuStatusTile({required this.status, required this.onRefresh});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final installed = status?['installed'] == true;
    final running = status?['running'] == true;
    final authorized = status?['authorized'] == true;
    final version = (status?['version'] as num?)?.toInt() ?? -1;

    final (headline, detail, color) = status == null
        ? ('Shizuku haalat jaanch rahe hain…', '', tokens.textSecondary)
        : !installed
        ? (
            'Shizuku installed nahi hai',
            'Install standard Android installer se hota hai — bilkul theek chalta hai.',
            tokens.textSecondary,
          )
        : !running
        ? (
            'Shizuku installed hai, chal nahi raha',
            'Shizuku app khol kar service shuru karo, phir yahan refresh dabao.',
            tokens.warning,
          )
        : !authorized
        ? (
            'Shizuku chal raha hai, permission nahi mili',
            'Permission maango — KadakStore ko Shizuku se judne ki ijaazat milegi.',
            tokens.warning,
          )
        : (
            'Shizuku juda hua hai${version > 0 ? ' (API v$version)' : ''}',
            'Abhi isse sirf status/permission check hota hai; install '
                'standard Android installer se hi hoga, bina-tap install nahi.',
            tokens.success,
          );

    return ListTile(
      leading: Icon(Icons.admin_panel_settings_outlined, color: color),
      title: const Text('Shizuku Status'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            headline,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          if (detail.isNotEmpty) Text(detail),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              if (installed && !running)
                FilledButton.tonal(
                  onPressed: () async {
                    await ref.read(platformServiceProvider).shizukuOpenApp();
                  },
                  child: const Text('Shizuku Kholo'),
                ),
              if (running && !authorized)
                FilledButton.tonal(
                  onPressed: () async {
                    final granted = await ref
                        .read(platformServiceProvider)
                        .shizukuRequestPermission();
                    onRefresh();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            granted
                                ? 'Shizuku permission mil gayi'
                                : 'Shizuku permission nahi mili',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('Permission Maango'),
                ),
              OutlinedButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Refresh'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
