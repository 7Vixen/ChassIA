from __future__ import annotations

from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.model.classifier import FakeClassifier
from app.services.store import MemoryStore


def _client_with_auth(verifier):
    settings = Settings(auth_disabled=False, store_backend="memory")
    app = create_app(
        settings=settings,
        classifier=FakeClassifier(),
        store=MemoryStore(seed_demo=False),
        token_verifier=verifier,
    )
    return TestClient(app)


def test_dev_mode_default_uid(client):
    response = client.get("/users/me")
    assert response.status_code == 200
    assert response.json()["uid"] == "dev-user"


def test_dev_mode_custom_uid_is_sanitized(client):
    response = client.get(
        "/users/me", headers={"X-Dev-User-Id": "  joueur #1!! "}
    )
    assert response.status_code == 200
    assert response.json()["uid"] == "joueur--1--"


def test_auth_enabled_missing_token_is_401():
    with _client_with_auth(lambda token: {"uid": "firebase-user"}) as client:
        response = client.get("/users/me")
    assert response.status_code == 401
    assert "authorization" in response.json()["detail"].lower()


def test_auth_enabled_wrong_scheme_is_401():
    with _client_with_auth(lambda token: {"uid": "firebase-user"}) as client:
        response = client.get(
            "/users/me", headers={"Authorization": "Basic abc"}
        )
    assert response.status_code == 401
    assert "bearer" in response.json()["detail"].lower()


def test_auth_enabled_invalid_token_is_401():
    def verifier(token):
        raise ValueError("token expiré")

    with _client_with_auth(verifier) as client:
        response = client.get(
            "/users/me", headers={"Authorization": "Bearer expired"}
        )
    assert response.status_code == 401
    assert "invalide" in response.json()["detail"].lower()


def test_auth_enabled_valid_token():
    seen = {}

    def verifier(token):
        seen["token"] = token
        return {"uid": "firebase-user", "email": "x@y.z"}

    with _client_with_auth(verifier) as client:
        response = client.get(
            "/users/me", headers={"Authorization": "Bearer valid-token"}
        )
    assert response.status_code == 200
    assert response.json()["uid"] == "firebase-user"
    assert seen["token"] == "valid-token"


def test_auth_enabled_token_without_uid_is_401():
    with _client_with_auth(lambda token: {"email": "x@y.z"}) as client:
        response = client.get(
            "/users/me", headers={"Authorization": "Bearer weird"}
        )
    assert response.status_code == 401
