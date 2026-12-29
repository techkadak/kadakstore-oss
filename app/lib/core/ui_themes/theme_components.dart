// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';

/// v3.17.0 theme engine ke shared components. Screens inhi ko use
/// karti hain — rang/radius/glass tokens se aata hai, hardcoded
/// nahi. Theme badalte hi layout andaaz badalta hai (radius, glass,
/// shadow, button shakal), sirf rang nahi.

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
          alpha: t.premiumColorTheme.isGlass ? 0.55 : 1,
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
    final neon = t.premiumColorTheme == PremiumColorTheme.neonArena;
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
            borderRadius: BorderRadius.circular(999),
            boxShadow: neon
                ? [
                    BoxShadow(
                      color: t.primary.withValues(alpha: 0.45),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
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
                boxShadow: theme == PremiumColorTheme.softCloud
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
                  Icon(icon, size: 17, color: t.primary),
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
