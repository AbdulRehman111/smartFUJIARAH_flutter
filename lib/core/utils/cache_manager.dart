import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cache configuration for API responses
class CacheConfig {
  final Duration expiryDuration;
  final String key;

  const CacheConfig({required this.expiryDuration, required this.key});
}

/// Cache manager for handling API response caching
class CacheManager {
  static final CacheManager _instance = CacheManager._internal();

  factory CacheManager() => _instance;

  CacheManager._internal();

  static const String _cachePrefix = 'api_cache_';
  static const String _timestampSuffix = '_timestamp';

  /// Get cached data if exists and valid
  Future<T?> getCachedData<T>(String cacheKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final timestamp = prefs.getInt('$_cachePrefix$cacheKey$_timestampSuffix');

      if (timestamp == null) return null;

      final cachedTime = DateTime.fromMillisecondsSinceEpoch(timestamp);

      final now = DateTime.now();

      // 24 hours expiry
      if (now.difference(cachedTime).inHours >= 24) {
        await clearCache(cacheKey);
        return null;
      }

      final cachedData = prefs.getString('$_cachePrefix$cacheKey');

      if (cachedData == null) return null;

      return jsonDecode(cachedData);
    } catch (e) {
      debugPrint("Cache read error: $e");
      return null;
    }
  }

  /// Save data to cache
  Future<void> saveCachedData<T>(String cacheKey, T data) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      debugPrint("💾 CACHE SAVE KEY: $cacheKey");

      debugPrint("💾 CACHE TYPE: ${data.runtimeType}");

      final encodedData = data is String ? data : jsonEncode(data);

      await prefs.setString('$_cachePrefix$cacheKey', encodedData);

      await prefs.setInt(
        '$_cachePrefix$cacheKey$_timestampSuffix',
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (e) {
      debugPrint('Error saving cache: $e');
    }
  }

  /// Wrapper for saving cache
  Future<void> saveCache(String key, dynamic data) async {
    await saveCachedData(key, data);
  }

  /// Wrapper for getting cache
  Future<dynamic> getCache(String key) async {
    return await getCachedData<dynamic>(key);
  }

  /// Clear specific cache
  Future<void> clearCache(String cacheKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.remove('$_cachePrefix$cacheKey');

      await prefs.remove('$_cachePrefix$cacheKey$_timestampSuffix');
    } catch (e) {
      debugPrint('Error clearing cache: $e');
    }
  }

  /// Clear all API cache
  Future<void> clearAllCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final keys = prefs
          .getKeys()
          .where((key) => key.startsWith(_cachePrefix))
          .toList();

      for (final key in keys) {
        await prefs.remove(key);
      }
    } catch (e) {
      debugPrint('Error clearing all cache: $e');
    }
  }

  /// Check cache validity
  Future<bool> isCacheValid(String cacheKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final timestamp = prefs.getInt('$_cachePrefix$cacheKey$_timestampSuffix');

      if (timestamp == null) {
        return false;
      }

      final cachedTime = DateTime.fromMillisecondsSinceEpoch(timestamp);

      return DateTime.now().difference(cachedTime).inHours < 24;
    } catch (e) {
      return false;
    }
  }

  /// Get cache timestamp
  Future<DateTime?> getCacheTimestamp(String cacheKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final timestamp = prefs.getInt('$_cachePrefix$cacheKey$_timestampSuffix');

      if (timestamp == null) {
        return null;
      }

      return DateTime.fromMillisecondsSinceEpoch(timestamp);
    } catch (e) {
      return null;
    }
  }
}

/// Cache keys
class CacheKeys {
  static String categoryList(String userType, String languageCode) =>
      'categories_${userType}_$languageCode';

  static String serviceList(int packageId, String languageCode) =>
      'services_${packageId}_$languageCode';
}
