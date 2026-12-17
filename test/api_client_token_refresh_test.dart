import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfujairah/core/security/client_attestation_service.dart';
import 'package:smartfujairah/core/security/client_auth_service.dart';
import 'package:smartfujairah/core/security/models/client_auth_service_model.dart';
import 'package:smartfujairah/core/utils/api_failure_message.dart';
import 'package:smartfujairah/network/api_client.dart';
import 'package:smartfujairah/network/token_service.dart';

void main() {
  late _RecordingAdapter adapter;
  late HttpClientAdapter previousAdapter;

  setUp(() {
    TokenService.clearToken();
    TokenService.clientAuthServiceForTesting = null;
    adapter = _RecordingAdapter();
    previousAdapter = ApiClient.replaceHttpClientAdapterForTesting(
      ApiType.main,
      adapter,
    );
  });

  tearDown(() {
    TokenService.clientAuthServiceForTesting = null;
    TokenService.clearToken();
    ApiClient.replaceHttpClientAdapterForTesting(ApiType.main, previousAdapter);
    adapter.close();
  });

  test(
    'silently refreshes and retries an unauthorized API call once',
    () async {
      adapter.statusCodes.addAll([401, 200]);
      final authService = _FakeClientAuthService([
        _jwtWithExpiry(DateTime.now().add(const Duration(minutes: 5))),
        _jwtWithExpiry(DateTime.now().add(const Duration(minutes: 6))),
      ]);
      TokenService.clientAuthServiceForTesting = authService;

      final response = await ApiClient.request(
        url: 'https://api.fujairah.gov.ae/test',
        method: 'GET',
        options: Options(
          headers: const {'Authorization': 'Basic endpoint-user:endpoint-pass'},
        ),
      );

      expect(response.statusCode, 200);
      expect(adapter.requests, hasLength(2));
      expect(
        adapter.requests[0].headers['X-JWT-Token'],
        isNot(adapter.requests[1].headers['X-JWT-Token']),
      );
      expect(
        adapter.requests[0].headers['Authorization'],
        'Basic endpoint-user:endpoint-pass',
      );
      expect(authService.requestCount, 2);
    },
  );

  test(
    'refreshes a JWT with four and a half minutes or less remaining',
    () async {
      adapter.statusCodes.add(200);
      final refreshedToken = _jwtWithExpiry(
        DateTime.now().add(const Duration(minutes: 10)),
      );
      final authService = _FakeClientAuthService([
        _jwtWithExpiry(
          DateTime.now().add(const Duration(minutes: 4, seconds: 15)),
        ),
        refreshedToken,
      ]);
      TokenService.clientAuthServiceForTesting = authService;

      await TokenService.fetchToken();
      final response = await ApiClient.request(
        url: 'https://api.fujairah.gov.ae/test',
        method: 'GET',
      );

      expect(response.statusCode, 200);
      expect(authService.requestCount, 2);
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.headers['X-JWT-Token'], refreshedToken);
    },
  );

  test(
    'reuses a JWT with more than four and a half minutes remaining',
    () async {
      adapter.statusCodes.add(200);
      final cachedToken = _jwtWithExpiry(
        DateTime.now().add(const Duration(minutes: 4, seconds: 45)),
      );
      final authService = _FakeClientAuthService([cachedToken]);
      TokenService.clientAuthServiceForTesting = authService;

      await TokenService.fetchToken();
      final response = await ApiClient.request(
        url: 'https://api.fujairah.gov.ae/test',
        method: 'GET',
      );

      expect(response.statusCode, 200);
      expect(authService.requestCount, 1);
      expect(adapter.requests, hasLength(1));
      expect(adapter.requests.single.headers['X-JWT-Token'], cachedToken);
    },
  );

  test('replays multipart bodies after refreshing the JWT', () async {
    adapter.statusCodes.addAll([401, 200]);
    TokenService.clientAuthServiceForTesting = _FakeClientAuthService([
      _jwtWithExpiry(DateTime.now().add(const Duration(minutes: 5))),
      _jwtWithExpiry(DateTime.now().add(const Duration(minutes: 5))),
    ]);

    final response = await ApiClient.request(
      url: 'https://api.fujairah.gov.ae/upload',
      method: 'POST',
      data: FormData.fromMap({'name': 'request'}),
    );

    expect(response.statusCode, 200);
    expect(adapter.requests, hasLength(2));
    expect(
      adapter.requests[0].headers[Headers.contentTypeHeader],
      startsWith('multipart/form-data; boundary='),
    );
  });

  test('reports token refresh failure with a localized user message', () async {
    adapter.statusCodes.add(401);
    TokenService.clientAuthServiceForTesting = _FakeClientAuthService([
      _jwtWithExpiry(DateTime.now().add(const Duration(minutes: 5))),
      'invalid',
      'invalid',
      'invalid',
    ]);

    DioException? failure;
    try {
      await ApiClient.request(
        url: 'https://api.fujairah.gov.ae/test',
        method: 'GET',
      );
    } on DioException catch (error) {
      failure = error;
    }

    expect(failure, isNotNull);
    expect(
      ApiFailureMessage.forError(failure!, languageCode: 'en'),
      'Your session could not be renewed. Please check your connection and try again.',
    );
    expect(adapter.requests, hasLength(1));
  });

  test(
    'reports token API failure before sending a protected request',
    () async {
      TokenService.clientAuthServiceForTesting = _FakeClientAuthService([
        'invalid',
        'invalid',
        'invalid',
      ]);

      DioException? failure;
      try {
        await ApiClient.request(
          url: 'https://api.fujairah.gov.ae/test',
          method: 'GET',
        );
      } on DioException catch (error) {
        failure = error;
      }

      expect(failure, isNotNull);
      expect(
        ApiFailureMessage.forError(failure!, languageCode: 'en'),
        'Your session could not be renewed. Please check your connection and try again.',
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test('returns an unauthorized response after the single retry', () async {
    adapter.statusCodes.addAll([401, 401]);
    TokenService.clientAuthServiceForTesting = _FakeClientAuthService([
      _jwtWithExpiry(DateTime.now().add(const Duration(minutes: 5))),
      _jwtWithExpiry(DateTime.now().add(const Duration(minutes: 5))),
    ]);

    final response = await ApiClient.request(
      url: 'https://api.fujairah.gov.ae/test',
      method: 'GET',
    );

    expect(response.statusCode, 401);
    expect(
      ApiFailureMessage.forStatusCode(response.statusCode, languageCode: 'en'),
      'Your session has expired. Sign in again to continue.',
    );
    expect(adapter.requests, hasLength(2));
  });
}

class _FakeClientAuthService extends ClientAuthService {
  _FakeClientAuthService(this._tokens)
    : super(dio: Dio(), attestation: ClientAttestationService());

  final List<String> _tokens;
  int requestCount = 0;

  @override
  Future<ClientAuthResult> authenticate({
    required String username,
    required String password,
    bool Function()? isRequestValid,
  }) async {
    return ClientAuthResult(token: _tokens[requestCount++], expiresIn: 300);
  }
}

class _RecordingAdapter implements HttpClientAdapter {
  final List<int> statusCodes = [];
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    requests.add(options);

    return ResponseBody.fromString(
      '{}',
      statusCodes.removeAt(0),
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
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
