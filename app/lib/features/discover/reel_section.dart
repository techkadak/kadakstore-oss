import 'dart:ui' as ui;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/kadak_theme.dart';
import '../../core/theme/premium_design.dart';
import '../../core/ui_themes/theme_components.dart';

import '../../core/logic/reel_logic.dart';
import '../../core/models/models.dart';
import '../../core/widgets/app_icon_avatar.dart';

/// "Aaj ki Reel" section (v3.19.0, Rohit ka order 2026-12-30):
/// ek side 9:16 reel card (tap = Instagram reel khule),
/// doosri side usi reel ke apps ki list — app tap = detail,
/// Download button = wahi se download shuru.
///
/// Data website catalog ke `reels` field se aata hai, isliye roz
/// nayi reel bina app update ke dikh jaati hai. Neeche purani
/// reels ke chips hain, tap karke woh reel + uske apps aa jate
/// hain. Rang Theme.of(context) se aate hain, isliye 8 themes
/// mein section theme ke hisaab se badal jata hai.

/// Reel section ka theme andaaz (Rohit, 2026-12-30): app ke 8
/// themes mein reel section ka poora UI badalta hai — glass
/// panels, kinare, play button ki shakal, tab/chip, pop-up aur
/// icon style sab theme ke hisaab se. Rang/radius theme system
/// (PremiumColorTheme + tokens) se aate hain, hardcoded nahi.
class _ReelTheme {
  final PremiumColorTheme theme;
  const _ReelTheme(this.theme);

  double get radius => theme.cardRadius;
  List<Color> get gradient => theme.gradientColors;

  /// Glass wale themes: Liquid Glass sabse zyada, Aurora/Neon
  /// halka glass, baaki saaf surface.
  double get glassBlur => switch (theme) {
    PremiumColorTheme.liquidGlass => 18,
    PremiumColorTheme.auroraPop => 10,
    PremiumColorTheme.neonArena => 6,
    _ => 0,
  };

  bool get isGlass => glassBlur > 0;
  bool get isPaper => theme == PremiumColorTheme.paperCraft;
  bool get isClay => theme == PremiumColorTheme.claymorphism;
  bool get isSoft => theme == PremiumColorTheme.softCloud;
  bool get isCupertino => theme == PremiumColorTheme.cupertinoStore;

  /// Play button ki shakal har theme mein alag.
  BorderRadius get playRadius => switch (theme) {
    PremiumColorTheme.cupertinoStore => BorderRadius.circular(999),
    PremiumColorTheme.playMaterial => BorderRadius.circular(16),
    PremiumColorTheme.neonArena => BorderRadius.circular(10),
    PremiumColorTheme.paperCraft => BorderRadius.circular(6),
    PremiumColorTheme.claymorphism => BorderRadius.circular(24),
    _ => BorderRadius.circular(999),
  };

  /// Download button: Cupertino mein GET pill, baaki theme radius.
  String get downloadLabel => isCupertino ? 'GET' : 'Download';

  /// Paper Craft mein halki tedhi sticker wali feeling.
  double get tilt => isPaper ? -0.02 : 0;

  List<BoxShadow> shadows(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return switch (theme) {
      PremiumColorTheme.neonArena => [
        BoxShadow(
          color: scheme.primary.withValues(alpha: 0.45),
          blurRadius: 18,
        ),
      ],
      PremiumColorTheme.claymorphism => [
        BoxShadow(
          color: scheme.primary.withValues(alpha: 0.35),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
        const BoxShadow(
          color: Colors.white70,
          blurRadius: 8,
          offset: Offset(-4, -4),
        ),
      ],
      PremiumColorTheme.softCloud => [
        BoxShadow(
          color: scheme.shadow.withValues(alpha: 0.18),
          blurRadius: 14,
          offset: const Offset(6, 6),
        ),
        const BoxShadow(
          color: Colors.white,
          blurRadius: 12,
          offset: Offset(-6, -6),
        ),
      ],
      PremiumColorTheme.paperCraft => [
        BoxShadow(
          color: scheme.shadow.withValues(alpha: 0.25),
          blurRadius: 4,
          offset: const Offset(3, 4),
        ),
      ],
      _ => [
        BoxShadow(
          color: scheme.shadow.withValues(alpha: 0.22),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ],
    };
  }

  /// Section/panel/pop-up ki sajawat: glass themes mein dhundla
  /// sheesha, paper mein cream + dashed jaisi kinari, clay mein
  /// puffy pastel, baaki theme gradient/surface.
  BoxDecoration panelDecoration(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (isPaper) {
      return BoxDecoration(
        color: const Color(0xFFFFF6DE),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFFE07A3F), width: 1.6),
        boxShadow: shadows(context),
      );
    }
    if (isGlass) {
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            gradient.first.withValues(alpha: 0.35),
            gradient.last.withValues(alpha: 0.22),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        boxShadow: shadows(context),
      );
    }
    return BoxDecoration(
      color: scheme.surfaceContainerHighest.withValues(
        alpha: isClay ? 0.85 : 0.55,
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      boxShadow: shadows(context),
    );
  }

  /// Glass ho toh peeche ka dhundla karo, warna seedha child.
  Widget glassWrap(Widget child) {
    if (!isGlass) return child;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: glassBlur, sigmaY: glassBlur),
        child: child,
      ),
    );
  }
}

class ReelSection extends StatefulWidget {
  final List<CatalogReel> reels;
  final List<StoreApp> allApps;
  final Set<String> installedIds;
  final void Function(StoreApp app) onAppTap;
  final void Function(StoreApp app) onDownloadTap;

  const ReelSection({
    super.key,
    required this.reels,
    required this.allApps,
    required this.installedIds,
    required this.onAppTap,
    required this.onDownloadTap,
  });

  @override
  State<ReelSection> createState() => _ReelSectionState();
}

class _ReelSectionState extends State<ReelSection> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    if (widget.reels.isEmpty) return const SizedBox.shrink();
    final index = _selected.clamp(0, widget.reels.length - 1);
    final reel = widget.reels[index];
    final byId = {for (final a in widget.allApps) a.id: a};
    final apps = [
      for (final slug in reel.appSlugs)
        if (byId[slug] != null) byId[slug]!,
    ];
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final rt = _ReelTheme(context.tokens.premiumColorTheme);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: rt.glassWrap(
        Container(
          decoration: rt.panelDecoration(context),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UiThemeIcon(
                    icon: Icons.movie_creation_outlined,
                    active: true,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      index == 0 ? '🎬 Aaj ki Reel' : '🎬 Purani Reel',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (reel.date != null)
                    Text(reel.date!, style: text.bodySmall),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Reel dekho, saath wale apps yahi se download karo',
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  // Reel hamesha 9:16. Chhoti screen par reel patli,
                  // apps ko zyada jagah.
                  final reelWidth = (constraints.maxWidth * 0.36).clamp(
                    108.0,
                    168.0,
                  );
                  final reelHeight = reelWidth * 16 / 9;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: reelWidth,
                        child: _ReelCard(reel: reel, appCount: apps.length),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: reelHeight,
                          child: _ReelAppsPanel(
                            reel: reel,
                            apps: apps,
                            onOpen: () => _showReelAppsPopup(
                              context,
                              reel: reel,
                              apps: apps,
                              installedIds: widget.installedIds,
                              onAppTap: widget.onAppTap,
                              onDownloadTap: widget.onDownloadTap,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (widget.reels.length > 1) ...[
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (var i = 0; i < widget.reels.length; i++) ...[
                        _ReelTab(
                          label: i == 0
                              ? 'Aaj ki reel'
                              : (widget.reels[i].date ?? 'Purani reel'),
                          selected: i == index,
                          rt: rt,
                          onTap: () => setState(() => _selected = i),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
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

/// Purani reel wala tab — theme ke hisaab se shakal/rang badalta hai.
class _ReelTab extends StatelessWidget {
  final String label;
  final bool selected;
  final _ReelTheme rt;
  final VoidCallback onTap;
  const _ReelTab({
    required this.label,
    required this.selected,
    required this.rt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = rt.isCupertino || rt.isClay
        ? BorderRadius.circular(999)
        : BorderRadius.circular(rt.radius / 1.6);
    return Material(
      color: selected
          ? scheme.primary
          : scheme.surfaceContainerHighest.withValues(alpha: 0.7),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? scheme.onPrimary : scheme.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _ReelCard extends StatelessWidget {
  final CatalogReel reel;
  final int appCount;

  const _ReelCard({required this.reel, required this.appCount});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final rt = _ReelTheme(context.tokens.premiumColorTheme);
    return Semantics(
      button: true,
      label: 'Reel dekho: ${reel.title}',
      child: Transform.rotate(
        angle: rt.tilt,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(rt.radius),
            boxShadow: rt.shadows(context),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(rt.radius),
            onTap: () => launchUrl(
              Uri.parse(reel.url),
              mode: LaunchMode.externalApplication,
            ),
            child: AspectRatio(
              aspectRatio: 9 / 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(rt.radius),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (reel.coverUrl != null)
                      Image.network(
                        reel.coverUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _coverFallback(context),
                      )
                    else
                      _coverFallback(context),
                    // Neeche title padhne layak rahe, isliye halki parat.
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black54],
                          stops: [0.45, 1],
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: rt.playRadius,
                          border: rt.isGlass
                              ? Border.all(
                                  color: Colors.white.withValues(alpha: 0.5),
                                )
                              : null,
                          boxShadow: rt.shadows(context),
                        ),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: scheme.onPrimary,
                          size: 32,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _badge(context, '$appCount APPS'),
                    ),
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 10,
                      child: Text(
                        reel.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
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
    );
  }

  Widget _badge(BuildContext context, String label) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  /// Cover image na ho toh theme rangon se 9:16 card banta hai —
  /// nakli cover kabhi nahi, title aur app count asal hai.
  Widget _coverFallback(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _ReelTheme(context.tokens.premiumColorTheme).gradient,
        ),
      ),
      child: Center(
        child: Text(
          '$appCount',
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _ReelAppRow extends StatelessWidget {
  final StoreApp app;
  final int number;
  final bool installed;
  final VoidCallback onTap;
  final VoidCallback onDownload;

  const _ReelAppRow({
    required this.app,
    required this.number,
    required this.installed,
    required this.onTap,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final rt = _ReelTheme(context.tokens.premiumColorTheme);
    return Material(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(rt.radius / 1.5),
      child: InkWell(
        borderRadius: BorderRadius.circular(rt.radius / 1.5),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              AppIconAvatar(imageUrl: app.iconUrl, name: app.name, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$number. ${app.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (app.tagline.isNotEmpty)
                      Text(
                        app.tagline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              FilledButton(
                onPressed: installed ? onTap : onDownload,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      rt.isCupertino ? 999 : rt.radius / 1.8,
                    ),
                  ),
                ),
                child: Text(installed ? 'Open' : rt.downloadLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reel ke side wala panel: title, apps ke chhote icon aur bada
/// "Reel Apps" button. Button dabate hi apps floating pop-up mein
/// bouncy effect ke saath aate hain (Rohit ka design, 2026-12-30).
class _ReelAppsPanel extends StatelessWidget {
  final CatalogReel reel;
  final List<StoreApp> apps;
  final VoidCallback onOpen;

  const _ReelAppsPanel({
    required this.reel,
    required this.apps,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          reel.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Is reel ke ${apps.length} apps yahi se download karo.',
          style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        if (apps.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final app in apps.take(6))
                AppIconAvatar(imageUrl: app.iconUrl, name: app.name, size: 30),
              if (apps.length > 6)
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '+${apps.length - 6}',
                    style: text.labelSmall?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: apps.isEmpty ? null : onOpen,
            icon: const Icon(Icons.apps_rounded),
            label: const Text('Reel Apps'),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  _ReelTheme(context.tokens.premiumColorTheme).radius / 1.4,
                ),
              ),
              textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    );
  }
}

/// Floating pop-up: beech mein tairta hua card, elastic bounce se
/// khulta hai, har app row ek-ek karke bouncy effect se aati hai.
/// App tap = detail, Download = wahi se download shuru.
Future<void> _showReelAppsPopup(
  BuildContext context, {
  required CatalogReel reel,
  required List<StoreApp> apps,
  required Set<String> installedIds,
  required void Function(StoreApp app) onAppTap,
  required void Function(StoreApp app) onDownloadTap,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Reel Apps band karo',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 550),
    pageBuilder: (context, _, _) => const SizedBox.shrink(),
    transitionBuilder: (context, animation, _, _) {
      final scheme = Theme.of(context).colorScheme;
      final text = Theme.of(context).textTheme;
      final rt = _ReelTheme(context.tokens.premiumColorTheme);
      final bounce = CurvedAnimation(
        parent: animation,
        curve: Curves.elasticOut,
        reverseCurve: Curves.easeIn,
      );
      return Center(
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.6, end: 1).animate(bounce),
          child: FadeTransition(
            opacity: animation,
            child: Material(
              color: rt.isGlass
                  ? scheme.surface.withValues(alpha: 0.82)
                  : scheme.surface,
              elevation: 12,
              borderRadius: BorderRadius.circular(rt.radius + 6),
              child: rt.glassWrap(
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 420,
                    maxHeight: MediaQuery.sizeOf(context).height * 0.78,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            UiThemeIcon(
                              icon: Icons.apps_outlined,
                              active: true,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Reel Apps',
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: const Icon(Icons.close_rounded),
                              tooltip: 'Band karo',
                            ),
                          ],
                        ),
                        Text(
                          reel.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.zero,
                            itemCount: apps.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, i) {
                              // Har row thodi der se, bouncy ubhar ke saath.
                              final start = (i * 0.07).clamp(0.0, 0.6);
                              final rowAnim = CurvedAnimation(
                                parent: animation,
                                curve: Interval(
                                  start,
                                  1,
                                  curve: Curves.elasticOut,
                                ),
                              );
                              return ScaleTransition(
                                scale: Tween<double>(
                                  begin: 0.5,
                                  end: 1,
                                ).animate(rowAnim),
                                child: FadeTransition(
                                  opacity: CurvedAnimation(
                                    parent: animation,
                                    curve: Interval(
                                      start,
                                      (start + 0.3).clamp(0.0, 1.0),
                                    ),
                                  ),
                                  child: _ReelAppRow(
                                    app: apps[i],
                                    number: i + 1,
                                    installed: installedIds.contains(
                                      apps[i].id,
                                    ),
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      onAppTap(apps[i]);
                                    },
                                    onDownload: () {
                                      Navigator.of(context).pop();
                                      onDownloadTap(apps[i]);
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
