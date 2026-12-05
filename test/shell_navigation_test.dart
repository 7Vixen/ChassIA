import 'dart:async';
import 'dart:typed_data';

import 'package:app_flutter_projet/core/navigation/shell_tabs.dart';
import 'package:app_flutter_projet/core/theme/app_theme.dart';
import 'package:app_flutter_projet/models/app_user.dart';
import 'package:app_flutter_projet/models/game.dart';
import 'package:app_flutter_projet/models/game_category.dart';
import 'package:app_flutter_projet/models/game_result.dart';
import 'package:app_flutter_projet/models/game_session.dart';
import 'package:app_flutter_projet/models/history_entry.dart';
import 'package:app_flutter_projet/models/leaderboard_entry.dart';
import 'package:app_flutter_projet/models/model_info.dart';
import 'package:app_flutter_projet/models/prediction.dart';
import 'package:app_flutter_projet/models/validation_result.dart';
import 'package:app_flutter_projet/providers/auth_provider.dart';
import 'package:app_flutter_projet/providers/catalog_provider.dart';
import 'package:app_flutter_projet/providers/history_provider.dart';
import 'package:app_flutter_projet/providers/leaderboard_provider.dart';
import 'package:app_flutter_projet/providers/session_provider.dart';
import 'package:app_flutter_projet/providers/theme_provider.dart';
import 'package:app_flutter_projet/screens/shell/main_shell.dart';
import 'package:app_flutter_projet/services/api_service.dart';
import 'package:app_flutter_projet/services/audio_service.dart';
import 'package:app_flutter_projet/services/auth_service.dart';
import 'package:app_flutter_projet/services/notification_service.dart';
import 'package:app_flutter_projet/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

const Game _availableGame = Game(
  id: 'object_hunt',
  name: 'Chasse aux objets',
  description: 'Photographie les objets demandés.',
);

const Game _unavailableGame = Game(
  id: 'speed_hunt',
  name: 'Défi chrono',
  available: false,
);

const GameCategory _category = GameCategory(
  id: 'maison',
  name: 'Maison',
  classCount: 26,
);

const AppUser _user = AppUser(
  uid: 'u1',
  firstName: 'Amina',
  lastName: 'Benali',
  username: 'amina',
  email: 'amina@usthb.dz',
  totalPoints: 142,
  rank: 1,
);

class _FakeApi implements ApiService {
  List<Game> games = const <Game>[_availableGame, _unavailableGame];

  @override
  Future<List<Game>> getGames() async => games;

  @override
  Future<List<GameCategory>> getCategories() async => const <GameCategory>[
    _category,
  ];

  @override
  Future<AppUser> getMe() async => _user;

  @override
  Future<AppUser> updateProfile({
    String? firstName,
    String? lastName,
    String? username,
    String? email,
  }) async => _user;

  @override
  Future<List<HistoryEntry>> getHistory({int limit = 50}) async =>
      const <HistoryEntry>[];

  @override
  Future<List<LeaderboardEntry>> getLeaderboard({
    String scope = 'global',
    int limit = 50,
  }) async => const <LeaderboardEntry>[];

  @override
  Future<List<LeaderboardEntry>> getFriends() async =>
      const <LeaderboardEntry>[];

  @override
  Future<ModelInfo> getModelInfo() async =>
      const ModelInfo(modelId: 'mobilenetv2-7', classCount: 1000);

  @override
  Future<GameSession> startSession(String gameId, String categoryId) =>
      throw UnimplementedError();

  @override
  Future<GameSession> skipTarget(String gameId, String sessionId) =>
      throw UnimplementedError();

  @override
  Future<List<Prediction>> classify(Uint8List imageBytes) =>
      throw UnimplementedError();

  @override
  Future<ValidationResult> validate(String sessionId, Uint8List imageBytes) =>
      throw UnimplementedError();

  @override
  Future<GameResult> submitResult(String sessionId) =>
      throw UnimplementedError();

  @override
  Future<void> addFriend(String code) => throw UnimplementedError();
}

class _FakeAuth implements AuthService {
  @override
  String? get currentUid => 'u1';

  @override
  Stream<String?> get authStateChanges => const Stream<String?>.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<Map<String, String>> authHeaders() async => const <String, String>{};

  @override
  Future<AuthIdentity> signIn({
    required String email,
    required String password,
  }) async => _identity;

  @override
  Future<AuthIdentity> signUp({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String password,
  }) async => _identity;

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<AuthIdentity?> restore() async => _identity;

  static const AuthIdentity _identity = AuthIdentity(
    uid: 'u1',
    firstName: 'Amina',
    lastName: 'Benali',
    username: 'amina',
    email: 'amina@usthb.dz',
  );
}

class _Harness {
  final _FakeApi api = _FakeApi();
  final _FakeAuth auth = _FakeAuth();
  final NotificationService notifications = NotificationService();
  final ShellTabs tabs = ShellTabs();

  late final AuthProvider authProvider = AuthProvider(
    authService: auth,
    apiService: api,
  );
  late final CatalogProvider catalog = CatalogProvider(apiService: api);
  late final HistoryProvider history = HistoryProvider(apiService: api);
  late final LeaderboardProvider leaderboard = LeaderboardProvider(
    apiService: api,
  );
  late final SessionProvider session = SessionProvider(
    apiService: api,
    audioService: _FakeAudio(),
  );
  final ThemeProvider theme = ThemeProvider();

  Future<void> pump(WidgetTester tester) async {
    // Grand écran : toutes les cartes de l'accueil sont visibles sans scroll.
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await authProvider.restoreSession();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<ApiService>.value(value: api),
          ChangeNotifierProvider<NotificationService>.value(
            value: notifications,
          ),
          ChangeNotifierProvider<ThemeProvider>.value(value: theme),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<CatalogProvider>.value(value: catalog),
          ChangeNotifierProvider<HistoryProvider>.value(value: history),
          ChangeNotifierProvider<LeaderboardProvider>.value(value: leaderboard),
          ChangeNotifierProvider<SessionProvider>.value(value: session),
          ChangeNotifierProvider<ShellTabs>.value(value: tabs),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const MainShell()),
      ),
    );
    await tester.pumpAndSettle();
  }
}

class _FakeAudio extends AudioService {
  @override
  Future<void> init() async {}

  @override
  Future<void> playSuccess() async {}

  @override
  Future<void> playError() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  group('MainShell', () {
    testWidgets('affiche le nom complet du joueur', (
      WidgetTester tester,
    ) async {
      final _Harness harness = _Harness();
      await harness.pump(tester);

      expect(find.text('Amina Benali'), findsOneWidget);
      expect(find.text('Bonjour,'), findsOneWidget);
    });

    testWidgets('ne collecte qu’un Hero par tag malgré les onglets montés', (
      WidgetTester tester,
    ) async {
      final _Harness harness = _Harness();
      await harness.pump(tester);

      // Les quatre onglets restent montés, mais un seul doit exposer ses
      // Hero à la route du shell.
      final List<HeroMode> modes = tester
          .widgetList<HeroMode>(find.byType(HeroMode, skipOffstage: false))
          .toList(growable: false);
      expect(modes, hasLength(4));
      expect(modes.where((HeroMode mode) => mode.enabled), hasLength(1));

      // Accueil et Jeux contiennent bien le même tag `game-object_hunt`…
      final List<Hero> allHeroes = tester
          .widgetList<Hero>(find.byType(Hero, skipOffstage: false))
          .toList(growable: false);
      expect(
        allHeroes.where((Hero hero) => hero.tag == 'game-object_hunt'),
        hasLength(2),
      );
      // … mais un seul est visible/collectable.
      expect(
        tester
            .widgetList<Hero>(find.byType(Hero))
            .where((Hero hero) => hero.tag == 'game-object_hunt'),
        hasLength(1),
      );

      // Ouvre une route portant le même tag : le HeroController collecte
      // alors les Hero de la route du shell. Sans HeroMode sur les onglets
      // inactifs, l'assertion « multiple heroes that share the same tag »
      // serait levée ici (c'est le bug d'origine à l'ouverture des
      // catégories).
      final NavigatorState navigator = tester.state<NavigatorState>(
        find.byType(Navigator),
      );
      unawaited(
        navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (BuildContext context) => const Scaffold(
              body: Center(
                child: Hero(
                  tag: 'game-object_hunt',
                  child: SizedBox(width: 200, height: 100),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Hero), findsOneWidget);
    });

    testWidgets('le contrôleur bascule sur l’onglet Jeux', (
      WidgetTester tester,
    ) async {
      final _Harness harness = _Harness();
      await harness.pump(tester);

      harness.tabs.showGames();
      await tester.pumpAndSettle();

      expect(find.text('Choisis ton défi'), findsOneWidget);
      // Les onglets inactifs ne sont plus « onstage » pour les finders.
      expect(find.text('Jouer maintenant'), findsNothing);
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
    });

    testWidgets('refuse un jeu indisponible avec un message', (
      WidgetTester tester,
    ) async {
      final _Harness harness = _Harness();
      await harness.pump(tester);

      await tester.tap(find.widgetWithText(GameCard, 'Défi chrono'));
      await tester.pump();

      expect(find.text('Ce jeu sera disponible très bientôt.'), findsOneWidget);
      expect(find.text('Catégories'), findsNothing);
    });
  });
}
