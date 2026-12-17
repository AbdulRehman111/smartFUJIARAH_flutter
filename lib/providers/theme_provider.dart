import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ThemeModeOption { light, dark, system }

extension ThemeModeOptionExt on ThemeModeOption {
  ThemeMode toThemeMode() {
    return switch (this) {
      ThemeModeOption.light => ThemeMode.light,
      ThemeModeOption.dark => ThemeMode.dark,
      ThemeModeOption.system => ThemeMode.system,
    };
  }
}

class ThemeState {
  final ThemeModeOption themeMode;
  final double fontSize;
  final bool highContrast;
  final bool voiceAssistance;
  final bool largeButtons;
  final bool pushNotifications;
  final bool biometricAuth;
  final bool initialized;

  const ThemeState({
    this.themeMode = ThemeModeOption.system,
    this.fontSize = 16,
    this.highContrast = false,
    this.voiceAssistance = false,
    this.largeButtons = false,
    this.pushNotifications = true,
    this.biometricAuth = true,
    this.initialized = false,
  });

  double get textScaleFactor => (fontSize / 16).clamp(0.85, 1.40);

  ThemeState copyWith({
    ThemeModeOption? themeMode,
    double? fontSize,
    bool? highContrast,
    bool? voiceAssistance,
    bool? largeButtons,
    bool? pushNotifications,
    bool? biometricAuth,
    bool? initialized,
  }) {
    return ThemeState(
      themeMode: themeMode ?? this.themeMode,
      fontSize: fontSize ?? this.fontSize,
      highContrast: highContrast ?? this.highContrast,
      voiceAssistance: voiceAssistance ?? this.voiceAssistance,
      largeButtons: largeButtons ?? this.largeButtons,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      biometricAuth: biometricAuth ?? this.biometricAuth,
      initialized: initialized ?? this.initialized,
    );
  }
}

class ThemeNotifier extends StateNotifier<ThemeState> {
  ThemeNotifier() : super(const ThemeState()) {
    _loadPreferences();
  }

  static const _themeModeKey = 'themeMode';

  static const _fontSizeKey = 'fontSize';

  static const _highContrastKey = 'highContrast';

  static const _voiceAssistanceKey = 'voiceAssistance';

  static const _largeButtonsKey = 'largeButtons';

  static const _pushNotificationsKey = 'pushNotificationsEnabled';

  static const _biometricAuthKey = 'biometricAuthEnabled';

  Future<void> _loadPreferences() async {
    try {
      final preferences = await SharedPreferences.getInstance();

      final savedThemeIndex = preferences.getInt(_themeModeKey);

      final themeMode =
          savedThemeIndex != null &&
              savedThemeIndex >= 0 &&
              savedThemeIndex < ThemeModeOption.values.length
          ? ThemeModeOption.values[savedThemeIndex]
          : ThemeModeOption.system;

      final savedFontSize = preferences.getDouble(_fontSizeKey) ?? 16;

      state = ThemeState(
        themeMode: themeMode,
        fontSize: savedFontSize.clamp(14, 22),
        highContrast: preferences.getBool(_highContrastKey) ?? false,
        voiceAssistance: preferences.getBool(_voiceAssistanceKey) ?? false,
        largeButtons: preferences.getBool(_largeButtonsKey) ?? false,
        pushNotifications: preferences.getBool(_pushNotificationsKey) ?? true,
        biometricAuth: preferences.getBool(_biometricAuthKey) ?? true,
        initialized: true,
      );
    } catch (error) {
      state = state.copyWith(initialized: true);

      debugPrint('Unable to load theme preferences: $error');
    }
  }

  Future<void> setThemeMode(ThemeModeOption mode) async {
    if (state.themeMode == mode) return;

    state = state.copyWith(themeMode: mode);

    await _saveInt(_themeModeKey, mode.index);
  }

  Future<void> setFontSize(double size) async {
    final double safeSize = size.clamp(14.0, 22.0).toDouble();

    if (state.fontSize == safeSize) return;

    state = state.copyWith(fontSize: safeSize);
    await _saveDouble(_fontSizeKey, safeSize);
  }

  Future<void> setHighContrast(bool value) async {
    if (state.highContrast == value) return;

    state = state.copyWith(highContrast: value);

    await _saveBool(_highContrastKey, value);
  }

  Future<void> toggleHighContrast() {
    return setHighContrast(!state.highContrast);
  }

  Future<void> setVoiceAssistance(bool value) async {
    if (state.voiceAssistance == value) {
      return;
    }

    state = state.copyWith(voiceAssistance: value);

    await _saveBool(_voiceAssistanceKey, value);
  }

  Future<void> setLargeButtons(bool value) async {
    if (state.largeButtons == value) {
      return;
    }

    state = state.copyWith(largeButtons: value);

    await _saveBool(_largeButtonsKey, value);
  }

  Future<void> setPushNotifications(bool value) async {
    if (state.pushNotifications == value) {
      return;
    }

    state = state.copyWith(pushNotifications: value);

    await _saveBool(_pushNotificationsKey, value);
  }

  Future<void> setBiometricAuth(bool value) async {
    if (state.biometricAuth == value) {
      return;
    }

    state = state.copyWith(biometricAuth: value);

    await _saveBool(_biometricAuthKey, value);
  }

  Future<void> cycleTheme() {
    final nextMode = switch (state.themeMode) {
      ThemeModeOption.light => ThemeModeOption.dark,
      ThemeModeOption.dark => ThemeModeOption.system,
      ThemeModeOption.system => ThemeModeOption.light,
    };

    return setThemeMode(nextMode);
  }

  Future<void> resetAccessibility() async {
    state = state.copyWith(
      fontSize: 16,
      highContrast: false,
      voiceAssistance: false,
      largeButtons: false,
    );

    final preferences = await SharedPreferences.getInstance();

    await Future.wait([
      preferences.setDouble(_fontSizeKey, 16),
      preferences.setBool(_highContrastKey, false),
      preferences.setBool(_voiceAssistanceKey, false),
      preferences.setBool(_largeButtonsKey, false),
    ]);
  }

  Future<void> _saveBool(String key, bool value) async {
    try {
      final preferences = await SharedPreferences.getInstance();

      await preferences.setBool(key, value);
    } catch (error) {
      debugPrint('Unable to save $key: $error');
    }
  }

  Future<void> _saveInt(String key, int value) async {
    try {
      final preferences = await SharedPreferences.getInstance();

      await preferences.setInt(key, value);
    } catch (error) {
      debugPrint('Unable to save $key: $error');
    }
  }

  Future<void> _saveDouble(String key, double value) async {
    try {
      final preferences = await SharedPreferences.getInstance();

      await preferences.setDouble(key, value);
    } catch (error) {
      debugPrint('Unable to save $key: $error');
    }
  }
}

final themeProvider = StateNotifierProvider<ThemeNotifier, ThemeState>((ref) {
  return ThemeNotifier();
});
