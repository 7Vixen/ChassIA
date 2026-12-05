import '../firebase_bootstrap.dart';
import 'auth_service.dart';
import 'demo_auth_service.dart';
import 'firebase_auth_service.dart';

/// Choisit Firebase si disponible, sinon le mode démo local.
abstract final class AuthServiceFactory {
  static AuthService create() {
    if (FirebaseBootstrap.available) {
      return FirebaseAuthService();
    }
    return DemoAuthService();
  }
}
