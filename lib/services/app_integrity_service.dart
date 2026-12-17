import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AppIntegrityService {
  AppIntegrityService._();

  static const _channel = MethodChannel('smartfujairah/app_integrity');

  static const _storage = FlutterSecureStorage();

  // Separate names for different apps/environments.
  static const _registeredKeyStorageKey =
      'production_app_attest_registered_key';

  static Future<void>? _androidPreparation;

  static const int _cloudProjectNumber = int.fromEnvironment(
    'PLAY_INTEGRITY_CLOUD_PROJECT_NUMBER',
    defaultValue: 0,
  );

  static Future<void> ensureAndroidPrepared() {
    if (!Platform.isAndroid) {
      return Future<void>.value();
    }

    if (_cloudProjectNumber <= 0) {
      return Future<void>.error(
        StateError('PLAY_INTEGRITY_CLOUD_PROJECT_NUMBER is not configured.'),
      );
    }

    return prepareAndroid(cloudProjectNumber: _cloudProjectNumber);
  }

  static Future<void> prepareAndroid({required int cloudProjectNumber}) {
    if (!Platform.isAndroid) {
      return Future<void>.value();
    }

    if (cloudProjectNumber <= 0) {
      return Future<void>.error(
        ArgumentError.value(
          cloudProjectNumber,
          'cloudProjectNumber',
          'Must be a positive Google Cloud project number.',
        ),
      );
    }

    final existing = _androidPreparation;
    if (existing != null) return existing;

    final preparation = _channel
        .invokeMethod<void>('prepareAndroid', {
          'cloudProjectNumber': cloudProjectNumber,
        })
        .then<void>(
          (_) {},
          onError: (Object error, StackTrace stackTrace) {
            // Allow a later attempt after preparation fails.
            _androidPreparation = null;
            Error.throwWithStackTrace(error, stackTrace);
          },
        );

    _androidPreparation = preparation;
    return preparation;
  }

  /// Call after an Android integrity-token request fails.
  /// The next request will prepare a new provider.
  static void invalidateAndroidPreparation() {
    _androidPreparation = null;
  }

  static List<int> _hashClientData(String base64ClientData) {
    final bytes = base64Decode(base64ClientData);
    return sha256.convert(bytes).bytes;
  }

  /// Generate a new candidate key for initial registration.
  /// Do not call for every request.
  static Future<String> createIosKey() async {
    if (!Platform.isIOS) {
      throw UnsupportedError('iOS only');
    }

    final keyId = await _channel.invokeMethod<String>('iosGenerateKey');

    if (keyId == null || keyId.isEmpty) {
      throw StateError('No App Attest key returned.');
    }

    return keyId;
  }

  /// Send this proof to your backend registration endpoint.
  static Future<String> attestIosKey({
    required String keyId,
    required String base64ClientData,
  }) async {
    final hash = _hashClientData(base64ClientData);

    final attestation = await _channel.invokeMethod<String>('iosAttestKey', {
      'keyId': keyId,
      'clientDataHash': base64Encode(hash),
    });

    if (attestation == null || attestation.isEmpty) {
      throw StateError('No attestation returned.');
    }

    return attestation;
  }

  /// Call ONLY after the backend accepts registration.
  static Future<void> markIosKeyRegistered(String keyId) async {
    await _storage.write(key: _registeredKeyStorageKey, value: keyId);
  }

  static Future<String?> getRegisteredIosKey() {
    return _storage.read(key: _registeredKeyStorageKey);
  }

  /// Proof for a fresh server-issued token challenge.
  static Future<Map<String, String>> createProof({
    required String challengeId,
    required String base64ClientData,
  }) async {
    final hash = _hashClientData(base64ClientData);

    if (Platform.isAndroid) {
      await ensureAndroidPrepared();

      final requestHash = base64UrlEncode(hash).replaceAll('=', '');

      String? token;

      try {
        token = await _channel.invokeMethod<String>('androidToken', {
          'requestHash': requestHash,
        });
      } on PlatformException {
        invalidateAndroidPreparation();
        rethrow;
      }

      if (token == null || token.isEmpty) {
        invalidateAndroidPreparation();
        throw StateError('No Play Integrity token returned.');
      }

      return {
        'platform': 'android',
        'challengeId': challengeId,
        'integrityToken': token,
      };
    }

    if (Platform.isIOS) {
      final keyId = await getRegisteredIosKey();

      if (keyId == null || keyId.isEmpty) {
        throw StateError('Register the App Attest key first.');
      }

      final assertion = await _channel.invokeMethod<String>('iosAssertion', {
        'keyId': keyId,
        'clientDataHash': base64Encode(hash),
      });

      if (assertion == null || assertion.isEmpty) {
        throw StateError('No App Attest assertion returned.');
      }

      return {
        'platform': 'ios',
        'challengeId': challengeId,
        'keyId': keyId,
        'assertion': assertion,
      };
    }

    throw UnsupportedError('Unsupported platform.');
  }
}
