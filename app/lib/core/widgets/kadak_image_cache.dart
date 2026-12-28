import 'dart:io' as io;

import 'package:file/file.dart' as pkg_file;
import 'package:file/local.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Phase 8 — network image disk cache ki seema.
///
/// Pehle default cache manager tha: kitni bhi file, kitne bhi din —
/// kamzor phone ki storage bhar sakti thi. Ab zyada se zyada 300
/// file, 14 din purani apne aap saaf. Icon/screenshot/favicon sab
/// isi ek cache se jaate hain. Memory (decoded) cache ki seema
/// performance mode se banti hai (kadak_performance_mode.dart).
///
/// v3.15.0: icon fallback chain har card par CachedNetworkImage
/// laati hai, isliye cache folder banana kabhi throw nahi karna
/// chahiye — path_provider na mile (test/ajeeb device) toh
/// system temp folder, icon phir bhi load hoga, crash nahi.
class KadakImageCacheManager extends CacheManager with ImageCacheManager {
  static const String key = 'kadakImageCache';

  static final KadakImageCacheManager instance = KadakImageCacheManager._();

  KadakImageCacheManager._()
    : super(
        Config(
          key,
          stalePeriod: const Duration(days: 14),
          maxNrOfCacheObjects: 300,
          fileSystem: _SafeCacheFileSystem(key),
        ),
      );
}

class _SafeCacheFileSystem implements FileSystem {
  final String _key;
  Future<pkg_file.Directory>? _dir;

  _SafeCacheFileSystem(this._key);

  Future<pkg_file.Directory> _directory() async {
    io.Directory base;
    try {
      base = await getTemporaryDirectory();
    } catch (_) {
      base = io.Directory.systemTemp;
    }
    final directory = const LocalFileSystem().directory(
      p.join(base.path, _key),
    );
    try {
      await directory.create(recursive: true);
    } catch (_) {
      // Folder na bane toh bhi file path wapas do — cache manager
      // apni error handling se image errorWidget par jayega,
      // app crash nahi hoga.
    }
    return directory;
  }

  @override
  Future<pkg_file.File> createFile(String name) async {
    var directory = await (_dir ??= _directory());
    if (!await directory.exists()) {
      _dir = _directory();
      directory = await _dir!;
    }
    return directory.childFile(name);
  }
}
