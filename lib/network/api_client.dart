import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:smartfujairah/network/auth.dart';
import 'package:smartfujairah/network/logs.dart';
import 'package:smartfujairah/network/token_service.dart';
import 'package:smartfujairah/core/utils/secure_logger.dart';
import 'package:smartfujairah/network/client_failure_reporter.dart';
import 'package:smartfujairah/services/analytics_service.dart';

class ApiClient {
  // ================= MAIN DIO =================
  static final Dio _mainDio =
      Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
          ),
        )
        ..interceptors.addAll([
          _UrlTrackingInterceptor('MAIN'),
          AuthInterceptor(),
          LoggingInterceptor(),
          ErrorInterceptor(),
        ]);

  // ================= MAIN DIO =================
  static final Dio _mainDioSmart =
      Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
          ),
        )
        ..interceptors.addAll([
          _UrlTrackingInterceptor('SMARTFUJAIRAH'),
          AuthInterceptorSmart(),
          LoggingInterceptor(),
          ErrorInterceptor(),
        ]);

  // ================= WALLET DIO =================
  static final Dio _walletDio =
      Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(minutes: 3),
            receiveTimeout: const Duration(minutes: 3),
          ),
        )
        ..interceptors.addAll([
          _UrlTrackingInterceptor('WALLET'),
          AuthInterceptorWallet(),
          LoggingInterceptor(),
          ErrorInterceptor(),
        ]);

  // ================= GET DIO BY TYPE =================
  static Dio _getDio(ApiType type) {
    switch (type) {
      case ApiType.wallet:
        return _walletDio;
      case ApiType.main:
        return _mainDio;
      case ApiType.smartfujairah:
        return _mainDioSmart;
    }
  }

  @visibleForTesting
  static HttpClientAdapter replaceHttpClientAdapterForTesting(
    ApiType type,
    HttpClientAdapter adapter,
  ) {
    final dio = _getDio(type);
    final previousAdapter = dio.httpClientAdapter;
    dio.httpClientAdapter = adapter;
    return previousAdapter;
  }

  // ================= SINGLE REQUEST METHOD =================
  static Future<Response> downloadFile({
    required String url,
    ApiType type = ApiType.main,
    ProgressCallback? onReceiveProgress,
  }) async {
    return request(
      url: url,
      type: type,
      method: 'GET',
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'application/json'},
      ),
      onReceiveProgress: onReceiveProgress,
    );
  }

  //   static Future<Response> request({
  //     required String url,
  //     ApiType type = ApiType.main,
  //     String method = "GET",
  //     dynamic data,
  //     Map<String, dynamic>? query,
  //     Options? options,
  //     ProgressCallback? onSendProgress,
  //     ProgressCallback? onReceiveProgress,
  //   }) async {
  //     final dio = _getDio(type);
  //     final stopwatch = Stopwatch()..start();

  //     try {
  //       final mergedHeaders = <String, dynamic>{};

  //       if (options?.headers != null) {
  //         mergedHeaders.addAll(options!.headers!);
  //       }

  //       final response = await dio.request(
  //         url,
  //         data: data,
  //         queryParameters: query,
  //         options: Options(
  //           method: method,
  //           responseType: options?.responseType ?? ResponseType.plain,
  //           validateStatus: (status) => true,
  //           headers: mergedHeaders.isNotEmpty ? mergedHeaders : null,
  //           contentType: options?.contentType,
  //           sendTimeout: const Duration(minutes: 3),
  //           receiveTimeout: const Duration(minutes: 3),
  //           connectTimeout: const Duration(seconds: 30),
  //         ),
  //         onSendProgress: onSendProgress,
  //         onReceiveProgress: onReceiveProgress,
  //       );

  //       stopwatch.stop();

  //       final statusCode = response.statusCode;
  //       if (statusCode != null && statusCode >= 400) {
  //         ClientFailureReporter.recordHttpFailure(
  //           request: response.requestOptions,
  //           statusCode: statusCode,
  //           duration: stopwatch.elapsed,
  //         );
  //         unawaited(
  //           AnalyticsService.logApiFailure(
  //             method: response.requestOptions.method,
  //             uri: response.requestOptions.uri,
  //             apiType: type.name,
  //             statusCode: statusCode,
  //             errorType: 'http_error',
  //             durationMs: stopwatch.elapsedMilliseconds,
  //           ),
  //         );
  //       } else {
  //         unawaited(
  //           AnalyticsService.logApiRequest(
  //             method: response.requestOptions.method,
  //             uri: response.requestOptions.uri,
  //             apiType: type.name,
  //             statusCode: statusCode,
  //             durationMs: stopwatch.elapsedMilliseconds,
  //             result: 'success',
  //           ),
  //         );
  //       }

  //       return response;
  //     } on DioException catch (e) {
  //       stopwatch.stop();

  //       ClientFailureReporter.recordTransportFailure(
  //         request: e.requestOptions,
  //         error: e,
  //         duration: stopwatch.elapsed,
  //       );

  //       unawaited(
  //         AnalyticsService.logApiFailure(
  //           method: e.requestOptions.method,
  //           uri: e.requestOptions.uri,
  //           apiType: type.name,
  //           statusCode: e.response?.statusCode,
  //           errorType: e.type.name,
  //           durationMs: stopwatch.elapsedMilliseconds,
  //           stack: e.stackTrace,
  //         ),
  //       );

  //       secureLog(
  //         'api.request_failed type=${e.type.name} '
  //         'status=${e.response?.statusCode ?? 'none'}',
  //       );

  //       rethrow;
  //     } catch (error, stack) {
  //       stopwatch.stop();
  //       final requestUri = Uri.tryParse(url);
  //       if (requestUri != null) {
  //         unawaited(
  //           AnalyticsService.logApiFailure(
  //             method: method,
  //             uri: requestUri,
  //             apiType: type.name,
  //             statusCode: null,
  //             errorType: error.runtimeType.toString(),
  //             durationMs: stopwatch.elapsedMilliseconds,
  //             stack: stack,
  //           ),
  //         );
  //       }
  //       secureLog('api.request_failed type=${error.runtimeType}');
  //       rethrow;
  //     }
  //   }
  // }

  static Future<Response> request({
    required String url,
    ApiType type = ApiType.main,
    String method = "GET",
    dynamic data,
    Map<String, dynamic>? query,
    Options? options,
    Set<int> expectedFailureStatuses = const {},
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final dio = _getDio(type);
    final stopwatch = Stopwatch()..start();

    final mergedHeaders = <String, dynamic>{
      if (options?.headers != null) ...options!.headers!,
    };

    final requestOptions = Options(
      method: method,
      responseType: options?.responseType ?? ResponseType.plain,
      validateStatus: (status) => true,
      headers: mergedHeaders.isNotEmpty ? mergedHeaders : null,
      contentType: options?.contentType,
      sendTimeout: const Duration(minutes: 3),
      receiveTimeout: const Duration(minutes: 3),
      receiveDataWhenStatusError: true,
    );

    // Keep absolute URLs independent of Dio's configured baseUrl.
    //final parsedUri = Uri.tryParse(url);
    final parsedUri = Uri.tryParse(url);

    if (parsedUri == null ||
        !parsedUri.hasScheme ||
        !parsedUri.hasAuthority ||
        !['http', 'https'].contains(parsedUri.scheme) ||
        parsedUri.host.isEmpty) {
      throw ArgumentError.value(url, 'url', 'Invalid HTTP URL');
    }

    final isAbsoluteUrl =
        parsedUri.hasScheme &&
        parsedUri.hasAuthority &&
        (parsedUri.scheme == 'http' || parsedUri.scheme == 'https');

    try {
      Future<Response> sendRequest(dynamic requestData) async {
        if (isAbsoluteUrl) {
          if (query != null && query.isNotEmpty) {
            return dio.request(
              parsedUri.toString(),
              queryParameters: query,
              data: requestData,
              options: requestOptions,
              onSendProgress: onSendProgress,
              onReceiveProgress: onReceiveProgress,
            );
          }

          return dio.requestUri(
            parsedUri,
            data: requestData,
            options: requestOptions,
            onSendProgress: onSendProgress,
            onReceiveProgress: onReceiveProgress,
          );
        }

        return dio.request(
          url,
          data: requestData,
          queryParameters: query,
          options: requestOptions,
          onSendProgress: onSendProgress,
          onReceiveProgress: onReceiveProgress,
        );
      }

      var response = await sendRequest(data);

      if (response.statusCode == 401 || response.statusCode == 419) {
        final refreshedToken = await TokenService.refreshToken();

        if (refreshedToken == null || refreshedToken.isEmpty) {
          secureLog('api.jwt_refresh_failed status=${response.statusCode}');
          throw DioException(
            requestOptions: response.requestOptions,
            response: response,
            type: DioExceptionType.badResponse,
            error: const TokenRefreshFailure(),
          );
        }

        secureLog('api.jwt_refresh_retry status=${response.statusCode}');
        requestOptions.extra ??= <String, dynamic>{};
        requestOptions.extra![jwtRefreshRetryTokenKey] = refreshedToken;
        response = await sendRequest(data is FormData ? data.clone() : data);
      }

      stopwatch.stop();

      final statusCode = response.statusCode;

      if (statusCode != null && statusCode >= 400) {
        if (expectedFailureStatuses.contains(statusCode)) {
          _runAnalyticsSafely(
            () => AnalyticsService.logApiRequest(
              method: response.requestOptions.method,
              uri: response.requestOptions.uri,
              apiType: type.name,
              statusCode: statusCode,
              durationMs: stopwatch.elapsedMilliseconds,
              result: 'expected_failure',
              errorType: 'http_error',
            ),
          );
        } else {
          _recordFailureSafely(() {
            ClientFailureReporter.recordHttpFailure(
              request: response.requestOptions,
              statusCode: statusCode,
              duration: stopwatch.elapsed,
            );
          });

          _runAnalyticsSafely(
            () => AnalyticsService.logApiFailure(
              method: response.requestOptions.method,
              uri: response.requestOptions.uri,
              apiType: type.name,
              statusCode: statusCode,
              errorType: 'http_error',
              durationMs: stopwatch.elapsedMilliseconds,
            ),
          );
        }
      } else {
        _runAnalyticsSafely(
          () => AnalyticsService.logApiRequest(
            method: response.requestOptions.method,
            uri: response.requestOptions.uri,
            apiType: type.name,
            statusCode: statusCode,
            durationMs: stopwatch.elapsedMilliseconds,
            result: 'success',
          ),
        );
      }

      return response;
    } on DioException catch (e) {
      stopwatch.stop();

      if (e.error is! TokenRefreshFailure) {
        _recordFailureSafely(() {
          ClientFailureReporter.recordTransportFailure(
            request: e.requestOptions,
            error: e,
            duration: stopwatch.elapsed,
          );
        });
      }

      _runAnalyticsSafely(
        () => AnalyticsService.logApiFailure(
          method: e.requestOptions.method,
          uri: e.requestOptions.uri,
          apiType: type.name,
          statusCode: e.response?.statusCode,
          errorType: e.type.name,
          durationMs: stopwatch.elapsedMilliseconds,
          stack: e.stackTrace,
        ),
      );

      secureLog(
        'api.request_failed type=${e.type.name} '
        'status=${e.response?.statusCode ?? 'none'}',
      );

      rethrow;
    } catch (error, stack) {
      stopwatch.stop();

      final requestUri = Uri.tryParse(url);

      if (requestUri != null) {
        _runAnalyticsSafely(
          () => AnalyticsService.logApiFailure(
            method: method,
            uri: requestUri,
            apiType: type.name,
            statusCode: null,
            errorType: error.runtimeType.toString(),
            durationMs: stopwatch.elapsedMilliseconds,
            stack: stack,
          ),
        );
      }

      secureLog('api.request_failed type=${error.runtimeType}');

      rethrow;
    }
  }

  // Failure reporting must never mask the original API error.
  static void _recordFailureSafely(void Function() action) {
    try {
      action();
    } catch (error) {
      secureLog('api.failure_reporting_error type=${error.runtimeType}');
    }
  }

  // Analytics must never interfere with API requests.
  static void _runAnalyticsSafely(Future<void> Function() action) {
    unawaited(() async {
      try {
        await action();
      } catch (error) {
        secureLog('api.analytics_error type=${error.runtimeType}');
      }
    }());
  }
}

// ================= URL TRACKING INTERCEPTOR =================
class _UrlTrackingInterceptor extends Interceptor {
  final String tag;

  _UrlTrackingInterceptor(this.tag);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint('[$tag] REQUEST: ${options.method} ${options.uri}');
      debugPrint('[$tag] RESPONSE TYPE: ${options.responseType}');
      debugPrint('[$tag] CONTENT TYPE: ${options.contentType}');
    }

    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '[$tag] RESPONSE: ${response.statusCode} '
        '${response.requestOptions.uri}',
      );
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        '[$tag] ERROR: ${err.type.name} '
        '${err.requestOptions.uri}',
      );

      debugPrint('[$tag] ERROR MESSAGE: ${err.message}');
    }

    handler.next(err);
  }
}

// ================= TYPE =================
enum ApiType { main, wallet, smartfujairah }
