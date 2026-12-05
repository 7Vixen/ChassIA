import 'dart:typed_data';

import 'package:app_flutter_projet/models/app_user.dart';
import 'package:app_flutter_projet/models/daily_score.dart';
import 'package:app_flutter_projet/models/game.dart';
import 'package:app_flutter_projet/models/game_category.dart';
import 'package:app_flutter_projet/models/game_result.dart';
import 'package:app_flutter_projet/models/game_session.dart';
import 'package:app_flutter_projet/models/game_target.dart';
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
import 'package:app_flutter_projet/services/api_service.dart';
import 'package:app_flutter_projet/services/audio_service.dart';
import 'package:app_flutter_projet/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

const Game _game = Game(
  id: 'object_hunt',
  name: 'Chasse aux objets',
  timeLimitSeconds: 90,
);

const GameCategory _category = GameCategory(
  id: 'maison',
  name: 'Maison',
  classCount: 26,
);

GameSession _session({
  String target = 'coffee mug',
  int skipsRemaining = 2,
  int attempts = 0,
}) {
  return GameSession(
    sessionId: 'session-1',
    gameId: _game.id,
    categoryId: _category.id,
    target: GameTarget(label: target, displayName: 'Mug à café'),
    startedAt: DateTime.now().toUtc(),
    expiresAt: DateTime.now().toUtc().add(const Duration(seconds: 90)),
    timeLimitSeconds: 90,
    skipsRemaining: skipsRemaining,
    attempts: attempts,
  );
}

class FakeApiService implements ApiService {
  List<Game> games = const <Game>[_game];
  List<GameCategory> categories = const <GameCategory>[_category];
  List<HistoryEntry> history = const <HistoryEntry>[];
  List<LeaderboardEntry> leaderboard = const <LeaderboardEntry>[];
  List<LeaderboardEntry> friends = const <LeaderboardEntry>[];
  AppUser user = const AppUser(uid: 'u1', firstName: 'Amina');
  GameSession session = _session();
  ValidationResult validation = const ValidationResult(success: true);
  GameResult result = const GameResult(recorded: true, score: 12);

  Object? gamesError;
  Object? categoriesError;
  Object? historyError;
  Object? leaderboardError;
  Object? friendsError;
  Object? startError;
  Object? validateError;
  Object? addFriendError;

  int getGamesCalls = 0;
  int getCategoriesCalls = 0;
  int startCalls = 0;
  int validateCalls = 0;
  int submitResultCalls = 0;
  int getFriendsCalls = 0;
  int addFriendCalls = 0;
  int updateProfileCalls = 0;
  String? lastAddedFriend;
  String? lastUpdateFirstName;
  String? lastUpdateLastName;
  String? lastUpdateUsername;
  String? lastUpdateEmail;

  @override
  Future<List<Game>> getGames() async {
    getGamesCalls++;
    if (gamesError != null) throw gamesError!;
    return games;
  }

  @override
  Future<List<GameCategory>> getCategories() async {
    getCategoriesCalls++;
    if (categoriesError != null) throw categoriesError!;
    return categories;
  }

  @override
  Future<ModelInfo> getModelInfo() async {
    return const ModelInfo(modelId: 'mobilenetv2-7', classCount: 1000);
  }

  @override
  Future<GameSession> startSession(String gameId, String categoryId) async {
    startCalls++;
    if (startError != null) throw startError!;
    return session;
  }

  @override
  Future<GameSession> skipTarget(String gameId, String sessionId) async {
    session = _session(
      target: 'cup',
      skipsRemaining: session.skipsRemaining - 1,
    );
    return session;
  }

  @override
  Future<List<Prediction>> classify(Uint8List imageBytes) async {
    return const <Prediction>[Prediction(label: 'coffee mug')];
  }

  @override
  Future<ValidationResult> validate(
    String sessionId,
    Uint8List imageBytes,
  ) async {
    validateCalls++;
    if (validateError != null) throw validateError!;
    return validation;
  }

  @override
  Future<GameResult> submitResult(String sessionId) async {
    submitResultCalls++;
    return result;
  }

  @override
  Future<AppUser> getMe() async => user;

  @override
  Future<AppUser> updateProfile({
    String? firstName,
    String? lastName,
    String? username,
    String? email,
  }) async {
    updateProfileCalls++;
    lastUpdateFirstName = firstName;
    lastUpdateLastName = lastName;
    lastUpdateUsername = username;
    lastUpdateEmail = email;
    user = user.copyWith(
      firstName: firstName,
      lastName: lastName,
      username: username,
      email: email,
    );
    return user;
  }

  @override
  Future<List<HistoryEntry>> getHistory({int limit = 50}) async {
    if (historyError != null) throw historyError!;
    return history.take(limit).toList(growable: false);
  }

  @override
  Future<List<LeaderboardEntry>> getLeaderboard({
    String scope = 'global',
    int limit = 50,
  }) async {
    if (leaderboardError != null) throw leaderboardError!;
    return leaderboard.take(limit).toList(growable: false);
  }

  @override
  Future<List<LeaderboardEntry>> getFriends() async {
    getFriendsCalls++;
    if (friendsError != null) throw friendsError!;
    return friends;
  }

  @override
  Future<void> addFriend(String code) async {
    addFriendCalls++;
    lastAddedFriend = code;
    if (addFriendError != null) throw addFriendError!;
  }
}

class FakeAudioService extends AudioService {
  int successCount = 0;
  int errorCount = 0;

  @override
  Future<void> init() async {}

  @override
  Future<void> playSuccess() async => successCount++;

  @override
  Future<void> playError() async => errorCount++;

  @override
  Future<void> dispose() async {}
}

class FakeAuthService implements AuthService {
  AuthIdentity? identity = const AuthIdentity(
    uid: 'u1',
    firstName: 'Amina',
    lastName: 'Benali',
    username: 'amina',
    email: 'amina@usthb.dz',
  );
  Object? signInError;

  @override
  String? get currentUid => identity?.uid;

  @override
  Stream<String?> get authStateChanges => const Stream<String?>.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<Map<String, String>> authHeaders() async => <String, String>{
    'X-Dev-User-Id': identity?.uid ?? '',
  };

  @override
  Future<AuthIdentity?> restore() async => identity;

  @override
  Future<AuthIdentity> signIn({
    required String email,
    required String password,
  }) async {
    if (signInError != null) throw signInError!;
    return identity!;
  }

  @override
  Future<AuthIdentity> signUp({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String password,
  }) async {
    identity = AuthIdentity(
      uid: 'u2',
      firstName: firstName,
      lastName: lastName,
      username: username,
      email: email,
    );
    return identity!;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {
    identity = null;
  }
}

void main() {
  group('CatalogProvider', () {
    test('charge les jeux et catégories du backend', () async {
      final FakeApiService api = FakeApiService();
      final CatalogProvider provider = CatalogProvider(apiService: api);

      await provider.load();

      expect(provider.games, hasLength(1));
      expect(provider.categories, hasLength(1));
      expect(provider.gameById('object_hunt')?.name, 'Chasse aux objets');
      expect(provider.categoryById('maison')?.classCount, 26);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
    });

    test('expose une erreur lisible et sort du chargement', () async {
      final FakeApiService api = FakeApiService()
        ..gamesError = const ApiException('Backend indisponible.');
      final CatalogProvider provider = CatalogProvider(apiService: api);

      await provider.load();

      expect(provider.error, 'Backend indisponible.');
      expect(provider.isLoading, isFalse);
      expect(provider.games, isEmpty);
    });

    test('met en cache et respecte force', () async {
      final FakeApiService api = FakeApiService();
      final CatalogProvider provider = CatalogProvider(apiService: api);

      await provider.load();
      await provider.load();
      expect(api.getGamesCalls, 1);

      await provider.load(force: true);
      expect(api.getGamesCalls, 2);
    });
  });

  group('HistoryProvider', () {
    test('calcule les statistiques et les scores hebdomadaires', () async {
      final DateTime now = DateTime.now();
      final FakeApiService api = FakeApiService()
        ..history = <HistoryEntry>[
          HistoryEntry(id: '1', score: 10, success: true, playedAt: now),
          HistoryEntry(
            id: '2',
            score: 5,
            success: false,
            playedAt: now.subtract(const Duration(days: 2)),
          ),
          HistoryEntry(
            id: '3',
            score: 99,
            success: true,
            playedAt: now.subtract(const Duration(days: 20)),
          ),
        ];
      final HistoryProvider provider = HistoryProvider(apiService: api);

      await provider.load();

      expect(provider.gamesPlayed, 3);
      expect(provider.successes, 2);
      expect(provider.successRate, closeTo(2 / 3, 0.0001));

      final List<DailyScore> weekly = provider.weeklyScores();
      expect(weekly, hasLength(7));
      expect(weekly.last.score, 10);
      expect(weekly[4].score, 5);
      expect(
        weekly.fold<int>(0, (int sum, DailyScore day) => sum + day.score),
        15,
      );
    });

    test('expose une erreur si le backend échoue', () async {
      final FakeApiService api = FakeApiService()
        ..historyError = const ApiException('Historique indisponible.');
      final HistoryProvider provider = HistoryProvider(apiService: api);

      await provider.load();

      expect(provider.error, 'Historique indisponible.');
      expect(provider.isEmpty, isTrue);
    });

    test('clear vide les entrées, les statistiques et l’erreur', () async {
      final FakeApiService api = FakeApiService()
        ..history = <HistoryEntry>[
          HistoryEntry(
            id: '1',
            gameName: 'Chasse aux objets',
            score: 10,
            success: true,
            playedAt: DateTime.now(),
          ),
        ];
      final HistoryProvider provider = HistoryProvider(apiService: api);

      await provider.load();
      expect(provider.gamesPlayed, 1);

      provider.clear();

      expect(provider.entries, isEmpty);
      expect(provider.gamesPlayed, 0);
      expect(provider.successes, 0);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
    });
  });

  group('LeaderboardProvider', () {
    test('charge le classement global depuis l’API', () async {
      final FakeApiService api = FakeApiService()
        ..leaderboard = const <LeaderboardEntry>[
          LeaderboardEntry(uid: 'u1', fullName: 'Amina', totalPoints: 142),
        ];
      final LeaderboardProvider provider = LeaderboardProvider(apiService: api);

      await provider.load();

      expect(provider.entries, hasLength(1));
      expect(provider.entries.first.totalPoints, 142);
      expect(provider.error, isNull);
    });

    test('charge les amis et ajoute un code ami', () async {
      final FakeApiService api = FakeApiService()
        ..friends = const <LeaderboardEntry>[
          LeaderboardEntry(uid: 'u2', fullName: 'Yacine', totalPoints: 51),
        ];
      final LeaderboardProvider provider = LeaderboardProvider(apiService: api);

      await provider.loadFriends();
      expect(provider.friends, hasLength(1));
      expect(provider.scope, LeaderboardScope.friends);

      final bool added = await provider.addFriend('K7M2QX');
      expect(added, isTrue);
      expect(api.addFriendCalls, 1);
      expect(api.lastAddedFriend, 'K7M2QX');
      expect(api.getFriendsCalls, 2);
    });

    test('expose l’erreur d’ajout d’ami', () async {
      final FakeApiService api = FakeApiService()
        ..addFriendError = const ApiException('Code ami inconnu.');
      final LeaderboardProvider provider = LeaderboardProvider(apiService: api);

      final bool added = await provider.addFriend('XXXXXX');

      expect(added, isFalse);
      expect(provider.friendError, 'Code ami inconnu.');
    });

    test('clear vide listes, erreurs, amis et scope', () async {
      final FakeApiService api = FakeApiService()
        ..leaderboard = const <LeaderboardEntry>[
          LeaderboardEntry(uid: 'u1', fullName: 'Amina', totalPoints: 142),
        ]
        ..friends = const <LeaderboardEntry>[
          LeaderboardEntry(uid: 'u2', fullName: 'Yacine', totalPoints: 51),
        ];
      final LeaderboardProvider provider = LeaderboardProvider(apiService: api);

      await provider.load();
      await provider.loadFriends();
      expect(provider.entries, isNotEmpty);
      expect(provider.friends, isNotEmpty);

      provider.clear();

      expect(provider.entries, isEmpty);
      expect(provider.friends, isEmpty);
      expect(provider.scope, LeaderboardScope.global);
      expect(provider.isLoading, isFalse);
      expect(provider.error, isNull);
      expect(provider.friendError, isNull);
    });
  });

  group('SessionProvider', () {
    test('démarre une session et expose la cible', () async {
      final FakeApiService api = FakeApiService();
      final FakeAudioService audio = FakeAudioService();
      final SessionProvider provider = SessionProvider(
        apiService: api,
        audioService: audio,
      );
      addTearDown(provider.dispose);

      final bool started = await provider.start(_game, _category);

      expect(started, isTrue);
      expect(provider.session?.sessionId, 'session-1');
      expect(provider.session?.target.label, 'coffee mug');
      expect(provider.skipsRemaining, 2);
      expect(provider.isActive, isTrue);
    });

    test('signale un démarrage impossible', () async {
      final FakeApiService api = FakeApiService()
        ..startError = const ApiException('Serveur injoignable.');
      final SessionProvider provider = SessionProvider(
        apiService: api,
        audioService: FakeAudioService(),
      );
      addTearDown(provider.dispose);

      final bool started = await provider.start(_game, _category);

      expect(started, isFalse);
      expect(provider.error, 'Serveur injoignable.');
      expect(provider.session, isNull);
    });

    test('valide un succès, joue le son et enregistre le résultat', () async {
      final FakeApiService api = FakeApiService()
        ..validation = const ValidationResult(
          success: true,
          target: GameTarget(label: 'coffee mug'),
          attempts: 1,
          pointsAwarded: 12,
          basePoints: 10,
          speedBonus: 2,
          message: 'Bien joué !',
        );
      final FakeAudioService audio = FakeAudioService();
      final SessionProvider provider = SessionProvider(
        apiService: api,
        audioService: audio,
      );
      addTearDown(provider.dispose);

      await provider.start(_game, _category);
      final ValidationResult? validation = await provider.validate(
        Uint8List.fromList(<int>[1, 2, 3]),
      );

      expect(validation?.success, isTrue);
      expect(provider.outcome?.score, 12);
      expect(provider.outcome?.target.label, 'coffee mug');
      expect(api.validateCalls, 1);
      expect(api.submitResultCalls, 1);
      expect(audio.successCount, 1);
      expect(audio.errorCount, 0);
    });

    test('valide un échec sans terminer la manche', () async {
      final FakeApiService api = FakeApiService()
        ..validation = const ValidationResult(
          success: false,
          reason: 'no_match',
          attempts: 1,
          message: 'Raté, réessaie !',
        );
      final FakeAudioService audio = FakeAudioService();
      final SessionProvider provider = SessionProvider(
        apiService: api,
        audioService: audio,
      );
      addTearDown(provider.dispose);

      await provider.start(_game, _category);
      final ValidationResult? validation = await provider.validate(
        Uint8List.fromList(<int>[1, 2, 3]),
      );

      expect(validation?.success, isFalse);
      expect(provider.outcome, isNull);
      expect(provider.lastValidation?.message, 'Raté, réessaie !');
      expect(api.submitResultCalls, 0);
      expect(audio.errorCount, 1);
    });

    test('change d’objet et décrémente les skips', () async {
      final FakeApiService api = FakeApiService();
      final SessionProvider provider = SessionProvider(
        apiService: api,
        audioService: FakeAudioService(),
      );
      addTearDown(provider.dispose);

      await provider.start(_game, _category);
      final bool skipped = await provider.skip();

      expect(skipped, isTrue);
      expect(provider.session?.target.label, 'cup');
      expect(provider.skipsRemaining, 1);
    });

    test('giveUp remet l’état à zéro', () async {
      final SessionProvider provider = SessionProvider(
        apiService: FakeApiService(),
        audioService: FakeAudioService(),
      );
      addTearDown(provider.dispose);

      await provider.start(_game, _category);
      await provider.giveUp();

      expect(provider.session, isNull);
      expect(provider.outcome, isNull);
      expect(provider.remaining, Duration.zero);
    });
  });

  group('AuthProvider', () {
    test('restaure la session et synchronise le profil', () async {
      final FakeApiService api = FakeApiService()
        ..user = const AppUser(uid: 'u1', firstName: 'Amina', totalPoints: 142);
      final AuthProvider provider = AuthProvider(
        authService: FakeAuthService(),
        apiService: api,
      );

      await provider.restoreSession();

      expect(provider.status, AuthStatus.authenticated);
      expect(provider.user?.totalPoints, 142);
      expect(provider.error, isNull);
    });

    test('reste authentifié en local si le backend échoue', () async {
      final FakeApiService api = FakeApiService();
      final AuthProvider provider = AuthProvider(
        authService: FakeAuthService(),
        apiService: _FailingProfileApi(api),
      );

      await provider.restoreSession();

      expect(provider.status, AuthStatus.authenticated);
      expect(provider.user?.firstName, 'Amina');
      expect(provider.error, isNotNull);
    });

    test('expose l’erreur de connexion', () async {
      final FakeAuthService auth = FakeAuthService()
        ..signInError = const AuthException('Email ou mot de passe incorrect.');
      final AuthProvider provider = AuthProvider(
        authService: auth,
        apiService: FakeApiService(),
      );

      final bool signedIn = await provider.signIn(
        email: 'amina@usthb.dz',
        password: 'mauvais',
      );

      expect(signedIn, isFalse);
      expect(provider.status, AuthStatus.unauthenticated);
      expect(provider.error, 'Email ou mot de passe incorrect.');
    });

    test('signOut vide l’état et déclenche le nettoyage', () async {
      final FakeApiService api = FakeApiService();
      int cleanupCalls = 0;
      final AuthProvider provider = AuthProvider(
        authService: FakeAuthService(),
        apiService: api,
        onSignOut: () async => cleanupCalls++,
      );

      await provider.restoreSession();
      expect(provider.isAuthenticated, isTrue);

      await provider.signOut();

      expect(provider.status, AuthStatus.unauthenticated);
      expect(provider.user, isNull);
      expect(provider.error, isNull);
      expect(cleanupCalls, 1);
    });

    test('ne réécrit jamais un pseudo existant avec du vide', () async {
      // Simule une restauration Firebase : aucun pseudo dans l'identité,
      // le profil serveur en contient un.
      final FakeAuthService auth = FakeAuthService()
        ..identity = const AuthIdentity(uid: 'u1', email: 'amina@usthb.dz');
      final FakeApiService api = FakeApiService()
        ..user = const AppUser(
          uid: 'u1',
          firstName: 'Amina',
          lastName: 'Benali',
          username: 'amina',
          email: 'amina@usthb.dz',
        );
      final AuthProvider provider = AuthProvider(
        authService: auth,
        apiService: api,
      );

      await provider.restoreSession();

      expect(provider.user?.username, 'amina');
      expect(api.updateProfileCalls, 0);
      expect(api.lastUpdateUsername, isNull);
    });

    test('après inscription, envoie le profil complet', () async {
      final FakeApiService api = FakeApiService()
        ..user = const AppUser(uid: 'u2', email: 'yacine@usthb.dz');
      final AuthProvider provider = AuthProvider(
        authService: FakeAuthService(),
        apiService: api,
      );

      final bool signedUp = await provider.signUp(
        firstName: 'Yacine',
        lastName: 'Kaci',
        username: 'yacine',
        email: 'yacine@usthb.dz',
        password: 'secret123',
      );

      expect(signedUp, isTrue);
      expect(api.updateProfileCalls, 1);
      expect(api.lastUpdateFirstName, 'Yacine');
      expect(api.lastUpdateLastName, 'Kaci');
      expect(api.lastUpdateUsername, 'yacine');
      expect(api.lastUpdateEmail, 'yacine@usthb.dz');
      expect(provider.user?.username, 'yacine');
      expect(provider.user?.firstName, 'Yacine');
    });
  });
}

/// Ne conserve que [api] en échouant sur les appels de profil.
class _FailingProfileApi implements ApiService {
  _FailingProfileApi(this.api);

  final FakeApiService api;

  @override
  Future<AppUser> updateProfile({
    String? firstName,
    String? lastName,
    String? username,
    String? email,
  }) async {
    throw const ApiException('Backend indisponible.');
  }

  @override
  Future<AppUser> getMe() async =>
      throw const ApiException('Backend indisponible.');

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
