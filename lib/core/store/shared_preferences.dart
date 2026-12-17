// import 'dart:convert';

// import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:smartfujairah/core/utils/secure_logger.dart';
// import 'package:smartfujairah/models/uaepass_response_model.dart';
// import 'package:smartfujairah/models/user_model.dart';
// import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// class UserPreferences {
//   static const String _userKey = 'userData';
//   static const String _isLoggedInKey = 'isLoggedIn';
//   static const String _usernameKey = 'username';
//   static const String _bioAccessKey = 'bioAccess';
//   static const String _loginTypeKey = 'loginType';
//   static const String _uuid = 'uuid';
//   static const String _idn = 'idn';
//   static const _walkthroughKey = 'walkthrough_seen';

//   // Static cache for walkthrough status (loaded once at startup)
//   static bool initialWalkthroughSeen = false;

//   /// Initialize cached values (call once at app startup)
//   static Future<void> initializeCachedValues() async {
//     final prefs = await SharedPreferences.getInstance();
//     initialWalkthroughSeen = prefs.getBool(_walkthroughKey) ?? false;
//   }

//   /// Save full user and also username, bioAccess, loginType separately
//   static Future<void> saveUser(User user) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setString(_userKey, jsonEncode(user.toJson()));
//     await prefs.setBool(_isLoggedInKey, true);

//     if (user.username.isNotEmpty) {
//       await prefs.setString(_usernameKey, user.username);
//     }
//     if (user.bioAccess.isNotEmpty) {
//       await prefs.setString(_bioAccessKey, user.bioAccess);
//     }
//     if (user.loginType.isNotEmpty) {
//       await prefs.setString(_loginTypeKey, user.loginType);
//     }

//     // ── Always save uuid + idn for UAE PASS ────────────────────────────
//     if (user.uuid.isNotEmpty) await prefs.setString(_uuid, user.uuid);
//     if (user.idn.isNotEmpty) await prefs.setString(_idn, user.idn);
//   }

//   /// Get full user object
//   static Future<User?> getUser() async {
//     try {
//       final prefs = await SharedPreferences.getInstance();
//       final userJson = prefs.getString(_userKey);
//       if (userJson == null) return null;

//       final decoded = jsonDecode(userJson);
//       if (decoded is! Map<String, dynamic>) {
//         throw const FormatException('Invalid saved user record');
//       }

//       return await User.fromJson(decoded);
//     } catch (error) {
//       secureLog('session.restore_failed type=${error.runtimeType}');
//       try {
//         final prefs = await SharedPreferences.getInstance();
//         await prefs.remove(_userKey);
//         await prefs.setBool(_isLoggedInKey, false);
//       } catch (cleanupError) {
//         secureLog(
//           'session.invalid_record_cleanup_failed type=${cleanupError.runtimeType}',
//         );
//       }
//       return null;
//     }
//   }

//   /// Get partial user (for biometric login)
//   static Future<User?> getPartialUser() async {
//     final loginType = await getLoginType() ?? '0';
//     final uuid = await getUuid();
//     final idn = await getIdn();

//     debugPrint('getPartialUser: loginType loaded');

//     // ── UAE PASS biometric (loginType '2') ────────────────────────────
//     if (loginType == '2') {
//       if (uuid != null &&
//           uuid.isNotEmpty &&
//           uuid != '0' &&
//           idn != null &&
//           idn.isNotEmpty &&
//           idn != '0') {
//         return User(
//           id: '',
//           username: '',
//           password: '',
//           fullNameEn: '',
//           fullNameAr: '',
//           mobile: '',
//           picture: '',
//           isCustomer: true,
//           customerType: 'Customer',
//           loginType: loginType,
//           nationalityId: '',
//           familyBookNo: '',
//           cityNo: '',
//           familyNo: '',
//           familyNameEn: '',
//           familyNameAr: '',
//           idn: idn,
//           uuid: uuid,
//           email: '',
//           customerTypeInt: '1',
//           encryptedUserID: '',
//           bioAccess: '',
//           lastPasswordUpdateDate: '',
//         );
//       }
//       debugPrint('UAE PASS biometric identifiers missing');
//       return null;
//     }

//     // ── Customer / Company biometric (loginType '0' or '1') ───────────
//     final username = await getUsername();
//     final bioAccess = await getBioAccess();

//     debugPrint('getPartialUser: credential presence checked');

//     if (username != null &&
//         username.isNotEmpty &&
//         bioAccess != null &&
//         bioAccess.isNotEmpty) {
//       return User(
//         id: '',
//         username: username,
//         password: '',
//         fullNameEn: '',
//         fullNameAr: '',
//         mobile: '',
//         picture: '',
//         isCustomer: true,
//         customerType: 'Customer',
//         loginType: loginType,
//         nationalityId: '',
//         familyBookNo: '',
//         cityNo: '',
//         familyNo: '',
//         familyNameEn: '',
//         familyNameAr: '',
//         idn: idn ?? '0',
//         uuid: uuid ?? '0',
//         email: '',
//         customerTypeInt: '1',
//         encryptedUserID: '',
//         bioAccess: bioAccess,
//         lastPasswordUpdateDate: '',
//       );
//     }

//     debugPrint('getPartialUser: credentials missing');
//     return null;
//   }

//   /// Logout but keep username, bioAccess, loginType, and OTP keys
//   /// Logout but keep username, bioAccess, loginType, OTP keys, and last login
//   static Future<void> logout() async {
//     final prefs = await SharedPreferences.getInstance();

//     // Preserve required keys
//     final savedUsername = prefs.getString(_usernameKey);
//     final savedBioAccess = prefs.getString(_bioAccessKey);
//     final savedLoginType = prefs.getString(_loginTypeKey);
//     final savedUuid = prefs.getString(_uuid);
//     final savedIdn = prefs.getString(_idn);
//     final savedWalkthroughSeen = prefs.getBool('walkthrough_seen');
//     final savedTutorialShown = prefs.getBool('tutorial_shown');
//     final savedThemeMode = prefs.getInt('themeMode');
//     final savedFontSize = prefs.getDouble('fontSize');
//     final savedHighContrast = prefs.getBool('highContrast');
//     final savedVoiceAssistance = prefs.getBool('voiceAssistance');
//     final savedLargeButtons = prefs.getBool('largeButtons');
//     final savedPushNotifications = prefs.getBool('pushNotificationsEnabled');
//     final savedBiometricAuth = prefs.getBool('biometricAuthEnabled');

//     // ── Preserve OTP-once-a-day keys ─────────────────────────────────
//     final otpEntries = <String, String>{};
//     for (final key in prefs.getKeys()) {
//       if (key.startsWith('otp_verified_')) {
//         final val = prefs.getString(key);
//         if (val != null) otpEntries[key] = val;
//       }
//     }

//     // ── Preserve last login keys ─────────────────────────────────────
//     final lastLoginEntries = <String, String>{};
//     for (final key in prefs.getKeys()) {
//       if (key.startsWith('last_login_')) {
//         final val = prefs.getString(key);
//         if (val != null) lastLoginEntries[key] = val;
//       }
//     }

//     // Clear everything
//     await prefs.clear();

//     // Restore biometric & system keys
//     if (savedUsername != null) {
//       await prefs.setString(_usernameKey, savedUsername);
//     }
//     if (savedBioAccess != null) {
//       await prefs.setString(_bioAccessKey, savedBioAccess);
//     }
//     if (savedLoginType != null) {
//       await prefs.setString(_loginTypeKey, savedLoginType);
//     }
//     if (savedUuid != null) {
//       await prefs.setString(_uuid, savedUuid);
//     }
//     if (savedIdn != null) {
//       await prefs.setString(_idn, savedIdn);
//     }

//     // Restore walkthrough flag
//     if (savedWalkthroughSeen != null) {
//       await prefs.setBool('walkthrough_seen', savedWalkthroughSeen);
//     }
//     if (savedTutorialShown != null) {
//       await prefs.setBool('tutorial_shown', savedTutorialShown);
//     }
//     if (savedThemeMode != null) {
//       await prefs.setInt('themeMode', savedThemeMode);
//     }
//     if (savedFontSize != null) {
//       await prefs.setDouble('fontSize', savedFontSize);
//     }
//     if (savedHighContrast != null) {
//       await prefs.setBool('highContrast', savedHighContrast);
//     }
//     if (savedVoiceAssistance != null) {
//       await prefs.setBool('voiceAssistance', savedVoiceAssistance);
//     }
//     if (savedLargeButtons != null) {
//       await prefs.setBool('largeButtons', savedLargeButtons);
//     }
//     if (savedPushNotifications != null) {
//       await prefs.setBool('pushNotificationsEnabled', savedPushNotifications);
//     }
//     if (savedBiometricAuth != null) {
//       await prefs.setBool('biometricAuthEnabled', savedBiometricAuth);
//     }

//     // ── Restore OTP-once-a-day keys ──────────────────────────────────
//     for (final entry in otpEntries.entries) {
//       await prefs.setString(entry.key, entry.value);
//     }

//     // ── Restore last login keys ──────────────────────────────────────
//     for (final entry in lastLoginEntries.entries) {
//       await prefs.setString(entry.key, entry.value);
//     }

//     // Mark user logged out
//     await prefs.setBool(_isLoggedInKey, false);
//   }

//   /// Check if user is logged in
//   static Future<bool> isLoggedIn() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool(_isLoggedInKey) ?? false;
//   }

//   /// Get username for biometric login
//   static Future<String?> getUsername() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_usernameKey);
//   }

//   /// Get bioAccess for biometric login
//   static Future<String?> getBioAccess() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_bioAccessKey);
//   }

//   /// Get loginType for biometric login
//   static Future<String?> getLoginType() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_loginTypeKey);
//   }

//   /// Get uuid for biometric login
//   static Future<String?> getUuid() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_uuid);
//   }

//   /// Get idn for biometric login
//   static Future<String?> getIdn() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getString(_idn);
//   }

//   static Future<void> saveUaePassUser(UAEPassUser user) async {
//     final prefs = await SharedPreferences.getInstance();
//     final data = user.toMap();

//     for (var key in data.keys) {
//       await prefs.setString(key, data[key]!);
//     }
//   }

//   static Future<void> setWalkthroughSeen(bool value) async {
//     final prefs = await SharedPreferences.getInstance();
//     await prefs.setBool(_walkthroughKey, value);
//     initialWalkthroughSeen = value; // Update cached value
//   }

//   static Future<bool> isWalkthroughSeen() async {
//     final prefs = await SharedPreferences.getInstance();
//     return prefs.getBool(_walkthroughKey) ?? false;
//   }
// }

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/utils/secure_logger.dart';
import 'package:smartfujairah/models/uaepass_response_model.dart';
import 'package:smartfujairah/models/user_model.dart';

class UserPreferences {
  UserPreferences._();

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  // Non-sensitive application preferences.
  static const String _isLoggedInKey = 'isLoggedIn';
  static const String _loginTypeKey = 'loginType';
  static const String _walkthroughKey = 'walkthrough_seen';

  // Sensitive values: platform-protected secure storage.
  static const String _userKey = 'userData';
  static const String _usernameKey = 'username';
  static const String _bioAccessKey = 'bioAccess';
  static const String _uuid = 'uuid';
  static const String _idn = 'idn';

  // Track UAE PASS fields written by this service so they can be
  // cleaned up during logout without deleting unrelated secure values.
  static const String _uaePassKeysKey = '_secure_uaepass_keys';

  // Tokens are removed during logout if they use these storage keys.
  static const List<String> _tokenKeys = <String>[
    'access_token',
    'refresh_token',
    'accessToken',
    'refreshToken',
  ];

  static bool initialWalkthroughSeen = false;

  // ---------------------------------------------------------------------------
  // Secure storage helpers
  // ---------------------------------------------------------------------------

  static Future<String?> getSecureValue(String key) async {
    return _readAndMigrate(key);
  }

  static Future<void> removeSecureValue(String key) async {
    await _deleteSecure(key);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }

  static Future<void> _writeSecure(String key, String value) async {
    await _secureStorage.write(key: key, value: value);
  }

  static Future<String?> _readSecure(String key) {
    return _secureStorage.read(key: key);
  }

  static Future<void> _deleteSecure(String key) {
    return _secureStorage.delete(key: key);
  }

  /// Writes a non-empty sensitive value, or deletes a stale value.
  static Future<void> _writeOrDeleteSecure(String key, String value) async {
    if (value.isNotEmpty) {
      await _writeSecure(key, value);
    } else {
      await _deleteSecure(key);
    }
  }

  /// Reads a sensitive value from secure storage.
  ///
  /// If an older app version saved it in SharedPreferences, migrate it
  /// before removing the plaintext copy.
  static Future<String?> _readAndMigrate(String key) async {
    final secureValue = await _readSecure(key);

    if (secureValue != null) {
      // Remove any leftover plaintext duplicate.
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(key)) {
        await prefs.remove(key);
      }

      return secureValue;
    }

    final prefs = await SharedPreferences.getInstance();
    final legacyValue = prefs.getString(key);

    if (legacyValue == null) return null;

    // If this write fails, the legacy copy is not removed.
    await _writeSecure(key, legacyValue);
    await prefs.remove(key);

    return legacyValue;
  }

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Initialize cached values once at application startup.
  static Future<void> initializeCachedValues() async {
    final prefs = await SharedPreferences.getInstance();

    initialWalkthroughSeen = prefs.getBool(_walkthroughKey) ?? false;
  }

  // ---------------------------------------------------------------------------
  // Save and restore user
  // ---------------------------------------------------------------------------

  /// Save the user record and sensitive biometric-login information securely.
  static Future<void> saveUser(User user) async {
    final prefs = await SharedPreferences.getInstance();

    // The full user JSON may contain PII such as mobile number,
    // nationality ID, email, or other personal information.
    await _writeSecure(_userKey, jsonEncode(user.toJson()));

    await prefs.setBool(_isLoggedInKey, true);

    // Login type is a non-secret application setting.
    if (user.loginType.isNotEmpty) {
      await prefs.setString(_loginTypeKey, user.loginType);
    }

    // Keep biometric-login information in secure storage.
    await _writeOrDeleteSecure(_usernameKey, user.username);

    await _writeOrDeleteSecure(_bioAccessKey, user.bioAccess);

    await _writeOrDeleteSecure(_uuid, user.uuid);

    await _writeOrDeleteSecure(_idn, user.idn);

    // Remove old plaintext copies after successful secure writes.
    await prefs.remove(_userKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_bioAccessKey);
    await prefs.remove(_uuid);
    await prefs.remove(_idn);
  }

  /// Restore the complete user record from secure storage.
  static Future<User?> getUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      var userJson = await _readSecure(_userKey);

      // Backward compatibility: migrate the legacy user record.
      if (userJson == null) {
        final legacyJson = prefs.getString(_userKey);

        if (legacyJson != null) {
          await _writeSecure(_userKey, legacyJson);
          await prefs.remove(_userKey);
          userJson = legacyJson;
        }
      } else if (prefs.containsKey(_userKey)) {
        await prefs.remove(_userKey);
      }

      if (userJson == null) return null;

      final decoded = jsonDecode(userJson);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Invalid saved user record');
      }

      return await User.fromJson(decoded);
    } catch (error) {
      secureLog('session.restore_failed type=${error.runtimeType}');

      // Do not expose raw user data or exception contents in logs.
      try {
        final prefs = await SharedPreferences.getInstance();

        await _deleteSecure(_userKey);
        await prefs.remove(_userKey);
        await prefs.setBool(_isLoggedInKey, false);
      } catch (cleanupError) {
        secureLog(
          'session.invalid_record_cleanup_failed '
          'type=${cleanupError.runtimeType}',
        );
      }

      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Partial user for biometric login
  // ---------------------------------------------------------------------------

  static Future<User?> getPartialUser() async {
    final loginType = await getLoginType() ?? '0';
    final uuid = await getUuid();
    final idn = await getIdn();

    // UAE PASS biometric login.
    if (loginType == '2') {
      if (uuid != null &&
          uuid.isNotEmpty &&
          uuid != '0' &&
          idn != null &&
          idn.isNotEmpty &&
          idn != '0') {
        return User(
          id: '',
          username: '',
          password: '',
          fullNameEn: '',
          fullNameAr: '',
          mobile: '',
          picture: '',
          isCustomer: true,
          customerType: 'Customer',
          loginType: loginType,
          nationalityId: '',
          familyBookNo: '',
          cityNo: '',
          familyNo: '',
          familyNameEn: '',
          familyNameAr: '',
          idn: idn,
          uuid: uuid,
          email: '',
          customerTypeInt: '1',
          encryptedUserID: '',
          bioAccess: '',
          lastPasswordUpdateDate: '',
        );
      }

      secureLog('biometric.uaepass_identifiers_missing');
      return null;
    }

    // Customer / company biometric login.
    final username = await getUsername();
    final bioAccess = await getBioAccess();

    if (username != null &&
        username.isNotEmpty &&
        bioAccess != null &&
        bioAccess.isNotEmpty) {
      return User(
        id: '',
        username: username,
        password: '',
        fullNameEn: '',
        fullNameAr: '',
        mobile: '',
        picture: '',
        isCustomer: true,
        customerType: 'Customer',
        loginType: loginType,
        nationalityId: '',
        familyBookNo: '',
        cityNo: '',
        familyNo: '',
        familyNameEn: '',
        familyNameAr: '',
        idn: idn ?? '0',
        uuid: uuid ?? '0',
        email: '',
        customerTypeInt: '1',
        encryptedUserID: '',
        bioAccess: bioAccess,
        lastPasswordUpdateDate: '',
      );
    }

    secureLog('biometric.saved_credentials_missing');
    return null;
  }

  // ---------------------------------------------------------------------------
  // Logout
  // ---------------------------------------------------------------------------

  /// Log out while retaining the secure values required for supported
  /// biometric login and preserving non-sensitive application preferences.
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    // Preserve existing behavior for the walkthrough and tutorial.
    final savedWalkthroughSeen = prefs.getBool(_walkthroughKey);
    final savedTutorialShown = prefs.getBool('tutorial_shown');

    // Remove the complete cached user record and session tokens.
    await _deleteSecure(_userKey);

    for (final key in _tokenKeys) {
      await _deleteSecure(key);
      await prefs.remove(key);
    }

    // Remove UAE PASS profile fields saved through saveUaePassUser().
    // The UUID and IDN used by the existing biometric flow are stored
    // separately and are intentionally retained.
    final savedUaePassKeysJson = await _readSecure(_uaePassKeysKey);

    if (savedUaePassKeysJson != null) {
      try {
        final decoded = jsonDecode(savedUaePassKeysJson);

        if (decoded is List) {
          for (final item in decoded) {
            if (item is String &&
                item != _uuid &&
                item != _idn &&
                item != _usernameKey &&
                item != _bioAccessKey &&
                item != _userKey &&
                item != _loginTypeKey &&
                item != _uaePassKeysKey) {
              await _deleteSecure(item);
            }
          }
        }
      } catch (error) {
        secureLog(
          'uaepass.secure_cleanup_failed '
          'type=${error.runtimeType}',
        );
      }

      await _deleteSecure(_uaePassKeysKey);
    }

    // Remove legacy sensitive plaintext values.
    await prefs.remove(_userKey);
    await prefs.remove(_usernameKey);
    await prefs.remove(_bioAccessKey);
    await prefs.remove(_uuid);
    await prefs.remove(_idn);

    // Remove any legacy UAE PASS keys from plaintext preferences.
    // The original UAE PASS map keys are tracked by the secure manifest.
    if (savedUaePassKeysJson != null) {
      try {
        final decoded = jsonDecode(savedUaePassKeysJson);

        if (decoded is List) {
          for (final item in decoded) {
            if (item is String) {
              await prefs.remove(item);
            }
          }
        }
      } catch (_) {
        // Do not log the contents of the malformed manifest.
      }
    }

    // Preserve legacy OTP verification keys.
    final otpEntries = <String, String>{};

    for (final key in prefs.getKeys()) {
      if (key.startsWith('otp_verified_')) {
        final value = prefs.getString(key);

        if (value != null) {
          otpEntries[key] = value;
        }
      }
    }

    // Preserve legacy last-login keys.
    final lastLoginEntries = <String, String>{};

    for (final key in prefs.getKeys()) {
      if (key.startsWith('last_login_')) {
        final value = prefs.getString(key);

        if (value != null) {
          lastLoginEntries[key] = value;
        }
      }
    }

    // Mark the session logged out. Do not clear all preferences:
    // unrelated application settings should remain intact.
    await prefs.setBool(_isLoggedInKey, false);

    if (savedWalkthroughSeen != null) {
      await prefs.setBool(_walkthroughKey, savedWalkthroughSeen);
    }

    if (savedTutorialShown != null) {
      await prefs.setBool('tutorial_shown', savedTutorialShown);
    }

    for (final entry in otpEntries.entries) {
      await prefs.setString(entry.key, entry.value);
    }

    for (final entry in lastLoginEntries.entries) {
      await prefs.setString(entry.key, entry.value);
    }
  }

  // ---------------------------------------------------------------------------
  // Authentication state
  // ---------------------------------------------------------------------------

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  static Future<String?> getLoginType() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_loginTypeKey);
  }

  // ---------------------------------------------------------------------------
  // Secure biometric-login getters
  // ---------------------------------------------------------------------------

  static Future<String?> getUsername() => _readAndMigrate(_usernameKey);

  static Future<String?> getBioAccess() => _readAndMigrate(_bioAccessKey);

  static Future<String?> getUuid() => _readAndMigrate(_uuid);

  static Future<String?> getIdn() => _readAndMigrate(_idn);

  // ---------------------------------------------------------------------------
  // UAE PASS user data
  // ---------------------------------------------------------------------------

  /// Store UAE PASS response fields in secure storage instead of plaintext
  /// SharedPreferences. Only persist fields actually required by the app.
  static Future<void> saveUaePassUser(UAEPassUser user) async {
    final data = user.toMap();
    final keys = <String>{};

    for (final entry in data.entries) {
      final key = entry.key;
      final rawValue = entry.value;

      final value = rawValue.toString();

      if (value.isEmpty) {
        continue;
      }

      await _writeSecure(key, value);
      keys.add(key);
    }

    // Preserve existing manifest entries in case the map changes over time.
    final existingManifest = await _readSecure(_uaePassKeysKey);

    if (existingManifest != null) {
      try {
        final decoded = jsonDecode(existingManifest);

        if (decoded is List) {
          for (final item in decoded) {
            if (item is String) {
              keys.add(item);
            }
          }
        }
      } catch (_) {
        // Replace a malformed manifest with the keys written here.
      }
    }

    await _writeSecure(_uaePassKeysKey, jsonEncode(keys.toList()));

    // Remove plaintext copies after all secure writes succeed.
    final prefs = await SharedPreferences.getInstance();

    for (final key in data.keys) {
      await prefs.remove(key);
    }
  }

  // ---------------------------------------------------------------------------
  // Walkthrough preferences
  // ---------------------------------------------------------------------------

  static Future<void> setWalkthroughSeen(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_walkthroughKey, value);
    initialWalkthroughSeen = value;
  }

  static Future<bool> isWalkthroughSeen() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_walkthroughKey) ?? false;
  }
}
