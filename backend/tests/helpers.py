"""Petits helpers partagés par les tests d'API."""
from __future__ import annotations

from app.model.classifier import FakeClassifier, Prediction

IMAGE_BYTES = b"\xff\xd8\xff\xe0chassia-fake-jpeg"


def start_session(
    client,
    headers: dict[str, str],
    game_id: str = "object_hunt",
    category_id: str = "maison",
):
    response = client.post(
        f"/games/{game_id}/start",
        json={"category_id": category_id},
        headers=headers,
    )
    assert response.status_code == 200, response.text
    return response.json()


def post_validate(
    client,
    headers: dict[str, str],
    session_id: str,
    data: bytes = IMAGE_BYTES,
    filename: str = "photo.jpg",
    content_type: str = "image/jpeg",
):
    return client.post(
        "/validate",
        headers=headers,
        data={"session_id": session_id},
        files={"file": (filename, data, content_type)},
    )


def post_classify(
    client,
    headers: dict[str, str],
    data: bytes = IMAGE_BYTES,
    filename: str = "photo.jpg",
    content_type: str = "image/jpeg",
):
    return client.post(
        "/classify",
        headers=headers,
        files={"file": (filename, data, content_type)},
    )


def aim_at_target(
    fake: FakeClassifier,
    target: dict,
    confidence: float = 0.9,
    extra: list[Prediction] | None = None,
) -> None:
    predictions = [Prediction(label=target["label"], confidence=confidence)]
    if extra:
        predictions.extend(extra)
    fake.predictions = predictions
