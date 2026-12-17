import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:smartfujairah/models/user_model.dart';
import 'package:smartfujairah/network/client_failure_reporter.dart';

import 'analytics_web_stub.dart'
    if (dart.library.js_interop) 'analytics_web.dart'
    as web_analytics;

class AnalyticsService {
  static final FirebaseAnalytics? _analytics = kIsWeb
      ? null
      : FirebaseAnalytics.instance;
  static Map<String, Object> _userEventParams = {'login_state': 'guest'};

  static FirebaseAnalytics? get instance => _analytics;

  static Map<String, Object>? _safeParams(Map<String, Object?>? params) {
    if (params == null) return null;

    final safe = <String, Object>{};
    params.forEach((key, value) {
      if (value == null) return;
      if (value is String || value is num) {
        safe[key] = value;
      } else if (value is bool) {
        safe[key] = value.toString();
      } else {
        safe[key] = value.toString();
      }
    });

    return safe.isEmpty ? null : safe;
  }

  static String safeEventName(String name) {
    final normalized = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    final safeName = normalized.isEmpty ? 'app_event' : normalized;
    return safeName.length <= 40 ? safeName : safeName.substring(0, 40);
  }

  static Map<String, Object> userEventParams() => Map.from(_userEventParams);

  static String _loginMethodName(String loginType) {
    return switch (loginType) {
      '0' => 'customer',
      '1' => 'company',
      '2' => 'uae_pass',
      _ => loginType.isEmpty ? 'unknown' : loginType,
    };
  }

  static Future setUserContext(User? user) async {
    try {
      if (user == null) {
        _userEventParams = {'login_state': 'guest'};
        await _analytics?.setUserId(id: null);
        await _analytics?.setUserProperty(name: 'login_state', value: 'guest');
        await _analytics?.setUserProperty(name: 'customer_type', value: null);
        await _analytics?.setUserProperty(name: 'login_type', value: null);
        if (!kIsWeb) {
          await FirebaseCrashlytics.instance.setUserIdentifier('guest');
          await FirebaseCrashlytics.instance.setCustomKey(
            'login_state',
            'guest',
          );
        }
        return;
      }

      final analyticsUserId = user.encryptedUserID.isNotEmpty
          ? user.encryptedUserID
          : user.id;
      final loginMethod = _loginMethodName(user.loginType);
      final customerType = user.customerType.isNotEmpty
          ? user.customerType
          : (user.isCustomer ? 'Customer' : 'Company');

      _userEventParams = {
        'login_state': 'logged_in',
        'customer_type': customerType,
        'login_type': loginMethod,
        'is_customer': user.isCustomer.toString(),
      };

      await setUserId(analyticsUserId);
      await _analytics?.setUserProperty(
        name: 'login_state',
        value: 'logged_in',
      );
      await _analytics?.setUserProperty(
        name: 'customer_type',
        value: customerType,
      );
      await _analytics?.setUserProperty(name: 'login_type', value: loginMethod);
      await _analytics?.setUserProperty(
        name: 'is_customer',
        value: user.isCustomer.toString(),
      );
      if (!kIsWeb) {
        await FirebaseCrashlytics.instance.setCustomKey(
          'login_state',
          'logged_in',
        );
        await FirebaseCrashlytics.instance.setCustomKey(
          'customer_type',
          customerType,
        );
        await FirebaseCrashlytics.instance.setCustomKey(
          'login_type',
          loginMethod,
        );
      }
    } catch (e, stack) {
      logError(e, stack);
    }
  }

  static Future logEvent(String name, {Map<String, Object?>? params}) async {
    try {
      final mergedParams = <String, Object?>{..._userEventParams, ...?params};
      if (_analytics != null) {
        await _analytics!.logEvent(
          name: safeEventName(name),
          parameters: _safeParams(mergedParams),
        );
      } else {
        web_analytics.logEvent(safeEventName(name), _safeParams(mergedParams));
      }
    } catch (e, stack) {
      logError(e, stack);
    }
  }

  static Future logLogin(String method) async {
    try {
      await _analytics?.logLogin(loginMethod: method);
    } catch (e, stack) {
      logError(e, stack);
    }
  }

  static Future logApiCall(String apiName, bool success) async {
    try {
      await _analytics?.logEvent(
        name: 'api_call',
        parameters: {
          'api_name': apiName,
          'status': success ? 'success' : 'fail',
        },
      );
    } catch (e, stack) {
      logError(e, stack);
    }
  }

  /// Records metadata for one completed HTTP request. Never pass request or
  /// response payloads here; URLs are reduced to a route template first.
  static Future logApiRequest({
    required String method,
    required Uri uri,
    required String apiType,
    required int? statusCode,
    required int durationMs,
    required String result,
    String? errorType,
  }) async {
    final route = ClientFailureReporter.safeRouteTemplate(uri.path);
    final params = <String, Object?>{
      'method': method.toUpperCase(),
      'host': uri.host,
      'route': route,
      'api_type': apiType,
      'status_code': statusCode,
      'duration_ms': durationMs.clamp(0, 600000),
      'result': result,
      'error_type': errorType,
    };

    try {
      await logEvent('api_request', params: params);
      if (!kIsWeb) {
        await FirebaseCrashlytics.instance.log(
          'api_request method=${method.toUpperCase()} host=${uri.host} '
          'route=$route status=${statusCode ?? 'none'} '
          'duration_ms=${durationMs.clamp(0, 600000)} result=$result'
          '${errorType == null ? '' : ' error_type=$errorType'}',
        );
      }
    } catch (e, stack) {
      debugPrint('API telemetry failed: ${e.runtimeType}');
      if (kDebugMode) debugPrintStack(stackTrace: stack);
    }
  }

  /// Reports an API failure without retaining server messages, request data,
  /// query parameters, or credentials in Crashlytics.
  static Future logApiFailure({
    required String method,
    required Uri uri,
    required String apiType,
    required int? statusCode,
    required String errorType,
    required int durationMs,
    StackTrace? stack,
  }) async {
    final route = ClientFailureReporter.safeRouteTemplate(uri.path);
    final error = StateError(
      'API request failed: ${method.toUpperCase()} $route '
      'status=${statusCode ?? 'none'} type=$errorType',
    );
    try {
      await logEvent(
        'api_request',
        params: {
          'method': method.toUpperCase(),
          'host': uri.host,
          'route': route,
          'api_type': apiType,
          'status_code': statusCode,
          'duration_ms': durationMs.clamp(0, 600000),
          'result': 'failure',
          'error_type': errorType,
        },
      );
      if (!kIsWeb) {
        await FirebaseCrashlytics.instance.log(
          'api_request method=${method.toUpperCase()} host=${uri.host} '
          'route=$route status=${statusCode ?? 'none'} '
          'duration_ms=${durationMs.clamp(0, 600000)} '
          'result=failure error_type=$errorType',
        );
      }
      if (!kIsWeb) {
        await FirebaseCrashlytics.instance.recordError(
          error,
          stack,
          fatal: false,
          reason: 'api_request_failure',
          information: [
            'method=${method.toUpperCase()}',
            'route=$route',
            'status_code=${statusCode ?? 'none'}',
            'error_type=$errorType',
            'duration_ms=${durationMs.clamp(0, 600000)}',
          ],
        );
      }
    } catch (e, trace) {
      debugPrint('API failure reporting failed: ${e.runtimeType}');
      if (kDebugMode) debugPrintStack(stackTrace: trace);
    }
  }

  static Future setUserId(String id) async {
    try {
      await _analytics?.setUserId(id: id);
      if (!kIsWeb) {
        await FirebaseCrashlytics.instance.setUserIdentifier(id);
      }
    } catch (e, stack) {
      logError(e, stack);
    }
  }

  static Future setUserProperty(String name, String? value) async {
    try {
      await _analytics?.setUserProperty(name: name, value: value);
    } catch (e, stack) {
      logError(e, stack);
    }
  }

  static Future logScreenView(
    String screenName, {
    String? screenClass,
    String? routePath,
  }) async {
    try {
      if (kIsWeb) {
        web_analytics.logScreenView(screenName, routePath);
      }
      await _analytics?.logScreenView(
        screenName: screenName,
        screenClass: screenClass ?? screenName,
        parameters: _safeParams({
          ..._userEventParams,
          'route_path': ?routePath,
        }),
      );
      if (!kIsWeb) {
        await FirebaseCrashlytics.instance.setCustomKey(
          'current_screen',
          screenName,
        );
        if (routePath != null) {
          await FirebaseCrashlytics.instance.setCustomKey(
            'current_route',
            routePath,
          );
        }
      }
    } catch (e, stack) {
      logError(e, stack);
    }
  }

  static Future logNavigation({
    required String screenName,
    String? routePath,
    String? source,
  }) {
    return logEvent(
      'navigation_screen_view',
      params: {
        'screen_name': screenName,
        'route_path': ?routePath,
        'source': ?source,
      },
    );
  }

  static void logError(dynamic error, StackTrace? stack, {bool fatal = false}) {
    final errorType = error.runtimeType.toString();
    final safeMessage = _sanitizeError(error.toString());
    if (!kIsWeb) {
      unawaited(
        _recordCrashlyticsError(
          errorType: errorType,
          safeMessage: safeMessage,
          stack: stack,
          fatal: fatal,
        ),
      );
    } else {
      web_analytics.logDiagnosticError(errorType, safeMessage, fatal);
      debugPrint('[Web] Application failure ($errorType): $safeMessage');
    }
  }

  static Future<void> _recordCrashlyticsError({
    required String errorType,
    required String safeMessage,
    required StackTrace? stack,
    required bool fatal,
  }) async {
    try {
      await FirebaseCrashlytics.instance.log(
        'app_error type=$errorType fatal=$fatal message=$safeMessage',
      );
      await FirebaseCrashlytics.instance.recordError(
        StateError('Application failure ($errorType): $safeMessage'),
        stack,
        fatal: fatal,
        reason: 'app_error',
        information: ['error_type=$errorType', 'fatal=$fatal'],
      );
    } catch (reportingError) {
      debugPrint(
        'Crashlytics error reporting failed: ${reportingError.runtimeType}',
      );
    }
  }

  static String _sanitizeError(String message) {
    return message
        .replaceAll(
          RegExp(
            r'(authorization|access[_ -]?token|refresh[_ -]?token|password|client[_ -]?secret|api[_ -]?key)(\s*[:=]\s*)([^\s,;]+)',
            caseSensitive: false,
          ),
          r'$1$2[redacted]',
        )
        .replaceAll(
          RegExp(r'Bearer\s+[^\s,;]+', caseSensitive: false),
          'Bearer [redacted]',
        )
        .replaceAll(
          RegExp(r'https?://[^\s?]+\?[^\s]+', caseSensitive: false),
          '[url redacted]',
        )
        .replaceAll(
          RegExp(
            r'[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}',
            caseSensitive: false,
          ),
          '[email redacted]',
        );
  }
}
