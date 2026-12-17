// import 'dart:convert';

// import 'package:firebase_remote_config/firebase_remote_config.dart';
// import 'package:flutter/material.dart';
// import 'package:smartfujairah/models/splash_config_model.dart';

// // ── Announcement model ───────────────────────────────────────────
// class AppAnnouncement {
//   final bool isActive;
//   final Map<String, String> messages;

//   const AppAnnouncement({required this.isActive, required this.messages});

//   factory AppAnnouncement.fromJson(Map<String, dynamic> json) {
//     final rawMessages = json['messages'];

//     return AppAnnouncement(
//       isActive: _parseBool(json['is_active']),
//       messages: rawMessages is Map
//           ? rawMessages.map(
//               (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
//             )
//           : <String, String>{},
//     );
//   }

//   String message(String lang) {
//     final localizedMessage = messages[lang]?.trim();

//     if (localizedMessage != null && localizedMessage.isNotEmpty) {
//       return localizedMessage;
//     }

//     return messages['en']?.trim() ?? '';
//   }

//   static bool _parseBool(dynamic value) {
//     if (value is bool) return value;
//     if (value is num) return value == 1;

//     final normalized = value?.toString().trim().toLowerCase();
//     return normalized == 'true' || normalized == '1';
//   }
// }

// /// Remote Config service for feature flags.
// class RemoteConfigService {
//   RemoteConfigService._internal();

//   static final RemoteConfigService _instance = RemoteConfigService._internal();

//   factory RemoteConfigService() => _instance;

//   final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

//   final Map<String, bool> _homeScreenFeatures = {};
//   final List<int> _hiddenServiceCategoryIds = [];
//   final List<int> _hiddenServiceIds = [];
//   final List<AppAnnouncement> _announcements = [];

//   SplashConfig? _splashConfig;

//   Future<void> initialize() async {
//     try {
//       await _remoteConfig.setConfigSettings(
//         RemoteConfigSettings(
//           fetchTimeout: const Duration(minutes: 1),
//           minimumFetchInterval: Duration.zero,
//         ),
//       );

//       await _remoteConfig.setDefaults({
//         'home_screen_features': '[]',
//         'hide_service_categories': '[]',
//         'hide_services': '[]',
//         'announcements_list': '[]',
//         'splash_config': '{}',
//       });

//       final activated = await _remoteConfig.fetchAndActivate();

//       _parseAllConfig();

//       debugPrint('✅ Remote Config initialized');
//       debugPrint('🔄 New values activated: $activated');
//       debugPrint('🏠 Home features: $_homeScreenFeatures');
//       debugPrint('🚫 Hidden category IDs: $_hiddenServiceCategoryIds');
//       debugPrint('🚫 Hidden service IDs: $_hiddenServiceIds');
//       debugPrint('📢 Active announcements: ${_announcements.length}');
//       debugPrint('🎨 Splash config: $_splashConfig');
//     } catch (error, stackTrace) {
//       debugPrint('❌ Remote Config initialization error: $error');
//       debugPrintStack(stackTrace: stackTrace);

//       // Parse the currently activated/default values if fetch fails.
//       _parseAllConfig();
//     }
//   }

//   void _parseAllConfig() {
//     _parseHomeScreenFeatures();
//     _parseHiddenServiceCategories();
//     _parseHiddenServices();
//     _parseAnnouncements();
//     _parseSplashConfig();
//   }

//   void _parseHomeScreenFeatures() {
//     _homeScreenFeatures.clear();

//     try {
//       final raw = _remoteConfig.getString('home_screen_features').trim();

//       if (raw.isEmpty || raw == '[]') return;

//       final decoded = jsonDecode(raw);
//       if (decoded is! List) return;

//       for (final item in decoded) {
//         if (item is! Map) continue;

//         final feature = Map<String, dynamic>.from(item);
//         final id = feature['id']?.toString().trim();

//         if (id == null || id.isEmpty) continue;

//         _homeScreenFeatures[id] = _parseBool(feature['is_active']);
//       }
//     } catch (error) {
//       _homeScreenFeatures.clear();
//       debugPrint('❌ Error parsing home screen features: $error');
//     }
//   }

//   void _parseHiddenServiceCategories() {
//     _hiddenServiceCategoryIds.clear();

//     try {
//       final raw = _remoteConfig.getString('hide_service_categories').trim();

//       if (raw.isEmpty || raw == '[]') return;

//       final decoded = jsonDecode(raw);
//       if (decoded is! List) return;

//       for (final item in decoded) {
//         if (item is! Map) continue;

//         final category = Map<String, dynamic>.from(item);

//         if (!_parseBool(category['is_active'])) continue;

//         final packageId = _parseInt(category['PackageId']);

//         if (packageId != null) {
//           _hiddenServiceCategoryIds.add(packageId);
//         }
//       }
//     } catch (error) {
//       _hiddenServiceCategoryIds.clear();
//       debugPrint('❌ Error parsing hidden service categories: $error');
//     }
//   }

//   void _parseHiddenServices() {
//     _hiddenServiceIds.clear();

//     try {
//       final raw = _remoteConfig.getString('hide_services').trim();

//       if (raw.isEmpty || raw == '[]') return;

//       final decoded = jsonDecode(raw);
//       if (decoded is! List) return;

//       for (final item in decoded) {
//         if (item is! Map) continue;

//         final service = Map<String, dynamic>.from(item);

//         if (!_parseBool(service['is_active'])) continue;

//         final serviceId = _parseInt(service['serviceId']);

//         if (serviceId != null) {
//           _hiddenServiceIds.add(serviceId);
//         }
//       }
//     } catch (error) {
//       _hiddenServiceIds.clear();
//       debugPrint('❌ Error parsing hidden services: $error');
//     }
//   }

//   void _parseAnnouncements() {
//     // Clear old active announcements before processing new values.
//     _announcements.clear();

//     try {
//       final raw = _remoteConfig.getString('announcements_list').trim();

//       debugPrint('📢 Raw announcements value: $raw');

//       if (raw.isEmpty || raw == '{}' || raw == '[]') {
//         debugPrint('📢 No announcements configured');
//         return;
//       }

//       final decoded = jsonDecode(raw);
//       final List<dynamic> items;

//       // Support both the legacy object and the current array format.
//       if (decoded is List) {
//         items = decoded;
//       } else if (decoded is Map) {
//         items = [decoded];
//       } else {
//         debugPrint('⚠️ Invalid announcements format');
//         return;
//       }

//       for (final item in items) {
//         if (item is! Map) continue;

//         final announcement = AppAnnouncement.fromJson(
//           Map<String, dynamic>.from(item),
//         );

//         final hasMessage = announcement.messages.values.any(
//           (message) => message.trim().isNotEmpty,
//         );

//         if (announcement.isActive && hasMessage) {
//           _announcements.add(announcement);
//         }
//       }

//       debugPrint(
//         '📢 Announcements loaded: '
//         '${_announcements.length} active',
//       );
//     } catch (error) {
//       _announcements.clear();
//       debugPrint('❌ Error parsing announcements: $error');
//     }
//   }

//   void _parseSplashConfig() {
//     try {
//       final raw = _remoteConfig.getString('splash_config').trim();

//       if (raw.isEmpty || raw == '{}') {
//         _splashConfig = const SplashConfig();
//         return;
//       }

//       final decoded = jsonDecode(raw);

//       if (decoded is! Map) {
//         _splashConfig = const SplashConfig();
//         return;
//       }

//       _splashConfig = SplashConfig.fromJson(Map<String, dynamic>.from(decoded));

//       debugPrint(
//         '🎨 SplashConfig loaded: '
//         'title="${_splashConfig?.titleEn}"',
//       );
//     } catch (error) {
//       _splashConfig = const SplashConfig();
//       debugPrint('❌ Error parsing splash_config: $error');
//     }
//   }

//   Future<void> refresh() async {
//     try {
//       final activated = await _remoteConfig.fetchAndActivate();

//       _parseAllConfig();

//       debugPrint(
//         '🔄 Remote Config refreshed; '
//         'activated=$activated, '
//         'activeAnnouncements=${_announcements.length}',
//       );
//     } catch (error, stackTrace) {
//       debugPrint('❌ Remote Config refresh error: $error');
//       debugPrintStack(stackTrace: stackTrace);
//     }
//   }

//   SplashConfig getSplashConfig() {
//     return _splashConfig ?? const SplashConfig();
//   }

//   List<AppAnnouncement> getAnnouncements() {
//     return List<AppAnnouncement>.unmodifiable(_announcements);
//   }

//   AppAnnouncement? getAnnouncement() {
//     return _announcements.isEmpty ? null : _announcements.first;
//   }

//   bool isFeatureActive(String featureId) {
//     return _homeScreenFeatures[featureId] ?? true;
//   }

//   List<String> getActiveFeatures() {
//     return _homeScreenFeatures.entries
//         .where((entry) => entry.value)
//         .map((entry) => entry.key)
//         .toList(growable: false);
//   }

//   Map<String, bool> getAllFeatures() {
//     return Map<String, bool>.unmodifiable(_homeScreenFeatures);
//   }

//   List<int> getHiddenServiceCategoryIds() {
//     return List<int>.unmodifiable(_hiddenServiceCategoryIds);
//   }

//   bool isCategoryHidden(int packageId) {
//     return _hiddenServiceCategoryIds.contains(packageId);
//   }

//   List<int> getHiddenServiceIds() {
//     return List<int>.unmodifiable(_hiddenServiceIds);
//   }

//   bool isServiceHidden(int serviceId) {
//     return _hiddenServiceIds.contains(serviceId);
//   }

//   static bool _parseBool(dynamic value) {
//     if (value is bool) return value;
//     if (value is num) return value == 1;

//     final normalized = value?.toString().trim().toLowerCase();
//     return normalized == 'true' || normalized == '1';
//   }

//   static int? _parseInt(dynamic value) {
//     if (value is int) return value;
//     return int.tryParse(value?.toString().trim() ?? '');
//   }
// }

import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:smartfujairah/models/splash_config_model.dart';

// ── Announcement model ───────────────────────────────────────────
class AppAnnouncement {
  final bool isActive;
  final Map<String, String> messages;

  const AppAnnouncement({required this.isActive, required this.messages});

  factory AppAnnouncement.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'];

    return AppAnnouncement(
      isActive: _parseBool(json['is_active']),
      messages: rawMessages is Map
          ? rawMessages.map(
              (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
            )
          : <String, String>{},
    );
  }

  String message(String languageCode) {
    final localizedMessage = messages[languageCode]?.trim();

    if (localizedMessage != null && localizedMessage.isNotEmpty) {
      return localizedMessage;
    }

    return messages['en']?.trim() ?? '';
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;

    final normalized = value?.toString().trim().toLowerCase();

    return normalized == 'true' || normalized == '1';
  }
}

/// Remote Config service for feature flags.
///
/// FirebaseRemoteConfig is initialized lazily. This prevents crashes on web
/// when Firebase has not been configured or initialized.
class RemoteConfigService {
  RemoteConfigService._internal();

  static final RemoteConfigService _instance = RemoteConfigService._internal();

  factory RemoteConfigService() => _instance;

  FirebaseRemoteConfig? _remoteConfig;

  bool _initialized = false;
  Future<void>? _initializing;

  final Map<String, bool> _homeScreenFeatures = {};
  final List<int> _hiddenServiceCategoryIds = [];
  final List<int> _hiddenServiceIds = [];
  final List<AppAnnouncement> _announcements = [];

  SplashConfig? _splashConfig;

  bool get isInitialized => _initialized;

  bool get isFirebaseAvailable {
    try {
      return Firebase.apps.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // ── Initialization ─────────────────────────────────────────────

  Future<void> initialize() {
    if (_initialized) {
      return Future.value();
    }

    return _initializing ??= _initializeInternal().whenComplete(() {
      _initializing = null;
    });
  }

  Future<void> _initializeInternal() async {
    if (!isFirebaseAvailable) {
      debugPrint('Remote Config skipped: Firebase is not initialized');

      _applyLocalDefaults();
      _initialized = true;
      return;
    }

    try {
      final config = _remoteConfig ??= FirebaseRemoteConfig.instance;

      await config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(minutes: 1),
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(hours: 1),
        ),
      );

      await config.setDefaults({
        'home_screen_features': '[]',
        'hide_service_categories': '[]',
        'hide_services': '[]',
        'announcements_list': '[]',
        'splash_config': '{}',
      });

      final activated = await config.fetchAndActivate();

      _parseAllConfig();
      _initialized = true;

      debugPrint('Remote Config initialized');
      debugPrint('New values activated: $activated');
      debugPrint('Home features: $_homeScreenFeatures');
      debugPrint('Hidden category IDs: $_hiddenServiceCategoryIds');
      debugPrint('Hidden service IDs: $_hiddenServiceIds');
      debugPrint('Active announcements: ${_announcements.length}');
      debugPrint('Splash config: $_splashConfig');
    } catch (error, stackTrace) {
      debugPrint('Remote Config initialization error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (_remoteConfig != null) {
        _parseAllConfig();
      } else {
        _applyLocalDefaults();
      }

      _initialized = true;
    }
  }

  // ── Refresh ────────────────────────────────────────────────────

  Future<void> refresh() async {
    if (_remoteConfig == null) {
      if (!isFirebaseAvailable) {
        debugPrint(
          'Remote Config refresh skipped: '
          'Firebase is not initialized',
        );

        _applyLocalDefaults();
        _initialized = true;
        return;
      }

      // Firebase may have been initialized after this service was created.
      _initialized = false;
      await initialize();
      return;
    }

    try {
      final activated = await _remoteConfig!.fetchAndActivate();

      _parseAllConfig();

      debugPrint(
        'Remote Config refreshed; '
        'activated=$activated, '
        'activeAnnouncements=${_announcements.length}',
      );
    } catch (error, stackTrace) {
      debugPrint('Remote Config refresh error: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  // ── Defaults ───────────────────────────────────────────────────

  void _applyLocalDefaults() {
    _homeScreenFeatures.clear();
    _hiddenServiceCategoryIds.clear();
    _hiddenServiceIds.clear();
    _announcements.clear();
    _splashConfig = const SplashConfig();
  }

  String _getConfigString(String key, {required String fallback}) {
    final config = _remoteConfig;

    if (config == null) {
      return fallback;
    }

    try {
      final value = config.getString(key).trim();
      return value.isEmpty ? fallback : value;
    } catch (error) {
      debugPrint('Unable to read Remote Config key "$key": $error');
      return fallback;
    }
  }

  // ── Parsing ────────────────────────────────────────────────────

  void _parseAllConfig() {
    _parseHomeScreenFeatures();
    _parseHiddenServiceCategories();
    _parseHiddenServices();
    _parseAnnouncements();
    _parseSplashConfig();
  }

  void _parseHomeScreenFeatures() {
    _homeScreenFeatures.clear();

    try {
      final raw = _getConfigString('home_screen_features', fallback: '[]');

      if (raw.isEmpty || raw == '[]') return;

      final decoded = jsonDecode(raw);

      if (decoded is! List) return;

      for (final item in decoded) {
        if (item is! Map) continue;

        final feature = Map<String, dynamic>.from(item);

        final id = feature['id']?.toString().trim();

        if (id == null || id.isEmpty) continue;

        _homeScreenFeatures[id] = _parseBool(feature['is_active']);
      }
    } catch (error) {
      _homeScreenFeatures.clear();

      debugPrint('Error parsing home screen features: $error');
    }
  }

  void _parseHiddenServiceCategories() {
    _hiddenServiceCategoryIds.clear();

    try {
      final raw = _getConfigString('hide_service_categories', fallback: '[]');

      if (raw.isEmpty || raw == '[]') return;

      final decoded = jsonDecode(raw);

      if (decoded is! List) return;

      for (final item in decoded) {
        if (item is! Map) continue;

        final category = Map<String, dynamic>.from(item);

        if (!_parseBool(category['is_active'])) {
          continue;
        }

        final packageId = _parseInt(category['PackageId']);

        if (packageId != null) {
          _hiddenServiceCategoryIds.add(packageId);
        }
      }
    } catch (error) {
      _hiddenServiceCategoryIds.clear();

      debugPrint('Error parsing hidden service categories: $error');
    }
  }

  void _parseHiddenServices() {
    _hiddenServiceIds.clear();

    try {
      final raw = _getConfigString('hide_services', fallback: '[]');

      if (raw.isEmpty || raw == '[]') return;

      final decoded = jsonDecode(raw);

      if (decoded is! List) return;

      for (final item in decoded) {
        if (item is! Map) continue;

        final service = Map<String, dynamic>.from(item);

        if (!_parseBool(service['is_active'])) {
          continue;
        }

        final serviceId = _parseInt(service['serviceId']);

        if (serviceId != null) {
          _hiddenServiceIds.add(serviceId);
        }
      }
    } catch (error) {
      _hiddenServiceIds.clear();

      debugPrint('Error parsing hidden services: $error');
    }
  }

  void _parseAnnouncements() {
    _announcements.clear();

    try {
      final raw = _getConfigString('announcements_list', fallback: '[]');

      debugPrint('Raw announcements value: $raw');

      if (raw.isEmpty || raw == '{}' || raw == '[]') {
        debugPrint('No announcements configured');
        return;
      }

      final decoded = jsonDecode(raw);

      final List<dynamic> items;

      if (decoded is List) {
        items = decoded;
      } else if (decoded is Map) {
        items = [decoded];
      } else {
        debugPrint('Invalid announcements format');
        return;
      }

      for (final item in items) {
        if (item is! Map) continue;

        final announcement = AppAnnouncement.fromJson(
          Map<String, dynamic>.from(item),
        );

        final hasMessage = announcement.messages.values.any(
          (message) => message.trim().isNotEmpty,
        );

        if (announcement.isActive && hasMessage) {
          _announcements.add(announcement);
        }
      }

      debugPrint(
        'Announcements loaded: '
        '${_announcements.length} active',
      );
    } catch (error) {
      _announcements.clear();

      debugPrint('Error parsing announcements: $error');
    }
  }

  void _parseSplashConfig() {
    try {
      final raw = _getConfigString('splash_config', fallback: '{}');

      if (raw.isEmpty || raw == '{}') {
        _splashConfig = const SplashConfig();
        return;
      }

      final decoded = jsonDecode(raw);

      if (decoded is! Map) {
        _splashConfig = const SplashConfig();
        return;
      }

      _splashConfig = SplashConfig.fromJson(Map<String, dynamic>.from(decoded));

      debugPrint(
        'SplashConfig loaded: '
        'title="${_splashConfig?.titleEn}"',
      );
    } catch (error) {
      _splashConfig = const SplashConfig();

      debugPrint('Error parsing splash_config: $error');
    }
  }

  // ── Public getters ─────────────────────────────────────────────

  SplashConfig getSplashConfig() {
    return _splashConfig ?? const SplashConfig();
  }

  List<AppAnnouncement> getAnnouncements() {
    return List<AppAnnouncement>.unmodifiable(_announcements);
  }

  AppAnnouncement? getAnnouncement() {
    return _announcements.isEmpty ? null : _announcements.first;
  }

  bool isFeatureActive(String featureId) {
    return _homeScreenFeatures[featureId] ?? true;
  }

  List<String> getActiveFeatures() {
    return _homeScreenFeatures.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList(growable: false);
  }

  Map<String, bool> getAllFeatures() {
    return Map<String, bool>.unmodifiable(_homeScreenFeatures);
  }

  List<int> getHiddenServiceCategoryIds() {
    return List<int>.unmodifiable(_hiddenServiceCategoryIds);
  }

  bool isCategoryHidden(int packageId) {
    return _hiddenServiceCategoryIds.contains(packageId);
  }

  List<int> getHiddenServiceIds() {
    return List<int>.unmodifiable(_hiddenServiceIds);
  }

  bool isServiceHidden(int serviceId) {
    return _hiddenServiceIds.contains(serviceId);
  }

  // ── Parsing helpers ────────────────────────────────────────────

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 1;

    final normalized = value?.toString().trim().toLowerCase();

    return normalized == 'true' || normalized == '1';
  }

  static int? _parseInt(dynamic value) {
    if (value is int) return value;

    return int.tryParse(value?.toString().trim() ?? '');
  }
}
