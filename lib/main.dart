import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/navigation/shell_tabs.dart';
import 'core/services/onboarding_service.dart';
import 'firebase_bootstrap.dart';
import 'providers/auth_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/history_provider.dart';
import 'providers/leaderboard_provider.dart';
import 'providers/session_provider.dart';
import 'providers/theme_provider.dart';
import 'services/api_service.dart';
import 'services/audio_service.dart';
import 'services/auth_service.dart';
import 'services/auth_service_factory.dart';
import 'services/firestore_service.dart';
import 'services/http_api_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase est tenté uniquement s'il est configuré ; sinon mode démo.
  await FirebaseBootstrap.initialize();

  final AuthService authService = AuthServiceFactory.create();
  final ApiService apiService = HttpApiService(authService: authService);
  final FirestoreService firestoreService = FirestoreService();
  final AudioService audioService = AudioService();
  final NotificationService notificationService = NotificationService();

  await authService.initialize();
  await audioService.init();
  await notificationService.init();

  // Providers créés explicitement : le nettoyage à la déconnexion doit
  // pouvoir vider les états dépendants du compte précédent.
  final ShellTabs shellTabs = ShellTabs();
  final ThemeProvider themeProvider = ThemeProvider();
  final CatalogProvider catalogProvider = CatalogProvider(
    apiService: apiService,
  );
  final SessionProvider sessionProvider = SessionProvider(
    apiService: apiService,
    audioService: audioService,
  );
  final HistoryProvider historyProvider = HistoryProvider(
    apiService: apiService,
  );
  final LeaderboardProvider leaderboardProvider = LeaderboardProvider(
    apiService: apiService,
    firestoreService: firestoreService,
  );
  final AuthProvider authProvider = AuthProvider(
    authService: authService,
    apiService: apiService,
    onSignOut: () async {
      historyProvider.clear();
      leaderboardProvider.clear();
      sessionProvider.clear();
      shellTabs.showHome();
    },
  );

  unawaited(themeProvider.load());
  unawaited(authProvider.restoreSession());

  runApp(
    MultiProvider(
      providers: [
        Provider<AuthService>.value(value: authService),
        Provider<ApiService>.value(value: apiService),
        Provider<FirestoreService>.value(value: firestoreService),
        Provider<AudioService>.value(value: audioService),
        ChangeNotifierProvider<NotificationService>.value(
          value: notificationService,
        ),
        Provider<OnboardingService>(create: (_) => OnboardingService()),
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<CatalogProvider>.value(value: catalogProvider),
        ChangeNotifierProvider<SessionProvider>.value(value: sessionProvider),
        ChangeNotifierProvider<HistoryProvider>.value(value: historyProvider),
        ChangeNotifierProvider<LeaderboardProvider>.value(
          value: leaderboardProvider,
        ),
        ChangeNotifierProvider<ShellTabs>.value(value: shellTabs),
      ],
      child: const ChassIAApp(),
    ),
  );
}
