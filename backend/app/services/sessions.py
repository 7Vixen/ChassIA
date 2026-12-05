"""Sessions de jeu en mémoire, thread-safe.

Une session fige : la cible, l'horodatage de départ, la durée, les skips et les
tentatives. Le serveur est la seule autorité sur le chrono et les points.

Règles clés :
- un `session_id` ne peut produire qu'UN succès (anti-rejeu) ;
- les tentatives ratées restent possibles jusqu'à l'expiration ;
- tolérance d'expiration configurable (2 s par défaut) ;
- les sessions sont purgées après `retention_seconds` au-delà de l'expiration.
"""
from __future__ import annotations

import random
import threading
import uuid
from dataclasses import dataclass, replace
from datetime import datetime, timedelta, timezone
from typing import Callable

from ..model.classifier import Prediction
from .catalog import Catalog, Category, Game, Target
from .scoring import compute_round_score

Clock = Callable[[], datetime]

# Messages utilisateur (français), associés aux raisons du contrat.
MESSAGES: dict[str, str] = {
    "match": "Bien joué ! La cible est reconnue.",
    "no_match": "Raté ! La cible n'est pas dans les prédictions. Réessaie.",
    "low_confidence": (
        "La cible est reconnue mais la confiance est trop faible. "
        "Rapproche-toi et réessaie."
    ),
    "time_expired": "Temps écoulé ! La session est terminée.",
    "session_used": "Cette session est déjà terminée.",
}


def utcnow() -> datetime:
    return datetime.now(timezone.utc)


def to_iso_z(value: datetime) -> str:
    """Sérialise en ISO 8601 UTC suffixé par `Z`."""
    return (
        value.astimezone(timezone.utc)
        .replace(microsecond=0)
        .isoformat()
        .replace("+00:00", "Z")
    )


# ---------------------------------------------------------------------------
# Exceptions métier
# ---------------------------------------------------------------------------
class SessionError(Exception):
    """Erreur de session (mappée en HTTP par les routeurs)."""


class SessionNotFound(SessionError):
    def __init__(self, session_id: str) -> None:
        self.session_id = session_id
        super().__init__(f"Session inconnue : {session_id}")


class SessionForbidden(SessionError):
    def __init__(self, session_id: str) -> None:
        self.session_id = session_id
        super().__init__(f"Session appartenant à un autre utilisateur : {session_id}")


class SessionExpired(SessionError):
    def __init__(self, session: "Session") -> None:
        self.session = session
        super().__init__("Temps écoulé.")


class SessionUsed(SessionError):
    def __init__(self, session: "Session") -> None:
        self.session = session
        super().__init__("Session déjà terminée.")


class SkipLimitReached(SessionError):
    def __init__(self) -> None:
        super().__init__("Limite de changements d'objet atteinte.")


# ---------------------------------------------------------------------------
# Données
# ---------------------------------------------------------------------------
@dataclass
class Session:
    session_id: str
    uid: str
    game_id: str
    category_id: str
    target: Target
    time_limit_seconds: int
    started_at: datetime
    expires_at: datetime
    skips_remaining: int
    skips_used: int = 0
    attempts: int = 0
    completed: bool = False
    success: bool = False
    finished: bool = False
    score: int = 0
    base_points: int = 0
    speed_bonus: int = 0
    skip_penalty: int = 0
    time_taken_seconds: float = 0.0
    recorded: bool = False
    completed_at: datetime | None = None


@dataclass(frozen=True)
class AttemptOutcome:
    reason: str
    success: bool
    target: Target
    predictions: list[Prediction]
    attempts: int
    time_taken_seconds: float
    base_points: int
    speed_bonus: int
    skip_penalty: int
    points_awarded: int
    session_finished: bool
    expires_at: datetime
    message: str


@dataclass(frozen=True)
class ResultOutcome:
    recorded: bool
    session: Session


# ---------------------------------------------------------------------------
# Gestionnaire
# ---------------------------------------------------------------------------
class SessionManager:
    def __init__(
        self,
        catalog: Catalog,
        clock: Clock | None = None,
        retention_seconds: int = 3600,
        expiry_tolerance_seconds: float = 2.0,
        rng: random.Random | None = None,
    ) -> None:
        self._catalog = catalog
        self._clock: Clock = clock or utcnow
        self._retention_seconds = max(0, int(retention_seconds))
        self._tolerance_seconds = max(0.0, float(expiry_tolerance_seconds))
        self._rng = rng or random.Random()
        self._lock = threading.RLock()
        self._sessions: dict[str, Session] = {}

    # --- Utilitaires -----------------------------------------------------
    def now(self) -> datetime:
        return self._clock()

    @staticmethod
    def _copy(session: Session) -> Session:
        return replace(session)

    def _is_expired(self, session: Session, now: datetime) -> bool:
        limit = session.expires_at + timedelta(seconds=self._tolerance_seconds)
        return now > limit

    def _owned_locked(self, session_id: str, uid: str) -> Session:
        session = self._sessions.get(session_id)
        if session is None:
            raise SessionNotFound(session_id)
        if session.uid != uid:
            raise SessionForbidden(session_id)
        return session

    def _purge_locked(self, now: datetime) -> None:
        if self._retention_seconds <= 0:
            return
        horizon = timedelta(seconds=self._retention_seconds)
        stale = [
            session_id
            for session_id, session in self._sessions.items()
            if now > session.expires_at + horizon
        ]
        for session_id in stale:
            self._sessions.pop(session_id, None)

    # --- Cycle de vie ----------------------------------------------------
    def start(self, uid: str, game: Game, category: Category) -> Session:
        now = self._clock()
        target = self._catalog.draw_target(category, game, rng=self._rng)
        session = Session(
            session_id=str(uuid.uuid4()),
            uid=uid,
            game_id=game.id,
            category_id=category.id,
            target=target,
            time_limit_seconds=int(game.time_limit_seconds),
            started_at=now,
            expires_at=now + timedelta(seconds=int(game.time_limit_seconds)),
            skips_remaining=max(0, int(game.skips_allowed)),
        )
        with self._lock:
            self._purge_locked(now)
            self._sessions[session.session_id] = session
            return self._copy(session)

    def get(self, uid: str, session_id: str) -> Session:
        with self._lock:
            return self._copy(self._owned_locked(session_id, uid))

    def skip(self, uid: str, session_id: str) -> Session:
        now = self._clock()
        with self._lock:
            session = self._owned_locked(session_id, uid)
            if session.completed or session.recorded:
                raise SessionUsed(session)
            if self._is_expired(session, now):
                session.finished = True
                raise SessionExpired(session)
            if session.skips_remaining <= 0:
                raise SkipLimitReached()

            game = self._catalog.get_game(session.game_id)
            category = self._catalog.get_category(session.category_id)
            if game is None or category is None:
                raise SessionError(
                    "Catalogue incohérent : jeu ou catégorie de la session introuvable."
                )

            session.target = self._catalog.draw_target(
                category,
                game,
                rng=self._rng,
                exclude_label=session.target.label,
            )
            session.skips_remaining -= 1
            session.skips_used += 1
            return self._copy(session)

    # --- Tentatives ------------------------------------------------------
    def get_attempt_state(self, uid: str, session_id: str) -> Session:
        """Vérifie qu'une tentative est possible, sans l'enregistrer."""
        now = self._clock()
        with self._lock:
            session = self._owned_locked(session_id, uid)
            if session.completed or session.recorded:
                raise SessionUsed(session)
            if self._is_expired(session, now):
                session.finished = True
                raise SessionExpired(session)
            return self._copy(session)

    def record_attempt(
        self,
        uid: str,
        session_id: str,
        predictions: list[Prediction],
        game: Game,
        confidence_threshold: float,
        top_k: int = 3,
    ) -> AttemptOutcome:
        """Enregistre une tentative et applique le contrat de validation.

        Le succès exige que la cible EXACTE soit dans le top `top_k` ET que sa
        confiance soit ≥ `confidence_threshold`.
        """
        now = self._clock()
        with self._lock:
            session = self._owned_locked(session_id, uid)

            if session.completed or session.recorded:
                return self._used_outcome(session, game, now)

            if self._is_expired(session, now):
                session.finished = True
                return self._expired_outcome(session, game, now)

            top_predictions = list(predictions)[: max(1, int(top_k))]
            session.attempts += 1

            elapsed = max(
                0.0, (now - session.started_at).total_seconds()
            )
            session.time_taken_seconds = round(elapsed, 2)

            target_confidence = next(
                (
                    prediction.confidence
                    for prediction in top_predictions
                    if prediction.label == session.target.label
                ),
                None,
            )
            if target_confidence is not None and (
                target_confidence >= confidence_threshold
            ):
                reason = "match"
                success = True
            elif target_confidence is not None:
                reason = "low_confidence"
                success = False
            else:
                reason = "no_match"
                success = False

            time_remaining = max(0.0, float(session.time_limit_seconds) - elapsed)
            breakdown = compute_round_score(
                points_base=session.target.category_points_base,
                difficulty_multiplier=session.target.difficulty_multiplier,
                game_score_multiplier=game.score_multiplier,
                speed_bonus_max_ratio=game.speed_bonus_max_ratio,
                time_remaining_seconds=time_remaining,
                time_limit_seconds=session.time_limit_seconds,
                skip_penalty=game.skip_penalty,
                skips_used=session.skips_used,
            )
            session.base_points = breakdown.base_points
            session.speed_bonus = breakdown.speed_bonus
            session.skip_penalty = breakdown.skip_penalty

            if success:
                session.completed = True
                session.success = True
                session.finished = True
                session.score = breakdown.points_awarded
                session.completed_at = now

            return AttemptOutcome(
                reason=reason,
                success=success,
                target=session.target,
                predictions=top_predictions,
                attempts=session.attempts,
                time_taken_seconds=session.time_taken_seconds,
                base_points=breakdown.base_points,
                speed_bonus=breakdown.speed_bonus,
                skip_penalty=breakdown.skip_penalty,
                points_awarded=breakdown.points_awarded if success else 0,
                session_finished=session.finished,
                expires_at=session.expires_at,
                message=MESSAGES[reason],
            )

    def _used_outcome(
        self, session: Session, game: Game, now: datetime
    ) -> AttemptOutcome:
        reference = session.completed_at or now
        elapsed = round(
            max(0.0, (reference - session.started_at).total_seconds()), 2
        )
        return AttemptOutcome(
            reason="session_used",
            success=False,
            target=session.target,
            predictions=[],
            attempts=session.attempts,
            time_taken_seconds=elapsed,
            base_points=session.base_points,
            speed_bonus=session.speed_bonus,
            skip_penalty=session.skip_penalty,
            points_awarded=0,
            session_finished=True,
            expires_at=session.expires_at,
            message=MESSAGES["session_used"],
        )

    def _expired_outcome(
        self, session: Session, game: Game, now: datetime
    ) -> AttemptOutcome:
        elapsed = round(
            max(0.0, (now - session.started_at).total_seconds()), 2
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
        return AttemptOutcome(
            reason="time_expired",
            success=False,
            target=session.target,
            predictions=[],
            attempts=session.attempts,
            time_taken_seconds=elapsed,
            base_points=breakdown.base_points,
            speed_bonus=0,
            skip_penalty=breakdown.skip_penalty,
            points_awarded=0,
            session_finished=True,
            expires_at=session.expires_at,
            message=MESSAGES["time_expired"],
        )

    # --- Résultats -------------------------------------------------------
    def record_result(self, uid: str, session_id: str) -> ResultOutcome:
        """Enregistre la partie UNE seule fois (idempotent par session_id)."""
        now = self._clock()
        with self._lock:
            session = self._owned_locked(session_id, uid)
            if session.recorded:
                return ResultOutcome(recorded=False, session=self._copy(session))

            session.recorded = True
            session.finished = True
            if not session.completed:
                # Abandon ou expiration : aucune récompense.
                session.success = False
                session.score = 0
                if session.completed_at is None:
                    session.completed_at = now
            return ResultOutcome(recorded=True, session=self._copy(session))

    # --- Nettoyage -------------------------------------------------------
    def cleanup(self) -> int:
        """Purge les sessions trop anciennes ; retourne le nombre supprimé."""
        now = self._clock()
        with self._lock:
            before = len(self._sessions)
            self._purge_locked(now)
            return before - len(self._sessions)

    def __len__(self) -> int:
        with self._lock:
            return len(self._sessions)
