import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartfujairah/core/utils/cache_manager.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/models/category_model.dart';
import 'package:smartfujairah/network/apis_services.dart';
import 'package:smartfujairah/providers/auth_provider.dart';
import 'package:smartfujairah/providers/cache_provider.dart';

/// Home UI State
class HomeUIState {
  final int currentTabIndex;
  final bool showNotifications;
  final bool showAllServices;
  final bool isLoading;
  final List<Category> categories;
  final String? error;

  const HomeUIState({
    this.currentTabIndex = 0,
    this.showNotifications = false,
    this.showAllServices = false,
    this.isLoading = true,
    this.categories = const [],
    this.error,
  });

  HomeUIState copyWith({
    int? currentTabIndex,
    bool? showNotifications,
    bool? showAllServices,
    bool? isLoading,
    List<Category>? categories,
    String? error,
  }) {
    return HomeUIState(
      currentTabIndex: currentTabIndex ?? this.currentTabIndex,
      showNotifications: showNotifications ?? this.showNotifications,
      showAllServices: showAllServices ?? this.showAllServices,
      isLoading: isLoading ?? this.isLoading,
      categories: categories ?? this.categories,
      error: error,
    );
  }
}

/// Home Notifier
class HomeNotifier extends StateNotifier<HomeUIState> {
  final CacheManager _cacheManager;

  HomeNotifier(this._cacheManager) : super(const HomeUIState());

  void setTab(int index) {
    state = state.copyWith(currentTabIndex: index);
  }

  void toggleNotifications() {
    state = state.copyWith(showNotifications: !state.showNotifications);
  }

  void hideNotifications() {
    state = state.copyWith(showNotifications: false);
  }

  void toggleShowAllServices() {
    state = state.copyWith(showAllServices: !state.showAllServices);
  }

  void setLoading(bool loading) {
    state = state.copyWith(isLoading: loading);
  }

  void setCategories(List<Category> categories) {
    state = state.copyWith(categories: categories, isLoading: false);
  }

  void setError(String? error) {
    state = state.copyWith(error: error, isLoading: false);
  }

  Future<void> fetchCategories(
    String userType,
    String languageCode, {
    bool? forceRefresh,
  }) async {
    final cache = CacheManager();

    final cacheKey = CacheKeys.categoryList(userType, languageCode);

    try {
      state = state.copyWith(isLoading: true, error: null);

      // First try cache
      if (forceRefresh != true) {
        final cached = await cache.getCachedData<List<dynamic>>(cacheKey);

        if (cached != null && cached.isNotEmpty) {
          final categories = Category.fromJsonList(cached);

          state = state.copyWith(categories: categories, isLoading: false);

          developer.log("📦 Categories loaded offline cache");

          return;
        }
      }

      // API
      final result = await Apis.getCategoryList(languageCode);

      await cache.saveCache(cacheKey, result.map((e) => e.toJson()).toList());

      state = state.copyWith(categories: result, isLoading: false);
    } catch (e) {
      developer.log("❌ Category API failed: $e");

      // FALLBACK CACHE
      final cached = await cache.getCachedData<List<dynamic>>(cacheKey);

      if (cached != null) {
        final categories = Category.fromJsonList(cached);

        state = state.copyWith(
          categories: categories,
          isLoading: false,
          error: null,
        );

        developer.log("📦 Loaded categories after API failure");
      } else {
        state = state.copyWith(isLoading: false, error: e.toString());
      }
    }
  }

  /// Force refresh categories from API (bypasses cache)
  Future<void> forceRefreshCategories(
    String userType,
    String languageCode,
  ) async {
    // Ensure userType is 'I' or 'B', not 'Individual' or 'Business'
    String actualUserType = userType;
    if (userType == 'Individual') {
      actualUserType = 'I';
    } else if (userType == 'Business' || userType == 'Company')
      actualUserType = 'B';

    developer.log(
      "🔄 HomeProvider - Force refreshing categories with userType: $actualUserType",
      name: 'HomeProvider',
    );
    await fetchCategories(actualUserType, languageCode, forceRefresh: true);
  }
}

/// Home UI State Provider
final homeUIProvider = StateNotifierProvider<HomeNotifier, HomeUIState>((ref) {
  return HomeNotifier(ref.read(cacheManagerProvider));
});

/// User info provider - watches auth state and provides user data
final userProvider = Provider<User?>((ref) {
  return ref.watch(authProvider).user;
});

/// Logged in status provider
final isLoggedInProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isAuthenticated;
});

/// Categories provider
final categoriesProvider = Provider<List<Category>>((ref) {
  return ref.watch(homeUIProvider).categories;
});
