"""Persistance des utilisateurs, historiques et amis.

Deux implémentations derrière le même `Store` Protocol :

- `MemoryStore` : en mémoire, thread-safe, utilisateurs démo seedés pour un
  classement vivant. C'est le backend par défaut en dev/démo et dans les tests.
- `FirestoreStore` : Firebase Firestore, schéma camelCase de `CLAUDE.md` §5.
  Firebase n'est jamais requis pour lancer les tests.

Sécurité Firestore : `users/{uid}` reste privé (email, code ami, identité) et
est lisible uniquement par son propriétaire. Un document miroir public
`public_profiles/{uid}` (username, prénom, nom, nom complet, totalPoints,
updatedAt) est maintenu par le backend (Admin SDK) pour le classement temps
réel des clients authentifiés. `public_profiles` est en lecture seule côté
client.

Le score est toujours calculé côté serveur : le store ne fait que persister.
"""
from __future__ import annotations

import re
import secrets
import threading
from dataclasses import dataclass, replace
from datetime import datetime, timezone
from typing import Any, Protocol, runtime_checkable

# Alphabet sans caractères ambigus (pas de O/0, I/1).
_FRIEND_CODE_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
_FRIEND_CODE_LENGTH = 6


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


# ---------------------------------------------------------------------------
# Exceptions métier
# ---------------------------------------------------------------------------
class StoreError(Exception):
    """Erreur de persistance ou d'amis."""


class FriendCodeNotFound(StoreError):
    def __init__(self, code: str) -> None:
        self.code = code
        super().__init__(f"Aucun joueur avec le code ami {code!r}.")


class AlreadyFriends(StoreError):
    def __init__(self) -> None:
        super().__init__("Ce joueur est déjà dans tes amis.")


class CannotAddSelf(StoreError):
    def __init__(self) -> None:
        super().__init__("Impossible de s'ajouter soi-même.")


# ---------------------------------------------------------------------------
# Modèles
# ---------------------------------------------------------------------------
@dataclass(frozen=True)
class UserRecord:
    uid: str
    first_name: str = ""
    last_name: str = ""
    email: str = ""
    username: str = ""
    friend_code: str = ""
    total_points: int = 0
    created_at: datetime = None  # type: ignore[assignment]

    def __post_init__(self) -> None:
        if self.created_at is None:
            object.__setattr__(self, "created_at", _utcnow())

    @property
    def full_name(self) -> str:
        name = f"{self.first_name} {self.last_name}".strip()
        return name or self.username or self.uid


@dataclass(frozen=True)
class HistoryRecord:
    id: str
    game_id: str
    game_name: str
    category_id: str
    target_label: str
    target_display_name: str | None
    attempts: int
    time_taken_seconds: float
    score: int
    success: bool
    played_at: datetime


@dataclass(frozen=True)
class RankedUser:
    user: UserRecord
    rank: int


# ---------------------------------------------------------------------------
# Contrat
# ---------------------------------------------------------------------------
@runtime_checkable
class Store(Protocol):
    def get_user(self, uid: str) -> UserRecord | None: ...

    def ensure_user(
        self,
        uid: str,
        *,
        first_name: str = "",
        last_name: str = "",
        email: str = "",
        username: str = "",
    ) -> UserRecord: ...

    def update_user(self, uid: str, **fields: Any) -> UserRecord: ...

    def add_points(self, uid: str, points: int) -> UserRecord: ...

    def add_history(self, uid: str, entry: HistoryRecord) -> None: ...

    def list_history(self, uid: str, limit: int = 50) -> list[HistoryRecord]: ...

    def leaderboard(
        self, limit: int = 50, uids: set[str] | None = None
    ) -> list[RankedUser]: ...

    def get_rank(self, uid: str) -> int: ...

    def friend_uids(self, uid: str) -> set[str]: ...

    def list_friends(self, uid: str) -> list[RankedUser]: ...

    def add_friend(self, uid: str, friend_code: str) -> UserRecord: ...


# ---------------------------------------------------------------------------
# Mémoire
# ---------------------------------------------------------------------------
_DEMO_USERS: tuple[tuple[str, str, str, str, str, str, int], ...] = (
    ("demo-amina", "Amina", "Benali", "amina", "amina@chassia.demo", "K7M2QX", 142),
    ("demo-yacine", "Yacine", "Kaci", "yacine", "yacine@chassia.demo", "P4R8TN", 120),
    ("demo-lina", "Lina", "Haddad", "lina", "lina@chassia.demo", "B9W3ZR", 96),
    ("demo-karim", "Karim", "Meziane", "karim", "karim@chassia.demo", "H6N4VC", 73),
    ("demo-sara", "Sara", "Bouzid", "sara", "sara@chassia.demo", "T2X9LM", 51),
    ("demo-mehdi", "Mehdi", "Cherif", "mehdi", "mehdi@chassia.demo", "F5J7QK", 24),
)


class MemoryStore:
    """Store en mémoire, protégé par un verrou réentrant."""

    def __init__(self, seed_demo: bool = True) -> None:
        self._lock = threading.RLock()
        self._users: dict[str, UserRecord] = {}
        self._codes: dict[str, str] = {}
        self._history: dict[str, dict[str, HistoryRecord]] = {}
        self._friends: dict[str, set[str]] = {}
        if seed_demo:
            self._seed_demo()

    # --- Seed ------------------------------------------------------------
    def _seed_demo(self) -> None:
        base = datetime(2026, 1, 1, tzinfo=timezone.utc)
        with self._lock:
            for index, (
                uid,
                first_name,
                last_name,
                username,
                email,
                friend_code,
                points,
            ) in enumerate(_DEMO_USERS):
                record = UserRecord(
                    uid=uid,
                    first_name=first_name,
                    last_name=last_name,
                    email=email,
                    username=username,
                    friend_code=friend_code,
                    total_points=points,
                    created_at=base.replace(hour=index),
                )
                self._users[uid] = record
                self._codes[friend_code] = uid
                self._friends[uid] = set()

    # --- Utilitaires -----------------------------------------------------
    @staticmethod
    def _copy(user: UserRecord) -> UserRecord:
        return replace(user)

    def _generate_code_locked(self) -> str:
        while True:
            code = "".join(
                secrets.choice(_FRIEND_CODE_ALPHABET)
                for _ in range(_FRIEND_CODE_LENGTH)
            )
            if code not in self._codes:
                return code

    def _default_username(self, uid: str) -> str:
        cleaned = re.sub(r"[^A-Za-z0-9_.-]", "", uid or "")[:32]
        return cleaned or "joueur"

    def _ensure_locked(self, uid: str, **defaults: str) -> UserRecord:
        existing = self._users.get(uid)
        if existing is not None:
            return existing

        friend_code = self._generate_code_locked()
        record = UserRecord(
            uid=uid,
            first_name=(defaults.get("first_name") or "Joueur").strip(),
            last_name=(defaults.get("last_name") or "").strip(),
            email=(defaults.get("email") or "").strip(),
            username=(defaults.get("username") or self._default_username(uid)).strip(),
            friend_code=friend_code,
            total_points=0,
            created_at=_utcnow(),
        )
        self._users[uid] = record
        self._codes[friend_code] = uid
        self._friends.setdefault(uid, set())
        self._history.setdefault(uid, {})
        return record

    def _ranked_locked(self) -> list[tuple[UserRecord, int]]:
        ordered = sorted(
            self._users.values(),
            key=lambda user: (-user.total_points, user.created_at, user.uid),
        )
        return [(user, index + 1) for index, user in enumerate(ordered)]

    # --- Utilisateurs ----------------------------------------------------
    def get_user(self, uid: str) -> UserRecord | None:
        with self._lock:
            user = self._users.get(uid)
            return self._copy(user) if user is not None else None

    def ensure_user(
        self,
        uid: str,
        *,
        first_name: str = "",
        last_name: str = "",
        email: str = "",
        username: str = "",
    ) -> UserRecord:
        with self._lock:
            user = self._ensure_locked(
                uid,
                first_name=first_name,
                last_name=last_name,
                email=email,
                username=username,
            )
            return self._copy(user)

    def update_user(self, uid: str, **fields: Any) -> UserRecord:
        with self._lock:
            user = self._ensure_locked(uid)
            updates = {
                key: str(value).strip()
                for key, value in fields.items()
                if key
                in {"first_name", "last_name", "email", "username"}
                and value is not None
            }
            if updates:
                user = replace(user, **updates)
                self._users[uid] = user
            return self._copy(user)

    def add_points(self, uid: str, points: int) -> UserRecord:
        with self._lock:
            user = self._ensure_locked(uid)
            total = max(0, int(user.total_points) + int(points))
            updated = replace(user, total_points=total)
            self._users[uid] = updated
            return self._copy(updated)

    # --- Historique ------------------------------------------------------
    def add_history(self, uid: str, entry: HistoryRecord) -> None:
        with self._lock:
            self._ensure_locked(uid)
            history = self._history.setdefault(uid, {})
            # Idempotent : une session = une entrée d'historique.
            history.setdefault(entry.id, entry)

    def list_history(self, uid: str, limit: int = 50) -> list[HistoryRecord]:
        with self._lock:
            self._ensure_locked(uid)
            entries = list(self._history.get(uid, {}).values())
            entries.sort(key=lambda entry: entry.played_at, reverse=True)
            return entries[: max(1, int(limit))]

    # --- Classement ------------------------------------------------------
    def leaderboard(
        self, limit: int = 50, uids: set[str] | None = None
    ) -> list[RankedUser]:
        with self._lock:
            ranked = self._ranked_locked()
            if uids is not None:
                ranked = [(user, rank) for user, rank in ranked if user.uid in uids]
            return [
                RankedUser(user=self._copy(user), rank=rank)
                for user, rank in ranked[: max(1, int(limit))]
            ]

    def get_rank(self, uid: str) -> int:
        with self._lock:
            self._ensure_locked(uid)
            for user, rank in self._ranked_locked():
                if user.uid == uid:
                    return rank
            return len(self._users) + 1

    # --- Amis ------------------------------------------------------------
    def friend_uids(self, uid: str) -> set[str]:
        with self._lock:
            self._ensure_locked(uid)
            return set(self._friends.get(uid, set()))

    def list_friends(self, uid: str) -> list[RankedUser]:
        with self._lock:
            self._ensure_locked(uid)
            friend_ids = self._friends.get(uid, set())
            ranks = {user.uid: rank for user, rank in self._ranked_locked()}
            friends = [
                RankedUser(user=self._copy(self._users[friend_uid]),
                           rank=ranks.get(friend_uid, 0))
                for friend_uid in friend_ids
                if friend_uid in self._users
            ]
            friends.sort(key=lambda item: (-item.user.total_points, item.rank))
            return friends

    def add_friend(self, uid: str, friend_code: str) -> UserRecord:
        code = (friend_code or "").strip().upper()
        with self._lock:
            me = self._ensure_locked(uid)
            if not code:
                raise FriendCodeNotFound(code)
            if code == me.friend_code:
                raise CannotAddSelf()
            friend_uid = self._codes.get(code)
            if friend_uid is None:
                raise FriendCodeNotFound(code)
            if friend_uid == uid:
                raise CannotAddSelf()
            friends = self._friends.setdefault(uid, set())
            if friend_uid in friends:
                raise AlreadyFriends()
            friends.add(friend_uid)
            self._friends.setdefault(friend_uid, set()).add(uid)
            return self._copy(self._users[friend_uid])


# ---------------------------------------------------------------------------
# Firestore
# ---------------------------------------------------------------------------
class FirestoreStore:
    """Store Firebase Firestore (schéma camelCase de `CLAUDE.md` §5).

    Import et client initialisés paresseusement : les tests et le mode démo
    n'ont jamais besoin de Firebase.
    """

    _FIELD_MAP = {
        "first_name": "firstName",
        "last_name": "lastName",
        "email": "email",
        "username": "username",
    }

    def __init__(self, client: Any | None = None) -> None:
        try:
            from firebase_admin import firestore
            from google.cloud.firestore_v1 import Increment
        except ImportError as exc:  # pragma: no cover - dépendance runtime
            raise RuntimeError(
                "firebase-admin est requis pour STORE_BACKEND=firestore. "
                "Installez backend/requirements.txt."
            ) from exc

        self._firestore = firestore
        self._Increment = Increment
        self._db = client if client is not None else firestore.client()
        self._users = self._db.collection("users")
        # Miroir public (classement) — écrit uniquement par l'Admin SDK.
        self._public_profiles = self._db.collection("public_profiles")

    # --- Utilitaires -----------------------------------------------------
    @staticmethod
    def _new_code() -> str:
        return "".join(
            secrets.choice(_FRIEND_CODE_ALPHABET)
            for _ in range(_FRIEND_CODE_LENGTH)
        )

    @staticmethod
    def _as_datetime(value: Any) -> datetime:
        if isinstance(value, datetime):
            if value.tzinfo is None:
                return value.replace(tzinfo=timezone.utc)
            return value
        if hasattr(value, "timestamp"):
            try:
                return datetime.fromtimestamp(value.timestamp(), tz=timezone.utc)
            except (TypeError, ValueError, OSError):
                pass
        return _utcnow()

    def _user_from_doc(self, doc: Any) -> UserRecord:
        data = doc.to_dict() or {}
        return UserRecord(
            uid=doc.id,
            first_name=str(data.get("firstName") or ""),
            last_name=str(data.get("lastName") or ""),
            email=str(data.get("email") or ""),
            username=str(data.get("username") or ""),
            friend_code=str(data.get("friendCode") or ""),
            total_points=int(data.get("totalPoints") or 0),
            created_at=self._as_datetime(data.get("createdAt")),
        )

    def _unique_code(self) -> str:
        for _ in range(32):
            code = self._new_code()
            existing = list(
                self._users.where("friendCode", "==", code).limit(1).stream()
            )
            if not existing:
                return code
        raise RuntimeError("Impossible de générer un code ami unique.")

    def _user_ref(self, uid: str) -> Any:
        return self._users.document(uid)

    def _sync_public_profile(self, user: UserRecord) -> None:
        """Crée/met à jour le miroir public `public_profiles/{uid}`.

        Seuls des champs non sensibles y figurent : le classement peut ainsi
        être lu par tout utilisateur authentifié sans exposer `email`,
        `friendCode` ni `createdAt`.
        """
        self._public_profiles.document(user.uid).set(
            {
                "username": user.username,
                "firstName": user.first_name,
                "lastName": user.last_name,
                "fullName": user.full_name,
                "totalPoints": int(user.total_points),
                "updatedAt": _utcnow(),
            },
            merge=True,
        )

    def _ensure_ref(self, uid: str, defaults: dict[str, str] | None = None) -> str:
        reference = self._user_ref(uid)
        snapshot = reference.get()
        if snapshot.exists:
            data = snapshot.to_dict() or {}
            return str(data.get("friendCode") or "")
        defaults = defaults or {}
        code = self._unique_code()
        username = (
            defaults.get("username")
            or re.sub(r"[^A-Za-z0-9_.-]", "", uid or "")[:32]
            or "joueur"
        )
        reference.set(
            {
                "firstName": (defaults.get("first_name") or "Joueur").strip(),
                "lastName": (defaults.get("last_name") or "").strip(),
                "email": (defaults.get("email") or "").strip(),
                "username": username,
                "friendCode": code,
                "totalPoints": 0,
                "createdAt": _utcnow(),
            },
            merge=True,
        )
        return code

    # --- Utilisateurs ----------------------------------------------------
    def get_user(self, uid: str) -> UserRecord | None:
        snapshot = self._user_ref(uid).get()
        if not snapshot.exists:
            return None
        return self._user_from_doc(snapshot)

    def ensure_user(
        self,
        uid: str,
        *,
        first_name: str = "",
        last_name: str = "",
        email: str = "",
        username: str = "",
    ) -> UserRecord:
        self._ensure_ref(
            uid,
            {
                "first_name": first_name,
                "last_name": last_name,
                "email": email,
                "username": username,
            },
        )
        user = self.get_user(uid)
        if user is None:  # pragma: no cover - course improbable
            raise StoreError(f"Utilisateur introuvable après création : {uid}")
        self._sync_public_profile(user)
        return user

    def update_user(self, uid: str, **fields: Any) -> UserRecord:
        self._ensure_ref(uid)
        payload = {
            self._FIELD_MAP[key]: str(value).strip()
            for key, value in fields.items()
            if key in self._FIELD_MAP and value is not None
        }
        if payload:
            self._user_ref(uid).set(payload, merge=True)
        user = self.get_user(uid)
        if user is None:  # pragma: no cover
            raise StoreError(f"Utilisateur introuvable : {uid}")
        self._sync_public_profile(user)
        return user

    def add_points(self, uid: str, points: int) -> UserRecord:
        self._ensure_ref(uid)
        if points:
            self._user_ref(uid).update(
                {"totalPoints": self._Increment(int(points))}
            )
        user = self.get_user(uid)
        if user is None:  # pragma: no cover
            raise StoreError(f"Utilisateur introuvable : {uid}")
        self._sync_public_profile(user)
        return user

    # --- Historique ------------------------------------------------------
    def add_history(self, uid: str, entry: HistoryRecord) -> None:
        self._ensure_ref(uid)
        self._user_ref(uid).collection("games_history").document(entry.id).set(
            {
                "gameType": entry.game_id,
                "gameName": entry.game_name,
                "category": entry.category_id,
                "targetLabel": entry.target_label,
                "targetDisplayName": entry.target_display_name,
                "attempts": entry.attempts,
                "timeTaken": entry.time_taken_seconds,
                "score": entry.score,
                "success": entry.success,
                "playedAt": entry.played_at,
            }
        )

    def list_history(self, uid: str, limit: int = 50) -> list[HistoryRecord]:
        self._ensure_ref(uid)
        query = (
            self._user_ref(uid)
            .collection("games_history")
            .order_by("playedAt", direction="DESCENDING")
            .limit(max(1, int(limit)))
        )
        entries: list[HistoryRecord] = []
        for doc in query.stream():
            data = doc.to_dict() or {}
            entries.append(
                HistoryRecord(
                    id=doc.id,
                    game_id=str(data.get("gameType") or ""),
                    game_name=str(data.get("gameName") or ""),
                    category_id=str(data.get("category") or ""),
                    target_label=str(data.get("targetLabel") or ""),
                    target_display_name=data.get("targetDisplayName"),
                    attempts=int(data.get("attempts") or 0),
                    time_taken_seconds=float(data.get("timeTaken") or 0.0),
                    score=int(data.get("score") or 0),
                    success=bool(data.get("success")),
                    played_at=self._as_datetime(data.get("playedAt")),
                )
            )
        return entries

    # --- Classement ------------------------------------------------------
    def _ranked(self) -> list[tuple[UserRecord, int]]:
        ordered = self._users.order_by(
            "totalPoints", direction="DESCENDING"
        ).stream()
        return [
            (self._user_from_doc(doc), index + 1)
            for index, doc in enumerate(ordered)
        ]

    def leaderboard(
        self, limit: int = 50, uids: set[str] | None = None
    ) -> list[RankedUser]:
        ranked = self._ranked()
        if uids is not None:
            ranked = [(user, rank) for user, rank in ranked if user.uid in uids]
        return [
            RankedUser(user=user, rank=rank)
            for user, rank in ranked[: max(1, int(limit))]
        ]

    def get_rank(self, uid: str) -> int:
        self._ensure_ref(uid)
        for user, rank in self._ranked():
            if user.uid == uid:
                return rank
        return len(self._ranked()) + 1

    # --- Amis ------------------------------------------------------------
    def friend_uids(self, uid: str) -> set[str]:
        self._ensure_ref(uid)
        return {
            doc.id
            for doc in self._user_ref(uid).collection("friends").stream()
        }

    def list_friends(self, uid: str) -> list[RankedUser]:
        self._ensure_ref(uid)
        ranks = {user.uid: rank for user, rank in self._ranked()}
        friends: list[RankedUser] = []
        for friend_uid in self.friend_uids(uid):
            snapshot = self._user_ref(friend_uid).get()
            if not snapshot.exists:
                continue
            friends.append(
                RankedUser(
                    user=self._user_from_doc(snapshot),
                    rank=ranks.get(friend_uid, 0),
                )
            )
        friends.sort(key=lambda item: (-item.user.total_points, item.rank))
        return friends

    def add_friend(self, uid: str, friend_code: str) -> UserRecord:
        code = (friend_code or "").strip().upper()
        me = self.ensure_user(uid)
        if not code:
            raise FriendCodeNotFound(code)
        if code == me.friend_code:
            raise CannotAddSelf()

        matches = list(
            self._users.where("friendCode", "==", code).limit(1).stream()
        )
        if not matches:
            raise FriendCodeNotFound(code)

        friend_snapshot = matches[0]
        if friend_snapshot.id == uid:
            raise CannotAddSelf()

        friend_ref = self._user_ref(uid).collection("friends").document(
            friend_snapshot.id
        )
        if friend_ref.get().exists:
            raise AlreadyFriends()

        now = _utcnow()
        batch = self._db.batch()
        batch.set(
            friend_ref,
            {"friendCode": code, "addedAt": now},
        )
        batch.set(
            self._user_ref(friend_snapshot.id)
            .collection("friends")
            .document(uid),
            {"friendCode": me.friend_code, "addedAt": now},
        )
        batch.commit()
        return self._user_from_doc(friend_snapshot)
