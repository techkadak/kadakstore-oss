import 'package:cached_network_image/cached_network_image.dart';
import 'kadak_image_cache.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../responsive/kadak_performance_mode.dart';
import '../theme/kadak_theme.dart';
import '../theme/premium_design.dart';
import '../theme/theme_models.dart';

/// Ek icon URL ko render karne wala builder. [onError] call ho
/// toh chain agla official source try karti hai. Default builder
/// CachedNetworkImage/SvgPicture hai; test apna builder de sakta
/// hai taaki network/cache ke bina chain verify ho.
typedef AppIconImageBuilder = Widget Function(String url, VoidCallback onError);

/// App icon with official-source fallback chain (v3.15.0):
/// primary `imageUrl` (cache ke saath) -> [fallbackUrls] ek-ek
/// karke (CDN mirror, F-Droid icon, GitHub repo icon paths) ->
/// letter/emoji placeholder sirf aakhri option. Ek source fail
/// (404/network/decode) ho toh chup-chaap agla try hota hai,
/// crash kabhi nahi, size kabhi nahi badalta.
class AppIconAvatar extends StatefulWidget {
  final String? imageUrl;
  final String name;
  final double size;
  final String? heroTag;

  /// Catalog emoji — real icon na mile toh letter ki jagah ye.
  final String? emoji;

  /// Primary ke baad try hone wale official icon URL
  /// (`appIconFallbackUrls(app)` se aate hain).
  final List<String> fallbackUrls;

  /// Sirf test ke liye image builder override.
  final AppIconImageBuilder? imageBuilder;

  const AppIconAvatar({
    super.key,
    required this.imageUrl,
    required this.name,
    this.size = 56,
    this.heroTag,
    this.emoji,
    this.fallbackUrls = const [],
    this.imageBuilder,
  });

  @override
  State<AppIconAvatar> createState() => _AppIconAvatarState();
}

class _AppIconAvatarState extends State<AppIconAvatar> {
  int _index = 0;

  /// Try karne wale URL: primary pehle, phir fallbacks (dedupe).
  List<String> get _chain {
    final urls = <String>[];
    void add(String? url) {
      final u = url?.trim();
      if (u == null || u.isEmpty) return;
      if (!urls.contains(u)) urls.add(u);
    }

    add(widget.imageUrl);
    for (final url in widget.fallbackUrls) {
      add(url);
    }
    return urls;
  }

  @override
  void didUpdateWidget(AppIconAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Naya app/URL aaya toh chain shuru se — purani fail state
    // naye icon ko letter par atka nahi sakti.
    if (oldWidget.imageUrl != widget.imageUrl ||
        !_sameUrls(oldWidget.fallbackUrls, widget.fallbackUrls)) {
      _index = 0;
    }
  }

  bool _sameUrls(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _advance() {
    if (!mounted) return;
    // Build ke beech setState nahi — error callback frame ke
    // baad bhi aa sakta hai, isliye post-frame mein aage badho.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _index++);
    });
  }

  bool _isSvg(String url) =>
      url.toLowerCase().split('?').first.endsWith('.svg');

  ShapeBorder _shape(AppIconShape style) {
    final size = widget.size;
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
    final size = widget.size;
    final letter = widget.name.trim().isNotEmpty
        ? widget.name.trim()[0].toUpperCase()
        : 'K';
    final chain = _chain;
    final url = _index < chain.length ? chain[_index] : null;

    // v3.18.0: asal app-icon wahi, frame theme ke hisaab se —
    // Paper sticker (safed kinara+tape+tedha), Clay puffy gola,
    // Neon angular glow, Cupertino saaf squircle, baaki purana.
    final theme = tokens.premiumColorTheme;
    final shape = switch (theme) {
      PremiumColorTheme.claymorphism =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(size * 0.42)),
      PremiumColorTheme.paperCraft =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(size * 0.16)),
      PremiumColorTheme.neonArena =>
        BeveledRectangleBorder(borderRadius: BorderRadius.circular(size * 0.20)),
      PremiumColorTheme.cupertinoStore =>
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(size * 0.24)),
      _ => _shape(tokens.iconShape),
    };
    Widget inner = Container(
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
            : switch (theme) {
                PremiumColorTheme.claymorphism => [
                  BoxShadow(
                    color: tokens.primary.withValues(alpha: 0.38),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
                PremiumColorTheme.neonArena => [
                  BoxShadow(
                    color: tokens.primary.withValues(alpha: 0.45),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
                PremiumColorTheme.paperCraft => [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.20),
                    blurRadius: 5,
                    offset: const Offset(1.5, 3),
                  ),
                ],
                _ => null,
              },
      ),
      foregroundDecoration: tokens.neoBrutalist
          ? ShapeDecoration(
              shape: _outlinedShape(tokens.iconShape, tokens.border),
            )
          : switch (theme) {
              PremiumColorTheme.paperCraft => ShapeDecoration(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(size * 0.16),
                  side: BorderSide(
                    color: tokens.surface,
                    width: size * 0.07,
                  ),
                ),
              ),
              PremiumColorTheme.claymorphism => ShapeDecoration(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(size * 0.42),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.75),
                    width: 1.6,
                  ),
                ),
              ),
              PremiumColorTheme.neonArena => ShapeDecoration(
                shape: BeveledRectangleBorder(
                  borderRadius: BorderRadius.circular(size * 0.20),
                  side: BorderSide(
                    color: tokens.primary.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                ),
              ),
              _ => null,
            },
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? _letterPlaceholder(letter, tokens)
          : _buildIcon(context, url, letter, tokens),
    );

    if (theme == PremiumColorTheme.paperCraft) {
      inner = Transform.rotate(
        angle: -0.035,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            inner,
            Positioned(
              top: -5,
              left: size / 2 - 13,
              child: Transform.rotate(
                angle: 0.05,
                child: Container(
                  width: 26,
                  height: 10,
                  color: const Color(0xFFE8D28A).withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (widget.heroTag != null) {
      return Hero(tag: widget.heroTag!, child: inner);
    }
    return inner;
  }

  Widget _buildIcon(
    BuildContext context,
    String url,
    String letter,
    KadakDesignTokens tokens,
  ) {
    final size = widget.size;
    final builder = widget.imageBuilder;
    if (builder != null) return builder(url, _advance);
    if (_isSvg(url)) {
      // Kuch real official icon SVG hain (catalog ke 15) —
      // CachedNetworkImage unhe decode nahi kar sakta. Load fail
      // ho toh chain ka agla source, letter aakhri mein.
      return SvgPicture.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.contain,
        placeholderBuilder: (_) => _letterPlaceholder(letter, tokens),
        errorBuilder: (_, _, _) {
          _advance();
          return _letterPlaceholder(letter, tokens);
        },
      );
    }
    return CachedNetworkImage(
      // URL badle toh naya attempt saaf state se shuru ho.
      key: ValueKey(url),
      cacheManager: KadakImageCacheManager.instance,
      imageUrl: url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      // Decode at display size (DPR-aware) instead of the full
      // source image: less memory, no re-decode jank on rotation.
      memCacheWidth: _cacheExtent(context),
      memCacheHeight: _cacheExtent(context),
      // Same-size letter placeholder while loading, so the icon
      // never flashes blank or changes size.
      placeholder: (_, _) => _letterPlaceholder(letter, tokens),
      // Fail = chain ka agla official source; sab fail hon toh
      // letter/emoji hi aakhri option hai.
      errorWidget: (_, _, _) {
        _advance();
        return _letterPlaceholder(letter, tokens);
      },
      fadeInDuration: KadakPerformance.of(context).imageFadeInDuration,
      fadeOutDuration: const Duration(milliseconds: 80),
      useOldImageOnUrlChange: true,
    );
  }

  /// Physical-pixel decode size for this avatar at the current DPR,
  /// capped so huge source icons never decode at full resolution.
  int _cacheExtent(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return (widget.size * dpr).round().clamp(24, 512);
  }

  Widget _letterPlaceholder(String letter, KadakDesignTokens tokens) {
    final size = widget.size;
    final emoji = widget.emoji;
    final showEmoji = emoji != null && emoji.trim().isNotEmpty;
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          showEmoji ? emoji.trim() : letter,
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
    final size = widget.size;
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
