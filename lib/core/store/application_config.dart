import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:pointycastle/export.dart';

class ApplicationConfig {
  static String getBioEncryptString(String inputString, String encKey) {
    final salt = Uint8List.fromList(
      List.generate(16, (_) => Random.secure().nextInt(256)),
    );
    final iv = encrypt.IV.fromSecureRandom(16);

    final keyBytes = deriveKey(encKey, salt, iterations: 100, keyLength: 32);
    final key = encrypt.Key(keyBytes);

    final encrypter = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.cbc, padding: 'PKCS7'),
    );

    final encrypted = encrypter.encrypt(inputString, iv: iv);

    final saltHex = salt.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final ivHex = iv.bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final cipherBase64 = base64.encode(encrypted.bytes);

    return saltHex + ivHex + cipherBase64;
  }

  static Uint8List deriveKey(
    String password,
    Uint8List salt, {
    int iterations = 100,
    int keyLength = 32,
  }) {
    final pbkdf2 = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, iterations, keyLength));
    return pbkdf2.process(Uint8List.fromList(utf8.encode(password)));
  }

  /// Decrypt the encrypted string
  static String getBioDecryptString(String encryptedString, String encKey) {
    // Extract salt (first 32 hex chars → 16 bytes)
    final saltHex = encryptedString.substring(0, 32);
    final salt = Uint8List.fromList(
      List.generate(
        16,
        (i) => int.parse(saltHex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );

    // Extract IV (next 32 hex chars → 16 bytes)
    final ivHex = encryptedString.substring(32, 64);
    final ivBytes = Uint8List.fromList(
      List.generate(
        16,
        (i) => int.parse(ivHex.substring(i * 2, i * 2 + 2), radix: 16),
      ),
    );
    final iv = encrypt.IV(ivBytes);

    // Extract ciphertext (rest → base64)
    final cipherBase64 = encryptedString.substring(64);
    final cipherBytes = base64.decode(cipherBase64);

    // Derive key
    final keyBytes = deriveKey(encKey, salt, iterations: 100, keyLength: 32);
    final key = encrypt.Key(keyBytes);

    final encrypter = encrypt.Encrypter(
      encrypt.AES(key, mode: encrypt.AESMode.cbc, padding: 'PKCS7'),
    );

    final decrypted = encrypter.decrypt(encrypt.Encrypted(cipherBytes), iv: iv);

    return decrypted;
  }
}
