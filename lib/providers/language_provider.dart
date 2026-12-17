import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartfujairah/core/translations/app_languages.dart';
import 'package:smartfujairah/core/translations/translations.dart';

class LanguageState {
  final String languageCode;

  const LanguageState(this.languageCode);

  AppLanguage get language => AppLanguages.byCode(languageCode);

  bool get isRTL => language.isRtl;

  Locale get locale => language.locale;
}

class LanguageNotifier extends StateNotifier<LanguageState> {
  LanguageNotifier() : super(const LanguageState('en')) {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('language') ?? 'en';
    state = LanguageState(AppLanguages.isSupported(code) ? code : 'en');
  }

  Future<void> setLanguage(String code) async {
    final safeCode = AppLanguages.isSupported(code) ? code : 'en';
    if (state.languageCode == safeCode) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', safeCode);
    state = LanguageState(safeCode);
  }

  Future<void> toggleLanguage() async {
    final newCode = state.languageCode == 'en' ? 'ar' : 'en';
    await setLanguage(newCode);
  }

  String get languageCode => state.languageCode;

  String t(String key) {
    return Translations.get(key, state.languageCode);
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, LanguageState>(
  (ref) {
    return LanguageNotifier();
  },
);
