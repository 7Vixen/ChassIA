import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Notifications locales (rappel quotidien).
///
/// Fonctionne sans Firebase et ne plante jamais sur web/test : toutes les
/// opérations sont protégées et limitées à Android.
class NotificationService extends ChangeNotifier {
  static const String _enabledKey = 'daily_reminder_enabled';
  static const int _dailyNotificationId = 1001;
  static const String _channelId = 'chassia_daily';
  static const String _channelName = 'Rappel quotidien';
  static const String _channelDescription =
      'Rappel quotidien des défis ChassIA';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _enabled = false;

  bool get enabled => _enabled;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (!_isAndroid) return;
    try {
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const InitializationSettings settings = InitializationSettings(
        android: androidSettings,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(_enabledKey) ?? false;
      if (_enabled) {
        await _showDaily();
      }
    } catch (error) {
      _initialized = false;
      if (kDebugMode) {
        debugPrint('NotificationService indisponible : $error');
      }
    }
  }

  /// Demande la permission Android 13+ (POST_NOTIFICATIONS).
  Future<bool> requestPermission() async {
    if (!_isAndroid) return false;
    try {
      final AndroidFlutterLocalNotificationsPlugin? android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Active le rappel quotidien et le persiste.
  Future<bool> scheduleDailyReminder() async {
    if (!_isAndroid) return false;
    try {
      if (!_initialized) {
        await init();
      }
      final bool granted = await requestPermission();
      if (!granted) return false;

      await _showDaily();

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, true);
      _enabled = true;
      notifyListeners();
      return true;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Programmation du rappel impossible : $error');
      }
      return false;
    }
  }

  /// Désactive le rappel quotidien.
  ///
  /// [enabled] n'est mis à `false` que si l'annulation a réellement abouti :
  /// en cas d'échec, l'état réel du service reste visible dans l'UI.
  Future<void> cancel() async {
    if (!_isAndroid) return;
    try {
      await _plugin.cancel(id: _dailyNotificationId);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_enabledKey, false);
      _enabled = false;
      notifyListeners();
    } catch (error) {
      // On conserve l'état précédent si l'annulation échoue.
      if (kDebugMode) {
        debugPrint('Annulation du rappel impossible : $error');
      }
    }
  }

  Future<void> _showDaily() async {
    if (!_initialized) return;
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        );
    await _plugin.periodicallyShow(
      id: _dailyNotificationId,
      title: 'ChassIA',
      body: 'Votre chasse quotidienne vous attend. Photographiez et gagnez des points !',
      repeatInterval: RepeatInterval.daily,
      notificationDetails: const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }
}
