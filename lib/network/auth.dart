import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/network/token_service.dart';

const jwtRefreshRetryTokenKey = '_jwtRefreshRetryToken';

void _applyAuthenticationHeaders(
  RequestOptions options,
  String jwtToken,
  String basicAuth,
) {
  options.headers['X-JWT-Token'] = jwtToken.trim();
  _setHeaderIfAbsent(options, 'Authorization', basicAuth);
  _setHeaderIfAbsent(options, 'Accept', '*/*');
  if (options.data is! FormData && options.contentType == null) {
    _setHeaderIfAbsent(options, 'Content-Type', 'application/json');
  }
}

void _setHeaderIfAbsent(RequestOptions options, String name, String value) {
  if (!options.headers.keys.any(
    (key) => key.toLowerCase() == name.toLowerCase(),
  )) {
    options.headers[name] = value;
  }
}

class AuthInterceptor extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final retryToken = options.extra[jwtRefreshRetryTokenKey];
      final jwtToken = retryToken is String && retryToken.isNotEmpty
          ? retryToken
          : await TokenService.getToken();

      if (jwtToken == null || jwtToken.isEmpty) {
        return handler.reject(
          DioException(
            requestOptions: options,
            error: const TokenRefreshFailure(),
          ),
        );
      }

      final basicAuth =
          'Basic ${base64Encode(utf8.encode('$usernameAuth:$passwordAuth'))}';

      _applyAuthenticationHeaders(options, jwtToken, basicAuth);

      handler.next(options);
    } catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
    }
  }
}

class AuthInterceptorWallet extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final retryToken = options.extra[jwtRefreshRetryTokenKey];
      final jwtToken = retryToken is String && retryToken.isNotEmpty
          ? retryToken
          : await TokenService.getToken();

      if (jwtToken == null || jwtToken.isEmpty) {
        return handler.reject(
          DioException(
            requestOptions: options,
            error: const TokenRefreshFailure(),
          ),
        );
      }

      final basicAuth =
          'Basic ${base64Encode(utf8.encode('$walletNewUsername:$walletNewPassword'))}';

      _applyAuthenticationHeaders(options, jwtToken, basicAuth);

      handler.next(options);
    } catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
    }
  }
}

class AuthInterceptorSmart extends Interceptor {
  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final retryToken = options.extra[jwtRefreshRetryTokenKey];
      final jwtToken = retryToken is String && retryToken.isNotEmpty
          ? retryToken
          : await TokenService.getToken();

      if (jwtToken == null || jwtToken.isEmpty) {
        return handler.reject(
          DioException(
            requestOptions: options,
            error: const TokenRefreshFailure(),
          ),
        );
      }

      final basicAuth =
          'Basic ${base64Encode(utf8.encode('$walletNewUsername:$walletNewPassword'))}';

      _applyAuthenticationHeaders(options, jwtToken, basicAuth);

      handler.next(options);
    } catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
    }
  }
}
