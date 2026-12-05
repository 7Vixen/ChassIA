import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'core/config/app_config.dart';

/// Initialisation Firebase tolérante : l'application doit pouvoir tourner en
/// mode démo quand `google-services.json` n'est pas encore configuré.
abstract final class FirebaseBootstrap {
  static bool _available = false;

  /// `true` si `Firebase.initializeApp()` a réussi.
  static bool get available => _available;

  static Future<void> initialize() async {
    if (_available || !AppConfig.useFirebase) {
      return;
    }
    try {
      await Firebase.initializeApp();
      _available = Firebase.apps.isNotEmpty;
    } catch (error) {
      _available = false;
      // Silencieux volontairement : le mode démo prend le relais.
      if (kDebugMode) {
        debugPrint('Firebase indisponible, mode démo activé : $error');
      }
    }
  }
}
