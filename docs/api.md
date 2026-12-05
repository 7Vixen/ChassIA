# API ChassIA — contrat HTTP

> Backend FastAPI du projet ChassIA (M2 IV USTHB 2026/2027).
> Source de vérité du modèle : `backend/model/labels.txt`. Les catégories sont
> validées au démarrage (`backend/scripts/validate_categories.py`) ; le serveur
> **refuse de démarrer** si une classe est inconnue.

## 1. Lancer le serveur

```bash
cd backend

# Dépendances (venv déjà fourni dans le projet)
../.tmp/venv/Scripts/python.exe -m pip install -r requirements-dev.txt

# Vérification des catégories
../.tmp/venv/Scripts/python.exe scripts/validate_categories.py

# API (modèle ONNX chargé une seule fois au démarrage)
../.tmp/venv/Scripts/python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

- Documentation interactive : <http://127.0.0.1:8000/docs>
- Émulateur Android : `http://10.0.2.2:8000`
- Téléphone réel : `http://<IP_LAN_du_PC>:8000` (même Wi-Fi)
- Tests : `../.tmp/venv/Scripts/python.exe -m pytest -q` (aucun réseau, aucun vrai modèle)

## 2. Authentification

| Mode | Configuration | Identification |
|---|---|---|
| Démo (dev) | `AUTH_DISABLED=true` (défaut) | En-tête `X-Dev-User-Id` (défaut : `dev-user`) |
| Production | `AUTH_DISABLED=false` | `Authorization: Bearer <ID token Firebase>` vérifié par `firebase_admin` |

- Le mode démo assainit l'uid (`[A-Za-z0-9_.@-]`, 128 caractères max).
- En mode Firebase, l'absence de token, un schéma non-Bearer ou un token
  invalide/expiré renvoie **401** avec `{"detail": "..."}`.
- Les routes publiques sont : `/health`, `/model/info`, `/games`,
  `/categories`, `/docs`, `/openapi.json`. Toutes les autres exigent un uid.
- `/users/me` crée automatiquement le profil au premier appel (code ami unique,
  0 point).

## 3. Endpoints

| Méthode | Route | Auth | Description |
|---|---|---|---|
| GET | `/health` | non | Statut, modèle chargé, catégories valides, store |
| GET | `/model/info` | non | Modèle, dataset, nombre de classes, top-k, seuil |
| GET | `/games` | non | Jeux jouables et leurs règles |
| GET | `/categories` | non | Catégories + catégorie virtuelle `mix` |
| POST | `/games/{game_id}/start` | oui | Crée une session et tire une cible (`category_id`) |
| POST | `/games/{game_id}/skip` | oui | Change d'objet (limité, avec pénalité) |
| POST | `/classify` | oui | multipart `file` → top 5 prédictions |
| POST | `/validate` | oui | multipart `session_id` + `file` → succès (**top 3 strict**) + points |
| POST | `/results` | oui | Enregistre la partie (idempotent par `session_id`) |
| GET | `/users/me` | oui | Profil, points, rang |
| PUT | `/users/me` | oui | Met à jour nom, prénom, username, email |
| GET | `/users/me/history?limit=50` | oui | Historique du joueur |
| GET | `/leaderboard?scope=global\|friends&limit=50` | oui | Classement global ou amis |
| GET | `/friends` | oui | Amis + scores |
| POST | `/friends/add` | oui | Ajoute un ami par code (`friend_code`) |

- Toutes les réponses sont en **JSON**, sauf les routes multipart.
- Les erreurs sont de la forme `{"detail": "message en français"}`.
- Uploads : `multipart/form-data`, `file` obligatoire, content-type `image/*`
  (ou contenu reconnu par Pillow), **10 Mo maximum** (`MAX_UPLOAD_MB`).
  Formats acceptés : JPEG, PNG. L'orientation EXIF est appliquée.
- Dates : ISO 8601 UTC suffixé `Z`, par exemple `2026-12-05T12:48:30Z`.

## 4. Exemples réels

Les exemples ci-dessous ont été produits avec le vrai modèle
`mobilenetv2-7` et l'image `bus.jpg` du projet.

### GET /health

```json
{"status":"ok","model_loaded":true,"model_id":"mobilenetv2-7","categories_valid":true,"store_backend":"memory","version":"1.0.0","games_count":2,"categories_count":7}
```

### GET /model/info

```json
{
  "model_id": "mobilenetv2-7",
  "name": "MobileNetV2 (mobilenetv2-7)",
  "dataset": "ImageNet-1k",
  "num_classes": 1000,
  "top_k": 3,
  "confidence_threshold": 0.15,
  "input": {"name":"data","shape":[1,3,224,224],"layout":"NCHW","color_order":"RGB","dtype":"float32"},
  "preprocessing": {"resize":[224,224],"resampling":"bilinear","scale":0.00392156862745098,"mean":[0.485,0.456,0.406],"std":[0.229,0.224,0.225],"normalization":"(pixel / 255 - mean) / std"}
}
```

### GET /games

```json
{"games":[
  {"id":"object_hunt","name":"Chasse aux objets","description":"Trouve et photographie l'objet demandé avant la fin du chrono. Plus tu es rapide, plus tu gagnes de points.","icon":"camera","time_limit_seconds":90,"skips_allowed":2,"skip_penalty":5,"speed_bonus_max_ratio":0.5,"score_multiplier":1.0,"available":true},
  {"id":"speed_hunt","name":"Défi chrono","description":"45 secondes pour reconnaître l'objet visé. Les points sont multipliés et le bonus de rapidité est plus généreux.","icon":"timer","time_limit_seconds":45,"skips_allowed":2,"skip_penalty":5,"speed_bonus_max_ratio":0.8,"score_multiplier":1.5,"available":true}
]}
```

### GET /categories

```json
{"categories":[
  {"id":"maison","name":"Maison","icon":"home","points_base":10,"class_count":26},
  {"id":"nourriture","name":"Cuisine & nourriture","icon":"restaurant","points_base":10,"class_count":36},
  {"id":"animaux","name":"Animaux","icon":"pets","points_base":10,"class_count":19},
  {"id":"vehicules","name":"Véhicules","icon":"car","points_base":12,"class_count":20},
  {"id":"vetements","name":"Vêtements & accessoires","icon":"checkroom","points_base":10,"class_count":36},
  {"id":"dehors","name":"Dehors & nature","icon":"park","points_base":10,"class_count":27},
  {"id":"mix","name":"Mix / Aléatoire","icon":"shuffle","class_count":149}
],"total_classes":164}
```

`total_classes` compte les **164 classes réelles**, toutes catégories
confondues. `mix` est la catégorie
virtuelle **anti-blocage** : elle ne contient que les classes de difficulté
`easy` et `medium`, soit **149 classes**. Les **15 classes `hard`** (objets
rares ou ambigus, difficiles à trouver) sont exclues du tirage aléatoire.
`points_base` vaut `null` pour `mix`, car les points dépendent de la catégorie
d'origine de l'objet tiré (chaque classe conserve son `points_base` réel).

### POST /games/object_hunt/start

Requête :

```bash
curl -X POST http://127.0.0.1:8000/games/object_hunt/start \
  -H 'Content-Type: application/json' \
  -d '{"category_id":"vehicules"}'
```

Réponse :

```json
{
  "session_id": "8ff2f1b2-927c-4294-9a45-e62d614f0914",
  "game_id": "object_hunt",
  "category_id": "vehicules",
  "target": {
    "label": "minibus",
    "display_name": "Minibus",
    "difficulty": "easy",
    "base_points": 12,
    "potential_points": 18
  },
  "started_at": "2026-12-05T12:48:40Z",
  "expires_at": "2026-12-05T12:50:10Z",
  "time_limit_seconds": 90,
  "skips_remaining": 2,
  "attempts": 0
}
```

- `base_points` = points de la catégorie × multiplicateur de difficulté ×
  multiplicateur du jeu.
- `potential_points` = meilleur score possible avec ce jeu
  (`base_points × (1 + bonus de rapidité maximum)`).
- Le tirage est uniforme parmi les classes de la catégorie (`mix` comprise).
- `category_id` inconnu → **404** ; jeu inconnu → **404** ; jeu indisponible → **409**.

### POST /games/object_hunt/skip

Requête : `{"session_id":"..."}`

```json
{
  "session_id": "8aea8336-1957-4b8b-92ce-3157f363d3a8",
  "game_id": "object_hunt",
  "category_id": "maison",
  "target": {"label":"coffee mug","display_name":"Mug à café","difficulty":"easy","base_points":10,"potential_points":15},
  "started_at": "2026-12-05T12:48:56Z",
  "expires_at": "2026-12-05T12:50:26Z",
  "time_limit_seconds": 90,
  "skips_remaining": 0,
  "skips_used": 2,
  "skip_penalty": 10,
  "attempts": 0
}
```

- Limite : `skips_allowed` par partie (2). Au-delà : **409**.
- `skip_penalty` est la pénalité cumulée (`skip_penalty` du jeu × skips utilisés).
- La nouvelle cible est différente de l'ancienne quand la catégorie le permet.
- Session expirée ou déjà terminée : **409**.

### POST /classify

```bash
curl -X POST http://127.0.0.1:8000/classify \
  -F 'file=@.tmp/modelcheck/bus.jpg;type=image/jpeg'
```

```json
{
  "predictions": [
    {"label":"police van, police wagon, paddy wagon, patrol wagon, wagon, black Maria","confidence":0.4809267697936935,"display_name":"Fourgon de police"},
    {"label":"minibus","confidence":0.28418931076154347,"display_name":"Minibus"},
    {"label":"trolleybus, trolley coach, trackless trolley","confidence":0.1147575061315329,"display_name":"Trolleybus"},
    {"label":"amphibian, amphibious vehicle","confidence":0.040581660585098316,"display_name":null},
    {"label":"streetcar, tram, tramcar, trolley, trolley car","confidence":0.0339407313449927,"display_name":"Tramway"}
  ],
  "model_id": "mobilenetv2-7",
  "top_k": 5
}
```

`display_name` vaut `null` si le libellé n'appartient à aucune catégorie du jeu.
Image absente/vide/invalide → **400** ; trop volumineuse → **413**.

### POST /validate

```bash
curl -X POST http://127.0.0.1:8000/validate \
  -F 'session_id=8ff2f1b2-927c-4294-9a45-e62d614f0914' \
  -F 'file=@.tmp/modelcheck/bus.jpg;type=image/jpeg'
```

Succès (la cible `minibus` est 2ᵉ avec 0,284 ≥ 0,15) :

```json
{
  "success": true,
  "reason": "match",
  "target": {"label":"minibus","display_name":"Minibus","difficulty":"easy","base_points":12,"potential_points":18},
  "predictions": [
    {"label":"police van, police wagon, paddy wagon, patrol wagon, wagon, black Maria","confidence":0.4809267697936935,"display_name":"Fourgon de police"},
    {"label":"minibus","confidence":0.28418931076154347,"display_name":"Minibus"},
    {"label":"trolleybus, trolley coach, trackless trolley","confidence":0.1147575061315329,"display_name":"Trolleybus"}
  ],
  "attempts": 1,
  "time_taken_seconds": 7.44,
  "points_awarded": 18,
  "base_points": 12,
  "speed_bonus": 6,
  "skip_penalty": 0,
  "session_finished": true,
  "expires_at": "2026-12-05T12:50:10Z",
  "message": "Bien joué ! La cible est reconnue."
}
```

Règles de validation :

- succès si la cible **exacte** est dans le **top 3 strict**
  (`VALIDATION_TOP_K = 3`) **et** si sa confiance est ≥
  `CONFIDENCE_THRESHOLD` (0,15) ;
- le top 3 est **indépendant de `settings.top_k`** : l'inférence
  (`predict_bytes`) et l'enregistrement de la tentative
  (`record_attempt`) reçoivent tous deux `top_k=3`. Une cible placée en
  4ᵉ position échoue donc même si `TOP_K=5` dans l'environnement ;
- `/classify` reste à **5** prédictions (route d'exploration) ;
- l'inférence ONNX tourne dans un threadpool (`run_in_threadpool`) pour ne pas
  bloquer l'event loop FastAPI ;
- `reason` vaut `match`, `no_match`, `low_confidence`, `time_expired` ou
  `session_used` ;
- un `session_id` ne peut produire **qu'un seul succès** (anti-rejeu) ; les
  tentatives ratées restent autorisées jusqu'à l'expiration ;
- tolérance d'expiration : **2 s** après `expires_at` ;
- `session_finished` est `true` en cas de succès, d'expiration ou de session
  déjà terminée ; `false` après un échec encore rejouable.

### POST /results

Requête : `{"session_id":"8ff2f1b2-927c-4294-9a45-e62d614f0914"}`

```json
{"recorded":true,"score":18,"total_points":18,"rank":7,"success":true}
```

Deuxième appel (idempotent) :

```json
{"recorded":false,"score":18,"total_points":18,"rank":7,"success":true}
```

- Un succès enregistre les points mémorisés par `/validate`.
- Un abandon ou une expiration enregistre `score: 0`, `success: false`.
- Les points ne sont ajoutés qu'une seule fois par `session_id`.
- Session inconnue → **404** ; session d'un autre joueur → **403**.

### GET /users/me

```json
{
  "uid": "dev-user",
  "first_name": "Joueur",
  "last_name": "",
  "username": "dev-user",
  "email": "",
  "friend_code": "5APB4L",
  "total_points": 18,
  "rank": 7,
  "created_at": "2026-12-05T12:48:48Z"
}
```

### PUT /users/me

```json
{"first_name":"Amina","last_name":"Benali","username":"amina","email":"amina@example.com"}
```

Tous les champs sont optionnels. Les chaînes vides ou composées uniquement
d'espaces (après `trim`) sont **ignorées** : elles ne doivent pas effacer un
profil existant (par exemple un `username` déjà défini). Seuls les champs
réellement fournis et non vides sont mis à jour ; si aucun champ exploitable ne
reste, la réponse est **400** (`{"detail": "Aucun champ à mettre à jour."}`).

### GET /users/me/history?limit=50

```json
{"entries":[
  {
    "id":"8ff2f1b2-927c-4294-9a45-e62d614f0914",
    "game_id":"object_hunt",
    "game_name":"Chasse aux objets",
    "category_id":"vehicules",
    "target_label":"minibus",
    "target_display_name":"Minibus",
    "attempts":1,
    "time_taken_seconds":7.44,
    "score":18,
    "success":true,
    "played_at":"2026-12-05T12:48:48Z"
  }
]}
```

### GET /leaderboard?scope=global&limit=50

```json
{"scope":"global","entries":[
  {"uid":"demo-amina","username":"amina","full_name":"Amina Benali","total_points":142,"rank":1,"is_me":false},
  {"uid":"demo-yacine","username":"yacine","full_name":"Yacine Kaci","total_points":120,"rank":2,"is_me":false},
  {"uid":"demo-lina","username":"lina","full_name":"Lina Haddad","total_points":96,"rank":3,"is_me":false}
]}
```

- `scope=friends` classe le joueur **et** ses amis (le rang reste le rang global).
- `limit` : 1 à 100. `scope` invalide → **422**.

### GET /friends

```json
{"friends":[
  {"uid":"demo-amina","username":"amina","full_name":"Amina Benali","friend_code":"K7M2QX","total_points":142,"rank":1}
]}
```

### POST /friends/add

Requête : `{"friend_code":"K7M2QX"}`

```json
{
  "message": "Ami ajouté.",
  "friend": {"uid":"demo-amina","username":"amina","full_name":"Amina Benali","friend_code":"K7M2QX","total_points":142,"rank":1}
}
```

- L'amitié est **bidirectionnelle**.
- Code inconnu → **404** ; déjà ami → **409** ; son propre code → **400**.

## 5. Scoring (calculé côté serveur uniquement)

```text
base_points  = round(points_base_catégorie × multiplicateur_difficulté × score_multiplier_jeu)
speed_bonus  = round(base_points × speed_bonus_max_ratio × temps_restant / temps_limite)
skip_penalty = skip_penalty_jeu × nombre_de_skips
points       = max(0, base_points + speed_bonus − skip_penalty)
```

- Difficulté : `easy` ×1,0, `medium` ×1,5, `hard` ×2,0.
- Arrondi « commercial » (demi vers le haut), identique à Dart `double.round()`.
- `temps_restant = max(0, temps_limite − (maintenant − started_at))`.
- Exemple du run réel : base 12, 7,44 s écoulées sur 90 s →
  bonus `round(12 × 0,5 × 82,56/90) = 6` → 18 points.

## 6. Codes d'erreur

| Code | Cas |
|---|---|
| 400 | Image vide/invalide, content-type non-image, champ de profil vide, ajout de soi-même |
| 401 | Token Firebase manquant, mal formé, invalide ou expiré |
| 403 | Session appartenant à un autre joueur |
| 404 | Jeu, catégorie, session, code ami ou utilisateur introuvable |
| 409 | Limite de skips atteinte, session déjà terminée/expirée, jeu indisponible, ami déjà ajouté |
| 413 | Fichier au-delà de `MAX_UPLOAD_MB` |
| 422 | Corps/paramètre invalide (validation Pydantic) |
| 500 | Incohérence interne (catalogue/session) |
| 503 | Modèle absent au démarrage (le serveur ne démarre pas) |

Au démarrage, une erreur de validation de `categories.json` produit un
`RuntimeError` explicite : le serveur **refuse de démarrer**.

## 7. Configuration (variables d'environnement)

Copier `backend/.env.example` vers `backend/.env`.

| Variable | Défaut | Rôle |
|---|---|---|
| `AUTH_DISABLED` | `true` | Mode démo (`X-Dev-User-Id`) ou Firebase |
| `FIREBASE_CREDENTIALS` | — | Chemin du JSON de compte de service (requis si auth réelle ou Firestore) |
| `STORE_BACKEND` | `memory` | `memory` (dev) ou `firestore` (prod) |
| `CONFIDENCE_THRESHOLD` | `0.15` | Seuil de confiance de la cible |
| `TOP_K` | `3` | Hérité, **sans effet** : `/validate` est toujours un top 3 strict (`VALIDATION_TOP_K`), `/classify` renvoie 5 prédictions |
| `MAX_UPLOAD_MB` | `10` | Taille maximale d'une image |
| `CORS_ORIGINS` | `*` | Origines autorisées, séparées par des virgules |
| `MODEL_DIR` | `model` | Relatif à `backend/` si non absolu |
| `CONFIG_DIR` | `config` | Relatif à `backend/` si non absolu |
| `SESSION_RETENTION_SECONDS` | `3600` | Purge des sessions expirées |
| `EXPIRY_TOLERANCE_SECONDS` | `2` | Grâce après expiration |

## 8. Stockage

- `MemoryStore` (défaut) : utilisateurs démo seedés (`amina`, `yacine`, `lina`,
  `karim`, `sara`, `mehdi`), utilisateurs créés à la volée, codes amis uniques,
  amitiés bidirectionnelles, historique et classement. Les sessions vivent en
  mémoire : un déploiement multi-workers doit utiliser Firestore.
- `FirestoreStore` : schéma camelCase de `CLAUDE.md` §5 —
  `users/{uid}` privé (`firstName`, `lastName`, `email`, `username`,
  `friendCode`, `totalPoints`, `createdAt`), `users/{uid}/games_history`,
  `users/{uid}/friends`. Firebase Admin n'est initialisé que si
  `AUTH_DISABLED=false` ou `STORE_BACKEND=firestore`.
- **Miroir public** : le backend maintient aussi `public_profiles/{uid}`
  (`username`, `firstName`, `lastName`, `fullName`, `totalPoints`,
  `updatedAt`). Il est lu par tout utilisateur authentifié pour le classement
  temps réel, mais **jamais écrit par le client** (`write: false`). Il est
  créé/mis à jour par l'Admin SDK dans `ensure_user`, `update_user` et
  `add_points`. `users/{uid}` n'est lisible que par son propriétaire : les
  règles Firestore limitent en plus l'update client aux champs
  `firstName`, `lastName`, `username`, `email`, `friendCode` (jamais
  `totalPoints` ni `createdAt`). Voir `docs/firebase_setup.md`.

## 9. Docker

```bash
# Contexte de build : ./backend
docker build -t chassia-backend ./backend
docker run --rm -p 8000:8000 chassia-backend
```

L'image `python:3.12-slim` installe `requirements.txt`, copie `app/`,
`config/`, `scripts/`, `model/labels.txt` et `model/model_meta.json`, puis
télécharge et vérifie `model.onnx` (taille + SHA-256) pendant le build.
`model.onnx` n'est pas versionné et est exclu de l'image source.
