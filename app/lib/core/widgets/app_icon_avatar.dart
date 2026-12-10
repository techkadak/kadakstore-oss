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

    final inner = Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        shape: _shape(tokens.iconShape),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.primary.withValues(alpha: 0.25),
            tokens.secondary.withValues(alpha: 0.22),
          ],
        ),
      ),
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
}
