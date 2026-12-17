import 'dart:convert';
import 'dart:io';

import 'package:uuid/uuid.dart'; // Make sure to add uuid: ^4.2.1 to pubspec.yaml
import 'package:app_attest/app_attest.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'client_attestation_config.dart';

class ClientAttestationService {
  ClientAttestationService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final _uuid = const Uuid();

  bool get isAndroid => Platform.isAndroid;
  bool get isIOS => Platform.isIOS;

  String get platform {
    if (isAndroid) return 'android';
    if (isIOS) return 'ios';
    throw UnsupportedError('Unsupported platform');
  }

  String _sha256Base64Url(String value) {
    final digest = sha256.convert(utf8.encode(value));
    return base64Url.encode(digest.bytes).replaceAll('=', '');
  }

  Future<void> prepare() async {
    if (isAndroid) {
      await AppAttest.preparePlayIntegrityTokenProvider(
        cloudProjectNumber: ClientAttestationConfig.cloudProjectNumber,
      );
      return;
    }

    if (isIOS) {
      final supported = await AppAttest.isSupported();
      if (!supported) {
        throw Exception('App Attest is not supported on this device.');
      }
      return;
    }

    throw UnsupportedError('Unsupported platform');
  }

  // ==========================================
  // IOS METHODS
  // ==========================================
  Future<String?> getRegisteredKeyId() async {
    if (!isIOS) return null;
    return _storage.read(key: ClientAttestationConfig.storageKeyId);
  }

  Future<void> saveRegisteredKeyId(String keyId) async {
    if (!isIOS) return;
    await _storage.write(
      key: ClientAttestationConfig.storageKeyId,
      value: keyId,
    );
  }

  Future<void> clearRegisteredKeyId() async {
    await _storage.delete(key: ClientAttestationConfig.storageKeyId);
  }

  // ==========================================
  // ANDROID METHODS
  // ==========================================
  /// Gets a stable Device ID for Android.
  /// Generates and saves a UUID if one doesn't exist yet.
  Future<String?> getRegisteredDeviceId() async {
    if (!isAndroid) return null;

    String? deviceId = await _storage.read(key: 'android_device_id');
    if (deviceId == null || deviceId.isEmpty) {
      // Generate a stable UUID for this app installation
      deviceId = _uuid.v4();
      await _storage.write(key: 'android_device_id', value: deviceId);
    }
    return deviceId;
  }

  Future<void> clearRegisteredDeviceId() async {
    await _storage.delete(key: 'android_device_id');
  }

  // ==========================================
  // ATTESTATION METHODS
  // ==========================================
  Future<Map<String, dynamic>> registerIos({
    required String registrationClientData,
  }) async {
    if (!isIOS) throw UnsupportedError('iOS only');

    final supported = await AppAttest.isSupported();
    if (!supported) throw Exception('App Attest unavailable');

    final existingKey = await getRegisteredKeyId();
    if (existingKey != null && existingKey.isNotEmpty) {
      throw Exception('An App Attest key is already registered.');
    }

    final keyId = await AppAttest.generateKey();
    final result = await AppAttest.attestKey(
      keyId: keyId,
      challenge: registrationClientData,
    );

    // Save it immediately upon successful registration
    await saveRegisteredKeyId(result.keyId);

    return {
      'keyId': result.keyId,
      'attestationObject': result.attestationObject,
    };
  }

  Future<Map<String, dynamic>> generateAndroidProof({
    required String clientData,
  }) async {
    if (!isAndroid) throw UnsupportedError('Android only');

    final requestHash = _sha256Base64Url(clientData);
    final integrityToken = await AppAttest.requestStandardPlayIntegrityToken(
      requestHash: requestHash,
    );

    return {'integrityToken': integrityToken, 'requestHash': requestHash};
  }

  Future<Map<String, dynamic>> generateIosProof({
    required String clientData,
  }) async {
    if (!isIOS) throw UnsupportedError('iOS only');

    final keyId = await getRegisteredKeyId();
    if (keyId == null || keyId.isEmpty) {
      throw Exception('Device has not been registered with App Attest.');
    }

    final assertion = await AppAttest.generateAssertion(
      keyId: keyId,
      challenge: clientData,
    );

    return {
      'keyId': assertion.keyId,
      'assertionObject': assertion.assertionObject,
    };
  }

  Future<void> clearAndroidProvider() async {
    if (isAndroid) {
      await AppAttest.clearPreparedPlayIntegrityTokenProvider();
    }
  }
}
