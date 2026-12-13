import 'package:flutter_test/flutter_test.dart';
import 'package:live_voice_translator/core/languages.dart';

void main() {
  test('Language detection works', () {
    final deviceLang = AppLanguages.deviceLanguageCode;
    expect(deviceLang, isNotEmpty);
  });

  test('All supported languages are defined', () {
    final languages = AppLanguages.allReal;
    expect(languages.length, 6);
    expect(languages.any((l) => l.code == 'en'), true);
    expect(languages.any((l) => l.code == 'ru'), true);
    expect(languages.any((l) => l.code == 'de'), true);
    expect(languages.any((l) => l.code == 'es'), true);
    expect(languages.any((l) => l.code == 'fr'), true);
    expect(languages.any((l) => l.code == 'zh'), true);
  });

  test('Auto language option exists', () {
    final allWithAuto = AppLanguages.allWithAuto;
    expect(allWithAuto.length, 7);
    expect(allWithAuto.first.isAuto, true);
  });
}
