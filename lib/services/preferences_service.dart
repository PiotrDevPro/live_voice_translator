import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../core/languages.dart';

/// Service for managing app preferences via SharedPreferences
class PreferencesService {
  static PreferencesService? _instance;
  late SharedPreferencesAsync _prefs;

  PreferencesService._();

  static Future<PreferencesService> getInstance() async {
    if (_instance == null) {
      _instance = PreferencesService._();
      _instance!._prefs = SharedPreferencesAsync();
    }
    return _instance!;
  }

  // ── First Launch ──

  Future<bool> get isFirstLaunch async {
    final val = await _prefs.getBool(AppConstants.prefKeyFirstLaunch);
    return val ?? true;
  }

  Future<void> setFirstLaunch(bool value) async {
    await _prefs.setBool(AppConstants.prefKeyFirstLaunch, value);
  }

  // ── Target Language ──

  /// Returns the saved target language code.
  /// If none saved, determines from device locale.
  Future<String> getTargetLanguage() async {
    final saved = await _prefs.getString(AppConstants.prefKeyTargetLanguage);
    if (saved != null && saved.isNotEmpty) return saved;
    // First launch – use device language
    return AppLanguages.deviceLanguageCode;
  }

  /// Saves target language code (e.g. 'en', 'ru', 'auto')
  Future<void> setTargetLanguage(String code) async {
    await _prefs.setString(AppConstants.prefKeyTargetLanguage, code);
  }

  // ── Source Language ──

  Future<String> getSourceLanguage() async {
    final saved = await _prefs.getString(AppConstants.prefKeySourceLanguage);
    return saved ?? '';
  }

  Future<void> setSourceLanguage(String code) async {
    await _prefs.setString(AppConstants.prefKeySourceLanguage, code);
  }

  // ── Subscription / Free Tier ──

  Future<bool> get isPro async {
    return await _prefs.getBool(AppConstants.prefKeyIsPro) ?? false;
  }

  Future<void> setPro(bool value) async {
    await _prefs.setBool(AppConstants.prefKeyIsPro, value);
  }

  /// Returns how many seconds of recognition have been used today.
  Future<int> getRecognizedSecondsToday() async {
    await _maybeResetDay();
    return await _prefs.getInt(AppConstants.prefKeyRecognizedSeconds) ?? 0;
  }

  /// Adds recognized seconds to today's counter.
  Future<void> addRecognizedSeconds(int seconds) async {
    await _maybeResetDay();
    final current = await _prefs.getInt(AppConstants.prefKeyRecognizedSeconds) ?? 0;
    await _prefs.setInt(AppConstants.prefKeyRecognizedSeconds, current + seconds);
  }

  /// Resets counter if the date has changed.
  Future<void> _maybeResetDay() async {
    final lastReset = await _prefs.getString(AppConstants.prefKeyLastResetDate);
    final today = _todayDate();
    if (lastReset != today) {
      await _prefs.setString(AppConstants.prefKeyLastResetDate, today);
      await _prefs.setInt(AppConstants.prefKeyRecognizedSeconds, 0);
    }
  }

  String _todayDate() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}