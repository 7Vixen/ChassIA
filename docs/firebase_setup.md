# Configuration Firebase — ChassIA

> Ce guide décrit la mise en place **complète** de Firebase (Auth + Firestore) pour
> ChassIA. Il n'est **pas obligatoire pour développer** : tant que Firebase n'est
> pas configuré, l'application démarre en **mode démo** (comptes locaux,
> `X-Dev-User-Id`, stockage mémoire côté backend). Voir le README, section
> « Mode démo ».

**À retenir**

- Package Android : `com.testapp.app_flutter_projet` (déjà défini dans
  `android/app/build.gradle.kts`).
- `android/app/google-services.json` et les clés de compte de service sont
  **gitignorés** : ne jamais les committer.
- Les points, le chrono et la validation restent calculés **côté backend**.
  Firestore stocke les profils, l'historique et les amis.

---

## 1. Prérequis

| Outil | Version / remarque |
|---|---|
| Compte Google | accès à la [Console Firebase](https://console.firebase.google.com/) |
| Flutter | 3.47.7 (voir `.fvmrc`) |
| `flutterfire_cli` | installé via `dart pub global activate` (étape 5) |
| Backend Python | 3.11+, venv du projet |
| `firebase-tools` (optionnel) | uniquement pour déployer les règles en CLI |

Le projet Firebase peut être créé avec le compte Google de l'équipe (un seul
projet partagé) ou un projet par étudiant pour les tests. Utiliser **le même
`projectId`** dans toute l'équipe.

---

## 2. Créer le projet Firebase

1. Ouvrir <https://console.firebase.google.com/> → **Ajouter un projet**.
2. Nom : `chassia` (ou `chassia-usthb`), identifiant unique.
3. Google Analytics : **facultatif** (peut être désactivé, il n'est pas utilisé).
4. Attendre la création, puis ouvrir le projet.

## 3. Ajouter l'application Android

1. Sur la page d'accueil du projet : **Ajouter une application** → icône Android.
2. **Nom du package Android** : `com.testapp.app_flutter_projet`
   (identique à `applicationId` dans `android/app/build.gradle.kts`).
3. Surnom : `ChassIA Android` (libre).
4. **Empreinte SHA-1 de débogage** : nécessaire pour l'authentification Google
   (non utilisée ici) et recommandée pour éviter les erreurs de configuration.
   La récupérer avec le keystore de debug :

   ```bash
   # Git Bash / macOS / Linux
   keytool -list -v \
     -keystore "$HOME/.android/debug.keystore" \
     -alias androiddebugkey \
     -storepass android -keypass android | grep SHA1
   ```

   ```bat
   :: Invite de commandes Windows
   keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" ^
     -alias androiddebugkey -storepass android -keypass android | findstr SHA1
   ```

   Le keystore de debug est créé automatiquement au premier build Android
   (`flutter build apk --debug` ou `flutter run`). Si le fichier n'existe pas,
   lancer un build puis recommencer.

5. **Télécharger `google-services.json`** : le placer dans
   `android/app/google-services.json`. Ce fichier est **gitignoré** et propre à
   chaque environnement ; ne pas le partager publiquement.

> La Console affiche aussi des instructions Gradle manuelles. Pour Flutter,
> suivre la documentation FlutterFire et `flutterfire configure` ; vérifier
> ensuite que `android/app/google-services.json` et
> `lib/firebase_options.dart` existent bien.

## 4. Activer les services

### 4.1 Authentication

1. Console → **Build** → **Authentication** → **Commencer**.
2. Onglet **Sign-in method** → activer **E-mail/Mot de passe**.
3. Laisser désactivé ce qui n'est pas utilisé (Google, téléphone, anonyme…).

C'est Firebase Auth qui gère le hachage et la vérification des mots de passe.
Le code de l'app ne doit **jamais** stocker de mot de passe en clair.

### 4.2 Firestore

1. Console → **Build** → **Firestore Database** → **Créer une base de données**.
2. Mode : **Production** (les règles du dépôt prennent le relais).
3. Emplacement : choisir une région proche (ex. `europe-west1`), puis valider.
4. Les règles seront déployées à l'étape 7 (`firestore.rules`).

### 4.3 Cloud Messaging (optionnel — FCM)

L'application fonctionne **sans FCM** : les rappels sont des notifications
locales (`flutter_local_notifications`). Pour des notifications push serveur :

1. Console → **Messaging** → activer.
2. Ajouter `firebase_messaging` au `pubspec.yaml`.
3. Redemander la permission Android 13+ (`POST_NOTIFICATIONS`) au premier lancement.
4. Envoyer un message de test depuis la Console.
5. Côté backend, utiliser le Firebase Admin SDK pour cibler les tokens.

## 5. Configurer l'app Flutter avec FlutterFire CLI

```bash
# 1. Installer l'outil (une seule fois par poste)
dart pub global activate flutterfire_cli

# 2. Vérifier que le dossier des binaires Dart globaux est dans le PATH
#    Git Bash sous Windows :
export PATH="$PATH:$HOME/AppData/Local/Pub/Cache/bin"
#    macOS / Linux :
export PATH="$PATH:$HOME/.pub-cache/bin"

# 3. Depuis la racine du projet Flutter
flutterfire configure --project=<PROJECT_ID>
```

Lors de l'exécution :

- sélectionner la plateforme **android** ;
- sélectionner l'application existante
  `com.testapp.app_flutter_projet` (ou en créer une) ;
- l'outil génère `lib/firebase_options.dart` et
  `android/app/google-services.json`.

Le bootstrap actuel (`lib/firebase_bootstrap.dart`) appelle
`Firebase.initializeApp()` **sans options**. Sur Android, cela fonctionne si
le plugin Google Services est appliqué et si `google-services.json` est
présent (les ressources natives sont générées par Gradle). Sinon, initialiser
explicitement avec les options générées :

```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

Vérifier également que le plugin Google Services est bien appliqué dans
`android/app/build.gradle.kts` (ou `settings.gradle.kts`) selon la
documentation FlutterFire.

> `firebase_options.dart` contient des identifiants de projet (API key cliente).
> Ce n'est pas un secret au sens strict, mais il dépend du projet Firebase :
> le régénérer plutôt que le copier entre équipes.

## 6. Backend : Firebase Admin SDK

Le backend vérifie les **ID tokens** Firebase quand `AUTH_DISABLED=false`.

1. Console → ⚙️ **Paramètres du projet** → **Comptes de service**.
2. **Générer une nouvelle clé privée** → télécharger le JSON.
3. Stocker le fichier **hors du dépôt** ou dans `backend/secrets/`
   (dossier gitignoré), par exemple :
   `backend/secrets/firebase-service-account.json`.
4. Configurer les variables d'environnement du backend :

   ```bash
   # Git Bash / Linux / macOS
   export FIREBASE_CREDENTIALS="$(pwd)/backend/secrets/firebase-service-account.json"
   export AUTH_DISABLED=false
   ```

   ```bat
   :: Invite de commandes Windows
   set FIREBASE_CREDENTIALS=%CD%\backend\secrets\firebase-service-account.json
   set AUTH_DISABLED=false
   ```

5. Redémarrer `uvicorn` depuis `backend/` :

   ```bash
   uvicorn app.main:app --reload --port 8000
   ```

6. Vérifier que le modèle charge et que `/health` répond. Sans en-tête
   `Authorization: Bearer <ID token>`, les routes protégées doivent renvoyer
   **401**.

> Le Firebase Admin SDK contourne les règles Firestore : c'est normal, et c'est
> pour cela que les points et les scores doivent être écrits par le backend.

## 7. Déployer les règles Firestore

Le fichier `firestore.rules` (racine du dépôt) durcit les accès :

- `users/{uid}` (email, code ami, identité) : **lisible uniquement par son
  propriétaire** ; `create` et `delete` refusés au client ; `update` autorisé
  au propriétaire **seulement** pour `firstName`, `lastName`, `username`,
  `email`, `friendCode` — `totalPoints` et `createdAt` sont réservés au
  backend ;
- `public_profiles/{uid}` (miroir `username`, `firstName`, `lastName`,
  `fullName`, `totalPoints`, `updatedAt`) : lecture par tout utilisateur
  authentifié, **aucune écriture cliente** (`write: false`) ;
- `games_history`, `history` et `friends` : propriétaire uniquement ;
- refus par défaut de tout le reste.

Le backend (Firebase Admin SDK) écrit `users/{uid}` **et**
`public_profiles/{uid}` à chaque création/mise à jour de profil et à chaque
ajout de points. Le classement Flutter doit lire `public_profiles`.

### Option A — Console (la plus simple)

1. Console → **Firestore Database** → onglet **Règles**.
2. Coller le contenu de `firestore.rules`.
3. **Publier**.

### Option B — CLI Firebase

Créer `firebase.json` à la racine (non secret) :

```json
{
  "firestore": {
    "rules": "firestore.rules"
  }
}
```

Puis :

```bash
npm install -g firebase-tools
firebase login
firebase use --add        # sélectionner le projet Firebase
firebase deploy --only firestore:rules
```

### Vérifier les règles

Dans la Console → **Règles** → **Simulateur** :

| Scénario | Attendu |
|---|---|
| Lecture de **son** `users/{uid}` | autorisée |
| Lecture de `users/{autreUid}` (même authentifié) | refusée |
| Lecture `users/{uid}` **non authentifié** | refusée |
| Update de son `users/{uid}` limité à `firstName`/`lastName`/`username`/`email`/`friendCode` | autorisée |
| Update de `totalPoints` ou `createdAt` par le client | refusée |
| Écriture `users/{autreUid}` | refusée |
| `create`/`delete` de `users/{uid}` par le client | refusés |
| Lecture `public_profiles/{uid}` par un utilisateur authentifié | autorisée |
| Lecture `public_profiles/{uid}` non authentifié | refusée |
| Écriture de `public_profiles/{uid}` par le client | refusée |
| Lecture `users/{uid}/games_history/{id}` par un autre utilisateur | refusée |
| Écriture dans une autre collection | refusée |

## 8. Schéma Firestore

Schéma de référence (CLAUDE.md §5). Les noms de champs Firestore sont en
`camelCase` ; l'API JSON du backend expose du `snake_case`.

```
users/{uid}                        // PRIVÉ : propriétaire uniquement
  firstName     : string
  lastName      : string
  email         : string
  username      : string
  friendCode    : string (unique, généré par le backend)
  totalPoints   : number           // backend uniquement
  createdAt     : timestamp        // backend uniquement

public_profiles/{uid}              // PUBLIC : lecture authentifiée
  username      : string
  firstName     : string
  lastName      : string
  fullName      : string
  totalPoints   : number           // backend uniquement (write false)
  updatedAt     : timestamp        // backend uniquement

users/{uid}/games_history/{entryId}
  gameType          : string   // object_hunt, speed_hunt…
  gameName          : string
  category          : string
  targetLabel       : string   // libellé exact du modèle
  targetDisplayName : string
  attempts          : number
  timeTaken         : number   // secondes
  score             : number
  success           : boolean
  playedAt          : timestamp

users/{uid}/friends/{friendUid}
  friendCode    : string
  addedAt       : timestamp
```

> Le backend (`FirestoreStore`) et CLAUDE.md §5 utilisent **`games_history`**,
> tandis que l'API expose `GET /users/me/history`. `firestore.rules` autorise
> les deux noms (dont `history` comme alias) ; ne pas en introduire d'autre.

Le classement général temps réel lit le miroir public (seule collection
lisible par les autres joueurs) :

```dart
FirebaseFirestore.instance
    .collection('public_profiles')
    .orderBy('totalPoints', descending: true)
    .limit(50);
```

Index : un index mono-champ sur `totalPoints` suffit (créé automatiquement).
Le backend expose aussi `GET /leaderboard` (source de vérité des points).

## 9. Vérifications de bout en bout

1. `flutter pub get`, puis `flutter run` : l'app ne doit plus afficher
   l'indicateur de mode démo.
2. Créer un compte : les documents `users/{uid}` (privé) et
   `public_profiles/{uid}` (public) apparaissent dans Firestore.
3. Se déconnecter, se reconnecter : **auto-login** au redémarrage suivant.
4. Jouer une partie, vérifier `games_history` et `totalPoints` (écrits par le backend).
5. Classement : visible depuis un second compte, mis à jour en temps réel.
6. Backend avec `AUTH_DISABLED=false` : requête sans token → 401 ; avec un ID
   token valide → 200.
7. `git status` : aucun `google-services.json`, aucun JSON de compte de service.
8. `flutter analyze` et `flutter test` restent verts.

## 10. Dépannage

| Symptôme | Cause probable | Solution |
|---|---|---|
| L'app reste en mode démo | `google-services.json` absent ou `Firebase.initializeApp` échoue | vérifier l'emplacement du fichier et les logs du bootstrap |
| `firebase_core` : « No Firebase App '[DEFAULT]' » | initialisation non appelée | vérifier `main.dart` / `firebase_bootstrap.dart` |
| `PERMISSION_DENIED` Firestore | règles non déployées ou utilisateur non connecté | republier `firestore.rules`, vérifier `request.auth` |
| Backend 401 systématique | `AUTH_DISABLED` encore vrai, token expiré, mauvais projet | `AUTH_DISABLED=false`, se reconnecter, vérifier `projectId` |
| Backend ne démarre pas | `FIREBASE_CREDENTIALS` invalide ou fichier absent | chemin absolu correct, compte de service du bon projet |
| Notifications push absentes | FCM non activé / permission refusée | vérifier Android 13 `POST_NOTIFICATIONS`, token FCM |
| `flutterfire configure` échoue | package Android différent | doit être `com.testapp.app_flutter_projet` |

## 11. Sécurité — à ne jamais committer

- `android/app/google-services.json`
- `backend/secrets/`, `firebase-adminsdk*.json`, `serviceAccount*.json`
- fichiers `.env` (garder un `.env.example` sans valeurs)
- clés de signature release (`*.jks`, `*.keystore`) et leurs mots de passe

Ces motifs sont déjà dans `.gitignore`. En cas de fuite d'une clé de compte de
service : la **révoquer** dans la Console Firebase et en générer une nouvelle.
