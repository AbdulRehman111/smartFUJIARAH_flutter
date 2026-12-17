import 'package:flutter/material.dart';

class AppLanguage {
  final String code;
  final String nativeName;
  final String englishName;
  final bool isRtl;
  final Locale locale;

  const AppLanguage({
    required this.code,
    required this.nativeName,
    required this.englishName,
    required this.isRtl,
    required this.locale,
  });
}

class AppLanguages {
  AppLanguages._();

  static const AppLanguage english = AppLanguage(
    code: 'en',
    nativeName: 'English',
    englishName: 'English',
    isRtl: false,
    locale: Locale('en'),
  );

  static const AppLanguage arabic = AppLanguage(
    code: 'ar',
    nativeName: 'العربية',
    englishName: 'Arabic',
    isRtl: true,
    locale: Locale('ar'),
  );

  static const AppLanguage urdu = AppLanguage(
    code: 'ur',
    nativeName: 'اردو',
    englishName: 'Urdu',
    isRtl: true,
    locale: Locale('ur'),
  );

  static const AppLanguage hindi = AppLanguage(
    code: 'hi',
    nativeName: 'हिन्दी',
    englishName: 'Hindi',
    isRtl: false,
    locale: Locale('hi'),
  );

  static const AppLanguage malayalam = AppLanguage(
    code: 'ml',
    nativeName: 'മലയാളം',
    englishName: 'Malayalam',
    isRtl: false,
    locale: Locale('ml'),
  );

  static const AppLanguage bengali = AppLanguage(
    code: 'bn',
    nativeName: 'বাংলা',
    englishName: 'Bengali',
    isRtl: false,
    locale: Locale('bn'),
  );

  static const AppLanguage tagalog = AppLanguage(
    code: 'tl',
    nativeName: 'Tagalog',
    englishName: 'Tagalog',
    isRtl: false,
    locale: Locale('tl'),
  );

  static const AppLanguage chinese = AppLanguage(
    code: 'zh',
    nativeName: '中文',
    englishName: 'Chinese',
    isRtl: false,
    locale: Locale('zh'),
  );

  static const List<AppLanguage> all = [
    english,
    arabic,
    urdu,
    hindi,
    malayalam,
    bengali,
    tagalog,
    chinese,
  ];

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ar'),
    Locale('ur'),
    Locale('hi'),
    Locale('ml'),
    Locale('bn'),
    Locale('tl'),
    Locale('zh'),
  ];

  static AppLanguage byCode(String code) {
    return all.firstWhere(
      (language) => language.code == code,
      orElse: () => english,
    );
  }

  static bool isSupported(String code) {
    return all.any((language) => language.code == code);
  }

  static bool isRtl(String code) {
    return byCode(code).isRtl;
  }
}
