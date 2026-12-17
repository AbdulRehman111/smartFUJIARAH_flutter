import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

class ClientPowService {
  const ClientPowService();

  Future<String> solve({
    required String challengeId,
    required String challenge,
    required int difficulty,
    required int maxAttempts,
  }) async {
    if (challengeId.isEmpty || challenge.isEmpty) {
      throw ArgumentError('Challenge values must not be empty.');
    }
    if (difficulty < 1 || difficulty > 28) {
      throw ArgumentError('Invalid PoW difficulty');
    }
    if (maxAttempts < 1) {
      throw ArgumentError.value(maxAttempts, 'maxAttempts');
    }

    return compute(_solveClientProofOfWork, {
      'challengeId': challengeId,
      'challenge': challenge,
      'difficulty': difficulty,
      'maxAttempts': maxAttempts,
    });
  }

  bool verifyLocally({
    required String challengeId,
    required String challenge,
    required String nonce,
    required int difficulty,
  }) {
    if (challengeId.isEmpty ||
        challenge.isEmpty ||
        difficulty < 1 ||
        difficulty > 28) {
      return false;
    }

    final hash = sha256
        .convert(utf8.encode('$challengeId:$challenge:$nonce'))
        .bytes;

    return _hasLeadingZeroBits(hash, difficulty);
  }
}

String _solveClientProofOfWork(Map<String, Object> args) {
  final challengeId = args['challengeId'] as String;
  final challenge = args['challenge'] as String;
  final difficulty = args['difficulty'] as int;
  final maxAttempts = args['maxAttempts'] as int;

  for (var nonce = 0; nonce < maxAttempts; nonce++) {
    final digest = sha256
        .convert(utf8.encode('$challengeId:$challenge:$nonce'))
        .bytes;

    if (_hasLeadingZeroBits(digest, difficulty)) {
      return nonce.toString();
    }
  }

  throw StateError('Unable to solve proof of work.');
}

bool _hasLeadingZeroBits(List<int> bytes, int difficulty) {
  final fullBytes = difficulty ~/ 8;
  final remainingBits = difficulty % 8;

  for (var index = 0; index < fullBytes; index++) {
    if (bytes[index] != 0) return false;
  }

  if (remainingBits == 0) return true;

  final mask = 0xFF << (8 - remainingBits);
  return (bytes[fullBytes] & mask) == 0;
}
