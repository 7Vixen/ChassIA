"""Schémas Pydantic de l'API (contrat JSON de `docs/architecture.md`)."""
from __future__ import annotations

from typing import Any

from pydantic import BaseModel, ConfigDict, Field


class APIModel(BaseModel):
    """Base commune : autorise les champs `model_*` sans avertissement."""

    model_config = ConfigDict(protected_namespaces=())


# ---------------------------------------------------------------------------
# Santé / modèle / catalogue
# ---------------------------------------------------------------------------
class HealthResponse(APIModel):
    status: str = "ok"
    model_loaded: bool
    model_id: str
    categories_valid: bool
    store_backend: str
    version: str
    games_count: int
    categories_count: int


class ModelInfoResponse(APIModel):
    model_id: str
    name: str
    dataset: str
    num_classes: int
    top_k: int
    confidence_threshold: float
    input: dict[str, Any] | None = None
    preprocessing: dict[str, Any] | None = None


class GameOut(APIModel):
    id: str
    name: str
    description: str
    icon: str
    time_limit_seconds: int
    skips_allowed: int
    skip_penalty: int
    speed_bonus_max_ratio: float
    score_multiplier: float
    available: bool


class GamesResponse(APIModel):
    games: list[GameOut]


class CategoryOut(APIModel):
    id: str
    name: str
    icon: str
    points_base: int | None = None
    class_count: int


class CategoriesResponse(APIModel):
    categories: list[CategoryOut]
    total_classes: int


# ---------------------------------------------------------------------------
# Prédictions
# ---------------------------------------------------------------------------
class PredictionOut(APIModel):
    label: str
    confidence: float = Field(ge=0.0, le=1.0)
    display_name: str | None = None


class ClassifyResponse(APIModel):
    predictions: list[PredictionOut]
    model_id: str
    top_k: int


# ---------------------------------------------------------------------------
# Sessions de jeu
# ---------------------------------------------------------------------------
class TargetOut(APIModel):
    label: str
    display_name: str | None = None
    difficulty: str
    base_points: int
    potential_points: int


class StartRequest(APIModel):
    category_id: str = Field(min_length=1)


class StartResponse(APIModel):
    session_id: str
    game_id: str
    category_id: str
    target: TargetOut
    started_at: str
    expires_at: str
    time_limit_seconds: int
    skips_remaining: int
    attempts: int


class SkipRequest(APIModel):
    session_id: str = Field(min_length=1)


class SkipResponse(APIModel):
    session_id: str
    game_id: str
    category_id: str
    target: TargetOut
    started_at: str
    expires_at: str
    time_limit_seconds: int
    skips_remaining: int
    skips_used: int
    skip_penalty: int
    attempts: int


class ValidateResponse(APIModel):
    success: bool
    reason: str
    target: TargetOut
    predictions: list[PredictionOut] = Field(default_factory=list)
    attempts: int
    time_taken_seconds: float
    points_awarded: int
    base_points: int
    speed_bonus: int
    skip_penalty: int
    session_finished: bool
    expires_at: str
    message: str


class ResultsRequest(APIModel):
    session_id: str = Field(min_length=1)


class ResultsResponse(APIModel):
    recorded: bool
    score: int
    total_points: int
    rank: int
    success: bool


# ---------------------------------------------------------------------------
# Utilisateurs / historique / classement / amis
# ---------------------------------------------------------------------------
class UserProfileResponse(APIModel):
    uid: str
    first_name: str
    last_name: str
    username: str
    email: str
    friend_code: str
    total_points: int
    rank: int
    created_at: str


class UserUpdateRequest(APIModel):
    first_name: str | None = Field(default=None, max_length=80)
    last_name: str | None = Field(default=None, max_length=80)
    username: str | None = Field(default=None, max_length=40)
    email: str | None = Field(default=None, max_length=255)


class HistoryEntryOut(APIModel):
    id: str
    game_id: str
    game_name: str
    category_id: str
    target_label: str
    target_display_name: str | None = None
    attempts: int
    time_taken_seconds: float
    score: int
    success: bool
    played_at: str


class HistoryResponse(APIModel):
    entries: list[HistoryEntryOut]


class LeaderboardEntryOut(APIModel):
    uid: str
    username: str
    full_name: str
    total_points: int
    rank: int
    is_me: bool = False


class LeaderboardResponse(APIModel):
    scope: str
    entries: list[LeaderboardEntryOut]


class FriendOut(APIModel):
    uid: str
    username: str
    full_name: str
    friend_code: str
    total_points: int
    rank: int


class FriendsResponse(APIModel):
    friends: list[FriendOut]


class FriendAddRequest(APIModel):
    friend_code: str = Field(min_length=1, max_length=20)


class FriendAddResponse(APIModel):
    message: str
    friend: FriendOut
