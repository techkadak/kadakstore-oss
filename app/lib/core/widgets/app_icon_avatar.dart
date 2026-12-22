import 'package:cached_network_image/cached_network_image.dart';
import 'kadak_image_cache.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';

class AppIconAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double size;
  final String? heroTag;

  /// Catalog emoji — real icon na ho toh letter ki jagah ye dikhega.
  final String? emoji;

  const AppIconAvatar({
    super.key,
    required this.imageUrl,
    required this.name,
    this.size = 56,
    this.heroTag,
    this.emoji,
  });

  bool get _isSvg =>
      imageUrl != null &&
      imageUrl!.toLowerCase().split('?').first.endsWith('.svg');

  ShapeBorder _shape(AppIconShape style) {
    switch (style) {
      case AppIconShape.circle:
        return const CircleBorder();
      case AppIconShape.squircle:
        return ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.62),
        );
      case AppIconShape.roundedSquare:
        return RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.24),
        );
      case AppIconShape.cutCorner:
        return BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.22),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'K';

    final shape = _shape(tokens.iconShape);
    final inner = Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: shape,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tokens.pastelBloom
              ? [
                  tokens.primary.withValues(alpha: 0.24),
                  tokens.secondary.withValues(alpha: 0.28),
                ]
              : tokens.neoBrutalist
              ? [
                  tokens.primary.withValues(alpha: 0.85),
                  tokens.secondary.withValues(alpha: 0.25),
                ]
              // Default: asal icon ke peeche neutral surface, rang wala
              // gradient har icon par nahi.
              : [tokens.surfaceAlt, tokens.surface],
        ),
        shadows: tokens.neoBrutalist
            ? [
                BoxShadow(
                  color: tokens.border,
                  blurRadius: 0,
                  offset: const Offset(2.5, 2.5),
                ),
              ]
            : null,
      ),
      foregroundDecoration: tokens.neoBrutalist
          ? ShapeDecoration(
              shape: _outlinedShape(tokens.iconShape, tokens.border),
            )
          : null,
      clipBehavior: Clip.antiAlias,
      child: (imageUrl != null && imageUrl!.isNotEmpty)
          ? (_isSvg
                // Kuch real official icon SVG hain (catalog ke 12) —
                // CachedNetworkImage unhe decode nahi kar sakta.
                ? SvgPicture.network(
                    imageUrl!,
                    width: size,
                    height: size,
                    fit: BoxFit.contain,
                    placeholderBuilder: (_) =>
                        _letterPlaceholder(letter, tokens),
                  )
                : CachedNetworkImage(
                    cacheManager: KadakImageCacheManager.instance,
                    imageUrl: imageUrl!,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    // Decode at display size (DPR-aware) instead of the full
                    // source image: less memory, no re-decode jank on rotation.
                    memCacheWidth: _cacheExtent(context),
                    memCacheHeight: _cacheExtent(context),
                    // Same-size letter placeholder while loading / on error, so
                    // the icon never flashes blank or changes size.
                    placeholder: (_, _) => _letterPlaceholder(letter, tokens),
                    errorWidget: (_, _, _) =>
                        _letterPlaceholder(letter, tokens),
                    fadeInDuration: KadakPerformance.of(
                      context,
                    ).imageFadeInDuration,
                    fadeOutDuration: const Duration(milliseconds: 80),
                    // Keep the previous icon visible until the new one is
                    // ready (gapless URL changes, e.g. after rotation/rebuild).
                    useOldImageOnUrlChange: true,
                  ))
          : _letterPlaceholder(letter, tokens),
    );

    if (heroTag != null) {
      return Hero(tag: heroTag!, child: inner);
    }
    return inner;
  }

  /// Physical-pixel decode size for this avatar at the current DPR,
  /// capped so huge source icons never decode at full resolution.
  int _cacheExtent(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return (size * dpr).round().clamp(24, 512);
  }

  Widget _letterPlaceholder(String letter, KadakDesignTokens tokens) {
    final showEmoji = emoji != null && emoji!.trim().isNotEmpty;
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          showEmoji ? emoji!.trim() : letter,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: size * (showEmoji ? 0.5 : 0.4),
            color: tokens.textPrimary,
          ),
        ),
      ),
    );
  }

  ShapeBorder _outlinedShape(AppIconShape style, Color borderColor) {
    final side = BorderSide(color: borderColor, width: 2.0);
    switch (style) {
      case AppIconShape.circle:
        return CircleBorder(side: side);
      case AppIconShape.squircle:
        return ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.62),
          side: side,
        );
      case AppIconShape.roundedSquare:
        return RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.24),
          side: side,
        );
      case AppIconShape.cutCorner:
        return BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.22),
          side: side,
        );
    }
  }
}
