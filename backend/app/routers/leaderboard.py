"""GET /leaderboard — classement global ou entre amis."""
from __future__ import annotations

from typing import Literal

from fastapi import APIRouter, Depends, Query

from ..dependencies import get_store
from ..schemas import LeaderboardEntryOut, LeaderboardResponse
from ..security import get_current_user
from ..services.store import Store

router = APIRouter(tags=["classement"])


@router.get("/leaderboard", response_model=LeaderboardResponse)
def leaderboard(
    scope: Literal["global", "friends"] = "global",
    limit: int = Query(default=50, ge=1, le=100),
    uid: str = Depends(get_current_user),
    store: Store = Depends(get_store),
) -> LeaderboardResponse:
    store.ensure_user(uid)

    if scope == "friends":
        uids = store.friend_uids(uid) | {uid}
        rows = store.leaderboard(limit=limit, uids=uids)
    else:
        rows = store.leaderboard(limit=limit)

    return LeaderboardResponse(
        scope=scope,
        entries=[
            LeaderboardEntryOut(
                uid=ranked.user.uid,
                username=ranked.user.username,
                full_name=ranked.user.full_name,
                total_points=ranked.user.total_points,
                rank=ranked.rank,
                is_me=ranked.user.uid == uid,
            )
            for ranked in rows
        ],
    )
