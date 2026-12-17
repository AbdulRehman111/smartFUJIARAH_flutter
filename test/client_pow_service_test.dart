import 'package:flutter_test/flutter_test.dart';
import 'package:smartfujairah/core/security/client_pow_service.dart';

void main() {
  const service = ClientPowService();

  test('solves a bounded challenge and returns a verifiable nonce', () async {
    final nonce = await service.solve(
      challengeId: 'challenge-id',
      challenge: 'challenge',
      difficulty: 8,
      maxAttempts: 10000,
    );

    expect(
      service.verifyLocally(
        challengeId: 'challenge-id',
        challenge: 'challenge',
        nonce: nonce,
        difficulty: 8,
      ),
      isTrue,
    );
  });

  test('rejects invalid proof-of-work bounds', () {
    expect(
      service.solve(
        challengeId: 'challenge-id',
        challenge: 'challenge',
        difficulty: 0,
        maxAttempts: 10,
      ),
      throwsArgumentError,
    );
    expect(
      service.solve(
        challengeId: 'challenge-id',
        challenge: 'challenge',
        difficulty: 1,
        maxAttempts: 0,
      ),
      throwsArgumentError,
    );
  });
}
