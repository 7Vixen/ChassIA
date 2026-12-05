/// Configuration centralisée de l'application.
///
/// Les valeurs peuvent être surchargées à la compilation :
/// `flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000`.
abstract final class AppConfig {
  /// URL de base du backend FastAPI.
  /// `10.0.2.2` correspond au localhost du PC vu depuis l'émulateur Android.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  /// Active la tentative d'initialisation Firebase. Si Firebase n'est pas
  /// configuré (pas de `google-services.json`), l'app bascule en mode démo.
  static const bool useFirebase = bool.fromEnvironment(
    'USE_FIREBASE',
    defaultValue: true,
  );

  /// Délais réseau.
  static const Duration connectTimeout = Duration(seconds: 8);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);

  /// Limites par défaut des listes paginées.
  static const int defaultPageSize = 50;
}
