from __future__ import annotations

import random
import uuid
from pathlib import Path

import pytest

from app.model.classifier import Prediction
from app.services.catalog import Catalog
from app.services.sessions import (
    SessionExpired,
    SessionManager,
    SessionUsed,
    SkipLimitReached,
)

BACKEND_DIR = Path(__file__).resolve().parents[1]


@pytest.fixture
def catalog() -> Catalog:
    return Catalog.load(BACKEND_DIR / "config")


@pytest.fixture
def manager(catalog, clock) -> SessionManager:
    return SessionManager(
        catalog,
        clock=clock,
        retention_seconds=10,
        expiry_tolerance_seconds=2.0,
        rng=random.Random(1),
    )


def _start(manager: SessionManager, catalog: Catalog, category_id: str = "maison"):
    return manager.start(
        "user-1",
        catalog.get_game("object_hunt"),
        catalog.get_category(category_id),
    )


def test_start_session_fields(manager, catalog, clock):
    session = _start(manager, catalog)
    assert str(uuid.UUID(session.session_id)) == session.session_id
    assert session.uid == "user-1"
    assert session.game_id == "object_hunt"
    assert session.category_id == "maison"
    assert session.time_limit_seconds == 90
    assert session.skips_remaining == 2
    assert session.skips_used == 0
    assert session.attempts == 0
    assert session.completed is False
    assert session.recorded is False
    assert (session.expires_at - session.started_at).total_seconds() == 90
    assert session.target.label in catalog.get_category("maison").classes


def test_skip_changes_target_and_decrements(manager, catalog):
    session = _start(manager, catalog)
    old_label = session.target.label
    skipped = manager.skip("user-1", session.session_id)
    assert skipped.skips_remaining == 1
    assert skipped.skips_used == 1
    assert skipped.target.label != old_label
    assert skipped.session_id == session.session_id


def test_skip_limit(manager, catalog):
    session = _start(manager, catalog)
    manager.skip("user-1", session.session_id)
    manager.skip("user-1", session.session_id)
    with pytest.raises(SkipLimitReached):
        manager.skip("user-1", session.session_id)


def test_expiration_tolerance(manager, catalog, clock):
    session = _start(manager, catalog)
    clock.advance(91.5)  # 1,5 s après expiration : tolérance de 2 s
    state = manager.get_attempt_state("user-1", session.session_id)
    assert state.attempts == 0

    clock.advance(1.0)  # 92,5 s : au-delà de la tolérance
    with pytest.raises(SessionExpired):
        manager.get_attempt_state("user-1", session.session_id)


def test_success_then_anti_replay(manager, catalog, clock):
    session = _start(manager, catalog)
    clock.advance(9)
    outcome = manager.record_attempt(
        "user-1",
        session.session_id,
        [Prediction(label=session.target.label, confidence=0.9)],
        catalog.get_game("object_hunt"),
        confidence_threshold=0.15,
        top_k=3,
    )
    assert outcome.success is True
    assert outcome.reason == "match"
    assert outcome.attempts == 1
    assert outcome.time_taken_seconds == 9.0
    assert outcome.points_awarded > 0
    assert outcome.session_finished is True

    replay = manager.record_attempt(
        "user-1",
        session.session_id,
        [Prediction(label=session.target.label, confidence=0.99)],
        catalog.get_game("object_hunt"),
        confidence_threshold=0.15,
        top_k=3,
    )
    assert replay.reason == "session_used"
    assert replay.success is False
    assert replay.points_awarded == 0

    with pytest.raises(SessionUsed):
        manager.get_attempt_state("user-1", session.session_id)


def test_failed_attempts_remain_possible(manager, catalog, clock):
    session = _start(manager, catalog)
    game = catalog.get_game("object_hunt")

    first = manager.record_attempt(
        "user-1",
        session.session_id,
        [Prediction(label="something else", confidence=0.99)],
        game,
        confidence_threshold=0.15,
    )
    assert first.reason == "no_match"
    assert first.success is False
    assert first.session_finished is False

    clock.advance(5)
    second = manager.record_attempt(
        "user-1",
        session.session_id,
        [Prediction(label=session.target.label, confidence=0.9)],
        game,
        confidence_threshold=0.15,
    )
    assert second.success is True
    assert second.attempts == 2


def test_low_confidence(manager, catalog):
    session = _start(manager, catalog)
    outcome = manager.record_attempt(
        "user-1",
        session.session_id,
        [Prediction(label=session.target.label, confidence=0.05)],
        catalog.get_game("object_hunt"),
        confidence_threshold=0.15,
    )
    assert outcome.reason == "low_confidence"
    assert outcome.success is False
    assert outcome.points_awarded == 0


def test_record_result_idempotent(manager, catalog, clock):
    session = _start(manager, catalog)
    clock.advance(9)
    manager.record_attempt(
        "user-1",
        session.session_id,
        [Prediction(label=session.target.label, confidence=0.9)],
        catalog.get_game("object_hunt"),
        confidence_threshold=0.15,
    )
    first = manager.record_result("user-1", session.session_id)
    assert first.recorded is True
    assert first.session.score > 0
    assert first.session.success is True

    second = manager.record_result("user-1", session.session_id)
    assert second.recorded is False
    assert second.session.score == first.session.score


def test_record_result_abandon_scores_zero(manager, catalog):
    session = _start(manager, catalog)
    outcome = manager.record_result("user-1", session.session_id)
    assert outcome.recorded is True
    assert outcome.session.score == 0
    assert outcome.session.success is False


def test_cleanup_purges_stale_sessions(manager, catalog, clock):
    _start(manager, catalog)
    assert len(manager) == 1
    clock.advance(90 + 10 + 1)  # expiration + retention
    assert manager.cleanup() == 1
    assert len(manager) == 0


def test_other_user_cannot_touch_session(manager, catalog):
    from app.services.sessions import SessionForbidden

    session = _start(manager, catalog)
    with pytest.raises(SessionForbidden):
        manager.get("user-2", session.session_id)
