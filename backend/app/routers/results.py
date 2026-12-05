"""POST /results — enregistrement idempotent d'une partie terminée."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException

from ..dependencies import get_catalog, get_sessions, get_store
from ..schemas import ResultsRequest, ResultsResponse
from ..security import get_current_user
from ..services.catalog import Catalog
from ..services.sessions import (
    SessionForbidden,
    SessionManager,
    SessionNotFound,
    utcnow,
)
from ..services.store import HistoryRecord, Store

router = APIRouter(tags=["résultats"])


@router.post("/results", response_model=ResultsResponse)
def record_result(
    payload: ResultsRequest,
    uid: str = Depends(get_current_user),
    sessions: SessionManager = Depends(get_sessions),
    store: Store = Depends(get_store),
    catalog: Catalog = Depends(get_catalog),
) -> ResultsResponse:
    try:
        outcome = sessions.record_result(uid, payload.session_id)
    except SessionNotFound as exc:
        raise HTTPException(status_code=404, detail="Session inconnue.") from exc
    except SessionForbidden as exc:
        raise HTTPException(
            status_code=403, detail="Cette session appartient à un autre joueur."
        ) from exc

    session = outcome.session

    if outcome.recorded:
        # Un succès = points mémorisés ; abandon/expiration = 0.
        user = store.add_points(uid, session.score)
        game = catalog.get_game(session.game_id)
        entry = HistoryRecord(
            id=session.session_id,
            game_id=session.game_id,
            game_name=game.name if game is not None else session.game_id,
            category_id=session.category_id,
            target_label=session.target.label,
            target_display_name=session.target.display_name,
            attempts=session.attempts,
            time_taken_seconds=session.time_taken_seconds,
            score=session.score,
            success=session.success,
            played_at=session.completed_at or utcnow(),
        )
        store.add_history(uid, entry)
    else:
        user = store.ensure_user(uid)

    rank = store.get_rank(uid)
    return ResultsResponse(
        recorded=outcome.recorded,
        score=session.score,
        total_points=user.total_points,
        rank=rank,
        success=session.success,
    )
