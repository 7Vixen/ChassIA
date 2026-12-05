"""Amis : liste avec scores et ajout par code ami."""
from __future__ import annotations

from fastapi import APIRouter, Depends, HTTPException

from ..dependencies import get_store
from ..schemas import FriendAddRequest, FriendAddResponse, FriendOut, FriendsResponse
from ..security import get_current_user
from ..services.store import (
    AlreadyFriends,
    CannotAddSelf,
    FriendCodeNotFound,
    RankedUser,
    Store,
    UserRecord,
)

router = APIRouter(tags=["amis"])


def _friend_out(user: UserRecord, rank: int) -> FriendOut:
    return FriendOut(
        uid=user.uid,
        username=user.username,
        full_name=user.full_name,
        friend_code=user.friend_code,
        total_points=user.total_points,
        rank=rank,
    )


@router.get("/friends", response_model=FriendsResponse)
def list_friends(
    uid: str = Depends(get_current_user),
    store: Store = Depends(get_store),
) -> FriendsResponse:
    store.ensure_user(uid)
    rows: list[RankedUser] = store.list_friends(uid)
    return FriendsResponse(
        friends=[_friend_out(row.user, row.rank) for row in rows]
    )


@router.post("/friends/add", response_model=FriendAddResponse)
def add_friend(
    payload: FriendAddRequest,
    uid: str = Depends(get_current_user),
    store: Store = Depends(get_store),
) -> FriendAddResponse:
    code = payload.friend_code.strip().upper()
    if not code:
        raise HTTPException(status_code=400, detail="Code ami vide.")

    try:
        friend = store.add_friend(uid, code)
    except CannotAddSelf as exc:
        raise HTTPException(
            status_code=400, detail="Tu ne peux pas t'ajouter toi-même."
        ) from exc
    except FriendCodeNotFound as exc:
        raise HTTPException(
            status_code=404, detail="Aucun joueur ne correspond à ce code ami."
        ) from exc
    except AlreadyFriends as exc:
        raise HTTPException(
            status_code=409, detail="Ce joueur est déjà dans tes amis."
        ) from exc

    rank = store.get_rank(friend.uid)
    return FriendAddResponse(
        message="Ami ajouté.",
        friend=_friend_out(friend, rank),
    )
