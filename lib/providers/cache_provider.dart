import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/utils/cache_manager.dart';

/// Cache Manager Provider
final cacheManagerProvider = Provider<CacheManager>((ref) {
  return CacheManager();
});

/// Cache State Notifier
class CacheNotifier extends StateNotifier<AsyncValue<void>> {
  final CacheManager _cacheManager;

  CacheNotifier(this._cacheManager) : super(const AsyncData(null));

  // ==========================
  // SAVE CACHE
  // ==========================

  Future<void> saveCache(String key, dynamic data) async {
    try {
      await _cacheManager.saveCache(key, data);
    } catch (e, stack) {
      state = AsyncError(e, stack);
    }
  }

  // ==========================
  // GET CACHE
  // ==========================

  Future<dynamic> getCache(String key) async {
    try {
      return await _cacheManager.getCache(key);
    } catch (e) {
      return null;
    }
  }

  // ==========================
  // CATEGORY CACHE
  // ==========================

  Future<void> saveCategoryCache(
    String userType,
    String languageCode,
    dynamic data,
  ) async {
    final key = CacheKeys.categoryList(userType, languageCode);

    await saveCache(key, data);
  }

  Future<dynamic> getCategoryCache(String userType, String languageCode) async {
    final key = CacheKeys.categoryList(userType, languageCode);

    return await getCache(key);
  }

  // ==========================
  // SERVICE CACHE
  // ==========================

  Future<void> saveServiceCache(
    int packageId,
    String languageCode,
    dynamic data,
  ) async {
    final key = CacheKeys.serviceList(packageId, languageCode);

    await saveCache(key, data);
  }

  Future<dynamic> getServiceCache(int packageId, String languageCode) async {
    final key = CacheKeys.serviceList(packageId, languageCode);

    return await getCache(key);
  }

  // ==========================
  // CLEAR CACHE
  // ==========================

  Future<void> clearCategoryCache(String userType, String languageCode) async {
    state = const AsyncLoading();

    try {
      final key = CacheKeys.categoryList(userType, languageCode);

      await _cacheManager.clearCache(key);

      state = const AsyncData(null);
    } catch (e, stack) {
      state = AsyncError(e, stack);
    }
  }

  Future<void> clearServiceCache(int packageId, String languageCode) async {
    state = const AsyncLoading();

    try {
      final key = CacheKeys.serviceList(packageId, languageCode);

      await _cacheManager.clearCache(key);

      state = const AsyncData(null);
    } catch (e, stack) {
      state = AsyncError(e, stack);
    }
  }

  Future<void> clearAllCache() async {
    state = const AsyncLoading();

    try {
      await _cacheManager.clearAllCache();

      state = const AsyncData(null);
    } catch (e, stack) {
      state = AsyncError(e, stack);
    }
  }

  // ==========================
  // CACHE VALIDATION
  // ==========================

  Future<bool> isCategoryCacheValid(
    String userType,
    String languageCode,
  ) async {
    final key = CacheKeys.categoryList(userType, languageCode);

    return await _cacheManager.isCacheValid(key);
  }

  Future<bool> isServiceCacheValid(int packageId, String languageCode) async {
    final key = CacheKeys.serviceList(packageId, languageCode);

    return await _cacheManager.isCacheValid(key);
  }

  Future<DateTime?> getCategoryCacheTimestamp(
    String userType,
    String languageCode,
  ) async {
    final key = CacheKeys.categoryList(userType, languageCode);

    return await _cacheManager.getCacheTimestamp(key);
  }

  Future<DateTime?> getServiceCacheTimestamp(
    int packageId,
    String languageCode,
  ) async {
    final key = CacheKeys.serviceList(packageId, languageCode);

    return await _cacheManager.getCacheTimestamp(key);
  }
}

// Provider

final cacheNotifierProvider =
    StateNotifierProvider<CacheNotifier, AsyncValue<void>>((ref) {
      return CacheNotifier(ref.read(cacheManagerProvider));
    });

// WidgetRef Helpers

extension CacheRefreshExtension on WidgetRef {
  Future<void> clearAllCache() async {
    await read(cacheNotifierProvider.notifier).clearAllCache();
  }

  Future<dynamic> getCachedData(String key) async {
    return await read(cacheNotifierProvider.notifier).getCache(key);
  }
}
