from __future__ import annotations


def test_health_ok(client):
    response = client.get("/health")
    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "ok"
    assert data["model_loaded"] is True
    assert data["categories_valid"] is True
    assert data["model_id"] == "fake-model"
    assert data["store_backend"] == "memory"
    assert data["games_count"] == 2
    assert data["categories_count"] == 7


def test_model_info(client):
    response = client.get("/model/info")
    assert response.status_code == 200
    data = response.json()
    assert data["model_id"] == "fake-model"
    assert data["num_classes"] == 1000
    assert data["top_k"] == 3
    assert data["confidence_threshold"] == 0.15
    assert data["dataset"] == "ImageNet-1k"


def test_docs_available(client):
    response = client.get("/docs")
    assert response.status_code == 200
    assert "text/html" in response.headers["content-type"]


def test_openapi_contains_contract_paths(client):
    response = client.get("/openapi.json")
    assert response.status_code == 200
    paths = response.json()["paths"]
    for path in (
        "/health",
        "/model/info",
        "/games",
        "/categories",
        "/games/{game_id}/start",
        "/games/{game_id}/skip",
        "/classify",
        "/validate",
        "/results",
        "/users/me",
        "/leaderboard",
        "/friends",
        "/friends/add",
    ):
        assert path in paths
