
import 'package:flutter/foundation.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:smartfujairah/core/utils/secure_logger.dart';

class MapTileCache {
  MapTileCache._();

  static bool _ready = false;
  static bool get isReady => _ready;

  static Future<void>? _initialization;

  static Future<void> initialize() {
    if (kIsWeb || _ready) {
      return Future<void>.value();
    }

    return _initialization ??= _initialize();
  }

  static Future<void> _initialize() async {
    try {
      await FMTCObjectBoxBackend().initialise();

      // Create the store required by FMTCTileProvider.
      final store = FMTCStore('mapStore');

      if (!await store.manage.ready) {
        await store.manage.create();
      }

      _ready = true;
      secureLog('map.tile_cache_initialized');
    } catch (error) {
      _ready = false;
      _initialization = null;

      secureLog(
        'map.tile_cache_init_failed type=${error.runtimeType}',
      );
    }
  }
}
