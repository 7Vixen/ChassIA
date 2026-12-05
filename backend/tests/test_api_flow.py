from __future__ import annotations

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.model.classifier import FakeClassifier, Prediction
from app.services.scoring import compute_speed_bonus
from app.services.store import MemoryStore
from tests.helpers import (
    aim_at_target,
    post_classify,
    post_validate,
    start_session,
)


# ---------------------------------------------------------------------------
# Démarrage de session
# ---------------------------------------------------------------------------
def test_start_session_contract(client, headers):
    data = start_session(client, headers)
    assert data["game_id"] == "object_hunt"
    assert data["category_id"] == "maison"
    assert data["time_limit_seconds"] == 90
    assert data["skips_remaining"] == 2
    assert data["attempts"] == 0
    assert data["started_at"].endswith("Z")
    assert data["expires_at"].endswith("Z")
    target = data["target"]
    assert target["label"]
    assert target["display_name"]
    assert target["difficulty"] in {"easy", "medium", "hard"}
    assert target["base_points"] >= 10
    assert target["potential_points"] > target["base_points"]


def test_start_session_mix_category(client, headers):
    data = start_session(client, headers, category_id="mix")
    assert data["category_id"] == "mix"
    assert data["target"]["label"]


def test_start_unknown_category(client, headers):
    response = client.post(
        "/games/object_hunt/start",
        json={"category_id": "inconnue"},
        headers=headers,
    )
    assert response.status_code == 404
    assert "inconnue" in response.json()["detail"].lower()


def test_start_unknown_game(client, headers):
    response = client.post(
        "/games/does_not_exist/start",
        json={"category_id": "maison"},
        headers=headers,
    )
    assert response.status_code == 404
    assert "jeu inconnu" in response.json()["detail"].lower()


# ---------------------------------------------------------------------------
# Classification
# ---------------------------------------------------------------------------
def test_classify_returns_top_five(client, headers, fake_classifier):
    fake_classifier.predictions = [
        Prediction("coffee mug", 0.87),
        Prediction("cup", 0.06),
        Prediction("plate", 0.03),
        Prediction("vase", 0.02),
        Prediction("pillow", 0.01),
        Prediction("toaster", 0.005),
    ]
    response = post_classify(client, headers)
    assert response.status_code == 200
    data = response.json()
    assert data["model_id"] == "fake-model"
    assert data["top_k"] == 5
    assert len(data["predictions"]) == 5
    assert data["predictions"][0]["label"] == "coffee mug"
    assert data["predictions"][0]["display_name"] == "Mug à café"
    assert data["predictions"][0]["confidence"] == 0.87


def test_classify_rejects_non_image_content_type(client, headers):
    response = post_classify(
        client,
        headers,
        data=b"ceci n'est pas une image",
        filename="notes.txt",
        content_type="text/plain",
    )
    assert response.status_code == 400


def test_classify_rejects_empty_file(client, headers):
    response = post_classify(client, headers, data=b"")
    assert response.status_code == 400


def test_upload_limit(settings):
    limited_settings = Settings(
        auth_disabled=True,
        store_backend="memory",
        max_upload_mb=1,
    )
    app = create_app(
        settings=limited_settings,
        classifier=FakeClassifier(),
        store=MemoryStore(seed_demo=False),
    )
    with TestClient(app) as limited_client:
        response = limited_client.post(
            "/classify",
            files={"file": ("big.jpg", b"x" * (1024 * 1024 + 1), "image/jpeg")},
        )
    assert response.status_code == 413


# ---------------------------------------------------------------------------
# Validation
# ---------------------------------------------------------------------------
def test_validate_success_top3(client, headers, fake_classifier, clock):
    session = start_session(client, headers)
    aim_at_target(fake_classifier, session["target"], confidence=0.9)
    clock.advance(9)

    response = post_validate(client, headers, session["session_id"])
    assert response.status_code == 200
    data = response.json()
    assert data["success"] is True
    assert data["reason"] == "match"
    assert data["attempts"] == 1
    assert data["time_taken_seconds"] == 9.0
    assert data["session_finished"] is True
    assert data["message"]

    base = session["target"]["base_points"]
    expected_bonus = compute_speed_bonus(base, 0.5, 81, 90)
    assert data["base_points"] == base
    assert data["speed_bonus"] == expected_bonus
    assert data["skip_penalty"] == 0
    assert data["points_awarded"] == base + expected_bonus
    assert data["predictions"][0]["label"] == session["target"]["label"]


def test_speed_hunt_target_base_matches_scoring(client, headers, fake_classifier, clock):
    session = start_session(client, headers, game_id="speed_hunt")
    assert session["time_limit_seconds"] == 45
    aim_at_target(fake_classifier, session["target"], confidence=0.9)
    clock.advance(5)

    data = post_validate(client, headers, session["session_id"]).json()
    assert data["success"] is True
    # Les points de base affichés au démarrage incluent le multiplicateur du jeu.
    assert data["base_points"] == session["target"]["base_points"]


def test_validate_fails_when_target_outside_top3(client, headers, fake_classifier, clock):
    session = start_session(client, headers)
    # Labels volontairement hors catégorie "maison" : la cible ne peut pas y être.
    fake_classifier.predictions = [
        Prediction("banana", 0.5),
        Prediction("pizza, pizza pie", 0.3),
        Prediction("tiger, Panthera tigris", 0.1),
        Prediction(session["target"]["label"], 0.09),
    ]
    clock.advance(5)

    response = post_validate(client, headers, session["session_id"])
    assert response.status_code == 200
    data = response.json()
    assert data["success"] is False
    assert data["reason"] == "no_match"
    assert data["points_awarded"] == 0
    assert data["session_finished"] is False


def test_validate_top3_strict_even_with_settings_top_k_5():
    """La validation ignore `settings.top_k` : la 4e prédiction ne compte pas."""
    settings = Settings(
        auth_disabled=True,
        store_backend="memory",
        confidence_threshold=0.15,
        top_k=5,
    )
    fake = FakeClassifier()
    app = create_app(
        settings=settings,
        classifier=fake,
        store=MemoryStore(seed_demo=False),
    )
    headers = {"X-Dev-User-Id": "strict-top3"}
    with TestClient(app) as local_client:
        session = start_session(local_client, headers)
        target = session["target"]["label"]
        fake.predictions = [
            Prediction("banana", 0.5),
            Prediction("pizza, pizza pie", 0.3),
            Prediction("tiger, Panthera tigris", 0.2),
            # Cible correcte mais en 4e position : doit être ignorée.
            Prediction(target, 0.95),
        ]

        response = post_validate(local_client, headers, session["session_id"])
        assert response.status_code == 200
        data = response.json()
        assert data["success"] is False
        assert data["reason"] == "no_match"
        assert len(data["predictions"]) == 3
        assert all(prediction["label"] != target for prediction in data["predictions"])
        # L'inférence et la validation ont bien reçu un top 3 strict.
        assert fake.calls[-1][1] == 3
        assert local_client.get("/model/info").json()["top_k"] == 3


def test_validate_low_confidence_then_retry(client, headers, fake_classifier, clock):
    session = start_session(client, headers)
    aim_at_target(fake_classifier, session["target"], confidence=0.05)
    clock.advance(5)

    first = post_validate(client, headers, session["session_id"]).json()
    assert first["reason"] == "low_confidence"
    assert first["success"] is False
    assert first["attempts"] == 1
    assert first["session_finished"] is False

    aim_at_target(fake_classifier, session["target"], confidence=0.9)
    clock.advance(4)
    second = post_validate(client, headers, session["session_id"]).json()
    assert second["reason"] == "match"
    assert second["attempts"] == 2
    assert second["session_finished"] is True


def test_validate_time_expired(client, headers, fake_classifier, clock):
    session = start_session(client, headers)
    aim_at_target(fake_classifier, session["target"], confidence=0.9)
    clock.advance(93)  # au-delà de 90 s + 2 s de tolérance

    response = post_validate(client, headers, session["session_id"])
    assert response.status_code == 200
    data = response.json()
    assert data["reason"] == "time_expired"
    assert data["success"] is False
    assert data["points_awarded"] == 0
    assert data["session_finished"] is True


def test_validate_anti_replay(client, headers, fake_classifier, clock):
    session = start_session(client, headers)
    aim_at_target(fake_classifier, session["target"], confidence=0.9)
    clock.advance(5)

    first = post_validate(client, headers, session["session_id"]).json()
    assert first["success"] is True

    second = post_validate(client, headers, session["session_id"]).json()
    assert second["success"] is False
    assert second["reason"] == "session_used"
    assert second["points_awarded"] == 0
    assert second["session_finished"] is True


def test_validate_unknown_session(client, headers):
    response = post_validate(client, headers, "unknown-session")
    assert response.status_code == 404


def test_validate_other_user_forbidden(client, headers, fake_classifier):
    session = start_session(client, headers)
    aim_at_target(fake_classifier, session["target"], confidence=0.9)
    response = post_validate(
        client, {"X-Dev-User-Id": "someone-else"}, session["session_id"]
    )
    assert response.status_code == 403


# ---------------------------------------------------------------------------
# Résultats
# ---------------------------------------------------------------------------
def test_results_idempotent_and_points(client, headers, fake_classifier, clock):
    session = start_session(client, headers)
    aim_at_target(fake_classifier, session["target"], confidence=0.9)
    clock.advance(9)
    validation = post_validate(client, headers, session["session_id"]).json()
    assert validation["success"] is True

    first = client.post(
        "/results",
        json={"session_id": session["session_id"]},
        headers=headers,
    )
    assert first.status_code == 200
    first_data = first.json()
    assert first_data["recorded"] is True
    assert first_data["score"] == validation["points_awarded"]
    assert first_data["success"] is True
    assert first_data["total_points"] == validation["points_awarded"]
    assert first_data["rank"] >= 1

    second = client.post(
        "/results",
        json={"session_id": session["session_id"]},
        headers=headers,
    )
    assert second.status_code == 200
    second_data = second.json()
    assert second_data["recorded"] is False
    assert second_data["score"] == first_data["score"]
    assert second_data["total_points"] == first_data["total_points"]

    history = client.get("/users/me/history", headers=headers).json()
    assert len(history["entries"]) == 1
    assert history["entries"][0]["id"] == session["session_id"]
    assert history["entries"][0]["score"] == first_data["score"]


def test_results_abandon_scores_zero(client, headers):
    session = start_session(client, headers)
    response = client.post(
        "/results",
        json={"session_id": session["session_id"]},
        headers=headers,
    )
    assert response.status_code == 200
    data = response.json()
    assert data["recorded"] is True
    assert data["score"] == 0
    assert data["success"] is False
    assert data["total_points"] == 0


def test_results_unknown_session(client, headers):
    response = client.post(
        "/results", json={"session_id": "nope"}, headers=headers
    )
    assert response.status_code == 404


# ---------------------------------------------------------------------------
# Skips
# ---------------------------------------------------------------------------
def test_skip_limits_and_penalty(client, headers):
    session = start_session(client, headers)

    first = client.post(
        "/games/object_hunt/skip",
        json={"session_id": session["session_id"]},
        headers=headers,
    )
    assert first.status_code == 200
    first_data = first.json()
    assert first_data["skips_remaining"] == 1
    assert first_data["skips_used"] == 1
    assert first_data["skip_penalty"] == 5
    assert first_data["target"]["label"] != session["target"]["label"]

    second = client.post(
        "/games/object_hunt/skip",
        json={"session_id": session["session_id"]},
        headers=headers,
    )
    assert second.status_code == 200
    assert second.json()["skip_penalty"] == 10

    third = client.post(
        "/games/object_hunt/skip",
        json={"session_id": session["session_id"]},
        headers=headers,
    )
    assert third.status_code == 409


def test_skip_penalty_applied_to_score(client, headers, fake_classifier, clock):
    session = start_session(client, headers)
    for _ in range(2):
        response = client.post(
            "/games/object_hunt/skip",
            json={"session_id": session["session_id"]},
            headers=headers,
        )
        assert response.status_code == 200
        target = response.json()["target"]

    aim_at_target(fake_classifier, target, confidence=0.9)
    clock.advance(9)
    data = post_validate(client, headers, session["session_id"]).json()
    assert data["success"] is True
    assert data["skip_penalty"] == 10
    expected = max(
        0,
        data["base_points"] + data["speed_bonus"] - data["skip_penalty"],
    )
    assert data["points_awarded"] == expected


def test_skip_other_user_forbidden(client, headers):
    session = start_session(client, headers)
    response = client.post(
        "/games/object_hunt/skip",
        json={"session_id": session["session_id"]},
        headers={"X-Dev-User-Id": "intruder"},
    )
    assert response.status_code == 403


# ---------------------------------------------------------------------------
# Profil et classement
# ---------------------------------------------------------------------------
def test_users_me_autocreate(client, headers):
    response = client.get("/users/me", headers=headers)
    assert response.status_code == 200
    data = response.json()
    assert data["uid"] == "test-user"
    assert data["total_points"] == 0
    assert data["rank"] == 7  # 6 utilisateurs démo + test-user
    assert len(data["friend_code"]) == 6
    assert data["created_at"].endswith("Z")


def test_users_me_update(client, headers):
    payload = {
        "first_name": "Amina",
        "last_name": "Benali",
        "username": "amina",
        "email": "amina@example.com",
    }
    response = client.put("/users/me", json=payload, headers=headers)
    assert response.status_code == 200
    assert response.json()["first_name"] == "Amina"
    assert response.json()["username"] == "amina"

    fetched = client.get("/users/me", headers=headers).json()
    assert fetched["last_name"] == "Benali"
    assert fetched["email"] == "amina@example.com"


def test_users_me_update_empty_rejected(client, headers):
    response = client.put("/users/me", json={}, headers=headers)
    assert response.status_code == 400


def test_users_me_update_ignores_blank_strings(client, headers):
    initial = client.put(
        "/users/me",
        json={"first_name": "Amina", "last_name": "Benali", "username": "amina"},
        headers=headers,
    )
    assert initial.status_code == 200

    response = client.put(
        "/users/me",
        json={"first_name": "   ", "last_name": "  Kaci  ", "username": ""},
        headers=headers,
    )
    assert response.status_code == 200
    data = response.json()
    # Les valeurs vides/blanches ne doivent rien écraser ; les vraies valeurs
    # sont normalisées (trim).
    assert data["first_name"] == "Amina"
    assert data["last_name"] == "Kaci"
    assert data["username"] == "amina"


def test_users_me_update_only_blank_strings_rejected(client, headers):
    response = client.put(
        "/users/me",
        json={"first_name": "   ", "last_name": "", "username": None},
        headers=headers,
    )
    assert response.status_code == 400


def test_users_me_update_keeps_existing_username(client, headers):
    client.put(
        "/users/me",
        json={"first_name": "Amina", "last_name": "Benali", "username": "amina"},
        headers=headers,
    )
    response = client.put(
        "/users/me", json={"last_name": "B."}, headers=headers
    )
    assert response.status_code == 200
    assert response.json()["username"] == "amina"

    fetched = client.get("/users/me", headers=headers).json()
    assert fetched["username"] == "amina"
    assert fetched["first_name"] == "Amina"
    assert fetched["last_name"] == "B."


def test_history_initially_empty(client, headers):
    response = client.get("/users/me/history", headers=headers)
    assert response.status_code == 200
    assert response.json()["entries"] == []


def test_leaderboard_global(client, headers):
    response = client.get("/leaderboard", headers=headers)
    assert response.status_code == 200
    data = response.json()
    assert data["scope"] == "global"
    assert len(data["entries"]) == 7
    assert data["entries"][0]["username"] == "amina"
    assert data["entries"][0]["total_points"] == 142
    assert [entry["rank"] for entry in data["entries"]] == list(range(1, 8))
    me = [entry for entry in data["entries"] if entry["is_me"]]
    assert len(me) == 1
    assert me[0]["uid"] == "test-user"


def test_leaderboard_friends_initially_self_only(client, headers):
    response = client.get("/leaderboard?scope=friends", headers=headers)
    assert response.status_code == 200
    entries = response.json()["entries"]
    assert len(entries) == 1
    assert entries[0]["uid"] == "test-user"
    assert entries[0]["is_me"] is True


def test_leaderboard_invalid_scope(client, headers):
    response = client.get("/leaderboard?scope=monde", headers=headers)
    assert response.status_code == 422


# ---------------------------------------------------------------------------
# Amis
# ---------------------------------------------------------------------------
def test_friends_add_and_list(client, headers):
    response = client.post(
        "/friends/add", json={"friend_code": "K7M2QX"}, headers=headers
    )
    assert response.status_code == 200
    data = response.json()
    assert data["friend"]["username"] == "amina"
    assert data["friend"]["total_points"] == 142

    friends = client.get("/friends", headers=headers).json()["friends"]
    assert len(friends) == 1
    assert friends[0]["uid"] == "demo-amina"

    leaderboard = client.get(
        "/leaderboard?scope=friends", headers=headers
    ).json()["entries"]
    assert len(leaderboard) == 2
    assert {entry["uid"] for entry in leaderboard} == {"test-user", "demo-amina"}


def test_friends_add_duplicate(client, headers):
    client.post("/friends/add", json={"friend_code": "K7M2QX"}, headers=headers)
    response = client.post(
        "/friends/add", json={"friend_code": "K7M2QX"}, headers=headers
    )
    assert response.status_code == 409


def test_friends_add_self(client, headers):
    me = client.get("/users/me", headers=headers).json()
    response = client.post(
        "/friends/add",
        json={"friend_code": me["friend_code"]},
        headers=headers,
    )
    assert response.status_code == 400


def test_friends_add_unknown_code(client, headers):
    response = client.post(
        "/friends/add", json={"friend_code": "ZZZZZZ"}, headers=headers
    )
    assert response.status_code == 404
