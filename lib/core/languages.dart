import 'package:flutter/foundation.dart';

/// Supported language model
class AppLanguage {
  final String code; // BCP-47 code
  final String name; // Display name (localized)
  final String nativeName; // Name in the language itself
  final bool isAuto; // Whether this is the "Auto" option

  const AppLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    this.isAuto = false,
  });

  @override
  bool operator ==(Object other) =>
      other is AppLanguage && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => '$name ($code)';
}

/// Language definitions
class AppLanguages {
  AppLanguages._();

  /// "Auto (Device Language)" – special option
  static const AppLanguage autoDevice = AppLanguage(
    code: 'auto',
    name: 'Device Language',
    nativeName: 'Auto',
    isAuto: true,
  );

  static const AppLanguage english = AppLanguage(
    code: 'en',
    name: 'English',
    nativeName: 'English',
  );

  static const AppLanguage russian = AppLanguage(
    code: 'ru',
    name: 'Russian',
    nativeName: 'Русский',
  );

  static const AppLanguage german = AppLanguage(
    code: 'de',
    name: 'German',
    nativeName: 'Deutsch',
  );

  static const AppLanguage spanish = AppLanguage(
    code: 'es',
    name: 'Spanish',
    nativeName: 'Español',
  );

  static const AppLanguage french = AppLanguage(
    code: 'fr',
    name: 'French',
    nativeName: 'Français',
  );

  static const AppLanguage chinese = AppLanguage(
    code: 'zh',
    name: 'Chinese',
    nativeName: '中文',
  );

  /// All available languages for the picker (Auto + supported)
  static List<AppLanguage> allWithAuto = [
    autoDevice,
    english,
    russian,
    german,
    spanish,
    french,
    chinese,
  ];

  /// Only real languages (no Auto)
  static List<AppLanguage> allReal = [
    english,
    russian,
    german,
    spanish,
    french,
    chinese,
  ];

  /// Find language by BCP-47 code (ignores "auto")
  static AppLanguage? findByCode(String code) {
    try {
      return allReal.firstWhere((l) => l.code == code);
    } catch (_) {
      return null;
    }
  }

  /// Get the device language code, fallback to 'en'
  static String get deviceLanguageCode {
    try {
      final locale = PlatformDispatcher.instance.locale;
      final code = locale.languageCode;
      return allReal.any((l) => l.code == code) ? code : 'en';
    } catch (_) {
      return 'en';
    }
  }

  /// Default target language: English, but if device is English → Russian.
  static String get defaultTargetLanguage {
    final device = deviceLanguageCode;
    return device == 'en' ? 'ru' : 'en';
  }
}