// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../theme/kadak_theme.dart';
import 'app_icon_avatar.dart';
import 'glass_surface.dart';

class AppCard extends StatefulWidget {
  final StoreApp app;
  final VoidCallback onTap;
  final VoidCallback? onFavoriteTap;
  final bool isFavorite;
  final bool isInstalled;
  final bool hasUpdate;
  final bool enableHaptics;
  final bool compact;

  const AppCard({
    super.key,
    required this.app,
    required this.onTap,
    this.onFavoriteTap,
    this.isFavorite = false,
    this.isInstalled = false,
    this.hasUpdate = false,
    this.enableHaptics = true,
    this.compact = false,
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
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed && tokens.animationIntensity.scale > 0 ? 0.97 : 1.0,
        duration: tokens.motionDuration(140),
        curve: Curves.easeOutCubic,
        child: KadakSurface(
          padding: EdgeInsets.all(widget.compact ? 12 : 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppIconAvatar(
                imageUrl: app.iconUrl,
                name: app.name,
                size: widget.compact ? 50 : 58,
                heroTag: 'app-icon-${app.id}',
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            app.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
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
                              widget.hasUpdate
                                  ? 'UPDATE'
                                  : widget.isInstalled
                                      ? 'INSTALLED'
                                      : app.downloadAvailable
                                          ? 'APK'
                                          : 'PLAY',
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
                      maxLines: widget.compact ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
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
        ),
      ),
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
