from __future__ import annotations

from app.services.scoring import (
    compute_base_points,
    compute_round_score,
    compute_skip_penalty,
    compute_speed_bonus,
    round_half_up,
)


def test_round_half_up():
    assert round_half_up(2.4) == 2
    assert round_half_up(2.5) == 3
    assert round_half_up(3.5) == 4
    assert round_half_up(0.0) == 0


def test_base_points_easy():
    assert compute_base_points(10, 1.0, 1.0) == 10
    assert compute_base_points(12, 1.0, 1.0) == 12


def test_base_points_medium_and_game_multiplier():
    # 10 × 1.5 (medium) × 1.5 (speed_hunt) = 22.5 → 23
    assert compute_base_points(10, 1.5, 1.5) == 23
    assert compute_base_points(10, 2.0, 1.0) == 20


def test_speed_bonus_full_and_partial():
    assert compute_speed_bonus(10, 0.5, 90, 90) == 5
    # 10 × 0,5 × 45/90 = 2,5 → 3
    assert compute_speed_bonus(10, 0.5, 45, 90) == 3
    assert compute_speed_bonus(15, 0.8, 33.75, 45) == 9


def test_speed_bonus_zero_when_expired_or_invalid():
    assert compute_speed_bonus(10, 0.5, 0, 90) == 0
    assert compute_speed_bonus(10, 0.5, -3, 90) == 0
    assert compute_speed_bonus(10, 0.5, 10, 0) == 0


def test_speed_bonus_is_capped_at_max_ratio():
    # Plus de temps restant que le temps limite ne doit pas dépasser le max.
    assert compute_speed_bonus(10, 0.5, 200, 90) == 5


def test_skip_penalty():
    assert compute_skip_penalty(5, 0) == 0
    assert compute_skip_penalty(5, 2) == 10
    assert compute_skip_penalty(5, -1) == 0


def test_total_score_clamped_to_zero():
    breakdown = compute_round_score(
        points_base=10,
        difficulty_multiplier=1.0,
        game_score_multiplier=1.0,
        speed_bonus_max_ratio=0.5,
        time_remaining_seconds=0,
        time_limit_seconds=90,
        skip_penalty=20,
        skips_used=2,
    )
    assert breakdown.base_points == 10
    assert breakdown.speed_bonus == 0
    assert breakdown.skip_penalty == 40
    assert breakdown.points_awarded == 0


def test_full_contract_example():
    breakdown = compute_round_score(
        points_base=10,
        difficulty_multiplier=1.0,
        game_score_multiplier=1.0,
        speed_bonus_max_ratio=0.5,
        time_remaining_seconds=63,
        time_limit_seconds=90,
        skip_penalty=5,
        skips_used=0,
    )
    # base 10 ; bonus 10 × 0,5 × 63/90 = 3,5 → 4
    assert breakdown == breakdown.__class__(
        base_points=10,
        speed_bonus=4,
        skip_penalty=0,
        points_awarded=14,
    )
