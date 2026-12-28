// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../logic/app_icon_logic.dart';
import '../logic/featured_logic.dart';
import '../models/models.dart';
import '../theme/kadak_theme.dart';
import 'app_icon_avatar.dart';
import 'glass_surface.dart';
import 'kadak_card_fx.dart';
import 'kadak_motion.dart';
import '../winter/winter_snow.dart';

/// Home ke TOP par featured/sponsored app card (v3.15.0).
/// Crown + "Featured" label saaf dikhta hai (sponsored hai toh
/// chhupaya nahi jaata). Tap: slug catalog mein mile toh app
/// details (install wahan se), warna official link khulta hai.
/// Featured na ho/expire ho toh ye widget banta hi nahi — home
/// layout bilkul pehle jaisa.
class FeaturedAppCard extends StatelessWidget {
  final FeaturedApp featured;

  /// Catalog mein wahi app (slug match) — icon chain + details
  /// ke liye. Null ho toh featured ke apne icon/link se kaam.
  final StoreApp? catalogApp;
  final VoidCallback onTap;

  const FeaturedAppCard({
    super.key,
    required this.featured,
    required this.onTap,
    this.catalogApp,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final app = catalogApp;
    return SpringPress(
      onTap: onTap,
      child: IgnorePointer(
        child: SnowCap(
          enabled: tokens.isWinter,
          seed: featured.name.hashCode,
          height: tokens.winterVariant.spec.snowCapHeight * 0.85,
          icicles: false,
          child: KadakCardFx(
            seed: featured.name.hashCode,
            child: KadakSurface(
              key: const Key('featured-app-card'),
              frozenSeed: featured.name.hashCode,
              padding: const EdgeInsets.all(14),
              borderColor: const Color(0xFFF5B921).withValues(alpha: 0.65),
              onTap: onTap,
              child: Row(
                children: [
                  AppIconAvatar(
                    imageUrl: featured.iconUrl ?? app?.iconUrl,
                    fallbackUrls: app == null
                        ? const []
                        : appIconFallbackUrls(app),
                    name: featured.name,
                    emoji: app?.emoji,
                    size: 58,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.workspace_premium_rounded,
                              color: Color(0xFFF5B921),
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Featured',
                              style: TextStyle(
                                color: const Color(0xFFF5B921),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          featured.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        if (featured.tagline != null &&
                            featured.tagline!.trim().isNotEmpty)
                          Text(
                            featured.tagline!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: tokens.textSecondary),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: tokens.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
