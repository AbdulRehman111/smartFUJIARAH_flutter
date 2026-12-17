import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // 👈 ADDED for Clipboard

import 'dart:convert'; // 👈 ADDED for JsonEncoder
import 'dart:io';

import 'package:smartfujairah/core/security/models/client_auth_service_model.dart';
import 'package:smartfujairah/core/utils/get_device_id.dart';
import 'package:smartfujairah/network/urls.dart';
import 'package:path_provider/path_provider.dart';

import 'client_attestation_config.dart';
import 'client_attestation_service.dart';
import 'client_pow_service.dart';

class ClientAuthService {
  ClientAuthService({
    required Dio dio,
    required ClientAttestationService attestation,
    ClientPowService pow = const ClientPowService(),
    DateTime Function()? clock,
  }) : _dio = dio,
       _attestation = attestation,
       _pow = pow,
       _clock = clock ?? DateTime.now;

  final Dio _dio;
  final ClientAttestationService _attestation;
  final ClientPowService _pow;
  final DateTime Function() _clock;

  Future<void>? _prepareFuture;

  Future<void> prepare() {
    final existing = _prepareFuture;
    if (existing != null) return existing;

    final preparation = _attestation.prepare();
    _prepareFuture = preparation;

    return preparation.catchError((Object error, StackTrace stackTrace) {
      if (identical(_prepareFuture, preparation)) {
        _prepareFuture = null;
      }
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<ClientChallenge> _init({required String purpose}) async {
    final response = await _dio.post(
      Urls.getPowChallenge,
      data: {'platform': _attestation.platform, 'purpose': purpose},
    );
    final data = _successData(response, 'Challenge request');

    return ClientChallenge.fromJson(data, receivedAt: _clock().toUtc());
  }

  Map<String, dynamic> _successData(
    Response<dynamic> response,
    String operation,
  ) {
    final data = response.data;
    if (response.statusCode != 200 || data is! Map || data['success'] != true) {
      throw StateError('$operation was rejected by the authentication server.');
    }

    return Map<String, dynamic>.from(data);
  }

  void _ensureChallengeValid(ClientChallenge challenge) {
    if (challenge.isExpired(at: _clock().toUtc())) {
      throw StateError('Authentication challenge expired.');
    }
  }

  void _ensureRequestCurrent(bool Function()? isRequestValid) {
    if (isRequestValid != null && !isRequestValid()) {
      throw StateError('Token acquisition was invalidated.');
    }
  }

  Future<String> _solveChallenge(
    ClientChallenge challenge, {
    bool Function()? isRequestValid,
  }) async {
    _ensureRequestCurrent(isRequestValid);
    _ensureChallengeValid(challenge);
    final nonce = await _pow.solve(
      challengeId: challenge.challengeId,
      challenge: challenge.challenge,
      difficulty: challenge.powDifficulty,
      maxAttempts: ClientAttestationConfig.maxPowAttempts,
    );
    _ensureRequestCurrent(isRequestValid);
    _ensureChallengeValid(challenge);

    return nonce;
  }

  Future<void> registerIosDevice({bool Function()? isRequestValid}) async {
    _ensureRequestCurrent(isRequestValid);
    await prepare();
    _ensureRequestCurrent(isRequestValid);
    if (!_attestation.isIOS) return;

    final registeredKeyId = await _attestation.getRegisteredKeyId();
    if (registeredKeyId != null && registeredKeyId.isNotEmpty) return;

    final challenge = await _init(purpose: 'register');
    final nonce = await _solveChallenge(
      challenge,
      isRequestValid: isRequestValid,
    );
    _ensureChallengeValid(challenge);

    final proof = await _attestation.registerIos(
      registrationClientData: challenge.clientData,
    );
    _ensureRequestCurrent(isRequestValid);
    _ensureChallengeValid(challenge);

    final keyId = proof['keyId'];
    final attestationObject = proof['attestationObject'];

    if (keyId is! String ||
        keyId.isEmpty ||
        attestationObject is! String ||
        attestationObject.isEmpty) {
      throw StateError('App Attest registration proof was invalid.');
    }

    if (attestationObject.length < 1000) {
      debugPrint(
        '⚠️ CRITICAL ERROR: attestationObject is only ${attestationObject.length} characters long.',
      );
      throw StateError(
        'CRITICAL: attestationObject is too short (${attestationObject.length} chars). '
        'Real Apple App Attest payloads are 1500+ characters.',
      );
    }

    debugPrint('✅ iOS Registration Payload Validated:');
    debugPrint('   - keyId length: ${keyId.length} chars');
    debugPrint(
      '   - attestationObject length: ${attestationObject.length} chars',
    );

    final registrationPayload = <String, dynamic>{
      'challengeId': challenge.challengeId,
      'powNonce': nonce,
      'clientData': challenge.clientData,
      'keyId': keyId,
      'attestationObject': attestationObject,
    };

    // =====================================================================
    // 👇 NEW: Copy exact payload to clipboard for easy Postman testing
    // This completely bypasses console truncation!
    // =====================================================================
    if (kDebugMode) {
      final jsonString = const JsonEncoder.withIndent('  ')
          .convert(registrationPayload);
      await Clipboard.setData(ClipboardData(text: jsonString));
      debugPrint('📋 FULL PAYLOAD COPIED TO DEVICE CLIPBOARD!');
      debugPrint(
        '   Length: ${jsonString.length} chars. Paste directly into Postman.',
      );
    }

    final Response<dynamic> response;
    try {
      response = await _dio.post(
        Urls.registerClient,
        data: registrationPayload,
      );
    } on DioException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'iOS registration failure status=${error.response?.statusCode} '
          'response=${error.response?.data} message=${error.message}',
        );
      }
      rethrow;
    }

    if (kDebugMode) {
      debugPrint(
        'iOS registration response status=${response.statusCode} data=${response.data}',
      );
    }

    _successData(response, 'iOS device registration');
    await _attestation.saveRegisteredKeyId(keyId);
  }

  Future<void> _exportAuthenticationPayloadForDebug(
    Map<String, dynamic> payload,
  ) async {
    if (!kDebugMode) return;

    final json = const JsonEncoder.withIndent('  ').convert(payload);
    await Clipboard.setData(ClipboardData(text: json));
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/client_verify_debug.json');
    await file.writeAsString(json, flush: true);
    debugPrint('📋 Actual client/verify JSON copied to clipboard.');
    debugPrint('📄 Actual client/verify JSON saved to: ${file.path}');
  }

  bool _isStaleAppAttestKeyError(Object error) {
    if (error is! PlatformException ||
        error.code != 'GENERATE_ASSERTION_FAILED') {
      return false;
    }

    final details = error.details;
    if (details is! Map) return false;

    return details['code']?.toString() == '2'; // DCError.invalidInput
  }

  Future<ClientAuthResult> authenticate({
    required String username,
    required String password,
    bool Function()? isRequestValid,
  }) async {
    _ensureRequestCurrent(isRequestValid);
    await prepare();
    _ensureRequestCurrent(isRequestValid);

    if (_attestation.isIOS) {
      await registerIosDevice(isRequestValid: isRequestValid);
    }
    _ensureRequestCurrent(isRequestValid);

    late ClientChallenge challenge;
    late String nonce;
    late Map<String, dynamic> proof;
    var recoveredStaleIosKey = false;

    while (true) {
      challenge = await _init(purpose: 'login');
      _ensureRequestCurrent(isRequestValid);
      nonce = await _solveChallenge(challenge, isRequestValid: isRequestValid);
      _ensureChallengeValid(challenge);

      try {
        if (_attestation.isAndroid) {
          proof = await _attestation.generateAndroidProof(
            clientData: challenge.clientData,
          );
        } else if (_attestation.isIOS) {
          proof = await _attestation.generateIosProof(
            clientData: challenge.clientData,
          );
        } else {
          throw UnsupportedError('Unsupported platform');
        }
        break;
      } catch (error) {
        if (_attestation.isAndroid) {
          _prepareFuture = null;
        }

        if (_attestation.isIOS &&
            !recoveredStaleIosKey &&
            _isStaleAppAttestKeyError(error)) {
          debugPrint(
            'App Attest key is invalid locally; clearing saved key and '
            'registering a fresh key before retrying login.',
          );
          await _attestation.clearRegisteredKeyId();
          await registerIosDevice(isRequestValid: isRequestValid);
          _ensureRequestCurrent(isRequestValid);
          recoveredStaleIosKey = true;
          // The failed challenge is one-time; loop to obtain a fresh one.
          continue;
        }

        rethrow;
      }
    }
    _ensureRequestCurrent(isRequestValid);
    _ensureChallengeValid(challenge);

    final Map<String, dynamic> proofFields;
    if (_attestation.isAndroid) {
      final integrityToken = proof['integrityToken'];
      final requestHash = proof['requestHash'];
      if (integrityToken is! String ||
          integrityToken.isEmpty ||
          requestHash is! String ||
          requestHash.isEmpty) {
        throw StateError('Play Integrity proof was invalid.');
      }
      proofFields = {
        'integrityToken': integrityToken,
        'requestHash': requestHash,
      };
    } else {
      final keyId = proof['keyId'];
      final assertionObject = proof['assertionObject'];

      if (keyId is! String ||
          keyId.isEmpty ||
          assertionObject is! String ||
          assertionObject.isEmpty) {
        throw StateError('App Attest assertion was invalid.');
      }
      proofFields = {'keyId': keyId, 'assertionObject': assertionObject};
    }

    _ensureRequestCurrent(isRequestValid);
    _ensureChallengeValid(challenge);
    final deviceId = await DeviceIdService.getAppDeviceId();

    final authenticationPayload = <String, dynamic>{
      'challengeId': challenge.challengeId,
      'platform': _attestation.platform,
      'clientData': challenge.clientData,
      'powNonce': nonce,
      'username': username,
      'password': password,
      'grantType': 'authorization_smart',
      'deviceId': deviceId,
      ...proofFields,
    };
    await _exportAuthenticationPayloadForDebug(authenticationPayload);
    if (kDebugMode) {
      debugPrint('Authentication POST ${Urls.getToken}');
      for (final entry in authenticationPayload.entries) {
        final value = entry.value.toString();
        final isSecret =
            entry.key == 'password' ||
            entry.key == 'assertionObject' ||
            entry.key == 'integrityToken';
        debugPrint(
          'Authentication ${entry.key} = '
          '${isSecret ? '<redacted; ${value.length} chars>' : value}',
        );
      }
    }

    final Response<dynamic> response;
    try {
      response = await _dio.post(Urls.getToken, data: authenticationPayload);
    } on DioException catch (error) {
      if (kDebugMode) {
        debugPrint(
          'Authentication failure status=${error.response?.statusCode} '
          'response=${error.response?.data} message=${error.message}',
        );
      }
      rethrow;
    }
    final data = _successData(response, 'Device authentication');

    return ClientAuthResult.fromJson(data);
  }
}
