import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/config/app_config.dart';
import 'package:smartfujairah/core/security/client_attestation_service.dart';
import 'package:smartfujairah/core/security/client_auth_service.dart';
import 'package:smartfujairah/core/security/client_pow_service.dart';
import 'package:smartfujairah/network/urls.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(secureStorageChannel, (call) async => null);

  group('ClientAuthService', () {
    test('uses the configured CleaningAPI App Attest routes', () {
      final apiOrigin = Uri.parse(AppConfig.apiBaseUrl).origin;

      expect(Uri.parse(Urls.getPowChallenge).origin, apiOrigin);
      expect(
        Uri.parse(Urls.getPowChallenge).path,
        '/CleaningAPI/api/AccountNew/client/init',
      );
      expect(
        Uri.parse(Urls.registerClient).path,
        '/CleaningAPI/api/AccountNew/client/register',
      );
      expect(
        Uri.parse(Urls.getToken).path,
        '/CleaningAPI/api/AccountNew/client/verify',
      );
      expect(Uri.parse(Urls.bindDevice).origin, apiOrigin);
      expect(
        Uri.parse(Urls.bindDevice).path,
        '/CleaningAPI/api/AccountNew/client/bind-device',
      );
    });

    test(
      'submits Play Integrity proof and PoW with the approved verify shape',
      () async {
        final adapter = _AuthAdapter();
        final attestation = _FakeAttestation('android');
        final service = _createService(adapter, attestation);

        final result = await service.authenticate(
          username: 'test-user',
          password: 'test-password',
        );

        final verifyRequest = adapter.requests.last;
        final body = Map<String, dynamic>.from(verifyRequest.data as Map);

        expect(result.token, 'jwt-value');
        expect(verifyRequest.uri.toString(), Urls.getToken);
        final challengeRequest = adapter.requests.first;
        final challengeBody = Map<String, dynamic>.from(
          challengeRequest.data as Map,
        );
        expect(challengeBody['purpose'], 'login');
        expect(body['challengeId'], 'challenge-id');
        expect(body['powNonce'], '7');
        expect(body['integrityToken'], 'integrity-token');
        expect(body['requestHash'], 'request-hash');
        expect(body['assertionObject'], isNull);
        expect(body['username'], 'test-user');
        expect(attestation.androidProofRequests, 1);
        expect(attestation.iosProofRequests, 0);
      },
    );

    test(
      'does not copy authentication payloads to the system clipboard',
      () async {
        final platformCalls = <MethodCall>[];
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          platformCalls.add(call);
          return null;
        });

        try {
          final service = _createService(
            _AuthAdapter(),
            _FakeAttestation('android'),
          );

          await service.authenticate(username: 'user', password: 'password');

          expect(
            platformCalls.any((call) => call.method == 'Clipboard.setData'),
            isFalse,
          );
        } finally {
          messenger.setMockMethodCallHandler(SystemChannels.platform, null);
        }
      },
    );

    test(
      'registers an App Attest key before submitting an iOS assertion',
      () async {
        final adapter = _AuthAdapter();
        final attestation = _FakeAttestation('ios');
        final service = _createService(adapter, attestation);

        await service.authenticate(username: 'user', password: 'password');

        expect(adapter.requests.map((request) => request.uri.toString()), [
          Urls.getPowChallenge,
          Urls.registerClient,
          Urls.getPowChallenge,
          Urls.getToken,
        ]);
        final registerBody = Map<String, dynamic>.from(
          adapter.requests[1].data as Map,
        );
        final tokenChallengeBody = Map<String, dynamic>.from(
          adapter.requests[2].data as Map,
        );
        final verifyBody = Map<String, dynamic>.from(
          adapter.requests[3].data as Map,
        );
        expect(registerBody['attestationObject'], 'attestation-object');
        expect(tokenChallengeBody['purpose'], 'login');
        expect(verifyBody['keyId'], 'registered-key');
        expect(verifyBody['assertionObject'], 'assertion-object');
        expect(attestation.savedKeyId, 'registered-key');
        expect(attestation.iosRegistrationRequests, 1);
      },
    );

    test('does not cache an iOS key when registration fails', () async {
      final adapter = _AuthAdapter(registrationStatusCode: 404);
      final attestation = _FakeAttestation('ios');
      final service = _createService(adapter, attestation);

      await expectLater(
        service.registerIosDevice(),
        throwsA(isA<DioException>()),
      );

      expect(attestation.savedKeyId, isNull);
    });

    test('rejects a challenge that expires while PoW is running', () async {
      final adapter = _AuthAdapter(challengeExpirySeconds: 1);
      var now = DateTime.utc(2026, 1, 1);
      final attestation = _FakeAttestation('android');
      final service = ClientAuthService(
        dio: _dio(adapter),
        attestation: attestation,
        pow: _FakePow(onSolve: () => now = now.add(const Duration(seconds: 2))),
        clock: () => now,
      );

      await expectLater(
        service.authenticate(username: 'user', password: 'password'),
        throwsA(isA<StateError>()),
      );

      expect(adapter.requests.length, 1);
      expect(attestation.androidProofRequests, 0);
    });

    test(
      'stops before attestation when a token request is invalidated',
      () async {
        final adapter = _AuthAdapter();
        var isRequestValid = true;
        final attestation = _FakeAttestation('android');
        final service = ClientAuthService(
          dio: _dio(adapter),
          attestation: attestation,
          pow: _FakePow(onSolve: () => isRequestValid = false),
        );

        await expectLater(
          service.authenticate(
            username: 'user',
            password: 'password',
            isRequestValid: () => isRequestValid,
          ),
          throwsA(isA<StateError>()),
        );

        expect(adapter.requests.length, 1);
        expect(attestation.androidProofRequests, 0);
      },
    );

    test(
      'fails closed when the backend rejects challenge initialization',
      () async {
        final adapter = _AuthAdapter(rejectChallenge: true);
        final service = _createService(adapter, _FakeAttestation('android'));

        await expectLater(
          service.authenticate(username: 'user', password: 'password'),
          throwsA(isA<StateError>()),
        );
        expect(adapter.requests.length, 1);
      },
    );

    test('does not request a JWT when platform attestation fails', () async {
      final adapter = _AuthAdapter();
      final attestation = _FakeAttestation('android')..failAndroidProof = true;
      final service = _createService(adapter, attestation);

      await expectLater(
        service.authenticate(username: 'user', password: 'password'),
        throwsA(isA<StateError>()),
      );

      expect(adapter.requests.length, 1);
      expect(attestation.androidProofRequests, 1);
    });
  });
}

ClientAuthService _createService(
  _AuthAdapter adapter,
  _FakeAttestation attestation,
) {
  return ClientAuthService(
    dio: _dio(adapter),
    attestation: attestation,
    pow: _FakePow(),
  );
}

Dio _dio(_AuthAdapter adapter) {
  return Dio()..httpClientAdapter = adapter;
}

class _AuthAdapter implements HttpClientAdapter {
  _AuthAdapter({
    this.rejectChallenge = false,
    this.challengeExpirySeconds = 60,
    this.registrationStatusCode = 200,
  });

  final bool rejectChallenge;
  final int challengeExpirySeconds;
  final int registrationStatusCode;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    final Map<String, dynamic> response;
    if (options.uri.toString() == Urls.getPowChallenge) {
      response = rejectChallenge
          ? {'success': false}
          : {
              'success': true,
              'challengeId': 'challenge-id',
              'challenge': 'challenge',
              'clientData': 'canonical-client-data',
              'powDifficulty': 1,
              'expiresInSeconds': challengeExpirySeconds,
            };
    } else if (options.uri.toString() == Urls.registerClient) {
      response = {'success': true};
    } else {
      response = {'success': true, 'token': 'jwt-value', 'expiresIn': 600};
    }

    final statusCode = options.uri.toString() == Urls.registerClient
        ? registrationStatusCode
        : 200;

    return ResponseBody.fromString(
      jsonEncode(response),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _FakeAttestation extends ClientAttestationService {
  _FakeAttestation(this._platform);

  final String _platform;
  String? savedKeyId;
  int androidProofRequests = 0;
  int iosProofRequests = 0;
  int iosRegistrationRequests = 0;
  bool failAndroidProof = false;

  @override
  bool get isAndroid => _platform == 'android';

  @override
  bool get isIOS => _platform == 'ios';

  @override
  String get platform => _platform;

  @override
  Future<void> prepare() async {}

  @override
  Future<String?> getRegisteredKeyId() async => savedKeyId;

  @override
  Future<void> saveRegisteredKeyId(String keyId) async {
    savedKeyId = keyId;
  }

  @override
  Future<Map<String, dynamic>> registerIos({
    required String registrationClientData,
  }) async {
    iosRegistrationRequests++;
    return {
      'keyId': 'registered-key',
      'attestationObject': 'attestation-object',
    };
  }

  @override
  Future<Map<String, dynamic>> generateAndroidProof({
    required String clientData,
  }) async {
    androidProofRequests++;
    if (failAndroidProof) {
      throw StateError('Test Play Integrity failure.');
    }
    return {'integrityToken': 'integrity-token', 'requestHash': 'request-hash'};
  }

  @override
  Future<Map<String, dynamic>> generateIosProof({
    required String clientData,
  }) async {
    iosProofRequests++;
    return {'keyId': 'registered-key', 'assertionObject': 'assertion-object'};
  }
}

class _FakePow extends ClientPowService {
  _FakePow({this.onSolve});

  final void Function()? onSolve;

  @override
  Future<String> solve({
    required String challengeId,
    required String challenge,
    required int difficulty,
    required int maxAttempts,
  }) async {
    onSolve?.call();
    return '7';
  }
}
