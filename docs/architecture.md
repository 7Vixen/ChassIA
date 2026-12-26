# Architecture — ChassIA

> Contrat interne pour l'équipe et pour Claude Code. À lire avec `CLAUDE.md`.
> Nom de l'app : **ChassIA** — « Photographie. Découvre. Gagne. »

## 1. Décisions techniques

| Sujet | Décision | Justification |
|---|---|---|
| State management | **Provider** (`ChangeNotifier`) | Un seul choix pour toute l'app, simple à maîtriser pour 5-6 étudiants. |
| Client HTTP | **Dio** | Intercepteurs pour injecter le token Firebase / l'uid démo, mapping d'erreurs centralisé. |
| Modèle IA | **mobilenetv2-7 (ONNX Model Zoo)**, ImageNet-1k, 1000 classes | Léger (13,6 Mio), CPU, chargé une fois côté FastAPI. Voir `docs/model_classes.md`. |
| Runtime IA | **onnxruntime** (pas de PyTorch) | Image Docker légère (~200 Mio), inférence rapide, reproductible. |
| Auth | Firebase Auth en prod ; **mode démo** local tant que Firebase n'est pas configuré | L'app doit tourner dès maintenant sans `google-services.json`. |
| Données | Backend + Firestore en prod ; **MemoryStore** en dev/démo | Le backend choisit via `STORE_BACKEND`. Les scores restent calculés côté serveur. |
| Notifications | `flutter_local_notifications` (rappel quotidien) | Fonctionne sans Firebase. FCM pourra être ajouté après `flutterfire configure`. |
| Polices | `google_fonts` → **Fraunces** (titres), **Nunito Sans** (texte), **IBM Plex Mono** (labels/chiffres) | Identité « journal botanique vintage » (brief `Design/`), repli système si hors-ligne. |
| Assets | Icône/logo/sons générés et versionnés | Identité visuelle reproductible, pas de téléchargement au runtime. |
| Jeux | `object_hunt` (Chasse aux objets, 90 s) et `speed_hunt` (Défi chrono, 45 s, ×1,5) | Deux jeux jouables avec le même modèle vérifié. Plantes/panneaux = extensions futures avec modèle dédié. |

**Règle absolue** : aucune classe hors `backend/model/labels.txt`. `backend/config/categories.json`
est validé au démarrage du serveur (`backend/scripts/validate_categories.py`).

## 2. Vue d'ensemble

```
Flutter (Android)  --HTTP/JSON + image-->  FastAPI  --ONNX-->  MobileNetV2 (ImageNet)
      |                                      |
      +-------- Firebase Auth (ID token) ----+
      +-------- Firestore (classement temps réel, via backend) --+
```

- L'app ne connaît **aucune** liste de classes ni de catégories : tout vient de `GET /games`,
  `GET /categories`, `POST /games/{id}/start`.
- Les points, le chrono et la validation sont **calculés côté backend**.
- Le backend tourne en local (port 8000) ; émulateur Android → `http://10.0.2.2:8000`,
  téléphone réel → IP LAN du PC.

## 3. Backend FastAPI — contrat d'API

Toutes les réponses sont en JSON (sauf upload multipart). Les erreurs renvoient
`{"detail": "message"}` avec un code HTTP approprié.

### Authentification

- `AUTH_DISABLED=true` (défaut en dev) : l'utilisateur est identifié par l'en-tête
  `X-Dev-User-Id` (défaut : `dev-user`).
- `AUTH_DISABLED=false` : `Authorization: Bearer <ID token Firebase>` vérifié via
  `firebase_admin` ; l'`uid` du token est l'utilisateur.

### Endpoints

| Méthode | Route | Auth | Description |
|---|---|---|---|
| GET | `/health` | non | Statut serveur + modèle chargé + catégories valides |
| GET | `/model/info` | non | Modèle, dataset, nombre de classes, top-k, seuil |
| GET | `/games` | non | Liste des jeux jouables |
| GET | `/categories` | non | Catégories + catégorie spéciale `mix` |
| POST | `/games/{game_id}/start` | oui | `{"category_id":"maison"}` → session + cible |
| POST | `/games/{game_id}/skip` | oui | `{"session_id":"..."}` → nouvelle cible (skip limité) |
| POST | `/classify` | oui | multipart `file` → top-k prédictions |
| POST | `/validate` | oui | multipart `session_id` + `file` → succès + points |
| POST | `/results` | oui | `{"session_id":"..."}` → enregistre la partie (idempotent) |
| GET | `/users/me` | oui | Profil + points + rang |
| PUT | `/users/me` | oui | Crée/met à jour le profil (nom, prénom, username, email) |
| GET | `/users/me/history?limit=50` | oui | Historique du joueur |
| GET | `/leaderboard?scope=global\|friends&limit=50` | oui | Classement |
| GET | `/friends` | oui | Amis + scores |
| POST | `/friends/add` | oui | `{"friend_code":"ABC123"}` |

### Objets JSON

```jsonc
// GET /games
{"games":[{"id":"object_hunt","name":"Chasse aux objets","description":"...",
  "icon":"camera","time_limit_seconds":90,"skips_allowed":2,"skip_penalty":5,
  "speed_bonus_max_ratio":0.5,"score_multiplier":1.0,"available":true}]}

// GET /categories
{"categories":[{"id":"maison","name":"Maison","icon":"home","points_base":10,
  "class_count":26}], "total_classes":164}
// Les six catégories réelles totalisent 164 classes (maison 26, nourriture 36,
// animaux 19, véhicules 20, vêtements 36, dehors 27).
// La catégorie virtuelle {id:"mix", name:"Mix / Aléatoire", icon:"shuffle",
// class_count:149} est incluse en dernier : elle exclut les 15 classes hard
// (anti-blocage) et ne garde que les classes easy/medium.

// POST /games/{id}/start
{"session_id":"uuid","game_id":"object_hunt","category_id":"maison",
 "target":{"label":"coffee mug","display_name":"Mug à café","difficulty":"easy",
           "base_points":10,"potential_points":15},
 "started_at":"2026-12-05T13:00:00Z","expires_at":"2026-12-05T13:01:30Z",
 "time_limit_seconds":90,"skips_remaining":2,"attempts":0}

// POST /classify
{"predictions":[{"label":"coffee mug","confidence":0.87,
                 "display_name":"Mug à café"}],
 "model_id":"mobilenetv2-7","top_k":5}

// POST /validate
{"success":true,"reason":"match","target":{...},"predictions":[...],
 "attempts":2,"time_taken_seconds":12.4,"points_awarded":17,
 "base_points":10,"speed_bonus":7,"skip_penalty":0,
 "session_finished":true,"expires_at":"...","message":"Bien joué !"}

// POST /results
{"recorded":true,"score":17,"total_points":142,"rank":4,"success":true}

// GET/PUT /users/me
{"uid":"...","first_name":"Amina","last_name":"B.","username":"amina",
 "email":"a@b.c","friend_code":"K7M2QX","total_points":142,"rank":4,
 "created_at":"..."}

// GET /users/me/history
{"entries":[{"id":"session-id","game_id":"object_hunt","game_name":"Chasse aux objets",
  "category_id":"maison","target_label":"coffee mug","target_display_name":"Mug à café",
  "attempts":2,"time_taken_seconds":12.4,"score":17,"success":true,"played_at":"..."}]}

// GET /leaderboard
{"scope":"global","entries":[{"uid":"...","username":"amina","full_name":"Amina B.",
  "total_points":142,"rank":1,"is_me":false}]}
```

### Règles de scoring (backend uniquement)

```
base_points    = round(points_base_catégorie × multiplicateur_difficulté × game.score_multiplier)
                 difficulté : easy 1.0, medium 1.5, hard 2.0
speed_bonus    = round(base_points × speed_bonus_max_ratio × temps_restant / temps_limite)
skip_penalty   = game.skip_penalty × nombre_de_skips
points_gagnés  = max(0, base_points + speed_bonus − skip_penalty)
```

Succès si la cible exacte est dans le **top 3 strict** des prédictions **et** sa
confiance ≥ `CONFIDENCE_THRESHOLD` (défaut `0.15`, configurable). Le top 3 est
une constante de validation (`VALIDATION_TOP_K = 3` dans
`routers/games.py`) appliquée à la fois à l'inférence et à `record_attempt` :
`settings.top_k` ne modifie **plus** la validation, et une cible en 4ᵉ position
échoue. `/classify` reste une route d'exploration à **5** prédictions.
L'inférence ONNX est exécutée via `run_in_threadpool` pour ne pas bloquer
l'event loop FastAPI. Un `session_id` ne peut produire qu'**un seul** succès
(anti-rejeu) ; les tentatives ratées restent possibles jusqu'à l'expiration.

### Sécurité Firestore

Le classement temps réel ne doit pas exposer les données privées. Le modèle
Firestore est donc séparé en deux documents :

```
users/{uid}                    # PRIVÉ, propriétaire uniquement
  firstName, lastName, username, email, friendCode,
  totalPoints, createdAt       # totalPoints/createdAt : backend seulement

public_profiles/{uid}          # MIROIR PUBLIC, lecture authentifiée
  username, firstName, lastName, fullName, totalPoints, updatedAt
```

`firestore.rules` (racine du dépôt) applique :

- `users/{uid}` : lecture **uniquement par le propriétaire** ; `create` et
  `delete` refusés au client ; `update` autorisé au propriétaire **seulement**
  pour `firstName`, `lastName`, `username`, `email`, `friendCode`. Toute
  tentative de modifier `totalPoints` ou `createdAt` est refusée (les points
  sont calculés côté backend).
- `public_profiles/{uid}` : lecture si `request.auth != null`, `write: false`.
  Seul le backend (Firebase Admin SDK, qui contourne les règles) alimente ce
  miroir, dans `ensure_user`, `update_user` et `add_points`.
- `users/{uid}/games_history`, `users/{uid}/history` et `users/{uid}/friends` :
  propriétaire uniquement.
- Refus explicite par défaut pour toute autre collection.

> Conséquence côté Flutter : le classement Firestore doit lire
> `public_profiles` (et non plus `users`), car `users` n'est plus lisible par
> les autres joueurs. `GET /leaderboard` du backend reste inchangé.

### Structure backend

```
backend/
  app/
    main.py              # app FastAPI, lifespan (validation + modèle + store), CORS
    config.py            # Settings (env), chemins
    schemas.py           # modèles Pydantic
    security.py          # dépendance get_current_user (Firebase / démo)
    model/classifier.py  # OnnxClassifier (chargé une fois) + FakeClassifier pour tests
    routers/             # health, model_info, games, categories, classify, results, users, leaderboard, friends
    services/
      catalog.py         # games.json/categories.json + mix (easy/medium uniquement)
      sessions.py        # sessions en mémoire, TTL, skip/validate/résultat
      scoring.py         # calcul des points (fonctions pures testables)
      store.py           # Store protocol + MemoryStore + FirestoreStore
                         # (+ miroir public_profiles côté Firestore)
  config/games.json
  config/categories.json     # NE PAS MODIFIER les classes
  model/labels.txt           # source de vérité (1000 libellés)
  model/model_meta.json
  model/model.onnx           # gitignoré, `scripts/download_model.py`
  scripts/validate_categories.py
  scripts/download_model.py
  scripts/generate_model_docs.py
  tests/
  requirements.txt / requirements-dev.txt
  Dockerfile
```

## 4. Flutter — structure et contrats

```
lib/
  main.dart                 # init Firebase (guardée), services, MultiProvider, runApp
  app.dart                  # MaterialApp (thèmes, routes), RootGate
  firebase_bootstrap.dart   # tente Firebase.initializeApp(), sinon mode démo
  core/
    config/app_config.dart  # API_BASE_URL, USE_FIREBASE, timeouts
    router/app_router.dart  # routes nommées (/register, /forgot-password)
    theme/                  # app_colors, app_spacing, app_typography, app_theme
    utils/                  # validators, formatters
    services/onboarding_service.dart
  models/                   # AppUser, Game, GameCategory, GameTarget, GameSession,
                            # Prediction, ValidationResult, GameResult, RoundOutcome,
                            # HistoryEntry, LeaderboardEntry, ModelInfo
  services/                 # auth_service, demo_auth_service, firebase_auth_service,
                            # api_service (abstrait), http_api_service, firestore_service,
                            # audio_service, notification_service
  providers/                # auth, theme, catalog, session, history, leaderboard
  screens/
    root_gate.dart, splash/, onboarding/, auth/, shell/, home/, games/,
    history/, leaderboard/, profile/
  widgets/                  # composants réutilisables (voir plus bas)
```

### Contrats des providers (stables)

```dart
enum AuthStatus { initializing, unauthenticated, authenticating, authenticated }

class AuthProvider extends ChangeNotifier {
  AuthStatus status; AppUser? user; String? error;
  Future<void> restoreSession();
  Future<bool> signIn({required String email, required String password});
  Future<bool> signUp({required String firstName, required String lastName,
      required String username, required String email, required String password});
  Future<bool> sendPasswordReset(String email);
  Future<void> signOut();
  Future<void> refreshProfile();
}

class CatalogProvider: List<Game> games; List<GameCategory> categories;
  bool isLoading; String? error; Future<void> load({bool force = false});
  Game? gameById(String id);

class SessionProvider: GameSession? session; bool isStarting; bool isValidating;
  String? error; int attempts; int skipsRemaining; Duration remaining;
  ValidationResult? lastValidation; RoundOutcome? outcome;
  Future<bool> start(Game game, GameCategory category);
  Future<bool> skip();
  Future<ValidationResult?> validate(Uint8List jpegBytes);
  Future<GameResult?> submitResult();
  void clear();

class HistoryProvider: List<HistoryEntry> entries; bool isLoading; String? error;
  Future<void> load({bool force = false});
  int gamesPlayed; int successes; double successRate;
  List<DailyScore> weeklyScores(); // 7 derniers jours pour fl_chart

class LeaderboardProvider: LeaderboardScope scope; List<LeaderboardEntry> entries;
  List<LeaderboardEntry> friends; bool isLoading; String? error; String? friendError;
  Future<void> load({LeaderboardScope? scope, bool force = false});
  Future<void> loadFriends(); Future<bool> addFriend(String code);
  void setScope(LeaderboardScope scope);

class ThemeProvider: ThemeMode themeMode; Future<void> load();
  Future<void> setMode(ThemeMode mode);
```

### Services

- `AuthService` (abstrait) : `initialize`, `currentUid`, `authStateChanges`,
  `Future<Map<String,String>> authHeaders()`, `signIn`, `signUp`, `sendPasswordReset`,
  `signOut`, `restore`.
- `DemoAuthService` : comptes locaux (`shared_preferences`), mot de passe haché SHA-256
  (démo uniquement), en-tête `X-Dev-User-Id`. **Ne remplace pas Firebase en prod.**
- `FirebaseAuthService` : utilisé si Firebase est disponible ; token ID dans les en-têtes.
- `ApiService` (abstrait) + `HttpApiService` (Dio) : les écrans ne parlent jamais à Dio.
- `FirestoreService` : flux temps réel du classement si Firebase disponible, sinon `null`.
- `AudioService` : `assets/sounds/success.wav` / `error.wav`.
- `NotificationService` : rappel quotidien local, demande de permission Android 13.

### Écrans et widgets (propriété des fichiers)

Socle (fondation) : `root_gate`, `splash`, `onboarding`, `auth/*`, `shell/main_shell`,
`home`, `games/*`, `history`, `leaderboard`, `profile/*` sont créés en **stubs compilables**
puis implémentés par les agents écrans.

Widgets génériques du socle (à réutiliser) :
`AppButton`, `AppTextField`, `AppCard`, `SectionHeader`, `EmptyState`, `ErrorState`,
`LoadingSkeleton`, `PointsBadge`, `AvatarInitials`, `AppLogo`, `StatTile`, `GameCard`,
`CategoryCard`, `FolderTabBar`, `BotanicalArt`, `StampBadge`, `PaperBackdrop`, `PaperGrain`.

Chaque écran doit gérer : chargement, vide, erreur, et être utilisable sur petits écrans.

## 5. Design system (Material 3 — journal botanique vintage)

- Direction : **Vintage Paper UI / scrapbook / journal botanique** (brief `Design/designIdeasta3na.md`).
- Palette : papier `#F5F0E6` / `#EDE5D7` / cartes `#FAF7F0` ; rose poudré `#E99AB5`
  (accent, boutons, onglets actifs), rose profond `#C96F91`, blush `#F4D5DE` ; vert
  sauge `#A8B99D`, forêt `#526B50` ; neutres chauds encre `#302C2A`, brun `#765C49`,
  discret `#8C8175`, bordures `#D8CCBA` ; succès `#78966B`, erreur `#C66B70`,
  alerte `#D5A45F`.
- Thème sombre « journal du soir » : fonds `#211A16` / `#2C2420`, encre crème `#F2E8D8`,
  mêmes accents rose/sauge.
- Polices : **Fraunces** (titres, noms de jeux, grands chiffres), **Nunito Sans**
  (texte, boutons), **IBM Plex Mono** (labels, catégories, scores, dates).
- Espacements : grille **8 px** (`AppSpacing.xs=4, sm=8, md=16, lg=24, xl=32`).
- Rayons : 8-24 px (cartes 20) ; ombres douces chaudes (`AppShadows`) ; aucune
  couleur/taille en dur dans les écrans.
- Fond papier grainé global via `PaperBackdrop` (builder de `MaterialApp`), les
  `Scaffold` sont transparents ; textures dans `assets/textures/`.
- Composants signature : `AppCard` (feuille papier), `FolderTabBar` (onglets de
  dossier fonctionnels), `BotanicalArt` (illustrations crayon `CustomPainter`),
  `StampBadge` / `InkLabel` (tampons encreurs), `PaperGrain`.
- Icône et splash natifs : sceau « loupe & feuille » sur papier
  (`flutter_launcher_icons`, `flutter_native_splash`).
- Micro-interactions : `flutter_animate` (fade/slide/shimmer/shake), `confetti` au succès,
  `HapticFeedback`, compteur de points animé, Hero sur les cartes de jeu, surbrillance
  légère des boutons au toucher.
- Squelettes shimmer au chargement (pas de spinner brut plein écran).

## 6. Environnement & vérifications

```bash
# Flutter (local)
flutter pub get
flutter analyze
dart format .
flutter test
flutter build apk --debug

# Backend (venv Python 3.11/3.12)
python -m pytest backend/tests -q
python backend/scripts/validate_categories.py
uvicorn app.main:app --reload --port 8000   # depuis backend/

# Docker
docker compose run --rm flutter flutter analyze
docker compose up --build backend
```

- Versions figées : Flutter **3.47.7** / Dart 3.13.5 (`.fvmrc`), dépendances Python
  pinnées dans `backend/requirements.txt`.
- Ne jamais committer : `backend/model/model.onnx`, `.env`, `google-services.json`,
  `firebase-adminsdk*.json`, `.venv/`, `.dart_tool/`, `build/`.
