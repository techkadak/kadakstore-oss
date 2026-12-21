import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Phase 8 — network image disk cache ki seema.
///
/// Pehle default cache manager tha: kitni bhi file, kitne bhi din —
/// kamzor phone ki storage bhar sakti thi. Ab zyada se zyada 300
/// file, 14 din purani apne aap saaf. Icon/screenshot/favicon sab
/// isi ek cache se jaate hain. Memory (decoded) cache ki seema
/// performance mode se banti hai (kadak_performance_mode.dart).
class KadakImageCacheManager extends CacheManager with ImageCacheManager {
  static const String key = 'kadakImageCache';

  static final KadakImageCacheManager instance = KadakImageCacheManager._();

  KadakImageCacheManager._()
    : super(
        Config(
          key,
          stalePeriod: const Duration(days: 14),
          maxNrOfCacheObjects: 300,
        ),
      );
}
