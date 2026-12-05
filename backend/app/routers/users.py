"""Profil et historique du joueur authentifié."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException, Query

from ..dependencies import get_store
from ..schemas import (
    HistoryEntryOut,
    HistoryResponse,
    UserProfileResponse,
    UserUpdateRequest,
)
from ..security import get_current_user
from ..services.sessions import to_iso_z
from ..services.store import HistoryRecord, Store, UserRecord

router = APIRouter(tags=["utilisateurs"])


def _profile(user: UserRecord, rank: int) -> UserProfileResponse:
    return UserProfileResponse(
        uid=user.uid,
        first_name=user.first_name,
        last_name=user.last_name,
        username=user.username,
        email=user.email,
        friend_code=user.friend_code,
        total_points=user.total_points,
        rank=rank,
        created_at=to_iso_z(user.created_at),
    )


def _history_entry(entry: HistoryRecord) -> HistoryEntryOut:
    return HistoryEntryOut(
        id=entry.id,
        game_id=entry.game_id,
        game_name=entry.game_name,
        category_id=entry.category_id,
        target_label=entry.target_label,
        target_display_name=entry.target_display_name,
        attempts=entry.attempts,
        time_taken_seconds=entry.time_taken_seconds,
        score=entry.score,
        success=entry.success,
        played_at=to_iso_z(entry.played_at),
    )


@router.get("/users/me", response_model=UserProfileResponse)
def get_me(
    uid: str = Depends(get_current_user),
    store: Store = Depends(get_store),
) -> UserProfileResponse:
    user = store.ensure_user(uid)  # auto-création au premier appel
    return _profile(user, store.get_rank(uid))


@router.put("/users/me", response_model=UserProfileResponse)
def update_me(
    payload: UserUpdateRequest,
    uid: str = Depends(get_current_user),
    store: Store = Depends(get_store),
) -> UserProfileResponse:
    # Seuls les champs réellement fournis ET non vides (après trim) sont
    # appliqués : un formulaire Flutter qui envoie "" ou "   " ne doit pas
    # effacer un profil existant. Aucun champ exploitable → 400.
    fields = {
        key: value.strip()
        for key, value in payload.model_dump(exclude_unset=True).items()
        if isinstance(value, str) and value.strip()
    }
    if not fields:
        raise HTTPException(
            status_code=400, detail="Aucun champ à mettre à jour."
        )
    user = store.ensure_user(uid)
    user = store.update_user(user.uid, **fields)
    return _profile(user, store.get_rank(uid))


@router.get("/users/me/history", response_model=HistoryResponse)
def get_history(
    limit: int = Query(default=50, ge=1, le=200),
    uid: str = Depends(get_current_user),
    store: Store = Depends(get_store),
) -> HistoryResponse:
    store.ensure_user(uid)
    entries = store.list_history(uid, limit=limit)
    return HistoryResponse(entries=[_history_entry(entry) for entry in entries])
