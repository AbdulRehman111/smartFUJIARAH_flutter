import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class LoggingInterceptor extends Interceptor {
  static Map<String, dynamic> _redactedHeaders(Map<String, dynamic> headers) {
    final redacted = Map<String, dynamic>.from(headers);
    for (final key in redacted.keys.toList()) {
      final lower = key.toLowerCase();
      if (lower.contains('authorization') ||
          lower.contains('token') ||
          lower.contains('secret') ||
          lower.contains('password')) {
        redacted[key] = '***';
      }
    }
    return redacted;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint("REQUEST [${options.method}] => ${options.uri.host}");
      debugPrint("Headers: ${_redactedHeaders(options.headers)}");
    }
    super.onRequest(options, handler);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        "RESPONSE [${response.statusCode}] => ${response.requestOptions.uri.host}",
      );
    }
    super.onResponse(response, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        "API ERROR [${err.type.name}] => ${err.requestOptions.uri.host} "
        "(${err.response?.statusCode ?? 'no status'})",
      );
    }
    super.onError(err, handler);
  }
}

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      debugPrint(
        'API failure category=${err.type.name} '
        'status=${err.response?.statusCode ?? 'none'}',
      );
    }

    handler.next(err);
  }
}
