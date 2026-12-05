from __future__ import annotations

import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parents[1]
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app
from app.model.classifier import FakeClassifier, Prediction
from app.services.store import MemoryStore


class MutableClock:
    """Horloge contrôlable pour tester l'expiration des sessions."""

    def __init__(self, start: datetime | None = None) -> None:
        self.current = start or datetime(
            2026, 12, 5, 12, 0, 0, tzinfo=timezone.utc
        )

    def __call__(self) -> datetime:
        return self.current

    def advance(self, seconds: float) -> datetime:
        self.current = self.current + timedelta(seconds=seconds)
        return self.current

    def set(self, value: datetime) -> None:
        self.current = value


@pytest.fixture
def clock() -> MutableClock:
    return MutableClock()


@pytest.fixture
def fake_classifier() -> FakeClassifier:
    return FakeClassifier(
        [Prediction(label="coffee mug", confidence=0.9)]
    )


@pytest.fixture
def memory_store() -> MemoryStore:
    return MemoryStore()


@pytest.fixture
def settings() -> Settings:
    return Settings(
        auth_disabled=True,
        store_backend="memory",
        confidence_threshold=0.15,
        top_k=3,
        max_upload_mb=10,
    )


@pytest.fixture
def app(settings, fake_classifier, memory_store, clock):
    return create_app(
        settings=settings,
        classifier=fake_classifier,
        store=memory_store,
        clock=clock,
    )


@pytest.fixture
def client(app):
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture
def headers() -> dict[str, str]:
    return {"X-Dev-User-Id": "test-user"}
