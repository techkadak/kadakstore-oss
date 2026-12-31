// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';

/// v3.17.0 theme engine ke shared components. Screens inhi ko use
/// karti hain — rang/radius/glass tokens se aata hai, hardcoded
/// nahi. Theme badalte hi layout andaaz badalta hai (radius, glass,
/// shadow, button shakal), sirf rang nahi.


/// Theme icon system (v3.18.0): nav/category/action icons isi se
/// guzarte hain — container shape, background, border, shadow/glow,
/// outline/filled variant aur halki rotation theme ke hisaab se.
/// Catalog app-icon asal wala rehta hai, uska frame badalta hai
/// (AppIconAvatar bhi yahi style padhta hai).
class UiThemeIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final double size;
  final Color? color;
  const UiThemeIcon({
    super.key,
    required this.icon,
    this.active = false,
    this.size = 24,
    this.color,
  });

  /// Outline icon ka bhara roop (jahan Material mein hai).
  static IconData filledVariant(IconData icon) =>
      _filledMap[icon] ?? icon;

  static final _filledMap = <IconData, IconData>{
    Icons.home_outlined: Icons.home_rounded,
    Icons.grid_view_outlined: Icons.grid_view_rounded,
    Icons.language_outlined: Icons.language_rounded,
    Icons.cleaning_services_outlined: Icons.cleaning_services_rounded,
    Icons.apps_outlined: Icons.apps_rounded,
    Icons.search_outlined: Icons.search_rounded,
    Icons.bookmark_border_rounded: Icons.bookmark_rounded,
    Icons.favorite_border_rounded: Icons.favorite_rounded,
    Icons.settings_outlined: Icons.settings_rounded,
    Icons.download_outlined: Icons.download_rounded,
    Icons.star_border_rounded: Icons.star_rounded,
    Icons.category_outlined: Icons.category_rounded,
    Icons.sports_esports_outlined: Icons.sports_esports_rounded,
    Icons.build_outlined: Icons.build_rounded,
    Icons.shield_outlined: Icons.shield_rounded,
    Icons.music_note_outlined: Icons.music_note_rounded,
    Icons.photo_outlined: Icons.photo_rounded,
    Icons.folder_outlined: Icons.folder_rounded,
    Icons.person_outline_rounded: Icons.person_rounded,
    Icons.notifications_none_rounded: Icons.notifications_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = t.premiumColorTheme.iconStyle;
    final useFilled = style.preferFilled || active;
    final glyph = useFilled ? filledVariant(icon) : icon;
    final fg = color ??
        (active ? t.primary : t.textSecondary);
    final box = size + 16;
    Widget inner = Icon(glyph, size: size, color: fg);
    switch (style) {
      case ThemeIconStyle.cupertinoClean:
        // App Store: koi dabba nahi, saaf icon; active bhara neela.
        return SizedBox(width: box, height: box, child: Center(child: inner));
      case ThemeIconStyle.materialFilled:
        return Container(
          width: box, height: box,
          decoration: BoxDecoration(
            color: active ? t.primary.withValues(alpha: 0.18) : t.surfaceAlt,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Center(child: inner),
        );
      case ThemeIconStyle.glassPill:
        return Container(
          width: box, height: box,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: active ? 0.30 : 0.16),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
          ),
          child: Center(child: inner),
        );
      case ThemeIconStyle.neonAngular:
        return Container(
          width: box, height: box,
          decoration: BoxDecoration(
            color: t.surfaceAlt,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: t.primary.withValues(alpha: active ? 0.9 : 0.35),
              width: 1.2,
            ),
            boxShadow: active
                ? [BoxShadow(color: t.primary.withValues(alpha: 0.55), blurRadius: 12)]
                : null,
          ),
          child: Center(child: inner),
        );
      case ThemeIconStyle.gradientBubble:
        return Container(
          width: box, height: box,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                t.primary.withValues(alpha: active ? 0.95 : 0.35),
                t.secondary.withValues(alpha: active ? 0.95 : 0.35),
              ],
            ),
          ),
          child: Center(
            child: Icon(glyph, size: size,
                color: active ? Colors.white : fg),
          ),
        );
      case ThemeIconStyle.neumorphicPressed:
        return Container(
          width: box, height: box,
          decoration: BoxDecoration(
            color: t.surface,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(color: Colors.white.withValues(alpha: 0.7),
                  blurRadius: 8, offset: const Offset(-3, -3)),
              BoxShadow(color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 9, offset: const Offset(4, 4)),
            ],
          ),
          child: Center(child: inner),
        );
      case ThemeIconStyle.paperSticker:
        // Kagaz sticker: safed dabba, dashed kinara, tape, halki tedhi.
        return Transform.rotate(
          angle: -0.045,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: box, height: box,
                decoration: BoxDecoration(
                  color: t.surface,
                  borderRadius: BorderRadius.circular(7),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 5, offset: const Offset(1.5, 2.5)),
                  ],
                ),
                child: CustomPaint(
                  painter: DashedBorderPainter(
                      color: t.primary.withValues(alpha: 0.75), radius: 7),
                  child: Center(child: inner),
                ),
              ),
              Positioned(
                top: -5, left: box / 2 - 11,
                child: Transform.rotate(
                  angle: 0.06,
                  child: Container(
                    width: 22, height: 9,
                    color: const Color(0xFFE8D28A).withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
        );
      case ThemeIconStyle.clayPuffy:
        // Puffy clay blob: pastel gola, upar chamak, naram parchaai.
        return Container(
          width: box, height: box,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(box * 0.42),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(t.surface, t.primary, active ? 0.45 : 0.22)!,
                Color.lerp(t.surfaceAlt, t.secondary, active ? 0.4 : 0.18)!,
              ],
            ),
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.65), width: 1.4),
            boxShadow: [
              BoxShadow(color: t.primary.withValues(alpha: 0.35),
                  blurRadius: 10, offset: const Offset(0, 5)),
              BoxShadow(color: Colors.white.withValues(alpha: 0.8),
                  blurRadius: 6, offset: const Offset(-3, -3)),
            ],
          ),
          child: Center(child: inner),
        );
    }
  }
}

/// Dashed (silaai wali) border — Paper Craft ki pehchan.
class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double inset;
  const DashedBorderPainter({
    required this.color,
    this.radius = 10,
    this.inset = 3.5,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(inset, inset, size.width - inset * 2,
          size.height - inset * 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10.5;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedBorderPainter old) =>
      old.color != color || old.radius != radius || old.inset != inset;
}

class UiSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;
  const UiSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final big = t.premiumColorTheme == PremiumColorTheme.cupertinoStore;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: t.textPrimary,
                  fontSize: big ? 24 : 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: big ? -0.5 : 0,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: TextStyle(color: t.textSecondary, fontSize: 12.5),
                ),
            ],
          ),
        ),
        if (onSeeAll != null)
          TextButton(onPressed: onSeeAll, child: const Text('See all')),
      ],
    );
  }
}

class UiSearchBar extends StatelessWidget {
  final String hint;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  const UiSearchBar({super.key, this.hint = 'Search apps…', this.onTap, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final radius = switch (t.premiumColorTheme) {
      PremiumColorTheme.liquidGlass => 999.0,
      PremiumColorTheme.cupertinoStore => 14.0,
      PremiumColorTheme.playMaterial => 28.0,
      PremiumColorTheme.neonArena => 16.0,
      PremiumColorTheme.auroraPop => 999.0,
      PremiumColorTheme.softCloud => 22.0,
      PremiumColorTheme.paperCraft => 10.0,
      PremiumColorTheme.claymorphism => 999.0,
      _ => t.premiumColorTheme.searchRadius,
    };
    return TextField(
      readOnly: onTap != null,
      onTap: onTap,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(Icons.search_rounded, color: t.textSecondary),
        filled: true,
        fillColor: t.surface.withValues(
          alpha: t.premiumColorTheme.isGlass ||
                  t.premiumColorTheme.isAnime
              ? 0.55
              : 1,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: t.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: t.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: BorderSide(color: t.primary, width: 1.6),
        ),
      ),
    );
  }
}

/// Install button: theme ke hisaab se shakal. Cupertino mein chhota
/// pill GET, Neon mein glow gradient, baaki bhara pill. Progress
/// asal download se aata hai — nakli percent kabhi nahi.
class UiInstallButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final double? progress;
  const UiInstallButton({
    super.key,
    required this.label,
    this.onPressed,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final cupertino = t.premiumColorTheme == PremiumColorTheme.cupertinoStore;
    final neon = t.premiumColorTheme == PremiumColorTheme.neonArena ||
        t.premiumColorTheme.isAnime;
    final paper = t.premiumColorTheme == PremiumColorTheme.paperCraft;
    final clay = t.premiumColorTheme == PremiumColorTheme.claymorphism;
    final text = progress != null
        ? '${(progress! * 100).round()}%'
        : (cupertino && label == 'Install' ? 'GET' : label);
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 72),
          padding: EdgeInsets.symmetric(
            horizontal: cupertino ? 18 : 22,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            gradient: neon
                ? LinearGradient(colors: [t.primary, t.secondary])
                : null,
            color: neon
                ? null
                : (cupertino
                      ? t.primary.withValues(alpha: 0.14)
                      : t.primary),
            borderRadius: BorderRadius.circular(paper ? 8 : 999),
            border: paper
                ? Border.all(color: t.textPrimary.withValues(alpha: 0.55), width: 1.2)
                : clay
                ? Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.6)
                : null,
            boxShadow: neon
                ? [
                    BoxShadow(
                      color: t.primary.withValues(alpha: 0.45),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : clay
                ? [
                    BoxShadow(
                      color: t.primary.withValues(alpha: 0.45),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.8),
                      blurRadius: 6,
                      offset: const Offset(-2, -2),
                    ),
                  ]
                : paper
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.20),
                      blurRadius: 4,
                      offset: const Offset(1.5, 2.5),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              color: cupertino ? t.primary : t.onAccent,
              fontWeight: FontWeight.w900,
              fontSize: cupertino ? 13 : 14,
            ),
          ),
        ),
      ),
    );
  }
}

class UiCategoryChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;
  const UiCategoryChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ChoiceChip(
      avatar: icon == null
          ? null
          : Icon(
              icon,
              size: 16,
              color: selected ? t.onAccent : t.textSecondary,
            ),
      label: Text(label),
      selected: selected,
      onSelected: onTap == null ? null : (_) => onTap!(),
    );
  }
}

class UiProgressBar extends StatelessWidget {
  final double? value;
  const UiProgressBar({super.key, this.value});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 6,
        backgroundColor: t.surfaceAlt,
        valueColor: AlwaysStoppedAnimation(t.primary),
      ),
    );
  }
}

class UiToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const UiToggle({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) =>
      Switch(value: value, onChanged: onChanged);
}

class UiEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  const UiEmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: t.textSecondary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(color: t.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class UiErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const UiErrorState({super.key, required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 52, color: t.danger),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: t.textPrimary),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              UiInstallButton(label: 'Retry', onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}

class UiLoadingSkeleton extends StatelessWidget {
  final int rows;
  const UiLoadingSkeleton({super.key, this.rows = 4});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      children: [
        for (var i = 0; i < rows; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            height: 76,
            decoration: BoxDecoration(
              color: t.surfaceAlt.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(t.cardRadius),
            ),
          ),
      ],
    );
  }
}

/// Theme wala background: Liquid Glass/Aurora par gradient mesh,
/// baaki par saaf bg rang. Animated sirf jab motion Full ho.
class UiThemeBackground extends StatelessWidget {
  final Widget child;
  const UiThemeBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = t.premiumColorTheme;
    if (theme == PremiumColorTheme.paperCraft) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [t.bgTop, t.bgBottom],
          ),
        ),
        child: CustomPaint(painter: PaperTexturePainter(t.border), child: child),
      );
    }
    if (theme == PremiumColorTheme.claymorphism) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [t.bgTop, t.bgBottom],
          ),
        ),
        child: CustomPaint(
          painter: ClayBlobPainter(t.primary, t.secondary, t.accent),
          child: child,
        ),
      );
    }
    if (theme != PremiumColorTheme.liquidGlass &&
        theme != PremiumColorTheme.auroraPop) {
      return ColoredBox(color: t.bgTop, child: child);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            t.bgTop,
            theme.gradientColors[1].withValues(alpha: 0.55),
            t.bgBottom,
          ],
        ),
      ),
      child: child,
    );
  }
}


/// Home par theme ka layout andaaz: Cupertino editorial date/title,
/// Play tabs, Neon stat tiles, Aurora bento, Liquid glass panel,
/// Soft Cloud pressed tiles. Ginti hamesha asal catalog se aati hai.
class UiThemeHomeStrip extends StatelessWidget {
  final int totalApps;
  final int updatesCount;
  final int categoriesCount;
  final VoidCallback? onCategories;
  final VoidCallback? onTrending;
  final VoidCallback? onDownloads;
  const UiThemeHomeStrip({
    super.key,
    required this.totalApps,
    required this.updatesCount,
    required this.categoriesCount,
    this.onCategories,
    this.onTrending,
    this.onDownloads,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = t.premiumColorTheme;
    final now = DateTime.now();
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    const days = ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'];
    Widget tile(String value, String label, IconData icon, VoidCallback? onTap) {
      return Expanded(
        child: Semantics(
          button: onTap != null,
          label: '$label $value',
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 64),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: t.surface.withValues(alpha: theme.isGlass ? 0.5 : 1),
                borderRadius: BorderRadius.circular(t.cardRadius),
                border: Border.all(color: theme == PremiumColorTheme.softCloud ? Colors.transparent : t.border),
                boxShadow: theme == PremiumColorTheme.claymorphism
                    ? [
                        BoxShadow(color: t.primary.withValues(alpha: 0.30), blurRadius: 12, offset: const Offset(0, 6)),
                        BoxShadow(color: Colors.white.withValues(alpha: 0.85), blurRadius: 8, offset: const Offset(-3, -3)),
                      ]
                    : theme == PremiumColorTheme.paperCraft
                    ? [BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 5, offset: const Offset(1.5, 3))]
                    : theme == PremiumColorTheme.softCloud
                    ? [
                        BoxShadow(color: Colors.white.withValues(alpha: 0.75), blurRadius: 10, offset: const Offset(-4, -4)),
                        BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 12, offset: const Offset(5, 5)),
                      ]
                    : theme == PremiumColorTheme.neonArena
                    ? [BoxShadow(color: t.primary.withValues(alpha: 0.22), blurRadius: 14, offset: const Offset(0, 4))]
                    : null,
                gradient: theme == PremiumColorTheme.auroraPop
                    ? LinearGradient(colors: [t.primary.withValues(alpha: 0.16), t.secondary.withValues(alpha: 0.16)])
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  UiThemeIcon(icon: icon, active: true, size: 17),
                  const SizedBox(height: 4),
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textPrimary, fontSize: 16, fontWeight: FontWeight.w900)),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: t.textSecondary, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (theme == PremiumColorTheme.cupertinoStore) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}',
              style: TextStyle(color: t.textSecondary, fontSize: 13, fontWeight: FontWeight.w700)),
          Text('Today', style: TextStyle(color: t.textPrimary, fontSize: 34, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -0.6)),
          Text('$totalApps open-source apps • $categoriesCount categories',
              style: TextStyle(color: t.textSecondary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          // App Store editorial card: bada rang-biranga card,
          // andar chhota GET pill — select karte hi pehchan.
          Container(
            height: 144,
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6), Color(0xFFBF5AF2)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('FEATURED',
                    style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                const SizedBox(height: 4),
                const Text('Open-source apps,\nbilkul free',
                    style: TextStyle(color: Colors.white, fontSize: 22, height: 1.12, fontWeight: FontWeight.w900, letterSpacing: -0.4)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text('GET',
                      style: TextStyle(color: Color(0xFF0A84FF), fontSize: 13, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
        ],
      );
    }
    if (theme == PremiumColorTheme.playMaterial) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          UiCategoryChip(label: 'For you', icon: Icons.home_rounded, selected: true, onTap: onTrending),
          UiCategoryChip(label: 'Top', icon: Icons.emoji_events_rounded, onTap: onTrending),
          UiCategoryChip(label: 'New', icon: Icons.new_releases_rounded, onTap: onTrending),
          UiCategoryChip(label: 'Categories', icon: Icons.grid_view_rounded, onTap: onCategories),
        ],
      );
    }
    return Row(
      children: [
        tile('$totalApps', 'Apps', Icons.apps_rounded, onTrending),
        const SizedBox(width: 10),
        tile('$categoriesCount', 'Categories', Icons.grid_view_rounded, onCategories),
        const SizedBox(width: 10),
        tile('$updatesCount', 'Updates', Icons.system_update_rounded, onDownloads),
      ],
    );
  }
}

/// Page title ka theme andaaz (Cupertino bada, baaki compact).
class UiThemePageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  const UiThemePageHeader({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final big = t.premiumColorTheme == PremiumColorTheme.cupertinoStore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(
              color: t.textPrimary,
              fontSize: big ? 34 : 24,
              height: 1.05,
              fontWeight: FontWeight.w900,
              letterSpacing: big ? -0.6 : 0,
            )),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: TextStyle(color: t.textSecondary, fontWeight: FontWeight.w600)),
        ],
      ],
    );
  }
}

/// Paper Craft background: halke reshe (fibers) + bindu — kagaz
/// jaisa, bina bhaari image ke.
class PaperTexturePainter extends CustomPainter {
  final Color ink;
  const PaperTexturePainter(this.ink);

  @override
  void paint(Canvas canvas, Size size) {
    final dot = Paint()..color = ink.withValues(alpha: 0.16);
    for (var y = 14.0; y < size.height; y += 26) {
      for (var x = 12.0; x < size.width; x += 26) {
        canvas.drawCircle(Offset(x, y), 1.1, dot);
      }
    }
    final fiber = Paint()
      ..color = ink.withValues(alpha: 0.10)
      ..strokeWidth = 1;
    for (var i = 0; i < 42; i++) {
      final x = (i * 67.3) % size.width;
      final y = (i * 113.7) % size.height;
      canvas.drawLine(Offset(x, y), Offset(x + 14, y + 3), fiber);
    }
  }

  @override
  bool shouldRepaint(covariant PaperTexturePainter old) => old.ink != ink;
}

/// Clay background: bade pastel gole (blobs) kinaron par.
class ClayBlobPainter extends CustomPainter {
  final Color a;
  final Color b;
  final Color c;
  const ClayBlobPainter(this.a, this.b, this.c);

  @override
  void paint(Canvas canvas, Size size) {
    void blob(Offset o, double r, Color col) => canvas.drawCircle(
          o, r, Paint()..color = col.withValues(alpha: 0.16));
    blob(Offset(size.width * 0.92, size.height * 0.06), 95, a);
    blob(Offset(size.width * 0.04, size.height * 0.34), 70, b);
    blob(Offset(size.width * 0.88, size.height * 0.72), 82, c);
    blob(Offset(size.width * 0.16, size.height * 0.94), 60, a);
  }

  @override
  bool shouldRepaint(covariant ClayBlobPainter old) =>
      old.a != a || old.b != b || old.c != c;
}
