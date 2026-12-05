"""GET /health — vérification du serveur et de l'état du modèle."""
from __future__ import annotations

from fastapi import APIRouter, Request

from ..schemas import HealthResponse

router = APIRouter(tags=["système"])


@router.get("/health", response_model=HealthResponse)
def health(request: Request) -> HealthResponse:
    state = request.app.state
    return HealthResponse(
        status="ok",
        model_loaded=bool(getattr(state, "model_loaded", False)),
        model_id=state.classifier.model_id,
        categories_valid=bool(getattr(state, "categories_valid", False)),
        store_backend=state.settings.store_backend,
        version=state.settings.version,
        games_count=len(state.catalog.games),
        categories_count=len(state.catalog.list_categories()),
    )
