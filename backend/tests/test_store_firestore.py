"""FirestoreStore testé avec un faux client Firestore (aucun réseau, aucune clé).

Vérifie le miroir public `public_profiles/{uid}` maintenu dans `ensure_user`,
`update_user` et `add_points`, ainsi que l'absence de champs privés dans ce
miroir.
"""
from __future__ import annotations

from google.cloud.firestore_v1 import Increment

from app.services.store import FirestoreStore


class FakeSnapshot:
    def __init__(self, doc_id: str, data: dict | None) -> None:
        self.id = doc_id
        self._data = data

    @property
    def exists(self) -> bool:
        return self._data is not None

    def to_dict(self) -> dict | None:
        return dict(self._data) if self._data is not None else None


class FakeQuery:
    def __init__(self, snapshots: list[FakeSnapshot]) -> None:
        self._snapshots = snapshots

    def limit(self, count: int) -> "FakeQuery":
        return FakeQuery(self._snapshots[:count])

    def stream(self) -> list[FakeSnapshot]:
        return list(self._snapshots)


class FakeDocument:
    def __init__(self, db: "FakeDb", collection: str, doc_id: str) -> None:
        self._db = db
        self._collection = collection
        self._id = doc_id

    def get(self) -> FakeSnapshot:
        data = self._db.data.get(self._collection, {}).get(self._id)
        return FakeSnapshot(self._id, data)

    def set(self, payload: dict, merge: bool = False) -> None:
        collection = self._db.data.setdefault(self._collection, {})
        if merge:
            collection.setdefault(self._id, {}).update(payload)
        else:
            collection[self._id] = dict(payload)

    def update(self, payload: dict) -> None:
        current = self._db.data.setdefault(self._collection, {}).setdefault(
            self._id, {}
        )
        for key, value in payload.items():
            if isinstance(value, Increment):
                current[key] = int(current.get(key) or 0) + int(value._value)
            else:
                current[key] = value


class FakeCollection:
    def __init__(self, db: "FakeDb", name: str) -> None:
        self._db = db
        self._name = name

    def document(self, doc_id: str) -> FakeDocument:
        return FakeDocument(self._db, self._name, doc_id)

    def where(self, field: str, op: str, value: object) -> FakeQuery:
        assert op == "=="
        docs = self._db.data.get(self._name, {})
        return FakeQuery(
            [
                FakeSnapshot(doc_id, data)
                for doc_id, data in docs.items()
                if data.get(field) == value
            ]
        )


class FakeDb:
    def __init__(self) -> None:
        self.data: dict[str, dict[str, dict]] = {}

    def collection(self, name: str) -> FakeCollection:
        return FakeCollection(self, name)


def _store() -> FirestoreStore:
    return FirestoreStore(client=FakeDb())


def test_ensure_user_creates_private_and_public_documents():
    store = _store()
    store.ensure_user(
        "uid-1",
        first_name="Amina",
        last_name="Benali",
        email="amina@example.com",
        username="amina",
    )

    users = store._db.data["users"]["uid-1"]
    assert users["email"] == "amina@example.com"
    assert len(users["friendCode"]) == 6
    assert users["totalPoints"] == 0

    public = store._db.data["public_profiles"]["uid-1"]
    assert public["username"] == "amina"
    assert public["firstName"] == "Amina"
    assert public["lastName"] == "Benali"
    assert public["fullName"] == "Amina Benali"
    assert public["totalPoints"] == 0
    assert public["updatedAt"] is not None
    # Aucune donnée privée dans le miroir public.
    assert "email" not in public
    assert "friendCode" not in public
    assert "createdAt" not in public


def test_update_user_and_add_points_keep_public_profile_in_sync():
    store = _store()
    store.ensure_user("uid-1", first_name="Amina", username="amina")

    store.update_user(
        "uid-1",
        first_name="Amina",
        last_name="Kaci",
        username="amina2",
    )
    public = store._db.data["public_profiles"]["uid-1"]
    assert public["username"] == "amina2"
    assert public["lastName"] == "Kaci"
    assert public["fullName"] == "Amina Kaci"

    updated = store.add_points("uid-1", 18)
    assert updated.total_points == 18
    users = store._db.data["users"]["uid-1"]
    assert users["totalPoints"] == 18
    assert store._db.data["public_profiles"]["uid-1"]["totalPoints"] == 18


def test_ensure_user_refreshes_existing_public_profile():
    store = _store()
    store.ensure_user("uid-1", username="amina")
    store._db.data["public_profiles"]["uid-1"]["totalPoints"] = 999

    store.ensure_user("uid-1")

    assert store._db.data["public_profiles"]["uid-1"]["totalPoints"] == 0
