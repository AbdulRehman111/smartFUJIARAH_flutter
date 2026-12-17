import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfujairah/core/security/client_attestation_service.dart';
import 'package:smartfujairah/core/security/client_auth_service.dart';
import 'package:smartfujairah/core/security/models/client_auth_service_model.dart';
import 'package:smartfujairah/network/token_service.dart';

void main() {
  setUp(() {
    TokenService.clearToken();
  });

  tearDown(() {
    TokenService.clientAuthServiceForTesting = null;
    TokenService.clearToken();
  });

  test(
    'shares concurrent acquisition and uses the resulting cached JWT',
    () async {
      final response = Completer<ClientAuthResult>();
      final authService = _FakeClientAuthService(() => response.future);
      TokenService.clientAuthServiceForTesting = authService;

      final first = TokenService.fetchToken();
      final second = TokenService.fetchToken();

      expect(authService.requestCount, 1);
      response.complete(
        ClientAuthResult(
          token: _jwtWithExpiry(
            DateTime.now().add(const Duration(minutes: 10)),
          ),
          expiresIn: 300,
        ),
      );

      final tokens = await Future.wait([first, second]);
      expect(tokens[0], tokens[1]);
      expect(await TokenService.fetchToken(), tokens[0]);
      expect(authService.requestCount, 1);
    },
  );

  test('does not cache a JWT whose expiry is already past', () async {
    final authService = _FakeClientAuthService(
      () => Future.value(
        ClientAuthResult(
          token: _jwtWithExpiry(
            DateTime.now().subtract(const Duration(minutes: 1)),
          ),
          expiresIn: 1,
        ),
      ),
    );
    TokenService.clientAuthServiceForTesting = authService;

    expect(await TokenService.fetchToken(), isNull);
    expect(authService.requestCount, 3);
  });

  test(
    'refreshToken retries invalid JWTs and succeeds with a valid one',
    () async {
      final responses = <ClientAuthResult>[
        ClientAuthResult(
          token: _jwtWithExpiry(
            DateTime.now().subtract(const Duration(minutes: 1)),
          ),
          expiresIn: 1,
        ),
        ClientAuthResult(token: 'invalid', expiresIn: 300),
        ClientAuthResult(
          token: _jwtWithExpiry(
            DateTime.now().add(const Duration(minutes: 10)),
          ),
          expiresIn: 300,
        ),
      ];
      final authService = _FakeClientAuthService(
        () => Future.value(responses.removeAt(0)),
      );
      TokenService.clientAuthServiceForTesting = authService;

      final token = await TokenService.refreshToken();

      expect(token, isNotNull);
      expect(authService.requestCount, 3);
      expect(await TokenService.fetchToken(), token);
      expect(authService.requestCount, 3);
    },
  );

  test('refreshToken stops after three invalid JWTs', () async {
    final authService = _FakeClientAuthService(
      () => Future.value(ClientAuthResult(token: 'invalid', expiresIn: 300)),
    );
    TokenService.clientAuthServiceForTesting = authService;

    expect(await TokenService.refreshToken(), isNull);
    expect(authService.requestCount, 3);
  });

  test('clearToken invalidates an acquisition already in flight', () async {
    final response = Completer<ClientAuthResult>();
    final authService = _FakeClientAuthService(() => response.future);
    TokenService.clientAuthServiceForTesting = authService;

    final pending = TokenService.fetchToken();
    TokenService.clearToken();
    response.complete(
      ClientAuthResult(
        token: _jwtWithExpiry(DateTime.now().add(const Duration(minutes: 5))),
        expiresIn: 300,
      ),
    );

    expect(await pending, isNull);
  });
}

class _FakeClientAuthService extends ClientAuthService {
  _FakeClientAuthService(this._request)
    : super(dio: Dio(), attestation: ClientAttestationService());

  final Future<ClientAuthResult> Function() _request;
  int requestCount = 0;

  @override
  Future<ClientAuthResult> authenticate({
    required String username,
    required String password,
    bool Function()? isRequestValid,
  }) {
    requestCount++;
    return _request();
  }
}

String _jwtWithExpiry(DateTime expiresAt) {
  final payload = base64Url
      .encode(
        utf8.encode(
          jsonEncode({'exp': expiresAt.millisecondsSinceEpoch ~/ 1000}),
        ),
      )
      .replaceAll('=', '');

  return 'header.$payload.signature';
}
