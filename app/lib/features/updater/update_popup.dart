// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/animations/kadak_motion_tokens.dart';
import '../../core/character/character_engine.dart';
import '../../core/logic/phase6_logic.dart';
import '../../core/models/models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/kadak_theme.dart';
import '../../core/widgets/kadak_animation_styles.dart';

/// Phase 6 premium update pop-up (ui-ref-19 andaaz, sach wala data):
/// version asal purana -> naya, size asal ho tabhi dikhta hai,
/// What's New asal changelog se category pill ke saath, Baad Mein
/// 24 ghante persist (Phase 3), Update Now asal download/verify/
/// install chalata hai. Auto-update tick sirf asal suvidha se juda
/// hai — auto-CHECK setting; khud download/install ka daava nahi
/// hai kyunki woh suvidha hai hi nahi. Character feature list ki
/// taraf ishara karta hai.
class KadakUpdatePopupDialog extends ConsumerWidget {
  final SelfUpdateInfo info;
  const KadakUpdatePopupDialog({super.key, required this.info});

  IconData _iconFor(WhatsNewCategory category) => switch (category) {
    WhatsNewCategory.newFeature => Icons.auto_awesome_rounded,
    WhatsNewCategory.uiUpgrade => Icons.palette_rounded,
    WhatsNewCategory.performance => Icons.bolt_rounded,
    WhatsNewCategory.bugFix => Icons.bug_report_rounded,
    WhatsNewCategory.security => Icons.shield_rounded,
    WhatsNewCategory.general => Icons.check_circle_rounded,
  };

  Color _colorFor(BuildContext context, WhatsNewCategory category) {
    final tokens = context.tokens;
    return switch (category) {
      WhatsNewCategory.newFeature => tokens.primary,
      WhatsNewCategory.uiUpgrade => tokens.secondary,
      WhatsNewCategory.performance => tokens.warning,
      WhatsNewCategory.bugFix => tokens.accent,
      WhatsNewCategory.security => tokens.success,
      WhatsNewCategory.general => tokens.textSecondary,
    };
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureRow(BuildContext context, WhatsNewItem item) {
    final tokens = context.tokens;
    final color = _colorFor(context, item.category);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: tokens.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color, tokens.secondary]),
              borderRadius: BorderRadius.circular(11),
              boxShadow: tokens.useGlow
                  ? [
                      BoxShadow(
                        color: color.withValues(alpha: 0.45),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Icon(_iconFor(item.category), size: 16, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: color.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        item.category.label,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: color,
                        ),
                      ),
                    ),
                    if (item.lead != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item.lead!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: tokens.textPrimary,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item.rest,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.check_circle_outline_rounded,
            size: 19,
            color: tokens.success,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(selfUpdaterProvider);
    final autoCheck = ref.watch(
      settingsProvider.select((p) => p.autoCheckSelfUpdates),
    );
    final tokens = context.tokens;
    final sections = parseWhatsNew(info.releaseNotes);
    final accent = info.isMandatory ? tokens.danger : tokens.primary;
    final radius = tokens.cardRadius + 8;
    final sizeLabel = updateSizeLabel(info.apkSizeBytes);

    void dismiss() {
      ref.read(selfUpdaterProvider.notifier).dismissDialog();
      Navigator.pop(context);
    }

    return PopScope(
      canPop: !info.isMandatory && !state.downloading,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        backgroundColor: Colors.transparent,
        elevation: 0,
        // Phase 7 Glass Reveal pop-up khulne par.
        child: GlassReveal(
          borderRadius: radius,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.sizeOf(context).height * 0.88,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [tokens.bgTop, tokens.bgBottom],
                  ),
                  border: Border.all(color: accent.withValues(alpha: 0.65)),
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: tokens.useGlow
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.45),
                            blurRadius: 34,
                            offset: const Offset(0, 14),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Gradient header — theme tokens se, character
                    // feature list ki taraf ishara karta hua.
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 18, 14, 16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            accent.withValues(alpha: 0.92),
                            tokens.secondary.withValues(alpha: 0.92),
                            tokens.accent.withValues(alpha: 0.85),
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: Image.asset(
                                  'assets/images/kadakstore_logo.webp',
                                  width: 32,
                                  height: 32,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.bolt_rounded,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Kadak Store',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                        height: 1.1,
                                      ),
                                    ),
                                    Text(
                                      'by Tech Kadak',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!info.isMandatory && !state.downloading)
                                IconButton(
                                  onPressed: dismiss,
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    color: Colors.white,
                                  ),
                                  tooltip: 'Baad Mein',
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.black.withValues(
                                      alpha: 0.25,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      info.isMandatory
                                          ? 'Zaroori Update\nAa Gaya! 🚨'
                                          : 'App Update\nAvailable! 🔥',
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            height: 1.15,
                                          ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Kadak Store ka naya version taiyaar '
                                      'hai — neeche dekho kya-kya naya aaya 👇',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.92,
                                        ),
                                        fontSize: 12.5,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              const _UpdateCharacterPointer(),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _chip(
                                Icons.swap_horiz_rounded,
                                'v${state.currentVersion} → '
                                'v${info.latestVersion}',
                                Colors.white,
                              ),
                              // Size asal ho tabhi — unknown par chip hi nahi.
                              if (sizeLabel != null)
                                _chip(
                                  Icons.inventory_2_rounded,
                                  sizeLabel,
                                  Colors.white,
                                ),
                              _chip(
                                Icons.verified_rounded,
                                info.apkSha256 != null
                                    ? 'SHA-256 milega verify ke liye'
                                    : 'Signed APK',
                                Colors.white,
                              ),
                              if (info.isMandatory)
                                _chip(
                                  Icons.priority_high_rounded,
                                  'Mandatory',
                                  Colors.white,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  size: 19,
                                  color: tokens.primary,
                                ),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    "What's New?",
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: tokens.textPrimary,
                                        ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.surfaceAlt.withValues(
                                      alpha: 0.8,
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: tokens.border),
                                  ),
                                  child: Text(
                                    'v${state.currentVersion} → '
                                    'v${info.latestVersion}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: tokens.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (sections.isEmpty)
                              // Notes asal mein nahi aaye — nakli feature
                              // list nahi banate, sach bolte hain.
                              _featureRow(
                                context,
                                const WhatsNewItem(
                                  category: WhatsNewCategory.general,
                                  lead: 'Release notes yahan nahi aaye',
                                  rest:
                                      'Is version ki asal jaankari GitHub '
                                      'release page par hai. Update wahi '
                                      'signed APK hai jo wahan diya gaya hai.',
                                ),
                              )
                            else
                              for (final section in sections) ...[
                                if (sections.length > 1) ...[
                                  Text(
                                    section.title,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          color: tokens.textPrimary,
                                        ),
                                  ),
                                  const SizedBox(height: 9),
                                ],
                                ...section.items
                                    .take(8)
                                    .map((item) => _featureRow(context, item)),
                                const SizedBox(height: 6),
                              ],
                            if (state.downloading) ...[
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: state.downloadProgress > 0
                                      ? state.downloadProgress
                                      : null,
                                  minHeight: 10,
                                  backgroundColor: tokens.surfaceAlt.withValues(
                                    alpha: 0.7,
                                  ),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    accent,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                state.downloadProgress > 0
                                    ? '${(state.downloadProgress * 100).toStringAsFixed(0)}% download ho raha hai… checksum verify karke install hoga 🚀'
                                    : 'Download shuru ho raha hai…',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: tokens.textSecondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (state.error != null) ...[
                              Container(
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: tokens.danger.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(
                                    tokens.cardRadius,
                                  ),
                                  border: Border.all(
                                    color: tokens.danger.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.error_rounded,
                                      size: 17,
                                      color: tokens.danger,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        state.error!,
                                        style: TextStyle(
                                          color: tokens.danger,
                                          fontSize: 12.5,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (!state.downloading)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                if (!info.isMandatory) ...[
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: dismiss,
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        side: BorderSide(color: tokens.border),
                                        foregroundColor: tokens.textPrimary,
                                      ),
                                      child: const Text('Baad Mein'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  flex: 2,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [accent, tokens.secondary],
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      boxShadow: tokens.useGlow
                                          ? [
                                              BoxShadow(
                                                color: accent.withValues(
                                                  alpha: 0.45,
                                                ),
                                                blurRadius: 16,
                                                offset: const Offset(0, 6),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        onTap: () {
                                          if (state.downloadedPath != null) {
                                            ref
                                                .read(platformServiceProvider)
                                                .installApk(
                                                  state.downloadedPath!,
                                                );
                                          } else {
                                            ref
                                                .read(
                                                  selfUpdaterProvider.notifier,
                                                )
                                                .downloadAndInstallGithubUpdate();
                                          }
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                            horizontal: 12,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                state.downloadedPath != null
                                                    ? Icons
                                                          .install_mobile_rounded
                                                    : Icons.download_rounded,
                                                size: 19,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  state.downloadedPath != null
                                                      ? 'Abhi Install Karo'
                                                      : (state.error != null
                                                            ? 'Phir Try Karo'
                                                            : 'Abhi Update Karo'
                                                                  '${sizeLabel != null ? ' ($sizeLabel)' : ''}'),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Tick asal auto-check setting se juda hai —
                            // khud download/install ka daava nahi.
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => ref
                                  .read(settingsProvider.notifier)
                                  .updateSettings(
                                    autoCheckSelfUpdates: !autoCheck,
                                  ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Checkbox(
                                      value: autoCheck,
                                      onChanged: (v) => ref
                                          .read(settingsProvider.notifier)
                                          .updateSettings(
                                            autoCheckSelfUpdates: v ?? false,
                                          ),
                                      activeColor: tokens.success,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    Flexible(
                                      child: Text(
                                        'Naya update aate hi khud batao '
                                        '(auto-check)',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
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
          ),
        ),
      ),
    );
  }
}

/// Character pop-up mein feature list ki taraf ishara karta hua —
/// aaj ka character, halki bobbing + neeche ishara karta haath.
/// Reduced-motion par static.
class _UpdateCharacterPointer extends ConsumerStatefulWidget {
  const _UpdateCharacterPointer();
  @override
  ConsumerState<_UpdateCharacterPointer> createState() =>
      _UpdateCharacterPointerState();
}

class _UpdateCharacterPointerState
    extends ConsumerState<_UpdateCharacterPointer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (KadakMotion.isReducedMotion(context)) {
      _c.stop();
      _c.value = 0.25;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final variant = ref.watch(characterProvider).currentVariant();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_c.value);
        return SizedBox(
          width: 92,
          height: 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: -6 - t * 5,
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0012)
                    ..rotateY((t - 0.5) * 0.35)
                    ..rotateZ((t - 0.5) * 0.05),
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.75),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: variant.primary.withValues(alpha: 0.55),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      variant.assetPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: Colors.white24,
                        child: Icon(
                          variant.icon,
                          color: Colors.white,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 2 + t * 10,
                child: Transform.rotate(
                  angle: 0.5 + (t - 0.5) * 0.25,
                  child: const Text('👇', style: TextStyle(fontSize: 30)),
                ),
              ),
              Positioned(
                left: 2,
                bottom: 16 + t * 6,
                child: const Text('✨', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        );
      },
    );
  }
}
