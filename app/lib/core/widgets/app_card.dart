// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../logic/catalog_logic.dart';
import '../models/models.dart';
import '../theme/kadak_theme.dart';
import 'app_icon_avatar.dart';
import 'crown_badge.dart';
import 'glass_surface.dart';

class AppCard extends StatefulWidget {
  final StoreApp app;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onQuickInstallTap;
  final bool isFavorite;
  final bool isInstalled;
  final bool hasUpdate;
  final bool enableHaptics;
  final bool compact;
  final bool gridTile;
  /// False for duplicate app ids in one list: duplicate Hero tags crash.
  final bool enableHero;

  const AppCard({
    super.key,
    required this.app,
    required this.onTap,
    this.onFavoriteTap,
    this.onQuickInstallTap,
    this.isFavorite = false,
    this.isInstalled = false,
    this.hasUpdate = false,
    this.enableHaptics = true,
    this.compact = false,
    this.gridTile = false,
    this.enableHero = true,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final app = widget.app;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        if (widget.enableHaptics) HapticFeedback.selectionClick();
        if (tokens.enableSoundFx) SystemSound.play(SystemSoundType.click);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed && tokens.animationIntensity.scale > 0 ? 0.97 : 1.0,
        duration: tokens.motionDuration(140),
        curve: Curves.easeOutCubic,
        child: _wrapSwipeIfEnabled(
          tokens,
          KadakSurface(
            padding: EdgeInsets.all(widget.compact || widget.gridTile ? 12 : 14),
            borderColor: tokens.adaptiveCardTint ? tokens.primary.withValues(alpha: 0.45) : null,
            child: widget.gridTile ? _buildGridTile(context, tokens, app) : _buildListRow(context, tokens, app),
          ),
        ),
      ),
    );
  }

  Widget _wrapSwipeIfEnabled(dynamic tokens, Widget child) {
    if (!tokens.enableCardSwipes || widget.gridTile || (widget.onFavoriteTap == null && widget.onQuickInstallTap == null)) {
      return child;
    }
    return Dismissible(
      key: ValueKey('swipe-${widget.app.id}'),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd && widget.onQuickInstallTap != null) {
          widget.onQuickInstallTap?.call();
        } else if (direction == DismissDirection.endToStart && widget.onFavoriteTap != null) {
          widget.onFavoriteTap?.call();
        }
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        decoration: BoxDecoration(
          color: tokens.primary.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        child: Row(
          children: [
            Icon(Icons.download_rounded, color: tokens.primary),
            const SizedBox(width: 6),
            Text('Queue APK', style: TextStyle(fontWeight: FontWeight.w700, color: tokens.primary)),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: tokens.accent.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('Bookmark', style: TextStyle(fontWeight: FontWeight.w700, color: tokens.accent)),
            const SizedBox(width: 6),
            Icon(Icons.bookmark_rounded, color: tokens.accent),
          ],
        ),
      ),
      child: child,
    );
  }

  Widget _buildGridTile(BuildContext context, dynamic tokens, StoreApp app) {
    final newToday = isNewToday(app);
    final badgeLabel = widget.hasUpdate
        ? 'UPDATE'
        : widget.isInstalled
            ? 'INSTALLED'
            : (app.downloadAvailable && app.playStoreUrl != null)
                ? 'FOSS+PLAY'
                : app.downloadAvailable
                    ? 'APK'
                    : 'PLAY';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            AppIconAvatar(
              imageUrl: app.iconUrl,
              name: app.name,
              size: 48,
              heroTag: widget.enableHero ? 'app-grid-${app.id}' : null,
            ),
            if (widget.onFavoriteTap != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  if (widget.enableHaptics) HapticFeedback.lightImpact();
                  widget.onFavoriteTap?.call();
                },
                icon: Icon(
                  widget.isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  size: 19,
                  color: widget.isFavorite ? tokens.primary : tokens.textSecondary,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                app.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            if (app.stars >= 2000 || app.isFeatured)
              Icon(Icons.verified_rounded, size: 14, color: tokens.primary),
          ],
        ),
        Text(
          app.tagline.isNotEmpty ? app.tagline : app.fullName,
          maxLines: tokens.cardDescriptionLines,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11.5),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _MetaPill(icon: Icons.star_rounded, label: formatCompactCount(app.stars), color: tokens.warning),
            if (newToday && !widget.hasUpdate)
              const NewTodayBadge(compact: true)
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: tokens.primary),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildListRow(BuildContext context, dynamic tokens, StoreApp app) {
    final badgeLabel = widget.hasUpdate
        ? 'UPDATE'
        : widget.isInstalled
            ? 'INSTALLED'
            : (app.downloadAvailable && app.playStoreUrl != null)
                ? 'FOSS+PLAY'
                : app.downloadAvailable
                    ? 'APK'
                    : 'PLAY';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppIconAvatar(
          imageUrl: app.iconUrl,
          name: app.name,
          size: widget.compact ? 50 : 58,
          heroTag: widget.enableHero ? 'app-icon-${app.id}' : null,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      app.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                  if (app.stars >= 2000 || app.isFeatured) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.verified_rounded, size: 15, color: tokens.primary),
                  ],
                  if (app.isDevPick) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: tokens.secondary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'PICK',
                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: tokens.secondary),
                      ),
                    ),
                  ],
                  if (isNewToday(app)) ...[
                    const SizedBox(width: 6),
                    const NewTodayBadge(compact: true),
                  ],
                  const Spacer(),
                  if (app.downloadAvailable || app.playStoreUrl != null)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: (widget.hasUpdate
                                ? tokens.warning
                                : app.downloadAvailable
                                    ? tokens.primary
                                    : tokens.accent)
                            .withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badgeLabel,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: widget.hasUpdate
                              ? tokens.warning
                              : app.downloadAvailable
                                  ? tokens.primary
                                  : tokens.accent,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                app.tagline.isNotEmpty ? app.tagline : app.fullName,
                maxLines: widget.compact ? 1 : tokens.cardDescriptionLines,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (tokens.showCardMetaPills) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _MetaPill(icon: Icons.star_rounded, label: formatCompactCount(app.stars), color: tokens.warning),
                    if (app.license != null) _MetaPill(icon: Icons.gavel_rounded, label: app.license!, color: tokens.secondary),
                    if (app.apkSizeBytes > 0)
                      _MetaPill(icon: Icons.storage_rounded, label: formatBytes(app.apkSizeBytes), color: tokens.accent),
                    if (app.latestVersion != null)
                      _MetaPill(icon: Icons.new_releases_outlined, label: 'v${app.latestVersion}', color: tokens.textSecondary),
                  ],
                ),
              ],
            ],
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.onQuickInstallTap != null && tokens.showQuickInstallOnCard && app.downloadAvailable)
              IconButton(
                tooltip: widget.hasUpdate ? 'Update APK' : 'Quick Download APK',
                onPressed: () {
                  if (widget.enableHaptics) HapticFeedback.selectionClick();
                  widget.onQuickInstallTap?.call();
                },
                icon: Icon(
                  widget.hasUpdate ? Icons.system_update_alt_rounded : Icons.download_for_offline_rounded,
                  color: widget.hasUpdate ? tokens.warning : tokens.primary,
                ),
              ),
            if (widget.onFavoriteTap != null)
              IconButton(
                onPressed: () {
                  if (widget.enableHaptics) HapticFeedback.lightImpact();
                  widget.onFavoriteTap?.call();
                },
                icon: AnimatedSwitcher(
                  duration: tokens.motionDuration(200),
                  child: Icon(
                    widget.isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    key: ValueKey(widget.isFavorite),
                    color: widget.isFavorite ? tokens.primary : tokens.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaPill({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: context.tokens.textSecondary,
          ),
        ),
      ],
    );
  }
}
