import 'dart:convert';
import 'dart:typed_data';

import 'package:app_flutter_projet/models/game.dart';
import 'package:app_flutter_projet/services/api_service.dart';
import 'package:app_flutter_projet/services/auth_service.dart';
import 'package:app_flutter_projet/services/demo_auth_service.dart';
import 'package:app_flutter_projet/services/http_api_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Adaptateur Dio sans réseau : chaque test fournit sa réponse.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  Future<ResponseBody> Function(RequestOptions options) handler;
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeAuthService implements AuthService {
  @override
  Future<Map<String, String>> authHeaders() async => <String, String>{
    'X-Dev-User-Id': 'test-user',
  };

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

Future<ResponseBody> _json(
  Map<String, dynamic> body, {
  int statusCode = 200,
}) async {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

HttpApiService _service(_FakeAdapter adapter) {
  final Dio dio = Dio()..httpClientAdapter = adapter;
  return HttpApiService(
    authService: _FakeAuthService(),
    dio: dio,
    baseUrl: 'http://backend.test',
  );
}

void main() {
  group('HttpApiService', () {
    test('désérialise GET /games', () async {
      final _FakeAdapter adapter = _FakeAdapter(
        (RequestOptions options) => _json(<String, dynamic>{
          'games': <dynamic>[
            <String, dynamic>{
              'id': 'object_hunt',
              'name': 'Chasse aux objets',
              'time_limit_seconds': 90,
              'skip_penalty': 5,
            },
          ],
        }),
      );

      final List<Game> games = await _service(adapter).getGames();

      expect(games, hasLength(1));
      expect(games.first.id, 'object_hunt');
      expect(games.first.timeLimitSeconds, 90);
      expect(adapter.lastOptions?.path, '/games');
    });

    test('ajoute le scope et la limite au classement', () async {
      final _FakeAdapter adapter = _FakeAdapter(
        (RequestOptions options) =>
            _json(<String, dynamic>{'entries': <dynamic>[]}),
      );

      await _service(adapter).getLeaderboard(scope: 'friends', limit: 10);

      expect(adapter.lastOptions?.path, '/leaderboard');
      expect(adapter.lastOptions?.queryParameters['scope'], 'friends');
      expect(adapter.lastOptions?.queryParameters['limit'], 10);
    });

    test('traduit le détail d’erreur du backend', () async {
      final _FakeAdapter adapter = _FakeAdapter(
        (RequestOptions options) => _json(<String, dynamic>{
          'detail': 'Code ami introuvable.',
        }, statusCode: 404),
      );

      await expectLater(
        _service(adapter).getFriends(),
        throwsA(
          isA<ApiException>()
              .having(
                (ApiException e) => e.message,
                'message',
                'Code ami introuvable.',
              )
              .having((ApiException e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });

    test(
      'updateProfile ignore les chaînes vides et nettoie les espaces',
      () async {
        final _FakeAdapter adapter = _FakeAdapter(
          (RequestOptions options) => _json(<String, dynamic>{
            'uid': 'u1',
            'first_name': 'Amina',
            'last_name': 'Benali',
          }),
        );

        await _service(adapter).updateProfile(
          firstName: '   ',
          lastName: ' Benali ',
          username: '',
          email: ' amina@usthb.dz ',
        );

        final dynamic data = adapter.lastOptions?.data;
        expect(adapter.lastOptions?.path, '/users/me');
        expect(data, isA<Map<String, dynamic>>());
        expect(
          (data as Map<String, dynamic>).containsKey('first_name'),
          isFalse,
        );
        expect(data.containsKey('username'), isFalse);
        expect(data['last_name'], 'Benali');
        expect(data['email'], 'amina@usthb.dz');
      },
    );

    test('traduit une erreur réseau', () async {
      final _FakeAdapter adapter = _FakeAdapter(
        (RequestOptions options) async => throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
        ),
      );

      await expectLater(
        _service(adapter).getGames(),
        throwsA(
          isA<ApiException>().having(
            (ApiException e) => e.message,
            'message',
            contains('Impossible de joindre le serveur'),
          ),
        ),
      );
    });
  });

  group('DemoAuthService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('inscription, auto-login et déconnexion', () async {
      final DemoAuthService service = DemoAuthService();
      await service.initialize();

      final AuthIdentity identity = await service.signUp(
        firstName: 'Amina',
        lastName: 'Benali',
        username: 'amina',
        email: 'Amina@USTHB.dz',
        password: 'motdepasse',
      );

      expect(identity.email, 'amina@usthb.dz');
      expect(identity.displayName, 'Amina Benali');
      expect(service.currentUid, identity.uid);
      expect((await service.authHeaders())['X-Dev-User-Id'], identity.uid);

      // Nouvelle instance = redémarrage de l'application.
      final DemoAuthService restarted = DemoAuthService();
      await restarted.initialize();
      final AuthIdentity? restored = await restarted.restore();

      expect(restored?.uid, identity.uid);
      expect(restored?.firstName, 'Amina');

      await restarted.signOut();
      expect(restarted.currentUid, isNull);
      expect(await restarted.restore(), isNull);
    });

    test('connexion avec les bons et mauvais identifiants', () async {
      final DemoAuthService service = DemoAuthService();
      await service.initialize();
      await service.signUp(
        firstName: 'Yacine',
        lastName: 'Kaci',
        username: 'yacine',
        email: 'yacine@usthb.dz',
        password: 'secret123',
      );
      await service.signOut();

      await expectLater(
        service.signIn(email: 'yacine@usthb.dz', password: 'mauvais'),
        throwsA(isA<AuthException>()),
      );

      final AuthIdentity identity = await service.signIn(
        email: 'yacine@usthb.dz',
        password: 'secret123',
      );
      expect(identity.username, 'yacine');
    });

    test('refuse un email ou un pseudo déjà pris', () async {
      final DemoAuthService service = DemoAuthService();
      await service.initialize();
      await service.signUp(
        firstName: 'Amina',
        lastName: 'Benali',
        username: 'amina',
        email: 'amina@usthb.dz',
        password: 'motdepasse',
      );

      await expectLater(
        service.signUp(
          firstName: 'Autre',
          lastName: 'Joueur',
          username: 'autre',
          email: 'AMINA@usthb.dz',
          password: 'motdepasse',
        ),
        throwsA(isA<AuthException>()),
      );
      await expectLater(
        service.signUp(
          firstName: 'Autre',
          lastName: 'Joueur',
          username: 'AMINA',
          email: 'autre@usthb.dz',
          password: 'motdepasse',
        ),
        throwsA(isA<AuthException>()),
      );
    });

    test('mot de passe oublié : compte local inconnu', () async {
      final DemoAuthService service = DemoAuthService();
      await service.initialize();

      await expectLater(
        service.sendPasswordReset('inconnu@usthb.dz'),
        throwsA(isA<AuthException>()),
      );
    });
  });
}
