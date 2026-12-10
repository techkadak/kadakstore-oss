import 'package:cached_network_image/cached_network_image.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../theme/kadak_theme.dart';
import '../theme/theme_models.dart';

class AppIconAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double size;
  final String? heroTag;

  const AppIconAvatar({
    super.key,
    required this.imageUrl,
    required this.name,
    this.size = 56,
    this.heroTag,
  });

  ShapeBorder _shape(AppIconShape style) {
    switch (style) {
      case AppIconShape.circle:
        return const CircleBorder();
      case AppIconShape.squircle:
        return ContinuousRectangleBorder(borderRadius: BorderRadius.circular(size * 0.62));
      case AppIconShape.roundedSquare:
        return RoundedRectangleBorder(borderRadius: BorderRadius.circular(size * 0.24));
      case AppIconShape.cutCorner:
        return BeveledRectangleBorder(borderRadius: BorderRadius.circular(size * 0.22));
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
              : [
                  tokens.primary.withValues(alpha: tokens.neoBrutalist ? 0.85 : 0.25),
                  tokens.secondary.withValues(alpha: tokens.neoBrutalist ? 0.25 : 0.22),
                ],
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
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: BoxFit.cover,
              errorWidget: (_, _, _) => Center(
                child: Text(
                  letter,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: size * 0.4,
                    color: tokens.primary,
                  ),
                ),
              ),
            )
          : Center(
              child: Text(
                letter,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: size * 0.4,
                  color: tokens.primary,
                ),
              ),
            ),
    );

    if (heroTag != null) {
      return Hero(tag: heroTag!, child: inner);
    }
    return inner;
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
