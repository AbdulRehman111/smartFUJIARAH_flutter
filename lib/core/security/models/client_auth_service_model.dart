class ClientChallenge {
  final String challengeId;
  final String challenge;
  final String clientData;
  final int powDifficulty;
  final int expiresInSeconds;
  final DateTime expiresAt;

  ClientChallenge({
    required this.challengeId,
    required this.challenge,
    required this.clientData,
    required this.powDifficulty,
    required this.expiresInSeconds,
    required this.expiresAt,
  });

  factory ClientChallenge.fromJson(
    Map<String, dynamic> json, {
    DateTime? receivedAt,
  }) {
    final challengeId = json['challengeId'];
    final challenge = json['challenge'];
    final clientData = json['clientData'];
    final powDifficulty = json['powDifficulty'];
    final expiresInSeconds = json['expiresInSeconds'];

    if (challengeId is! String ||
        challengeId.isEmpty ||
        challenge is! String ||
        challenge.isEmpty ||
        clientData is! String ||
        clientData.isEmpty ||
        powDifficulty is! int ||
        powDifficulty < 1 ||
        powDifficulty > 28 ||
        expiresInSeconds is! int ||
        expiresInSeconds <= 0) {
      throw const FormatException('Invalid client authentication challenge.');
    }

    final issuedAt = receivedAt ?? DateTime.now().toUtc();

    return ClientChallenge(
      challengeId: challengeId,
      challenge: challenge,
      clientData: clientData,
      powDifficulty: powDifficulty,
      expiresInSeconds: expiresInSeconds,
      expiresAt: issuedAt.add(Duration(seconds: expiresInSeconds)),
    );
  }

  bool isExpired({DateTime? at}) {
    return !(at ?? DateTime.now().toUtc()).isBefore(expiresAt);
  }
}

class ClientAuthResult {
  final String token;
  final int expiresIn;

  ClientAuthResult({required this.token, required this.expiresIn});

  factory ClientAuthResult.fromJson(Map<String, dynamic> json) {
    final token = json['token'];
    final expiresIn = json['expiresIn'];

    if (token is! String ||
        token.isEmpty ||
        expiresIn is! int ||
        expiresIn <= 0) {
      throw const FormatException('Invalid client authentication response.');
    }

    return ClientAuthResult(token: token, expiresIn: expiresIn);
  }
}
