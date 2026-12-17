class PasswordPolicy {
  static const int expiryDays = 90;
  static const int warningDays = 10;
  static const int historyCount = 5;
  static const int maximumAttempts = 5;
  static const int lockMinutes = 15;

  static bool hasMinimumLength(String value) => value.length >= 8;

  static bool hasUppercase(String value) => RegExp(r'[A-Z]').hasMatch(value);

  static bool hasLowercase(String value) => RegExp(r'[a-z]').hasMatch(value);

  static bool hasNumber(String value) => RegExp(r'[0-9]').hasMatch(value);

  static bool hasSpecialCharacter(String value) =>
      RegExp(r'[^A-Za-z0-9\s]').hasMatch(value);

  static bool isValid(String value) {
    return hasMinimumLength(value) &&
        hasUppercase(value) &&
        hasLowercase(value) &&
        hasNumber(value) &&
        hasSpecialCharacter(value);
  }
}
