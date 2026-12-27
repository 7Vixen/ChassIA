# ChassIA

> **Photographie. Découvre. Gagne.**

Application **Android** de jeux photo propulsée par l'intelligence artificielle.
Le joueur choisit une catégorie, l'application lui indique un objet à trouver,
il le photographie avec la caméra, et un modèle de vision pré-entraîné exécuté
côté serveur valide la réponse et attribue des points.

Projet **M2 Ingénierie Visuelle — USTHB, 2026/2027**.
Cible unique : **Android** (pas d'iOS, pas de macOS dans l'équipe).

---

## Aperçu de l'application

Captures réelles prises sur un téléphone Android (thème clair, compte de démo).
Les écrans sont détaillés dans les sections suivantes.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/accueil.jpg" width="210" alt="Écran d'accueil"><br><sub><b>Accueil</b> — points, rang, statistiques</sub></td>
    <td align="center"><img src="docs/screenshots/jeux.jpg" width="210" alt="Écran des jeux"><br><sub><b>Jeux</b> — « Choisis ton défi »</sub></td>
    <td align="center"><img src="docs/screenshots/classement.jpg" width="210" alt="Écran de classement"><br><sub><b>Classement</b> — podium et rang général</sub></td>
    <td align="center"><img src="docs/screenshots/profil.jpg" width="210" alt="Écran de profil"><br><sub><b>Profil</b> — identité, code ami, statistiques</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/accueil-parties.jpg" width="210" alt="Accueil, jeux et dernières parties"><br><sub><b>Accueil</b> — jeux et dernières parties</sub></td>
    <td align="center"><img src="docs/screenshots/jeux-cartes.jpg" width="210" alt="Cartes des jeux"><br><sub><b>Jeux</b> — fiches illustrées</sub></td>
    <td align="center"><img src="docs/screenshots/classement-amis.jpg" width="210" alt="Classement, onglet Amis"><br><sub><b>Classement</b> — onglet Amis</sub></td>
    <td align="center"><img src="docs/screenshots/profil-reglages.jpg" width="210" alt="Profil, préférences"><br><sub><b>Profil</b> — préférences et thème</sub></td>
  </tr>
</table>

---

## Sommaire

- [Aperçu de l'application](#aperçu-de-lapplication)
1. [Concept](#1-concept)
2. [Identité visuelle](#2-identité-visuelle)
3. [Architecture](#3-architecture)
4. [Modèle IA](#4-modèle-ia)
5. [Fonctionnalités](#5-fonctionnalités)
6. [Arborescence](#6-arborescence)
7. [Prérequis](#7-prérequis)
8. [Démarrage](#8-démarrage)
9. [Mode démo Firebase](#9-mode-démo-firebase)
10. [Docker](#10-docker)
11. [Tests et vérifications](#11-tests-et-vérifications)
12. [Jeux et scoring](#12-jeux-et-scoring)
13. [API backend](#13-api-backend)
14. [Firebase](#14-firebase)
15. [Packages et justifications](#15-packages-et-justifications)
16. [Sécurité](#16-sécurité)
17. [Dépannage](#17-dépannage)
18. [Équipe et workflow Git](#18-équipe-et-workflow-git)

---

## 1. Concept

ChassIA transforme la reconnaissance d'images en jeu de chasse :

1. le joueur choisit une **catégorie** (Maison, Cuisine, Animaux, Véhicules,
   Vêtements, Dehors) ou **Mix / Aléatoire** ;
2. le backend tire une **cible** parmi les classes réellement reconnues par le
   modèle (ex. `coffee mug`, `chair`, `banana`) et démarre un **chrono serveur** ;
3. le joueur photographie l'objet — **caméra uniquement**, pas de galerie ;
4. le backend classifie l'image, vérifie le temps, la cible, le seuil de
   confiance et calcule les **points** ;
5. succès → son de réussite, points, cible suivante ; échec → son d'erreur et
   nouvelle tentative dans le temps imparti.

Le mode **Défi chrono** (`speed_hunt`) reprend la même mécanique avec un temps
plus court et un multiplicateur de score plus élevé.

## 2. Identité visuelle

| Élément | Valeur |
|---|---|
| Nom | **ChassIA** (chasse + IA) |
| Baseline | « Photographie. Découvre. Gagne. » |
| Direction | **Journal botanique vintage** : papier grainé, scrapbook, onglets de dossier (brief d'équipe : `Design/designIdeasta3na.md`) |
| Fonds papier | `#F5F0E6` (principal), `#EDE5D7` (secondaire), cartes `#FAF7F0` ; nuit `#211A16` / `#2C2420` |
| Rose poudré (accent) | `#E99AB5`, rose profond `#C96F91`, blush `#F4D5DE`, rose pâle `#F8E7EC` |
| Vert botanique | sauge `#A8B99D`, sauge clair `#DCE5D6`, forêt `#526B50`, forêt profond `#405840` |
| Neutres chauds | encre `#302C2A`, brun café `#765C49`, brun foncé `#493B32`, texte discret `#8C8175`, bordures `#D8CCBA` |
| Succès / erreur / alerte | `#78966B` / `#C66B70` / `#D5A45F` |
| Polices | **Fraunces** (titres), **Nunito Sans** (texte), **IBM Plex Mono** (labels, chiffres, dates) via `google_fonts` |
| Espacements | grille de 8 px (`4, 8, 16, 24, 32`) |
| Rayons / ombres | 8 à 24 px ; ombres douces chaudes (`0 3px 10px rgba(73,59,50,.08)`) |

Tout le design system est centralisé dans `lib/core/theme/`
(`app_colors`, `app_spacing`, `app_typography`, `app_theme`).
**Aucune couleur, taille ou police en dur dans un écran.**
Composants signature : `PaperBackdrop` (fond papier grainé global),
`PaperGrain`, `BotanicalArt` (illustrations crayon vectorielles),
`FolderTabBar` (onglets de dossier fonctionnels), `StampBadge` / `InkLabel`.
Textures : `assets/textures/`. Logo, icône et splash : `assets/images/logo_mark.png`,
`assets/icon/` (sceau « loupe & feuille » sur papier), `flutter_launcher_icons`
et `flutter_native_splash` configurés dans `pubspec.yaml`.

## 3. Architecture

```
┌──────────────────────────────┐      HTTP/JSON + image (multipart)      ┌──────────────────────────────┐
│     App Flutter (Android)    │ ──────────────────────────────────────▶ │     Backend FastAPI (Python) │
│  UI → providers → services   │ ◀────────────────────────────────────── │  sessions, scoring, auth     │
└───────────────┬──────────────┘                                         └───────────────┬──────────────┘
                │ Firebase Auth (ID token)                                             │ ONNX Runtime
                │ Firestore (profils, historique, amis)                               │
                └───────────────────────────────┬─────────────────────────────────────┘
                                                ▼
                          mobilenetv2-7 — ImageNet-1k, 1000 classes
```

Règles d'architecture :

- **UI → providers → services → API / Firebase.** Aucun appel HTTP ou Firebase
  directement dans un widget.
- L'app ne connaît **aucune** liste de classes ou de catégories en dur : tout
  vient de `GET /games`, `GET /categories` et `POST /games/{id}/start`.
- Les **points, le chrono et la validation** sont calculés côté backend.
  Le client ne fait qu'afficher.
- Le modèle IA tourne **uniquement côté serveur**. Il est interdit de
  l'exécuter dans Flutter.
- Un seul state management : **Provider** (`ChangeNotifier`).

Contrat détaillé : [`docs/architecture.md`](docs/architecture.md).

## 4. Modèle IA

| Champ | Valeur |
|---|---|
| Nom exact | **mobilenetv2-7** (identifiant ONNX Model Zoo) |
| Famille | MobileNetV2 |
| Source | [ONNX Model Zoo](https://github.com/onnx/models/tree/main/validated/vision/classification/mobilenet) |
| Jeu de données | ImageNet-1k |
| Nombre de classes | **1000** |
| Licence | **Apache-2.0** (ONNX Model Zoo / poids TensorFlow MobileNetV2) |
| Taille | ~13,6 Mio (`model.onnx`) |
| Entrée | `[1, 3, 224, 224]`, RGB, NCHW, normalisée ImageNet |
| Sortie | 1000 logits |
| Runtime | **onnxruntime** (CPU), chargé une fois au démarrage de FastAPI |
| Entraînement | **aucun** — modèle pré-entraîné |

Le binaire `backend/model/model.onnx` **n'est pas versionné** (13,6 Mio).
Il est téléchargé puis vérifié (taille + SHA-256) par :

```bash
python backend/scripts/download_model.py
```

### Le modèle est la seule source de vérité

- Toute classe utilisée par un jeu doit exister **mot pour mot** dans
  `backend/model/labels.txt`.
- `backend/config/categories.json` contient **6 catégories** et **164 classes**,
  toutes validées contre le modèle.
- `backend/scripts/validate_categories.py` vérifie cet invariant et fait
  échouer le démarrage du serveur en cas d'écart.
- La liste complète des classes, catégories, noms affichés et points est dans
  [`docs/model_classes.md`](docs/model_classes.md) (fichier généré, ne pas
  éditer à la main).

Validation d'une réponse : la cible doit être dans le **top 3 strict** des
prédictions (une cible en 4ᵉ position échoue, même si `TOP_K=5`) **et** sa
confiance doit être ≥ `CONFIDENCE_THRESHOLD` (défaut `0.15`, configurable).
`/classify` reste une route d'exploration à **5** prédictions. Un `session_id`
ne peut produire qu'**un seul** succès (anti-rejeu) ; les tentatives ratées
restent possibles jusqu'à l'expiration.

## 5. Fonctionnalités

Périmètre fonctionnel du projet (cahier des charges M2 IV) :

**Authentification**
- Inscription, connexion, mot de passe oublié.
- Profil : nom, prénom, email, pseudo, code ami unique.
- **Auto-login** : si la session existe, accès direct à l'accueil.
- Firebase Auth en production ; **mode démo local** sans Firebase.

**Écrans principaux**
- **Accueil** : bienvenue avec le nom complet, total de points, rang, accès
  rapide aux jeux.
- **Jeux** : grandes cartes illustrées, catégories, difficulté, points.
- **Historique** : jeu, catégorie, cible, date, tentatives, score, succès.
- **Classement** : podium top 3 + liste, onglets **Général** et **Amis**,
  mise en évidence du joueur courant. En mode Firebase, mise à jour temps réel
  via `public_profiles` ; en mode démo, rafraîchissement par l'API HTTP
  (`GET /leaderboard`).
- **Profil** : statistiques, thème clair/sombre, déconnexion, code ami.

**Jeux**
- `object_hunt` — **Chasse aux objets** : 90 s, 2 changements d'objet,
  pénalité de 5 points par changement.
- `speed_hunt` — **Défi chrono** : 45 s, multiplicateur de score ×1,5.
- Fins de partie avec animation succès/échec, confettis, sons.

**Transverse**
- Caméra : demande de permission, refus, refus définitif → ouverture des
  paramètres système.
- Sons de réussite / erreur (`assets/sounds/`).
- Notification locale de rappel quotidien (sans Firebase).
- Thèmes clair et sombre, micro-animations, squelettes de chargement,
  retour haptique.
- États complets partout : chargement, vide, erreur, hors-ligne.

## 6. Arborescence

```
appFlutterprojet/                  # structure cible du dépôt
├── lib/                          # application Flutter
│   ├── main.dart                 # init services + MultiProvider + runApp
│   ├── app.dart                  # MaterialApp, thèmes, routes, RootGate
│   ├── firebase_bootstrap.dart   # Firebase si configuré, sinon mode démo
│   ├── core/                     # config, router, theme, utils, services
│   ├── models/                   # AppUser, Game, GameCategory, GameSession…
│   ├── services/                 # auth, api (Dio), firestore, audio, notifications
│   ├── providers/                # auth, theme, catalog, session, history, leaderboard
│   ├── screens/                  # splash, onboarding, auth, shell, home, games…
│   └── widgets/                  # AppButton, AppCard, GameCard, EmptyState…
├── backend/
│   ├── app/                      # FastAPI : routers, services, model, store
│   ├── config/                   # games.json, categories.json (NE PAS éditer les classes)
│   ├── model/                    # labels.txt, model_meta.json, model.onnx (ignoré)
│   ├── scripts/                  # download_model, validate_categories, generate_model_docs
│   ├── tests/                    # pytest
│   ├── requirements.txt          # dépendances Python figées
│   └── Dockerfile
├── docs/
│   ├── architecture.md           # contrat interne (API, providers, design system)
│   ├── model_classes.md          # classes du modèle (généré)
│   ├── firebase_setup.md         # configuration Firebase pas à pas
│   ├── api.md                    # documentation détaillée de l'API
│   └── screenshots/              # captures réelles de l'application (galerie)
├── scripts/
│   └── check_flutter_version.sh  # cohérence .fvmrc / Dockerfile / Flutter local
├── assets/                       # icône, logo, sons
├── android/                      # projet Android natif
├── test/                         # tests Flutter
├── Dockerfile                    # outillage Flutter (analyze, test, build apk)
├── docker-compose.yml            # services backend + flutter
├── .dockerignore
├── .fvmrc                        # Flutter 3.47.7
├── firestore.rules
└── README.md
```

## 7. Prérequis

| Outil | Version | Remarque |
|---|---|---|
| Flutter | **3.47.7** | figé dans `.fvmrc` ; FVM recommandé |
| Dart | **3.13.5** | fourni avec Flutter 3.47.7 |
| Android SDK | **36** | `platforms;android-36` |
| Build tools | **36.0.0** | `build-tools;36.0.0` |
| JDK | **17** | options Java 17 du projet Gradle |
| Python | **3.11+** | backend FastAPI |
| Docker + Compose v2 | optionnel | build/CI reproductible |
| Téléphone Android | recommandé | la caméra de l'émulateur est limitée |

Vérifier l'environnement :

```bash
flutter --version
dart --version
python --version
docker --version && docker compose version
bash scripts/check_flutter_version.sh
```

Le script `check_flutter_version.sh` compare la version locale, celle du
`Dockerfile` et celle de `.fvmrc`, et sort en erreur (code 1) au moindre écart.

## 8. Démarrage

### 8.1 Backend (FastAPI + modèle ONNX)

Depuis la racine du dépôt :

```bash
cd backend

# Environnement virtuel
python -m venv .venv
source .venv/bin/activate           # Linux / macOS
source .venv/Scripts/activate       # Git Bash sous Windows
# .venv\Scripts\activate            # Invite de commandes Windows
# .venv\Scripts\python.exe ...      # ou appeler Python sans activer le venv

# Dépendances (versions figées)
pip install -r requirements.txt

# Modèle : téléchargement + vérification SHA-256 + validation des catégories
python scripts/download_model.py
python scripts/validate_categories.py

# Démarrage
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Vérifier :

```bash
curl http://localhost:8000/health
curl http://localhost:8000/model/info
curl http://localhost:8000/categories
```

`--host 0.0.0.0` est nécessaire pour qu'un **téléphone réel** du même réseau
Wi-Fi puisse joindre le serveur. En local seul, `127.0.0.1` suffit.

### 8.2 Application Flutter

```bash
flutter pub get

# Émulateur Android : 10.0.2.2 = localhost du PC hôte
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000

# Téléphone réel : IP LAN du PC (même Wi-Fi, pare-feu autorisant le port 8000)
flutter run --dart-define=API_BASE_URL=http://192.168.1.42:8000
```

- `API_BASE_URL` est lue par `lib/core/config/app_config.dart` ; sa valeur par
  défaut est `http://10.0.2.2:8000` (émulateur). Aucune URL n'est codée en dur
  dans les écrans.
- Pour forcer le mode démo même si un `google-services.json` est présent :
  `flutter run --dart-define=USE_FIREBASE=false`.
- Trouver l'IP LAN : `ipconfig` (Windows), `ip addr` / `ifconfig`
  (Linux/macOS).
- Émulateur : `10.0.2.2` pointe vers la machine hôte ; `localhost` pointerait
  vers l'émulateur lui-même.
- Le backend doit écouter sur `0.0.0.0` et le pare-feu doit laisser passer le
  port 8000.

## 9. Mode démo Firebase

L'application **démarre et fonctionne sans Firebase**, tant que
`google-services.json` n'est pas configuré. C'est le mode par défaut pour le
développement et les démonstrations en local.

| Élément | Mode démo | Mode Firebase |
|---|---|---|
| Authentification | `DemoAuthService` — comptes locaux | Firebase Auth |
| Stockage des comptes | `shared_preferences` (appareil) | Firebase |
| Mot de passe | haché SHA-256 salé localement (`crypto`) | géré par Firebase |
| Identification backend | en-tête `X-Dev-User-Id` | `Authorization: Bearer <ID token>` |
| Profils / scores | `MemoryStore` (RAM du backend) | Firestore |
| Partage entre appareils | non | oui |

Côté backend, le mode démo correspond à :

```env
AUTH_DISABLED=true
STORE_BACKEND=memory
```

Côté Flutter, forcer le mode démo même si `google-services.json` est présent :

```bash
flutter run --dart-define=USE_FIREBASE=false
```

### Comptes de démo

En mode démo, les **comptes de l'application** sont **locaux à l'appareil** :

- l'inscription crée le profil et le mot de passe haché dans
  `shared_preferences` ; l'app ne précharge aucun compte ;
- pour une démonstration, créer un compte avec un prénom, un nom, un pseudo et
  un mot de passe de votre choix ;
- la session est restaurée au redémarrage (**auto-login**) ;
- pour repartir de zéro : se déconnecter, ou effacer les données de
  l'application depuis les paramètres Android.

Le backend `MemoryStore` précharge en revanche **six joueurs de démonstration**
pour peupler le classement et tester l'onglet Amis :

| Pseudo | Nom complet | Code ami | Points |
|---|---|---|---|
| `amina` | Amina Benali | `K7M2QX` | 142 |
| `yacine` | Yacine Kaci | `P4R8TN` | 120 |
| `lina` | Lina Haddad | `B9W3ZR` | 96 |
| `karim` | Karim Meziane | `H6N4VC` | 73 |
| `sara` | Sara Bouzid | `T2X9LM` | 51 |
| `mehdi` | Mehdi Cherif | `F5J7QK` | 24 |

Depuis le compte créé dans l'app, l'écran **Amis** permet d'ajouter par exemple
`K7M2QX` et de voir son score.

Les scores du mode démo vivent en mémoire côté backend : ils sont perdus quand
le serveur redémarre et ne sont pas partagés entre appareils.
**Ce mode n'est pas destiné à la production.**

Passage à Firebase : voir [`docs/firebase_setup.md`](docs/firebase_setup.md).

## 10. Docker

Docker garantit que tous les membres de l'équipe utilisent **exactement** le
même environnement : Flutter 3.47.7 / Dart 3.13.5, JDK 17, Android SDK 36,
build-tools 36.0.0. C'est un outil de **build et de CI**, pas un moyen de
lancer l'application.

### Commandes

```bash
# Construire l'image d'outillage (première fois : long)
docker compose build flutter

# Résoudre les dépendances dans le conteneur
docker compose run --rm flutter flutter pub get

# Analyse statique, tests, APK
docker compose run --rm flutter flutter analyze
docker compose run --rm flutter flutter test
docker compose run --rm flutter flutter build apk --debug

# Backend (API sur http://localhost:8000)
docker compose up --build backend
curl http://localhost:8000/health
```

Le service `flutter` est derrière le profil `tools` : il n'est pas lancé par
`docker compose up`, uniquement par `docker compose run --rm flutter ...`.
Un volume nommé `pub-cache` partage le cache Dart entre les exécutions.
L'image backend télécharge et vérifie le modèle ONNX **pendant le build** ;
le premier build nécessite donc un accès réseau.

### Limites

- Docker **ne lance pas l'émulateur Android** et gère mal le débogage USB.
- Pour tester la **caméra** et l'application sur téléphone, utiliser Flutter en
  local, avec **la même version** (FVM + `.fvmrc`).
- Docker = build/CI reproductible ; FVM = développement quotidien.
- Les **images Docker n'ont pas été construites** lors de la dernière
  vérification (démon Docker arrêté). `docker compose config` est validé, mais
  aucune image `chassia-flutter` ni `chassia-backend` n'a été produite sur ce
  poste : ne pas considérer le build Docker comme testé.

### Versions figées

La version **3.47.7** apparaît littéralement dans `.fvmrc`, le `Dockerfile` et
`docker-compose.yml`. Toute mise à jour doit être faite aux **trois** endroits,
puis vérifiée :

```bash
bash scripts/check_flutter_version.sh
```

L'image tourne en **root** : c'est une image de développement jetable, sans
service exposé, et cela évite les conflits de droits avec le volume monté
depuis l'hôte. Pour un usage CI/production, ajouter un utilisateur non-root.

> Ne pas modifier la version Flutter sans prévenir l'équipe : cela impacte tout
> le monde. Ne pas lancer de build Docker sur un poste sans accord préalable si
> la bande passante est limitée.

## 11. Tests et vérifications

À lancer avant chaque Pull Request :

```bash
# Flutter
flutter analyze
dart format --output=none --set-exit-if-changed .
flutter test

# Backend — installer une fois les dépendances de test (pytest, httpx)
pip install -r backend/requirements-dev.txt
# puis (adapter le chemin du venv)
backend/.venv/Scripts/python.exe -m pytest backend/tests -q     # Windows
backend/.venv/bin/python -m pytest backend/tests -q             # Linux/macOS

# Invariants du modèle
python backend/scripts/validate_categories.py

# Cohérence des versions Flutter
bash scripts/check_flutter_version.sh

# Validation de l'orchestration Docker (ne build pas)
docker compose config
docker compose --profile tools config
```

Le README ne préjuge d'aucun résultat : ces commandes doivent être exécutées
et vérifiées sur chaque poste / en CI. Les tests backend visent le scoring, les
sessions, les catégories et l'API ; les tests Flutter visent les providers, les
services et les widgets clés.

### État des vérifications (2026-12-05)

Instantané daté, à ne pas confondre avec une garantie permanente : relancer les
commandes sur chaque poste.

Résultats réellement obtenus sur le poste de vérification (Windows, Git Bash,
Flutter 3.47.7, Python 3.11.9, venv local) :

| Commande | Résultat |
|---|---|
| `python -m pytest -q` (depuis `backend/`) | **87 passed** |
| `python scripts/validate_categories.py` | **6 catégories, 164 classes, toutes valides** |
| `python scripts/generate_model_docs.py` | `docs/model_classes.md` régénéré (1000 libellés) |
| `flutter pub get` | dépendances résolues |
| `dart format .` | **131 fichiers, 0 modifié** |
| `flutter analyze` | **No issues found** |
| `flutter test` | **65 tests, tous verts** |
| `flutter build apk --debug` | **`build/app/outputs/flutter-apk/app-debug.apk` produit** |
| `docker compose config` / `--profile tools config` | **valides** |
| `docker build -t chassia-backend-test backend` | **échec immédiat** : démon Docker Desktop arrêté (`npipe:////./pipe/dockerDesktopLinuxEngine` introuvable), aucune image produite |

Le parcours HTTP complet a été exécuté contre le **vrai modèle** (`mobilenetv2-7`,
`model.onnx` réel) : `/health`, `/model/info`, `/games`, `/categories`
(`total_classes=164`, `mix=149`), `start` → `classify` (`bus.jpg`) → `validate`
(succès, top 3, cible `minibus` en 2ᵉ) → `results`, puis rejeu `validate`
(`session_used`), rejeu `results` (`recorded:false`), `/users/me`,
`/leaderboard`, `/friends`, `/friends/add` (`K7M2QX`). Les schémas et les
champs de contrat correspondent à `docs/api.md` ; seules les valeurs dynamiques
(identifiants de session, codes amis, durée, rang) diffèrent.

Le test widget de non-régression Hero
(`test/shell_navigation_test.dart`, « ne collecte qu’un Hero par tag malgré les
onglets montés ») a été vérifié dans les deux sens : **vert** avec
`HeroMode(enabled: index == i)`, et **rouge** lorsque le `HeroMode` est retiré
du `IndexedStack` (le test vérifie à la fois la présence des quatre `HeroMode`
et l'absence de conflit de tag à l'ouverture d'une route). Sans cette
protection, les quatre onglets restent montés et deux `Hero` de tag
`game-object_hunt` se retrouvent dans la même route, ce qui déclenche
l'assertion « multiple heroes that share the same tag ».

**Non testé physiquement** : la caméra (`camera`), les permissions Android et
les notifications locales n'ont pas été exercées sur un téléphone réel ; elles
ne sont couvertes que par les tests automatisés et l'analyse statique.
L'API Flutter temps réel Firestore n'a pas été testée non plus, faute de projet
Firebase configuré (mode démo).

## 12. Jeux et scoring

| Jeu | Identifiant | Temps | Changements d'objet | Pénalité / skip | Multiplicateur |
|---|---|---|---|---|---|
| Chasse aux objets | `object_hunt` | 90 s | 2 | 5 points | ×1,0 |
| Défi chrono | `speed_hunt` | 45 s | 2 | 5 points | ×1,5 |

Le bonus de rapidité maximal est de 50 % pour `object_hunt` et de 80 % pour
`speed_hunt` (`speed_bonus_max_ratio`). Tous les paramètres sont définis dans
`backend/config/games.json` et servis par `GET /games` : c'est cette réponse
qui fait foi, le client ne les code pas en dur.

Catégories : `maison` (26 classes), `nourriture` (36), `animaux` (19),
`vehicules` (20), `vetements` (36), `dehors` (27), soit **164 classes**,
plus **Mix / Aléatoire** qui ne tire que parmi les classes `easy` et `medium`
(**149 classes**) : les **15 classes `hard`** en sont exclues pour éviter les
blocages. Chaque catégorie réelle contient au moins 15 objets.

### Calcul des points (backend uniquement)

```
base_points  = round(points_base_catégorie × multiplicateur_difficulté × multiplicateur_jeu)
speed_bonus  = round(base_points × speed_bonus_max_ratio × temps_restant / temps_limite)
skip_penalty = skip_penalty_jeu × nombre_de_skips
points       = max(0, base_points + speed_bonus − skip_penalty)
```

- Difficulté : `easy` ×1,0, `medium` ×1,5, `hard` ×2,0.
- Le chrono est **serveur** : la photo est refusée après expiration, même si
  l'affichage Flutter montre encore du temps.
- Succès si la cible exacte est dans le **top 3 strict** et la confiance
  ≥ `CONFIDENCE_THRESHOLD` (constante `VALIDATION_TOP_K = 3` ; `TOP_K` ne
  change plus la validation).
- Un `session_id` est **à usage unique** pour un succès (anti-rejeu) ; le
  nombre de tentatives est enregistré dans l'historique.
- Les points sont toujours calculés côté serveur, jamais côté client.

## 13. API backend

Documentation détaillée : [`docs/api.md`](docs/api.md).
Contrat de référence : [`docs/architecture.md`](docs/architecture.md#3-backend-fastapi--contrat-dapi).

| Méthode | Route | Rôle |
|---|---|---|
| GET | `/health` | statut serveur, modèle chargé, catégories valides |
| GET | `/model/info` | modèle, dataset, nombre de classes, seuil |
| GET | `/games` | jeux disponibles |
| GET | `/categories` | catégories dynamiques + `mix` |
| POST | `/games/{id}/start` | démarre une session → cible + chrono |
| POST | `/games/{id}/skip` | change d'objet (limité, avec pénalité) |
| POST | `/classify` | image → top-k prédictions |
| POST | `/validate` | session + image → succès + points |
| POST | `/results` | enregistre une partie (idempotent) |
| GET | `/users/me` | profil, points, rang |
| PUT | `/users/me` | crée / met à jour le profil |
| GET | `/users/me/history` | historique du joueur |
| GET | `/leaderboard` | classement `global` ou `friends` |
| GET | `/friends` | amis et scores |
| POST | `/friends/add` | ajout par code ami |

- Réponses **JSON** ; upload d'image en **multipart** (`file`).
- Erreurs : `{"detail": "message"}` avec code HTTP approprié.
- Auth : `X-Dev-User-Id` en mode démo, `Authorization: Bearer <ID token
  Firebase>` quand `AUTH_DISABLED=false`.

## 14. Firebase

Guide complet : [`docs/firebase_setup.md`](docs/firebase_setup.md).

Résumé :

1. créer le projet dans la Console Firebase ;
2. ajouter l'app Android `com.testapp.app_flutter_projet` + SHA-1 de debug ;
3. activer **Authentication → E-mail/Mot de passe** et **Firestore** ;
4. `dart pub global activate flutterfire_cli` puis `flutterfire configure` ;
5. placer `google-services.json` dans `android/app/` (**gitignoré**) ;
6. côté backend : compte de service, variable `FIREBASE_CREDENTIALS`,
   `AUTH_DISABLED=false` ;
7. déployer [`firestore.rules`](firestore.rules).

Les règles Firestore séparent les données privées du miroir public :

- `users/{uid}` est **privé** : lecture réservée au propriétaire ; `create` et
  `delete` refusés au client ; `update` limité aux champs `firstName`,
  `lastName`, `username`, `email`, `friendCode` (jamais `totalPoints` ni
  `createdAt`).
- `public_profiles/{uid}` est le **miroir public** du classement
  (`username`, `firstName`, `lastName`, `fullName`, `totalPoints`) : lisible par
  tout utilisateur authentifié, **jamais écrit par le client** (`write: false`).
- `users/{uid}/games_history`, `users/{uid}/history` et
  `users/{uid}/friends` restent strictement privés au propriétaire.
- Tout le reste est refusé par défaut.

Le backend (Admin SDK, qui contourne ces règles) est le seul à créer les
profils, à alimenter `public_profiles` et à écrire les scores. Côté Flutter, le
classement temps réel doit donc lire `public_profiles`, jamais `users`.

## 15. Packages et justifications

### Flutter

| Package | Rôle | Justification |
|---|---|---|
| `provider` | state management | un seul choix pour toute l'app, simple pour 5-6 étudiants |
| `dio` | client HTTP | intercepteurs (token / uid démo), timeouts, mapping d'erreurs centralisé |
| `firebase_core` | initialisation Firebase | socle commun aux plugins Firebase |
| `firebase_auth` | authentification | hachage et sessions gérés par Firebase, auto-login |
| `cloud_firestore` | profils, historique, amis | classement temps réel (flux Firestore), repli sur l'API HTTP |
| `camera` | capture photo | photo directe, **pas de galerie**, aperçu intégré |
| `permission_handler` | permissions | caméra + notifications, gestion du refus définitif |
| `audioplayers` | sons | sons courts de réussite / erreur |
| `flutter_local_notifications` | rappel quotidien | fonctionne **sans** Firebase/FCM |
| `google_fonts` | polices | Fraunces (titres), Nunito Sans (texte), IBM Plex Mono (labels), repli système hors-ligne |
| `shared_preferences` | préférences locales | onboarding, thème, comptes du mode démo |
| `crypto` | SHA-256 | hachage local des mots de passe **en mode démo uniquement** |
| `intl` | formats | dates et nombres en français |
| `shimmer` | chargement | squelettes au lieu de spinners bruts |
| `flutter_animate` | animations | fade/slide/shake, transitions soignées |
| `confetti` | succès | animation de réussite |
| `fl_chart` | statistiques | graphique des scores des 7 derniers jours |
| `cupertino_icons` | icônes | fourni par le template Flutter |

Les versions réellement installées sont figées dans `pubspec.lock`.

### Backend Python

| Package | Rôle |
|---|---|
| `fastapi` + `uvicorn` | API HTTP et serveur ASGI |
| `onnxruntime` | inférence MobileNetV2 sur CPU (léger, reproductible) |
| `pillow` | décodage et redimensionnement des images |
| `numpy` | prétraitement tenseur |
| `python-multipart` | upload multipart des photos |
| `pydantic` + `pydantic-settings` | schémas de réponse et configuration par variables d'environnement |
| `firebase-admin` | vérification des ID tokens et accès Firestore |
| `pytest` + `httpx` | tests unitaires et d'intégration (dev) |

Versions figées dans `backend/requirements.txt`. Le modèle est chargé **une
seule fois** au démarrage, pas à chaque requête.

## 16. Sécurité

- L'authentification du **mode démo n'est pas de la sécurité de production** :
  comptes locaux, hachage SHA-256 de démonstration, en-tête `X-Dev-User-Id`
  falsifiable, aucune vérification serveur du mot de passe. Ne jamais déployer
  ainsi.
- En production : Firebase Auth gère les mots de passe ; le backend vérifie
  chaque ID token ; `AUTH_DISABLED=false`.
- Les points, le chrono et la validation sont **serveur** : un client modifié
  ne peut pas s'attribuer de points.
- Firestore : lecture des profils réservée aux utilisateurs authentifiés,
  écriture au propriétaire, refus par défaut. Le compte de service Admin SDK
  est un secret.
- **Ne jamais committer** : `google-services.json`, `firebase-adminsdk*.json`,
  `serviceAccount*.json`, `backend/secrets/`, fichiers `.env`, clés de
  signature release, `backend/model/model.onnx`.
- Le HTTP en clair n'est autorisé que pour le développement local
  (`10.0.2.2` / IP LAN). En production, utiliser HTTPS.

## 17. Dépannage

| Symptôme | Cause probable | Solution |
|---|---|---|
| « Serveur injoignable » | mauvaise `API_BASE_URL` | émulateur : `10.0.2.2` ; téléphone : IP LAN du PC |
| Téléphone ne joint pas le backend | backend sur `127.0.0.1` ou pare-feu | `uvicorn --host 0.0.0.0`, autoriser le port 8000 |
| `CLEARTEXT communication not permitted` | HTTP en clair bloqué | déjà autorisé par les manifestes `src/debug` et `src/profile` ; ne jamais l'activer en release |
| App en mode démo alors que Firebase est configuré | `google-services.json` absent / mauvais chemin | placer le fichier dans `android/app/`, vérifier les logs du bootstrap |
| `model.onnx` introuvable | modèle non téléchargé | `python backend/scripts/download_model.py` |
| 401 sur les routes protégées | token absent/expiré, mauvais projet | reconnecter l'utilisateur, vérifier `projectId` et `AUTH_DISABLED` |
| `PERMISSION_DENIED` Firestore | règles non déployées | republier `firestore.rules` (voir `docs/firebase_setup.md`) |
| Caméra inaccessible | permission refusée | accorder la permission ou ouvrir les paramètres système |
| Version Flutter différente | poste non aligné | `bash scripts/check_flutter_version.sh`, FVM + `.fvmrc` |
| Port 8000 déjà utilisé | autre processus | arrêter le processus ou démarrer sur un autre port + `--dart-define` |
| Premier build Docker très long | Flutter + Android SDK | normal : le cache est réutilisé ensuite |

## 18. Équipe et workflow Git

- Dépôt GitHub partagé, workflow **branche par fonctionnalité → Pull Request →
  merge sur `main`**.
- Nommage des branches : `feat/…`, `fix/…`, `docs/…`, `chore/…`.
- Avant chaque PR :
  `dart format .`, `flutter analyze`, `flutter test`,
  `pytest`, `validate_categories.py`, `check_flutter_version.sh`.
- Une PR = un changement ciblé, facile à relire. Ne pas mélanger UI, backend et
  infrastructure dans la même PR.
- Ne jamais pousser directement sur `main` ; demander une relecture.
- Toute mise à jour de version Flutter se fait dans `.fvmrc`, `Dockerfile` et
  `docker-compose.yml` **en même temps**.
- Ne jamais committer de secret ni le modèle ONNX.
- Tester la caméra sur un **vrai téléphone Android** : l'émulateur est limité.
- En cas de doute sur une classe du modèle, vérifier `backend/model/labels.txt`
  ou `docs/model_classes.md` avant de l'utiliser.

---

## Crédits

- Modèle **mobilenetv2-7** : [ONNX Model Zoo](https://github.com/onnx/models),
  licence Apache-2.0, poids TensorFlow MobileNetV2, dataset ImageNet-1k.
- Libellés ImageNet : `synset.txt` du ONNX Model Zoo.
- Projet académique M2 Ingénierie Visuelle, USTHB (2026/2027).
