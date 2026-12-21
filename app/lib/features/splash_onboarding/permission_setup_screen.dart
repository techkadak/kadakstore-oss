// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/character/character_engine.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/glass_surface.dart';

/// Phase 6 first-time permission setup (ui-ref-17 andaaz, sach wala
/// content): sirf asal zaroori permission, har ek ki asal wajah
/// Hinglish mein, Required/Recommended asal zaroorat se, toggle
/// asal haalat dikhata hai (nakli on kabhi nahi), Install Unknown
/// Apps Android ki system screen kholti hai, deny/permanent-deny
/// gracefully sambhalta hai, Maybe Later bina zabardasti aage
/// bhejta hai. Storage/Background-Download ke nakli toggle nahi
/// hain — unki sach wali jaankari card mein hai.
class PermissionSetupScreen extends ConsumerStatefulWidget {
  /// Settings se khula ho toh khatam hone par wapas pop, pehli baar
  /// wala flow ho toh seedha Discover.
  final bool fromSettings;

  const PermissionSetupScreen({super.key, this.fromSettings = false});

  @override
  ConsumerState<PermissionSetupScreen> createState() =>
      _PermissionSetupScreenState();
}

class _PermissionSetupScreenState extends ConsumerState<PermissionSetupScreen>
    with WidgetsBindingObserver {
  SetupPermissionStatus _status = const SetupPermissionStatus();
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // System screen (Install/Settings) se wapas aaye toh asal
    // haalat dobara padho — toggle wahi dikhaye jo Android mein hai.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final prefs = ref.read(settingsProvider);
    final status = await ref
        .read(platformServiceProvider)
        .getPermissionSetupStatus(
          askedNotifications: prefs.askedNotificationPermission,
          askedMedia: prefs.askedMediaPermission,
        );
    if (!mounted) return;
    setState(() {
      _status = status;
      _loading = false;
    });
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _requestRuntime(KadakSetupPermission kind) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final settings = ref.read(settingsProvider.notifier);
      await settings.markPermissionAsked(
        notifications: kind == KadakSetupPermission.notifications,
        media: kind == KadakSetupPermission.mediaLibrary,
      );
      final prefs = ref.read(settingsProvider);
      final status = await ref
          .read(platformServiceProvider)
          .requestSetupPermission(
            kind,
            askedNotifications: prefs.askedNotificationPermission,
            askedMedia: prefs.askedMediaPermission,
          );
      if (!mounted) return;
      setState(() => _status = status);
      final state = status.stateFor(kind);
      final info = setupPermissionInfos.firstWhere((i) => i.kind == kind);
      if (state == PermissionGrantState.granted) {
        _snack('${info.title} mil gayi ✓');
      } else if (state == PermissionGrantState.permanentlyDenied) {
        _snack(
          '${info.title} ke liye Android ab prompt nahi dikhayega — '
          'Settings se de sakte ho. ${info.deniedNote}',
        );
      } else if (state == PermissionGrantState.denied) {
        _snack(info.deniedNote);
      } else if (state == PermissionGrantState.partial) {
        _snack('Aadhi permission mili hai — Cleaner utna hi scan karega.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openInstallSettings() async {
    await ref.read(platformServiceProvider).openInstallPermissionSettings();
    _snack('Android screen par "Allow from this source" on karke wapas aao.');
  }

  Future<void> _openAppSettings() async {
    final opened = await ref.read(platformServiceProvider).openAppSettings();
    if (!opened) {
      _snack('Settings nahi khul payi — phone Settings se KadakStore kholo.');
    }
  }

  /// Mili hui permission app se band nahi hoti — Android Settings
  /// hi raasta hai, toggle jhootha off nahi dikhate.
  Future<void> _explainRevoke(SetupPermissionInfo info) async {
    final goSettings = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${info.title} band karni hai?'),
        content: Text(
          'Mili hui permission app ke andar se band nahi hoti — '
          'Android Settings se hogi. ${info.deniedNote}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Rehne Do'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Settings Kholo'),
          ),
        ],
      ),
    );
    if (goSettings == true) await _openAppSettings();
  }

  Future<void> _finish() async {
    await ref.read(settingsProvider.notifier).completePermissionSetup();
    if (!mounted) return;
    if (widget.fromSettings && context.canPop()) {
      context.pop();
    } else {
      context.go('/discover');
    }
  }

  Future<void> _grantAndContinue() async {
    if (_busy) return;
    // Runtime permission ek-ek karke, asal prompt se.
    for (final kind in const [
      KadakSetupPermission.notifications,
      KadakSetupPermission.mediaLibrary,
    ]) {
      final state = _status.stateFor(kind);
      if (permissionNextAction(kind, state) ==
          PermissionNextAction.requestInApp) {
        await _requestRuntime(kind);
      }
    }
    if (!mounted) return;
    final installState = _status.stateFor(
      KadakSetupPermission.installUnknownApps,
    );
    if (installState != PermissionGrantState.granted &&
        installState != PermissionGrantState.notApplicable) {
      // Install permission system screen se hi milegi; wahan bhej
      // kar yahin ruko, wapas aane par haalat refresh hogi.
      await _openInstallSettings();
      return;
    }
    await _finish();
  }

  IconData _iconFor(KadakSetupPermission kind) => switch (kind) {
    KadakSetupPermission.installUnknownApps => Icons.android_rounded,
    KadakSetupPermission.notifications => Icons.notifications_rounded,
    KadakSetupPermission.mediaLibrary => Icons.photo_library_rounded,
  };

  Widget _controlFor(SetupPermissionInfo info) {
    final tokens = context.tokens;
    final state = _status.stateFor(info.kind);
    final action = permissionNextAction(info.kind, state);

    if (info.kind == KadakSetupPermission.installUnknownApps) {
      if (action == PermissionNextAction.none) {
        return _grantedPill(context);
      }
      return OutlinedButton.icon(
        onPressed: _busy ? null : _openInstallSettings,
        icon: const Icon(Icons.open_in_new_rounded, size: 16),
        label: const Text('Allow'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          minimumSize: const Size(0, 40),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          side: BorderSide(color: tokens.primary),
          foregroundColor: tokens.textPrimary,
        ),
      );
    }

    switch (state) {
      case PermissionGrantState.granted:
      case PermissionGrantState.notApplicable:
        // Toggle asal haalat (on) dikhata hai; off karne ki koshish
        // par sach batakar Settings ka raasta dete hain.
        return Switch(
          value: true,
          onChanged: _busy ? null : (_) => _explainRevoke(info),
          activeTrackColor: tokens.success,
        );
      case PermissionGrantState.partial:
        return OutlinedButton(
          onPressed: _busy ? null : () => _requestRuntime(info.kind),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            minimumSize: const Size(0, 40),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            side: BorderSide(color: tokens.warning),
            foregroundColor: tokens.textPrimary,
          ),
          child: const Text('Poori Do'),
        );
      case PermissionGrantState.permanentlyDenied:
        return OutlinedButton.icon(
          onPressed: _busy ? null : _openAppSettings,
          icon: const Icon(Icons.settings_rounded, size: 16),
          label: const Text('Settings'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            minimumSize: const Size(0, 40),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
            side: BorderSide(color: tokens.warning),
            foregroundColor: tokens.textPrimary,
          ),
        );
      case PermissionGrantState.denied:
      case PermissionGrantState.unknown:
        return Switch(
          value: false,
          onChanged: _busy
              ? null
              : (on) {
                  if (on) _requestRuntime(info.kind);
                },
          activeTrackColor: tokens.success,
        );
    }
  }

  Widget _grantedPill(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: tokens.success.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.success.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 16, color: tokens.success),
          const SizedBox(width: 5),
          Text(
            'Mil gayi',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: tokens.success,
            ),
          ),
        ],
      ),
    );
  }

  Widget _permissionRow(SetupPermissionInfo info) {
    final tokens = context.tokens;
    final state = _status.stateFor(info.kind);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(tokens.cardRadius + 6),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  tokens.primary.withValues(alpha: 0.28),
                  tokens.secondary.withValues(alpha: 0.20),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tokens.primary.withValues(alpha: 0.55)),
            ),
            child: Icon(_iconFor(info.kind), color: tokens.primary, size: 24),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      info.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: tokens.textPrimary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (info.isRequired
                                    ? tokens.secondary
                                    : tokens.surfaceAlt)
                                .withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: info.isRequired
                              ? tokens.secondary.withValues(alpha: 0.70)
                              : tokens.border,
                        ),
                      ),
                      child: Text(
                        info.levelLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  info.reason,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  permissionStateLabel(state),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: state == PermissionGrantState.granted
                        ? tokens.success
                        : tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _controlFor(info),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final variant = ref.watch(characterProvider).currentVariant();
    return KadakGradientScaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            (MediaQuery.sizeOf(context).width - 680).clamp(
                  40.0,
                  double.infinity,
                ) /
                2,
            14,
            (MediaQuery.sizeOf(context).width - 680).clamp(
                  40.0,
                  double.infinity,
                ) /
                2,
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/kadakstore_logo.webp',
                      width: 34,
                      height: 34,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Icon(Icons.bolt_rounded, color: tokens.primary),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kadak Store',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: tokens.textPrimary,
                                height: 1.1,
                              ),
                        ),
                        Text(
                          'by Tech Kadak',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  // Phase 9 QA: 320dp par pill overflow karta tha.
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.secondary.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: tokens.secondary.withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.rocket_launch_rounded,
                            size: 15,
                            color: tokens.secondary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              widget.fromSettings
                                  ? 'Permissions'
                                  : 'First Time Setup',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: tokens.primary.withValues(alpha: 0.65),
                        width: 1.6,
                      ),
                      boxShadow: tokens.useGlow
                          ? [
                              BoxShadow(
                                color: tokens.primary.withValues(alpha: 0.40),
                                blurRadius: 22,
                                offset: const Offset(0, 8),
                              ),
                            ]
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      variant.assetPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: tokens.surfaceAlt,
                        child: Icon(
                          variant.icon,
                          color: tokens.primary,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Let's Set Up",
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: tokens.textPrimary,
                                height: 1.12,
                              ),
                        ),
                        Text(
                          'Kadak Store',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: tokens.secondary,
                                height: 1.12,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Kuch permission download, install aur Cleaner '
                          'ko smooth banati hain. Jo na dena ho, baad '
                          'mein bhi de sakte ho.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: tokens.textSecondary,
                                height: 1.45,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 36),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                for (final info in setupPermissionInfos) _permissionRow(info),
                // Background download koi permission nahi hai — nakli
                // toggle ki jagah sach wali jaankari.
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surface.withValues(alpha: 0.60),
                    borderRadius: BorderRadius.circular(tokens.cardRadius + 6),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.download_rounded,
                        color: tokens.primary,
                        size: 26,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Background Download',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: tokens.textPrimary,
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Iske liye alag permission nahi chahiye — '
                              'app band ho tab bhi download chalta hai. '
                              'Notification mili ho toh progress wahi '
                              'dikhta hai aur wahi se Pause/Resume hota hai.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: tokens.textSecondary,
                                    height: 1.45,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        tokens.success.withValues(alpha: 0.20),
                        tokens.primary.withValues(alpha: 0.14),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(tokens.cardRadius + 6),
                    border: Border.all(
                      color: tokens.success.withValues(alpha: 0.60),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.shield_rounded,
                        color: tokens.success,
                        size: 28,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Privacy ka sach',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w900,
                                    color: tokens.textPrimary,
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Storage permission hum maangte hi nahi — '
                              'download app ke folder ya '
                              'Downloads/KadakStore mein jaata hai. '
                              'Camera, mic aur location sirf tab maange '
                              'jaate hain jab browser mein koi site '
                              'maange, aur tum haan kaho.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: tokens.textSecondary,
                                    height: 1.45,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.lock_rounded, color: tokens.success, size: 20),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [tokens.primary, tokens.secondary],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: tokens.useGlow
                        ? [
                            BoxShadow(
                              color: tokens.primary.withValues(alpha: 0.50),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ]
                        : null,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: _busy ? null : _grantAndContinue,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                widget.fromSettings
                                    ? 'Permission Do aur Wapas Jao'
                                    : 'Grant Permissions & Continue',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy ? null : _finish,
                  child: Text(
                    widget.fromSettings ? 'Wapas Jao' : 'Maybe Later',
                    style: TextStyle(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
