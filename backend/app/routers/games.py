"""Jeux : liste, démarrage, changement d'objet et validation d'une manche."""
from __future__ import annotations

from fastapi import APIRouter, Depends, File, Form, HTTPException, UploadFile
from starlette.concurrency import run_in_threadpool

from ..dependencies import (
    get_catalog,
    get_classifier,
    get_settings,
    get_sessions,
    read_image_upload,
)
from ..model.classifier import Classifier, InvalidImageError, Prediction
from ..schemas import (
    GameOut,
    GamesResponse,
    PredictionOut,
    SkipRequest,
    SkipResponse,
    StartRequest,
    StartResponse,
    TargetOut,
    ValidateResponse,
)
from ..security import get_current_user
from ..services.catalog import Catalog, Game, Target
from ..services.scoring import compute_round_score
from ..services.sessions import (
    MESSAGES,
    Session,
    SessionExpired,
    SessionForbidden,
    SessionManager,
    SessionNotFound,
    SessionUsed,
    SkipLimitReached,
    to_iso_z,
)

router = APIRouter(tags=["jeux"])

# Règle produit : la validation est TOUJOURS un top 3 strict, quel que soit
# `settings.top_k` (qui ne concerne plus la validation). `/classify` reste à 5.
VALIDATION_TOP_K = 3


# ---------------------------------------------------------------------------
# Helpers de sérialisation
# ---------------------------------------------------------------------------
def _target_out(target: Target) -> TargetOut:
    return TargetOut(
        label=target.label,
        display_name=target.display_name,
        difficulty=target.difficulty,
        base_points=target.base_points,
        potential_points=target.potential_points,
    )


def _prediction_out(
    prediction: Prediction, catalog: Catalog
) -> PredictionOut:
    return PredictionOut(
        label=prediction.label,
        confidence=prediction.confidence,
        display_name=prediction.display_name
        or catalog.display_name(prediction.label),
    )


def _game_out(game: Game) -> GameOut:
    return GameOut(
        id=game.id,
        name=game.name,
        description=game.description,
        icon=game.icon,
        time_limit_seconds=game.time_limit_seconds,
        skips_allowed=game.skips_allowed,
        skip_penalty=game.skip_penalty,
        speed_bonus_max_ratio=game.speed_bonus_max_ratio,
        score_multiplier=game.score_multiplier,
        available=game.available,
    )


def _failure_response(
    session: Session,
    catalog: Catalog,
    reason: str,
) -> ValidateResponse:
    """Réponse de validation pour une session expirée ou déjà utilisée."""
    game = catalog.get_game(session.game_id)
    if game is None:  # pragma: no cover - incohérence interne
        raise HTTPException(
            status_code=500,
            detail="Catalogue incohérent : jeu de la session introuvable.",
        )
    breakdown = compute_round_score(
        points_base=session.target.category_points_base,
        difficulty_multiplier=session.target.difficulty_multiplier,
        game_score_multiplier=game.score_multiplier,
        speed_bonus_max_ratio=game.speed_bonus_max_ratio,
        time_remaining_seconds=0,
        time_limit_seconds=session.time_limit_seconds,
        skip_penalty=game.skip_penalty,
        skips_used=session.skips_used,
    )
    return ValidateResponse(
        success=False,
        reason=reason,
        target=_target_out(session.target),
        predictions=[],
        attempts=session.attempts,
        time_taken_seconds=session.time_taken_seconds,
        points_awarded=0,
        base_points=breakdown.base_points,
        speed_bonus=0,
        skip_penalty=breakdown.skip_penalty,
        session_finished=True,
        expires_at=to_iso_z(session.expires_at),
        message=MESSAGES[reason],
    )


# ---------------------------------------------------------------------------
# Routes
# ---------------------------------------------------------------------------
@router.get("/games", response_model=GamesResponse)
def list_games(catalog: Catalog = Depends(get_catalog)) -> GamesResponse:
    return GamesResponse(games=[_game_out(game) for game in catalog.list_games()])


@router.post("/games/{game_id}/start", response_model=StartResponse)
def start_game(
    game_id: str,
    payload: StartRequest,
    uid: str = Depends(get_current_user),
    catalog: Catalog = Depends(get_catalog),
    sessions: SessionManager = Depends(get_sessions),
) -> StartResponse:
    game = catalog.get_game(game_id)
    if game is None:
        raise HTTPException(status_code=404, detail=f"Jeu inconnu : '{game_id}'.")
    if not game.available:
        raise HTTPException(
            status_code=409, detail=f"Le jeu '{game_id}' n'est pas disponible."
        )
    category = catalog.get_category(payload.category_id)
    if category is None:
        raise HTTPException(
            status_code=404,
            detail=f"Catégorie inconnue : '{payload.category_id}'.",
        )

    session = sessions.start(uid, game, category)
    return StartResponse(
        session_id=session.session_id,
        game_id=session.game_id,
        category_id=session.category_id,
        target=_target_out(session.target),
        started_at=to_iso_z(session.started_at),
        expires_at=to_iso_z(session.expires_at),
        time_limit_seconds=session.time_limit_seconds,
        skips_remaining=session.skips_remaining,
        attempts=session.attempts,
    )


@router.post("/games/{game_id}/skip", response_model=SkipResponse)
def skip_target(
    game_id: str,
    payload: SkipRequest,
    uid: str = Depends(get_current_user),
    catalog: Catalog = Depends(get_catalog),
    sessions: SessionManager = Depends(get_sessions),
) -> SkipResponse:
    game = catalog.get_game(game_id)
    if game is None:
        raise HTTPException(status_code=404, detail=f"Jeu inconnu : '{game_id}'.")

    try:
        current = sessions.get(uid, payload.session_id)
    except SessionNotFound as exc:
        raise HTTPException(status_code=404, detail="Session inconnue.") from exc
    except SessionForbidden as exc:
        raise HTTPException(
            status_code=403, detail="Cette session appartient à un autre joueur."
        ) from exc

    if current.game_id != game_id:
        raise HTTPException(
            status_code=400,
            detail="La session n'appartient pas à ce jeu.",
        )

    try:
        session = sessions.skip(uid, payload.session_id)
    except SessionNotFound as exc:
        raise HTTPException(status_code=404, detail="Session inconnue.") from exc
    except SessionForbidden as exc:
        raise HTTPException(
            status_code=403, detail="Cette session appartient à un autre joueur."
        ) from exc
    except SkipLimitReached as exc:
        raise HTTPException(
            status_code=409,
            detail="Limite de changements d'objet atteinte pour cette partie.",
        ) from exc
    except SessionUsed as exc:
        raise HTTPException(
            status_code=409, detail="Cette session est déjà terminée."
        ) from exc
    except SessionExpired as exc:
        raise HTTPException(
            status_code=409, detail="Temps écoulé : la session est terminée."
        ) from exc

    return SkipResponse(
        session_id=session.session_id,
        game_id=session.game_id,
        category_id=session.category_id,
        target=_target_out(session.target),
        started_at=to_iso_z(session.started_at),
        expires_at=to_iso_z(session.expires_at),
        time_limit_seconds=session.time_limit_seconds,
        skips_remaining=session.skips_remaining,
        skips_used=session.skips_used,
        skip_penalty=game.skip_penalty * session.skips_used,
        attempts=session.attempts,
    )


@router.post("/validate", response_model=ValidateResponse)
async def validate_round(
    session_id: str = Form(...),
    file: UploadFile = File(...),
    uid: str = Depends(get_current_user),
    settings=Depends(get_settings),
    catalog: Catalog = Depends(get_catalog),
    classifier: Classifier = Depends(get_classifier),
    sessions: SessionManager = Depends(get_sessions),
) -> ValidateResponse:
    data = await read_image_upload(file, settings)

    try:
        state = sessions.get_attempt_state(uid, session_id)
    except SessionNotFound as exc:
        raise HTTPException(status_code=404, detail="Session inconnue.") from exc
    except SessionForbidden as exc:
        raise HTTPException(
            status_code=403, detail="Cette session appartient à un autre joueur."
        ) from exc
    except SessionUsed as exc:
        return _failure_response(exc.session, catalog, "session_used")
    except SessionExpired as exc:
        return _failure_response(exc.session, catalog, "time_expired")

    game = catalog.get_game(state.game_id)
    if game is None:  # pragma: no cover - incohérence interne
        raise HTTPException(
            status_code=500,
            detail="Catalogue incohérent : jeu de la session introuvable.",
        )

    try:
        # Inférence CPU hors de l'event loop : l'API reste réactive.
        predictions = await run_in_threadpool(
            classifier.predict_bytes, data, VALIDATION_TOP_K
        )
    except InvalidImageError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    try:
        outcome = sessions.record_attempt(
            uid,
            session_id,
            predictions,
            game,
            confidence_threshold=settings.confidence_threshold,
            top_k=VALIDATION_TOP_K,
        )
    except SessionNotFound as exc:
        raise HTTPException(status_code=404, detail="Session inconnue.") from exc
    except SessionForbidden as exc:
        raise HTTPException(
            status_code=403, detail="Cette session appartient à un autre joueur."
        ) from exc
    except SessionUsed as exc:
        return _failure_response(exc.session, catalog, "session_used")
    except SessionExpired as exc:
        return _failure_response(exc.session, catalog, "time_expired")

    return ValidateResponse(
        success=outcome.success,
        reason=outcome.reason,
        target=_target_out(outcome.target),
        predictions=[
            _prediction_out(prediction, catalog)
            for prediction in outcome.predictions
        ],
        attempts=outcome.attempts,
        time_taken_seconds=outcome.time_taken_seconds,
        points_awarded=outcome.points_awarded,
        base_points=outcome.base_points,
        speed_bonus=outcome.speed_bonus,
        skip_penalty=outcome.skip_penalty,
        session_finished=outcome.session_finished,
        expires_at=to_iso_z(outcome.expires_at),
        message=outcome.message,
    )
