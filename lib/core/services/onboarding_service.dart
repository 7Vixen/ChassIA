import 'package:shared_preferences/shared_preferences.dart';

/// Mémorise si l'onboarding a déjà été vu.
class OnboardingService {
  static const String _key = 'has_seen_onboarding';

  Future<bool> hasSeenOnboarding() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false;
  }

  Future<void> markSeen() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }
}
