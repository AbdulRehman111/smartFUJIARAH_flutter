import 'dart:async';
import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart' as riverpod;
import 'package:nb_utils/nb_utils.dart';

import 'package:smartfujairah/app.dart';
import 'package:smartfujairah/core/permissions/webview_security.dart';
import 'package:smartfujairah/services/global_shake_detector.dart';
import 'package:smartfujairah/core/store/shared_preferences.dart';
import 'package:smartfujairah/core/translations/app_languages.dart';
import 'package:smartfujairah/core/translations/translations.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/services/analytics_service.dart';
import 'package:smartfujairah/services/app_rating_service.dart';
import 'package:smartfujairah/services/map_tile_cache.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

final ValueNotifier<User?> currentUser = ValueNotifier<User?>(null);

bool get isLoggedIn => currentUser.value != null;

bool _firebaseReady = false;
bool _crashlyticsReady = false;

bool get _supportsCrashlytics {
  if (kIsWeb) return false;

  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS;
}

bool get _supportsBackgroundMessaging {
  if (kIsWeb) return false;

  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

bool get _supportsShakeDetection {
  if (kIsWeb) return false;

  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

// Custom translation loader.
class TranslationAssetLoader extends AssetLoader {
  const TranslationAssetLoader();

  static final Map<String, Map<String, dynamic>> _cache = {};

  @override
  Future<Map<String, dynamic>> load(String fullPath, Locale locale) async {
    final languageCode = locale.languageCode;

    final cachedTranslations = _cache[languageCode];

    if (cachedTranslations != null) {
      return cachedTranslations;
    }

    final translations = Map<String, dynamic>.from(
      Translations.getTranslations(languageCode),
    );

    _cache[languageCode] = translations;

    return translations;
  }
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();

  debugPrint('Background message received: ${message.messageId}');
}

final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();

Future<void> main() async {
  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();

    if (kReleaseMode) {
      debugPrint = (String? message, {int? wrapWidth}) {};
    }

    await EasyLocalization.ensureInitialized();
    await WebViewSecurity.loadAllowedHosts();
    await initialize();
    await MapTileCache.initialize();

    // Firebase is disabled on web until Firebase web options are configured.
    if (!kIsWeb) {
      await _initializeFirebase();
    }

    debugPrint('[ShakeDebug] main.dart reached detector setup');
    debugPrint('[ShakeDebug] Platform: ${defaultTargetPlatform.name}');
    debugPrint('[ShakeDebug] Supports shake: $_supportsShakeDetection');

    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      debugPrint('[ShakeDebug] Calling GlobalShakeHandler.init()');

      GlobalShakeHandler.init(navigatorKey: navigatorKey);

      debugPrint('[ShakeDebug] Returned from GlobalShakeHandler.init()');
    } else {
      debugPrint('[ShakeDebug] Initialization skipped for this platform');
    }

    await UserPreferences.initializeCachedValues();

    final savedUser = await UserPreferences.getUser();
    currentUser.value = savedUser;

    // Firebase-based analytics only runs after Firebase initialization.
    if (_firebaseReady) {
      await AnalyticsService.setUserContext(savedUser);

      currentUser.addListener(() {
        AnalyticsService.setUserContext(currentUser.value);
      });

      AnalyticsService.logEvent(
        'app_start',
        params: {'is_logged_in': savedUser != null},
      );
    }

    unawaited(AppRatingService.trackAppOpen());

    runApp(
      EasyLocalization(
        supportedLocales: AppLanguages.supportedLocales,
        fallbackLocale: const Locale('en'),

        // Dummy path because a custom loader is being used.
        path: 'translations',
        assetLoader: const TranslationAssetLoader(),

        child: const riverpod.ProviderScope(child: MyApp()),
      ),
    );
  }, _handleZoneError);
}

Future<void> _initializeFirebase() async {
  try {
    await Firebase.initializeApp();
    _firebaseReady = true;

    if (_supportsCrashlytics) {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);

      _crashlyticsReady = true;

      FlutterError.onError = (details) {
        if (kDebugMode) FlutterError.presentError(details);
        FirebaseCrashlytics.instance.log(
          'flutter_framework_error library=${details.library ?? 'unknown'} '
          'type=${details.exception.runtimeType}',
        );
        FirebaseCrashlytics.instance.recordError(
          StateError(
            'Flutter framework failure (${details.exception.runtimeType})',
          ),
          details.stack,
          fatal: true,
          reason: 'flutter_framework_error',
          information: [
            'error_type=${details.exception.runtimeType}',
            'library=${details.library ?? 'unknown'}',
          ],
        );
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.log(
          'platform_error type=${error.runtimeType}',
        );
        FirebaseCrashlytics.instance.recordError(
          StateError('Platform failure (${error.runtimeType})'),
          stack,
          fatal: true,
          reason: 'platform_error',
          information: ['error_type=${error.runtimeType}'],
        );

        return true;
      };
    } else {
      FlutterError.onError = FlutterError.presentError;
    }

    if (_supportsBackgroundMessaging) {
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );
    }
  } catch (error, stack) {
    _firebaseReady = false;
    _crashlyticsReady = false;

    debugPrint('Firebase initialization failed (${error.runtimeType})');
    if (kDebugMode) debugPrintStack(stackTrace: stack);

    // Continue opening the application without Firebase.
  }
}

void _handleZoneError(Object error, StackTrace stack) {
  if (_crashlyticsReady) {
    AnalyticsService.logError(error, stack, fatal: true);
    return;
  }

  debugPrint('Uncaught zone error (${error.runtimeType})');
  if (kDebugMode) debugPrintStack(stackTrace: stack);
}
