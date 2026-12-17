import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/security/client_attestation_service.dart';
import 'package:smartfujairah/core/security/client_auth_service.dart';
import 'package:smartfujairah/core/utils/secure_logger.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:smartfujairah/widgets/token_loading_dialog.dart';

class TokenRefreshFailure implements Exception {
  const TokenRefreshFailure();
}

class TokenService {
  static String? _jwtToken;
  static DateTime? _tokenTime;
  static Future<String?>? _inFlightTokenRequest;
  static ClientAuthService? _clientAuthServiceOverride;

  static final ClientAuthService _defaultClientAuthService = ClientAuthService(
    dio: Dio(
      BaseOptions(
        connectTimeout: requestTimeout,
        receiveTimeout: requestTimeout,
        sendTimeout: requestTimeout,
        headers: const {'Accept': 'application/json'},
      ),
    ),
    attestation: ClientAttestationService(),
  );

  // LOCAL WINDOWS TESTING
  //static const String tokenUrl =
  //  'http://localhost:14782/api/Account/client/verify';

  //static const String challengeUrl =
  //  'http://localhost:14782/api/Account/client/init';

  // PRODUCTION: restore these constants when deploying.
  static const String challengeUrl = Urls.getPowChallenge;
  static const String tokenUrl = Urls.getToken;

  static const Duration tokenCacheDuration = Duration(minutes: 5);
  static const Duration expiryBuffer = Duration(seconds: 30);
  static const Duration refreshBeforeExpiry = Duration(minutes: 4, seconds: 30);
  static const int maxJwtValidationAttempts = 3;

  // HTTP timeout only. PoW computation runs separately.
  static const Duration requestTimeout = Duration(seconds: 30);

  static int _requestGeneration = 0;

  /// Returns a valid cached token or requests a new one.
  ///
  /// The loader is displayed only when a new network request is required.
  static Future<String?> fetchToken({
    bool forceRefresh = false,
    BuildContext? context,
  }) async {
    // 1. Return cached token without showing loader.
    if (!forceRefresh && _isStoredTokenValid()) {
      return _jwtToken;
    }

    // 2. Reuse an active request.
    final existingRequest = _inFlightTokenRequest;

    if (existingRequest != null) {
      return existingRequest;
    }

    if (forceRefresh) {
      _jwtToken = null;
      _tokenTime = null;
    }

    // 3. Start a new request.
    final generation = _requestGeneration;

    // Show loader before starting the network operation.
    final loadingOwner = context != null
        ? TokenLoadingDialog.show(context)
        : null;

    final request = _fetchTokenFromServer(generation);

    _inFlightTokenRequest = request;

    try {
      return await request;
    } finally {
      // Clear only the request owned by this execution.
      if (identical(_inFlightTokenRequest, request)) {
        _inFlightTokenRequest = null;
      }

      // Always release this request's loader ownership.
      TokenLoadingDialog.hide(loadingOwner);
    }
  }

  /// Returns a token using the normal cache mechanism.
  static Future<String?> getToken({BuildContext? context}) {
    return fetchToken(context: context);
  }

  /// Forces a new token request, typically after HTTP 401.
  static Future<String?> refreshToken({BuildContext? context}) {
    return fetchToken(forceRefresh: true, context: context);
  }

  /// Checks whether the cached JWT can still be used.
  static bool _isStoredTokenValid() {
    final token = _jwtToken;
    final storedAt = _tokenTime;

    if (token == null || token.isEmpty || storedAt == null) {
      return false;
    }

    final now = DateTime.now().toUtc();

    if (now.difference(storedAt) >= tokenCacheDuration) {
      return false;
    }

    final expiresAt = _getJwtExpiry(token);

    if (expiresAt == null) {
      return false;
    }

    if (!now.isBefore(expiresAt.subtract(refreshBeforeExpiry))) {
      return false;
    }

    return true;
  }

  /// Reads JWT expiry locally.
  /// This does NOT validate the JWT signature.
  static DateTime? _getJwtExpiry(String token) {
    try {
      final parts = token.split('.');

      if (parts.length != 3) {
        return null;
      }

      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );

      final decoded = jsonDecode(payload);

      if (decoded is! Map<String, dynamic>) {
        return null;
      }

      final exp = decoded['exp'];

      if (exp is! num) {
        return null;
      }

      return DateTime.fromMillisecondsSinceEpoch(
        (exp * 1000).toInt(),
        isUtc: true,
      );
    } catch (_) {
      return null;
    }
  }

  /// Performs challenge, PoW, platform attestation, and JWT acquisition.
  static Future<String?> _fetchTokenFromServer(int generation) async {
    var stage = 'attestation_pow_and_challenge';

    for (var attempt = 1; attempt <= maxJwtValidationAttempts; attempt++) {
      try {
        secureLog('token.client_auth_started');
        final result =
            await (_clientAuthServiceOverride ?? _defaultClientAuthService)
                .authenticate(
                  username: AppConfig.usernameAuth,
                  password: AppConfig.passwordAuth,
                  isRequestValid: () => generation == _requestGeneration,
                );
        if (generation != _requestGeneration) {
          secureLog('token.request_invalidated');
          return null;
        }

        stage = 'jwt_validation';
        secureLog('token.jwt_response_received');

        final token = result.token;
        if (token.isEmpty) {
          secureLog('token.missing_jwt attempt=$attempt');
          continue;
        }

        final expiresAt = _getJwtExpiry(token);
        final now = DateTime.now().toUtc();

        if (expiresAt == null ||
            !now.isBefore(expiresAt.subtract(expiryBuffer))) {
          secureLog('token.invalid_or_expired attempt=$attempt');
          continue;
        }

        if (generation != _requestGeneration) {
          secureLog('token.request_invalidated');
          return null;
        }

        _jwtToken = token;
        _tokenTime = now;

        secureLog('token.fetch_success');
        return token;
      } catch (error) {
        if (error is DioException &&
            (error.type == DioExceptionType.connectionTimeout ||
                error.type == DioExceptionType.sendTimeout ||
                error.type == DioExceptionType.receiveTimeout)) {
          secureLog('token.timeout stage=$stage');
          return null;
        }

        secureLog(
          'token.fetch_failed '
          'stage=$stage '
          'type=${error.runtimeType}',
        );
        return null;
      }
    }

    return null;
  }

  /// Clears the cached JWT.
  static void clearToken() {
    // Invalidate requests started before logout.
    _requestGeneration++;

    _jwtToken = null;
    _tokenTime = null;

    // Allow the next request to start independently.
    _inFlightTokenRequest = null;

    secureLog('token.cache_cleared');
  }

  @visibleForTesting
  static set clientAuthServiceForTesting(ClientAuthService? service) {
    _clientAuthServiceOverride = service;
  }
}
