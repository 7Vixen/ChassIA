"""Calcul des points — fonctions pures et testables.

Contrat (`docs/architecture.md` §3) :

    base_points  = round(points_base × multiplicateur_difficulté × score_multiplier)
    speed_bonus  = round(base_points × speed_bonus_max_ratio × temps_restant / temps_limite)
    skip_penalty = skip_penalty_jeu × nombre_de_skips
    points       = max(0, base_points + speed_bonus − skip_penalty)

L'arrondi utilisé est l'arrondi « commercial » (demi vers le haut), identique à
`double.round()` côté Dart, et non l'arrondi bancaire de `round()` en Python.
"""
from __future__ import annotations

import math
from dataclasses import dataclass

# Multiplicateurs de difficulté (valeurs de référence de categories.json).
DIFFICULTY_MULTIPLIERS: dict[str, float] = {
    "easy": 1.0,
    "medium": 1.5,
    "hard": 2.0,
}


def round_half_up(value: float) -> int:
    """Arrondit à l'entier le plus proche, les demis vers le haut."""
    return int(math.floor(float(value) + 0.5))


def compute_base_points(
    points_base: int | float,
    difficulty_multiplier: float,
    game_score_multiplier: float,
) -> int:
    """Points de base de la cible, avant bonus et pénalité."""
    return round_half_up(
        float(points_base) * float(difficulty_multiplier) * float(game_score_multiplier)
    )


def compute_speed_bonus(
    base_points: int,
    speed_bonus_max_ratio: float,
    time_remaining_seconds: float,
    time_limit_seconds: int | float,
) -> int:
    """Bonus de rapidité proportionnel au temps restant (0 si expiré)."""
    if time_limit_seconds <= 0 or time_remaining_seconds <= 0:
        return 0
    ratio = min(1.0, float(time_remaining_seconds) / float(time_limit_seconds))
    return round_half_up(
        float(base_points) * max(0.0, float(speed_bonus_max_ratio)) * ratio
    )


def compute_skip_penalty(skip_penalty: int, skips_used: int) -> int:
    """Pénalité cumulée des changements d'objet."""
    return max(0, int(skip_penalty)) * max(0, int(skips_used))


@dataclass(frozen=True)
class ScoreBreakdown:
    base_points: int
    speed_bonus: int
    skip_penalty: int
    points_awarded: int


def compute_round_score(
    *,
    points_base: int | float,
    difficulty_multiplier: float,
    game_score_multiplier: float,
    speed_bonus_max_ratio: float,
    time_remaining_seconds: float,
    time_limit_seconds: int | float,
    skip_penalty: int,
    skips_used: int,
) -> ScoreBreakdown:
    """Applique intégralement le contrat de scoring d'une manche."""
    base = compute_base_points(points_base, difficulty_multiplier, game_score_multiplier)
    bonus = compute_speed_bonus(
        base,
        speed_bonus_max_ratio,
        time_remaining_seconds,
        time_limit_seconds,
    )
    penalty = compute_skip_penalty(skip_penalty, skips_used)
    awarded = max(0, base + bonus - penalty)
    return ScoreBreakdown(
        base_points=base,
        speed_bonus=bonus,
        skip_penalty=penalty,
        points_awarded=awarded,
    )
