class ClientAttestationConfig {
  static const int cloudProjectNumber = int.fromEnvironment(
    'PLAY_INTEGRITY_CLOUD_PROJECT_NUMBER',
    defaultValue: 0,
  );

  static const int powDifficulty = 18;

  static const int maxPowAttempts = 5000000;

  static const String storageKeyId = 'smart_fujairah_app_attest_key_id';

  static const String platformAndroid = 'android';
  static const String platformIos = 'ios';
}
