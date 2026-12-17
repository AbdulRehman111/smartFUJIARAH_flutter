import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

// 1. Put this configuration class at the bottom of the file (outside TokenService)

class PowConfig {
  final String seed;
  final int difficulty;

  PowConfig({required this.seed, required this.difficulty});
}

// 2. Put this top-level global function at the bottom of the file
// String _solveProofOfWork(PowConfig config) {
//   final String targetPrefix = '0' * config.difficulty;
//   int nonce = 0;

//   while (true) {
//     // final String input = '${config.seed}|$nonce';
//     final String input = '${config.seed}:$nonce';
//     final List<int> bytes = utf8.encode(input);
//     final String hash = sha256.convert(bytes).toString();

//     if (hash.startsWith(targetPrefix)) {
//       return nonce.toString();
//     }
//     nonce++;
//   }
// }

String _solveProofOfWork(PowConfig config) {
  int nonce = 0;

  while (true) {
    final String input = '${config.seed}:$nonce';
    final List<int> bytes = utf8.encode(input);
    final List<int> hash = sha256.convert(bytes).bytes;

    bool valid = true;

    for (int i = 0; i < config.difficulty; i++) {
      final int byteIndex = i ~/ 8;
      final int bitIndex = 7 - (i % 8);

      if ((hash[byteIndex] & (1 << bitIndex)) != 0) {
        valid = false;
        break;
      }
    }

    if (valid) {
      return nonce.toString();
    }

    nonce++;
  }
}

// 3. Put this runner function at the bottom of the file
Future<String> runClientSidePow(String seed, int difficulty) async {
  final config = PowConfig(seed: seed, difficulty: difficulty);
  // This executes the loop in a background thread (Isolate)
  return await compute(_solveProofOfWork, config);
}
