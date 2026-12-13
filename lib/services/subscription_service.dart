import '../core/constants.dart';
import 'preferences_service.dart';

/// Service for managing freemium subscription limits
class SubscriptionService {
  static SubscriptionService? _instance;
  late PreferencesService _prefs;

  SubscriptionService._();

  static Future<SubscriptionService> getInstance() async {
    if (_instance == null) {
      _instance = SubscriptionService._();
      _instance!._prefs = await PreferencesService.getInstance();
    }
    return _instance!;
  }

  /// Check if user has Pro access
  Future<bool> get isPro async => await _prefs.isPro;

  /// Activate Pro (demo or purchase)
  Future<void> activatePro() async {
    await _prefs.setPro(true);
  }

  /// Check if user can still use free tier
  Future<bool> get canUseFreeTier async {
    if (await isPro) return true;
    final secondsUsed = await _prefs.getRecognizedSecondsToday();
    return secondsUsed < AppConstants.freeRecognitionSecondsPerDay;
  }

  /// Get remaining free seconds
  Future<int> getRemainingFreeSeconds() async {
    if (await isPro) return -1; // unlimited
    final secondsUsed = await _prefs.getRecognizedSecondsToday();
    final remaining = AppConstants.freeRecognitionSecondsPerDay - secondsUsed;
    return remaining > 0 ? remaining : 0;
  }

  /// Report recognition time (in seconds) to track against limit
  Future<void> reportRecognizedSeconds(int seconds) async {
    if (await isPro) return; // no limit for pro
    await _prefs.addRecognizedSeconds(seconds);
  }

  /// Get used seconds today
  Future<int> getUsedSecondsToday() async {
    return await _prefs.getRecognizedSecondsToday();
  }
}