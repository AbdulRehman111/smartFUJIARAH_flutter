import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/constants/constant.dart';
import 'package:smartfujairah/core/utils/secure_logger.dart';
import 'package:smartfujairah/network/token_service.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:uuid/uuid.dart';

/// Sends metadata-only API failure reports to an explicitly configured backend.
/// The endpoint must accept the documented JSON contract without app secrets.
class ClientFailureReporter {
  ClientFailureReporter._();

  static const String endpoint = String.fromEnvironment(
    'SMARTFUJAIRAH_DIAGNOSTICS_URL',
    defaultValue: Urls.diagnostics,
  );

  static bool _isAllowedHost(String host) {
    final normalized = host.toLowerCase().trim();

    // Production and development municipality domains.
    if (normalized == 'fujmun.gov.ae' ||
        normalized.endsWith('.fujmun.gov.ae')) {
      return true;
    }

    // Local development IIS Express server.
    return normalized == '192.168.82.167';
  }

  static bool _isAllowedMethod(String method) {
    return const {
      'GET',
      'POST',
      'PUT',
      'PATCH',
      'DELETE',
    }.contains(method.toUpperCase());
  }

  static String? _normalizePlatform() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'iOS';
      case TargetPlatform.windows:
        return 'windows';
      case TargetPlatform.macOS:
        return 'macOS';
      case TargetPlatform.linux:
        return 'linux';
      case TargetPlatform.fuchsia:
        return null;
    }
  }

  static String _normalizeErrorType(String errorType) {
    const allowed = {
      'http_error',
      'connectionTimeout',
      'sendTimeout',
      'receiveTimeout',
      'badCertificate',
      'badResponse',
      'cancel',
      'connectionError',
      'unknown',
    };

    return allowed.contains(errorType) ? errorType : 'unknown';
  }

  static const int _maxQueueLength = 50;
  static const int _batchSize = 20;
  static const Duration _flushDelay = Duration(seconds: 3);
  static const Duration _deduplicationWindow = Duration(seconds: 30);
  static final List<Map<String, Object?>> _queue = [];
  static final Map<String, DateTime> _lastReportedAt = {};
  static final Map<String, int> _suppressedOccurrences = {};
  static final Uuid _uuid = const Uuid();
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      sendTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );
  static Timer? _flushTimer;
  static bool _isFlushing = false;
  static Future<String>? _appVersion;

  static bool get isConfigured {
    final uri = Uri.tryParse(endpoint);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  static void recordHttpFailure({
    required RequestOptions request,
    required int statusCode,
    required Duration duration,
  }) {
    _enqueue(
      request: request,
      statusCode: statusCode,
      errorType: 'http_error',
      duration: duration,
    );
  }

  static void recordTransportFailure({
    required RequestOptions request,
    required DioException error,
    required Duration duration,
  }) {
    _enqueue(
      request: request,
      statusCode: error.response?.statusCode,
      errorType: error.type.name,
      duration: duration,
    );
  }

  /// TEMPORARY TEST: Remove after verifying the diagnostics reporter.
  static Future<void> testTransportFailureReporter() async {
    final request = RequestOptions(
      baseUrl: 'https://api.fujmun.gov.ae',
      path: '/api/test/123',
      method: 'POST',
    );

    final simulatedError = DioException(
      requestOptions: request,
      type: DioExceptionType.connectionTimeout,
    );

    debugPrint('[ReporterTest] Starting; configured=$isConfigured');

    recordTransportFailure(
      request: request,
      error: simulatedError,
      duration: const Duration(milliseconds: 250),
    );

    await _flush();

    debugPrint('[ReporterTest] Flush completed');
  }

  static void _enqueue({
    required RequestOptions request,
    required int? statusCode,
    required String errorType,
    required Duration duration,
  }) {
    if (!isConfigured) {
      secureLog('api.failure_report_not_configured');
      return;
    }

    final host = request.uri.host.toLowerCase();
    final method = request.method.toUpperCase();
    final platform = _normalizePlatform();

    // The backend accepts only Fujairah Municipality API hosts.
    if (!_isAllowedHost(host)) {
      secureLog('api.failure_report_skipped reason=unsupported_host');
      return;
    }

    if (!_isAllowedMethod(method)) {
      secureLog('api.failure_report_skipped reason=unsupported_method');
      return;
    }

    if (platform == null) {
      secureLog('api.failure_report_skipped reason=unsupported_platform');
      return;
    }

    final route = safeRouteTemplate(request.uri.path);

    // Match the backend's permitted route characters and length.
    final safeRoute =
        route.length <= 256 && RegExp(r'^/[A-Za-z0-9_:/{}-]*$').hasMatch(route);

    if (!safeRoute) {
      secureLog('api.failure_report_skipped reason=invalid_route');
      return;
    }

    final normalizedError = _normalizeErrorType(errorType);
    final normalizedStatusCode =
        statusCode != null && statusCode >= 0 && statusCode <= 599
        ? statusCode
        : null;

    final durationMs = duration.inMilliseconds.clamp(0, 600000);

    final signature =
        '$method|$host|$route|$normalizedStatusCode|$normalizedError';

    final now = DateTime.now().toUtc();
    final lastReported = _lastReportedAt[signature];

    if (lastReported != null &&
        now.difference(lastReported) < _deduplicationWindow) {
      _suppressedOccurrences.update(
        signature,
        (count) => count + 1,
        ifAbsent: () => 1,
      );
      return;
    }

    _lastReportedAt[signature] = now;

    if (_queue.length >= _maxQueueLength) {
      _queue.removeAt(0);
    }

    _queue.add({
      'eventId': _uuid.v4(),
      'occurredAt': now.toIso8601String(),
      'method': method,
      'host': host,
      'route': route,
      'statusCode': normalizedStatusCode,
      'errorType': normalizedError,
      'occurrences': (1 + (_suppressedOccurrences.remove(signature) ?? 0))
          .clamp(1, 1000000),
      'durationMs': durationMs,
      'platform': platform,
      'buildMode': kReleaseMode
          ? 'release'
          : (kProfileMode ? 'profile' : 'debug'),
    });

    _flushTimer ??= Timer(_flushDelay, () {
      _flushTimer = null;
      unawaited(_flush());
    });
  }

  /// Removes variable path values and excludes all query parameters.
  static String safeRouteTemplate(String path) {
    final pathWithoutQuery = path.split('?').first;
    final segments = pathWithoutQuery
        .split('/')
        .where((segment) => segment.isNotEmpty)
        .map((segment) {
          final normalized = segment.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
          if (normalized.isEmpty ||
              RegExp(r'^\d+$').hasMatch(normalized) ||
              RegExp(
                r'^[0-9a-f]{8}-[0-9a-f-]{27,}$',
                caseSensitive: false,
              ).hasMatch(normalized) ||
              normalized.length > 48) {
            return ':id';
          }
          return normalized;
        });
    return '/${segments.join('/')}';
  }

  static Future<void> _flush() async {
    if (_isFlushing || _queue.isEmpty || !isConfigured) {
      debugPrint(
        '[ReporterDebug] Flush skipped: '
        'isFlushing=$_isFlushing, queue=${_queue.length}, '
        'configured=$isConfigured',
      );
      return;
    }

    _isFlushing = true;
    final batch = _queue.take(_batchSize).toList(growable: false);
    _queue.removeRange(0, batch.length);

    debugPrint('[ReporterDebug] ===== FLUSH START =====');
    debugPrint('[ReporterDebug] Endpoint: $endpoint');
    debugPrint('[ReporterDebug] Batch size: ${batch.length}');
    debugPrint('[ReporterDebug] Basic Auth: enabled');
    debugPrint('[ReporterDebug] JWT header: enabled');

    try {
      final version = await (_appVersion ??= PackageInfo.fromPlatform().then(
        (info) => '${info.version}+${info.buildNumber}',
      ));

      debugPrint('[ReporterDebug] App version: $version');

      final authHeader = base64Encode(
        utf8.encode('$usernameAuth:$passwordAuth'),
      );

      debugPrint('[ReporterDebug] Basic credentials encoded');

      final jwtToken = await TokenService.fetchToken();

      if (jwtToken == null || jwtToken.isEmpty) {
        debugPrint('[ReporterDebug] ERROR: JWT is null or empty');
        secureLog('api.failure_report_failed reason=missing_jwt');
        return;
      }

      debugPrint('[ReporterDebug] JWT retrieved (value hidden)');
      debugPrint('[ReporterDebug] Sending POST request...');

      final stopwatch = Stopwatch()..start();

      final response = await _dio.post<void>(
        endpoint,
        data: {'schemaVersion': 1, 'appVersion': version, 'failures': batch},
        options: Options(
          headers: {
            'Authorization': 'Basic $authHeader',
            'X-JWT-Token': jwtToken,
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
        ),
      );

      stopwatch.stop();

      debugPrint('[ReporterDebug] HTTP status: ${response.statusCode}');
      debugPrint(
        '[ReporterDebug] Duration: ${stopwatch.elapsedMilliseconds} ms',
      );
      // debugPrint('[ReporterDebug] Response: ${response.data}');

      secureLog('api.failure_report_delivered status=${response.statusCode}');
    } on DioException catch (e, stack) {
      debugPrint('[ReporterDebug] ===== DIO ERROR =====');
      debugPrint('[ReporterDebug] Type: ${e.type}');
      debugPrint('[ReporterDebug] Message: ${e.message}');
      debugPrint('[ReporterDebug] Request URL: ${e.requestOptions.uri}');
      debugPrint('[ReporterDebug] Request method: ${e.requestOptions.method}');
      debugPrint('[ReporterDebug] HTTP status: ${e.response?.statusCode}');
      debugPrint('[ReporterDebug] Response body: ${e.response?.data}');
      //  debugPrint('[ReporterDebug] Duration: ${e.duration ?? 'unavailable'}');
      debugPrint('[ReporterDebug] Stack: $stack');

      secureLog(
        'api.failure_report_delivery_failed '
        'endpoint=${Uri.tryParse(endpoint)?.host} '
        'statusCode=${e.response?.statusCode} '
        'type=${e.type.name}',
      );
    } catch (e, stack) {
      debugPrint('[ReporterDebug] ===== GENERAL ERROR =====');
      debugPrint('[ReporterDebug] Error type: ${e.runtimeType}');
      debugPrint('[ReporterDebug] Error: $e');
      debugPrint('[ReporterDebug] Stack: $stack');

      secureLog('api.failure_report_delivery_failed type=${e.runtimeType}');
    } finally {
      _isFlushing = false;

      debugPrint('[ReporterDebug] ===== FLUSH END =====');

      if (_queue.isNotEmpty) {
        _flushTimer ??= Timer(_flushDelay, () {
          _flushTimer = null;
          unawaited(_flush());
        });
      }
    }
  }
}
