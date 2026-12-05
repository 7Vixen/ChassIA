from __future__ import annotations

from datetime import datetime, timedelta, timezone

import pytest

from app.services.store import (
    AlreadyFriends,
    CannotAddSelf,
    FriendCodeNotFound,
    HistoryRecord,
    MemoryStore,
)


def test_demo_users_seeded():
    store = MemoryStore()
    leaderboard = store.leaderboard(limit=10)
    assert len(leaderboard) == 6
    assert leaderboard[0].user.username == "amina"
    assert leaderboard[0].user.total_points == 142
    assert leaderboard[0].rank == 1


def test_ensure_user_autocreates_with_unique_code():
    store = MemoryStore(seed_demo=False)
    first = store.ensure_user("user-1")
    second = store.ensure_user("user-2")

    assert first.uid == "user-1"
    assert first.total_points == 0
    assert len(first.friend_code) == 6
    assert first.friend_code.isupper()
    assert first.friend_code != second.friend_code
    assert store.ensure_user("user-1").friend_code == first.friend_code


def test_update_user():
    store = MemoryStore(seed_demo=False)
    user = store.ensure_user("user-1")
    updated = store.update_user(
        user.uid,
        first_name="Amina",
        last_name="Benali",
        username="amina",
        email="amina@example.com",
    )
    assert updated.first_name == "Amina"
    assert updated.full_name == "Amina Benali"
    assert store.get_user("user-1").username == "amina"


def test_add_points_and_rank():
    store = MemoryStore()
    store.ensure_user("user-1")
    assert store.get_rank("user-1") == 7

    store.add_points("user-1", 143)
    assert store.get_user("user-1").total_points == 143
    assert store.get_rank("user-1") == 1


def test_leaderboard_filter_keeps_global_rank():
    store = MemoryStore()
    rows = store.leaderboard(limit=5, uids={"demo-amina", "demo-sara"})
    assert [row.user.uid for row in rows] == ["demo-amina", "demo-sara"]
    assert [row.rank for row in rows] == [1, 5]


def test_history_idempotent_and_sorted():
    store = MemoryStore(seed_demo=False)
    base = datetime(2026, 12, 5, 10, 0, tzinfo=timezone.utc)

    def entry(entry_id: str, played_at: datetime, score: int) -> HistoryRecord:
        return HistoryRecord(
            id=entry_id,
            game_id="object_hunt",
            game_name="Chasse aux objets",
            category_id="maison",
            target_label="cup",
            target_display_name="Tasse",
            attempts=1,
            time_taken_seconds=12.5,
            score=score,
            success=True,
            played_at=played_at,
        )

    store.add_history("user-1", entry("a", base, 10))
    store.add_history("user-1", entry("b", base + timedelta(hours=1), 20))
    store.add_history("user-1", entry("a", base, 999))  # doublon ignoré

    history = store.list_history("user-1")
    assert [item.id for item in history] == ["b", "a"]
    assert [item.score for item in history] == [20, 10]
    assert len(store.list_history("user-1", limit=1)) == 1


def test_friends_are_bidirectional():
    store = MemoryStore(seed_demo=False)
    alice = store.ensure_user("alice")
    bob = store.ensure_user("bob")

    friend = store.add_friend(alice.uid, bob.friend_code)
    assert friend.uid == bob.uid
    assert bob.uid in store.friend_uids(alice.uid)
    assert alice.uid in store.friend_uids(bob.uid)

    friends = store.list_friends(alice.uid)
    assert [row.user.uid for row in friends] == [bob.uid]


def test_friend_errors():
    store = MemoryStore(seed_demo=False)
    alice = store.ensure_user("alice")
    bob = store.ensure_user("bob")
    store.add_friend(alice.uid, bob.friend_code)

    with pytest.raises(AlreadyFriends):
        store.add_friend(alice.uid, bob.friend_code)
    with pytest.raises(CannotAddSelf):
        store.add_friend(alice.uid, alice.friend_code)
    with pytest.raises(FriendCodeNotFound):
        store.add_friend(alice.uid, "ZZZZZZ")
    with pytest.raises(FriendCodeNotFound):
        store.add_friend(alice.uid, "")
