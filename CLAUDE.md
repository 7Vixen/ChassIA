# CLAUDE.md — Projet Système Mobile M2 IV (USTHB 2026/2027)

> Fichier de contexte pour Claude Code. Lis-le en entier avant toute modification.
> Source : énoncé `Projet_TP_SEM_M2_IV_2026-2027.pdf`.

## 1. Résumé du projet

Application mobile **Flutter** de jeux basés sur la **reconnaissance d'images** via la caméra.
Le joueur photographie un objet/plante/panneau, l'image part vers un **backend** qui la classifie avec un **modèle IA pré-entraîné**, puis on attribue des points.

- Cible : **Android uniquement** (pas d'iOS, pas de Mac dans l'équipe).
- Équipe : 5 à 6 étudiants → le code doit rester **simple, lisible, modulaire** pour limiter les conflits Git.
- Présentation finale : à partir du **15 janvier 2027**.
- Évaluation : fonctionnalités + bon fonctionnement, qualité Flutter + identité visuelle, choix des packages + qualité du code.

## 2. Architecture (3 parties obligatoires)

```
[Flutter app] --HTTP/JSON--> [Backend Python ou Node.js] --> [Modèle IA pré-entraîné]
      |                                  |
      +------ Firebase (Auth + Firestore) ------+
```

1. **App Flutter** : UI, navigation, caméra, permissions, sons, notifications, affichage des résultats. Parle au backend en HTTP/JSON.
2. **Backend** (Python/FastAPI recommandé, ou Node.js) : reçoit les images, gère la logique des jeux, appelle le modèle, calcule les points.
3. **IA** : modèle **pré-entraîné**, exécuté **côté serveur uniquement**. **Interdit** de l'exécuter dans Flutter. **Aucun entraînement demandé.**

### Règle importante
Les images de test doivent appartenir aux **classes supportées par le modèle choisi**. Toujours vérifier la liste des labels du modèle avant de définir les cibles d'un jeu.

## 3. Fonctionnalités obligatoires

### Authentification (Firebase Auth)
- Inscription, connexion, mot de passe oublié.
- Stocker **nom, prénom, email** (Firestore, collection `users`).
- **Auto-login** : si déjà connecté, aller directement à l'accueil (pas de nouvelle saisie).

### Écrans principaux
- **Accueil** : message de bienvenue avec nom complet, **total de points**, **classement** du joueur.
- **Liste des jeux** : accès à tous les jeux disponibles.
- **Historique** : jeu joué, date, nombre de tentatives, score.
- **Classement général** : meilleurs joueurs, **mis à jour automatiquement** après chaque partie.

### Jeux (minimum 2)
1. **Chasse aux plantes/fleurs** : afficher nom + image de la cible → photo → classification backend. Succès = **son de réussite + points**. Échec = **son d'erreur + nouvelle tentative possible**.
2. **Chasse aux objets** (ex. chaise…) *ou* **panneaux de signalisation routière**.
- Chaque jeu définit son nombre de points par bonne réponse.

### Transverse
- **Permissions** : gestion propre de la caméra (demande, refus, refus définitif → ouvrir les paramètres).
- **Notifications** : obligatoires (ex. rappel quotidien, défi dispo, nouveau badge).
- **Sons** : réussite / erreur.
- Scores sauvegardés dans **Firebase**.

### Bonus bienvenus
Défis chronométrés, récompenses, badges, statistiques personnelles.

## 3bis. Jeu principal : « Chasse aux objets » (décisions de conception)

### Principe
Le joueur choisit une **catégorie**, le backend tire un **objet cible**, l'app affiche l'objet avec un **chrono**, le joueur le **photographie**, FastAPI classifie l'image avec **MobileNet** et confirme si c'est bon.

### ⚠️ RÈGLE CRITIQUE : le modèle est la seule source de vérité
**Le choix du modèle est crucial.** L'app ne doit connaître et proposer **QUE les classes que le modèle choisi sait reconnaître**. Aucune exception.

Claude Code doit :
- **Ne jamais inventer ni supposer** une classe. Toute classe utilisée dans un jeu ou une catégorie doit exister **mot pour mot** dans la liste de labels du modèle (ex. `model.config.id2label` ou fichier de labels ImageNet).
- **Charger la liste réelle des labels depuis le modèle** (pas depuis la mémoire de Claude) et la générer dans `docs/model_classes.md`.
- Écrire un **script de validation** (`backend/scripts/validate_categories.py`) qui vérifie que chaque classe de `categories.json` existe dans le modèle, et **fait échouer le démarrage du serveur** (ou la CI) en cas d'écart.
- Si le modèle change : **régénérer la liste des classes, revalider `categories.json`**, retirer toute classe devenue inconnue. Flutter ne change pas.
- **Refuser** d'ajouter une cible dont la classe n'est pas dans le modèle, et le signaler à l'équipe plutôt que de la contourner.
- Toujours indiquer dans le README : **nom exact du modèle, version, source, nombre de classes**.
- Un modèle = un jeu cohérent : ne pas mélanger des classes d'un modèle (ex. ImageNet) avec des cibles d'un autre (ex. plantes, panneaux) dans la même catégorie.

### Modèle et classes
- Modèle : **MobileNet (ImageNet, 1000 classes)**, exécuté côté FastAPI uniquement.
- **Documenter dans le repo** (`docs/model_classes.md`) : nom du modèle, nombre de classes, liste des classes utilisées par le jeu.
- **L'app doit s'adapter au nombre de classes du modèle** : aucune liste de classes ou de catégories en dur dans Flutter. Tout vient du backend.
- Changer de modèle = modifier le backend et `categories.json`, **sans toucher à Flutter**.
- Validation : accepter si la cible est dans le **top 3** des prédictions **et** au-dessus d'un **seuil de confiance** (configurable). Ne pas exiger le top 1 uniquement.
- Éviter les classes ambiguës d'ImageNet (ex. nombreuses races de chiens) : les regrouper ou les exclure.
- Ne garder que des objets **reconnus de façon fiable** et **faciles à trouver**. Tester avec de vrais téléphones.

### Catégories (choix libre du joueur)
- Le joueur choisit une catégorie selon l'endroit où il se trouve (ex. Maison, Dehors, Nourriture, Animaux, Véhicules, Vêtements…) ou **« Mix / Aléatoire »**.
- Les catégories sont définies dans `backend/config/categories.json` :
  ```json
  {
    "id": "maison",
    "name": "Maison",
    "icon": "home",
    "classes": ["chair", "cup", "keyboard", "..."],
    "points_base": 10
  }
  ```
- Minimum **15 objets par catégorie** pour éviter les répétitions.
- Flutter affiche simplement ce que renvoie `GET /categories` (nom, icône, nombre d'objets).
- Les points varient selon la **difficulté** de l'objet (courant = peu, rare = plus).

### Chrono (géré côté serveur)
- Au tirage de la cible, le backend crée une **session** : `session_id`, objet cible, `started_at`, `time_limit`.
- Le **backend vérifie le temps** à la réception de la photo et **refuse** si le délai est dépassé. Le chrono côté Flutter n'est qu'un affichage.
- **Bonus de rapidité** : plus la photo est envoyée tôt, plus les points sont élevés.
- Chaque `session_id` est **à usage unique** (anti-triche, anti-rejeu).
- Photo **depuis la caméra uniquement** (pas de galerie).

### Anti-blocage
- Bouton **« Changer d'objet »** limité (ex. 2 par partie) avec une petite pénalité de points.
- Plusieurs tentatives autorisées dans le temps imparti (nombre de tentatives enregistré dans l'historique).

### Authentification et amis
- **Firebase Auth** gère le hash des mots de passe (ne rien réimplémenter).
- Le backend vérifie le **ID token Firebase** à chaque requête.
- **Amis** : chaque utilisateur a un **pseudo/code ami unique**. Il peut ajouter des amis et voir leurs scores dans un onglet **« Amis »** du classement.
- Le classement **général** (obligatoire) reste disponible en plus.

### Autres jeux
Plantes/fleurs (nécessite un **modèle dédié**, ImageNet les couvre mal) et panneaux routiers (modèle GTSRB) restent possibles en jeux supplémentaires, avec la même mécanique (catégorie → cible → chrono → photo → validation).

## 4. API backend minimale

| Méthode | Route | Rôle |
|---|---|---|
| GET | `/games` | Liste des jeux disponibles |
| GET | `/categories` | Catégories disponibles (dynamiques, depuis `categories.json`) |
| GET | `/model/info` | Nom du modèle et nombre de classes supportées |
| POST | `/games/{id}/start` | Démarre une session (`category`) → cible + `session_id` + `time_limit` |
| POST | `/games/{id}/skip` | Change d'objet (limité, avec pénalité) |
| POST | `/classify` | Envoie une image, renvoie les prédictions |
| POST | `/validate` | Valide (`session_id` + image) : vérifie temps + top 3 + seuil, renvoie succès + points |
| POST | `/results` | Enregistre une partie terminée |
| GET | `/friends` | Liste des amis et de leurs scores |
| POST | `/friends/add` | Ajoute un ami via son code/pseudo |
| GET | `/health` | Vérification que le serveur tourne |

- Format : **JSON** (image en base64 ou multipart — choisir une option et s'y tenir).
- Le backend vérifie le **token Firebase** (ID token) pour identifier l'utilisateur.
- Les points sont **calculés côté backend**, jamais côté client.

## 5. Modèle Firestore (proposition) (on utilise firebase)

```
users/{uid}
  firstName, lastName, email, username, friendCode (unique), totalPoints, createdAt

users/{uid}/games_history/{gameId}
  gameType, category, targetLabel, attempts, timeTaken, score, success, playedAt

users/{uid}/friends/{friendUid}
  friendCode, addedAt

leaderboard (ou requête sur users ordonnée par totalPoints desc)
```

Le classement s'obtient par une requête `orderBy('totalPoints', descending: true).limit(N)` avec un `StreamBuilder` pour la mise à jour en temps réel.

## 6. Choix de modèles IA (à valider)

| Jeu | Modèle possible | Remarque |
|---|---|---|
| Plantes/fleurs | Modèle Hugging Face type Oxford Flowers 102 / plantes | Vérifier les classes disponibles |
| Objets | YOLOv8 (COCO, 80 classes) ou MobileNet/ResNet ImageNet | `chair`, `bottle`, `laptop`… |
| Panneaux routiers | Modèle GTSRB pré-entraîné (Hugging Face) | 43 classes |

Charger chaque modèle **une seule fois au démarrage** du serveur, pas à chaque requête.

## 7. Structure Flutter recommandée

```
lib/
  main.dart
  core/            # thème, constantes, routes, utilitaires, config (URL backend)
  models/          # UserModel, GameModel, GameResult...
  services/        # auth_service, firestore_service, api_service, audio_service, notification_service
  providers/       # state management (choisir UN seul : Provider ou Riverpod)
  screens/
    auth/          # login, register, forgot_password
    home/
    games/         # games_list, plant_game, object_game...
    history/
    leaderboard/
    profile/
  widgets/         # composants réutilisables
```

## 8. Conventions de code

- **Un seul** state management pour toute l'app (décision d'équipe, ne pas mélanger).
- Séparer UI / logique / services : aucun appel HTTP ou Firebase directement dans un widget.
- Pas d'URL ni de clé en dur : config centralisée dans `core/`.
- Gérer systématiquement : chargement, erreur réseau, timeout, réponse vide.
- Nommage : fichiers en `snake_case`, classes en `PascalCase`.
- Pas de gros fichiers : un widget/écran par fichier.
- Commentaires courts en français ou anglais, cohérents dans tout le projet.
- Lancer `flutter analyze` et `dart format .` avant chaque commit.

## 9. Packages Flutter pressentis

`firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`, `flutter_local_notifications`, `camera` ou `image_picker`, `permission_handler`, `http` ou `dio`, `audioplayers`, `provider` ou `flutter_riverpod`, `google_fonts`, `shared_preferences` (optionnel).

Toute ajout de package doit être justifié (le prof évalue les choix techniques).

## 10. Environnement & Git

- Dépôt GitHub partagé, workflow : branche par fonctionnalité → Pull Request → merge sur `main`.
- Ne **jamais** commit : `google-services.json` sensible si dépôt public, clés API, fichiers `.env`, modèles IA lourds (utiliser `.gitignore` ou téléchargement au démarrage).
- Versions figées : Flutter/Dart via `.fvmrc` (FVM) ou documentées dans le README, pour éviter les écarts entre membres.
- **Docker (Flutter) — CONSIGNE : Claude Code doit créer et maintenir** un `Dockerfile`, un `docker-compose.yml` et un `.dockerignore` à la racine du projet. Objectif : Flutter est sensible aux versions, et le projet est partagé via GitHub entre plusieurs étudiants, donc **tout le monde doit avoir exactement le même environnement** (Flutter, Dart, Java 17, Android SDK). Ils servent à : `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk`.
  - Avant de créer le Dockerfile, Claude Code lit la **vraie version de Flutter** du projet (`flutter --version`) et la fige. Ne jamais deviner la version.
  - La version `FLUTTER_VERSION` du Dockerfile et du compose doit **toujours être identique** à celle du projet (`flutter --version`). La mettre à jour aux deux endroits si elle change.
  - Commandes : `docker compose run --rm flutter flutter analyze` (idem `test`, `build apk --debug`).
  - **Limite** : Docker ne lance pas l'émulateur et gère mal le USB. Pour **tester sur téléphone / émulateur**, on utilise Flutter en local, avec la **même version** (FVM + `.fvmrc` recommandé).
  - Docker et FVM se complètent : Docker = build/CI reproductible, FVM = dev quotidien avec la bonne version.
- **Docker (Backend)** : le backend FastAPI aura son propre `backend/Dockerfile` (Python + dépendances + modèle) et sera ajouté au `docker-compose.yml`. Les versions des dépendances Python sont **figées** dans `requirements.txt`.
- Ne jamais lancer ni modifier le Dockerfile sans prévenir l'équipe : un changement de version impacte tout le monde.
- Tester la caméra sur un **vrai téléphone Android** (l'émulateur est limité).
- Sur émulateur Android, `localhost` du PC = `10.0.2.2`. Sur téléphone réel, utiliser l'IP locale du PC (même Wi-Fi).

## 11. Roadmap suggérée

1. Setup : Firebase (Auth + Firestore), thème, navigation, structure de dossiers.
2. Auth complète + auto-login.
3. Backend : `/health`, `/classify` avec un modèle, test via Postman/curl.
4. Caméra + permissions + envoi d'image au backend.
5. Jeu 1 (plantes) de bout en bout : cible → photo → validation → sons → points.
6. Écrans accueil, historique, classement.
7. Jeu 2.
8. Notifications.
9. Bonus : badges, chrono, statistiques.
10. Finitions UI, tests, démo, README.

## 12. Design & UI (priorité haute : c'est noté)

L'UI doit être **épurée, moderne et soignée** (style apps de dernière génération : Duolingo, Revolut, Linear, Apple Health). Pas d'écran « template Flutter par défaut ».

### Principes
- **Minimalisme** : un objectif clair par écran, beaucoup d'espace blanc, peu d'éléments.
- **Material 3** activé (`useMaterial3: true`) avec un `ColorScheme.fromSeed` + thème **clair ET sombre**.
- **Un design system unique** dans `core/theme/` : couleurs, typographie, espacements, rayons, ombres. Aucune valeur en dur dans les écrans.
- Grille d'espacement basée sur **8 px** (8, 16, 24, 32).
- Coins arrondis généreux (16–24 px), ombres très douces, cartes propres.
- **Une seule police** moderne via `google_fonts` (ex. Inter, Poppins ou Plus Jakarta Sans), 3 à 4 tailles max.
- **Une couleur d'accent** forte + neutres ; vert/rouge réservés au succès/erreur.
- Hiérarchie visuelle claire : gros chiffres pour les points, labels discrets.

### Interactions & animations
- Transitions fluides entre écrans, **Hero** sur les cartes de jeux.
- Micro-animations : compteur de points qui s'incrémente, confettis/animation de succès, shake léger en cas d'erreur (avec le son correspondant).
- Animations **Lottie** (`lottie`) ou `flutter_animate` pour l'onboarding, le succès, l'état vide et le chargement.
- **Skeleton/shimmer** au lieu de spinners bruts pendant les chargements.
- Retour haptique léger (`HapticFeedback`) sur les actions clés.

### Écrans clés
- **Splash + onboarding** court (2–3 slides), logo/identité de l'app.
- **Auth** : formulaires propres, validation en direct, messages d'erreur clairs, afficher/masquer le mot de passe.
- **Accueil** : carte de bienvenue (nom complet), points en grand, rang, accès rapide aux jeux.
- **Liste des jeux** : grandes cartes illustrées avec niveau/points.
- **Caméra** : viseur épuré, cadre de scan, bouton de capture central, états « analyse en cours » animés.
- **Résultat** : écran plein avec animation succès/échec, points gagnés, bouton « Réessayer / Suivant ».
- **Classement** : podium top 3 + liste, mise en évidence du joueur courant.
- **Historique / stats** : cartes lisibles, graphiques simples (`fl_chart`).
- Barre de navigation en bas (`NavigationBar` M3) : Accueil, Jeux, Classement, Profil.

### Qualité
- **Responsive** (différentes tailles d'écran Android) et gestion de l'overflow.
- États complets partout : chargement, vide, erreur, hors-ligne.
- Accessibilité de base : contrastes suffisants, zones tactiles ≥ 48 px, textes qui respectent la taille système.
- Identité visuelle cohérente : logo, icône d'app (`flutter_launcher_icons`), splash natif (`flutter_native_splash`).
- Packages UI pressentis : `google_fonts`, `lottie`, `flutter_animate`, `shimmer`, `fl_chart`, `confetti`.

## 13. Comportement attendu de Claude Code

- Respecter l'architecture ci-dessus ; ne pas déplacer l'IA dans Flutter.
- Proposer des changements **petits et ciblés** (faciles à relire en PR).
- Avant d'ajouter une dépendance ou de changer la structure, l'expliquer en une phrase.
- **Le modèle IA fait foi** : n'utiliser que les classes qu'il connaît réellement (voir section 3bis, règle critique). En cas de doute sur une classe, la vérifier dans les labels du modèle avant de continuer.
- Cibler **Android uniquement** ; ne pas perdre de temps sur iOS.
- Toujours passer par le thème (section 12) : jamais de couleur, taille ou police en dur dans un écran.
- Chaque nouvel écran doit être beau dès la première version (états chargement/vide/erreur inclus).
- Expliquer les choix importants simplement : l'équipe doit pouvoir les défendre à l'oral.