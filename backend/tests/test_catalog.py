from __future__ import annotations

import json
import random
import shutil
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from app.config import BACKEND_DIR, Settings
from app.main import create_app
from app.model.classifier import FakeClassifier
from app.services.catalog import Catalog
from app.services.store import MemoryStore

BACKEND_DIR = Path(__file__).resolve().parents[1]


def _catalog() -> Catalog:
    return Catalog.load(BACKEND_DIR / "config")


def _categories_data() -> dict:
    return json.loads(
        (BACKEND_DIR / "config" / "categories.json").read_text(encoding="utf-8")
    )


def _expected_counts() -> tuple[dict[str, int], int, int]:
    """(classes par catégorie, total réel, total easy/medium)."""
    data = _categories_data()
    per_category = {
        category["id"]: len(category["classes"])
        for category in data["categories"]
    }
    total = sum(per_category.values())
    mix_total = sum(
        1
        for category in data["categories"]
        for label in category["classes"]
        if category["difficulty"][label] != "hard"
    )
    return per_category, total, mix_total


def test_games_contract(client):
    response = client.get("/games")
    assert response.status_code == 200
    games = {game["id"]: game for game in response.json()["games"]}
    assert set(games) == {"object_hunt", "speed_hunt"}

    object_hunt = games["object_hunt"]
    assert object_hunt["time_limit_seconds"] == 90
    assert object_hunt["score_multiplier"] == 1.0
    assert object_hunt["speed_bonus_max_ratio"] == 0.5
    assert object_hunt["skips_allowed"] == 2
    assert object_hunt["skip_penalty"] == 5
    assert object_hunt["available"] is True
    assert object_hunt["description"]

    speed_hunt = games["speed_hunt"]
    assert speed_hunt["time_limit_seconds"] == 45
    assert speed_hunt["score_multiplier"] == 1.5
    assert speed_hunt["speed_bonus_max_ratio"] == 0.8
    assert speed_hunt["available"] is True


def test_categories_counts_and_mix(client):
    response = client.get("/categories")
    assert response.status_code == 200
    data = response.json()
    categories = {category["id"]: category for category in data["categories"]}
    expected_counts, expected_total, expected_mix = _expected_counts()

    # `total_classes` = toutes les classes réelles (164), pas la taille de
    # `mix` (149) qui est un sous-ensemble easy/medium.
    assert data["total_classes"] == expected_total
    assert data["total_classes"] != expected_mix
    assert set(categories) == {*expected_counts, "mix"}
    for category_id, count in expected_counts.items():
        assert categories[category_id]["class_count"] == count

    mix = categories["mix"]
    assert mix["name"] == "Mix / Aléatoire"
    assert mix["icon"] == "shuffle"
    assert mix["class_count"] == expected_mix
    assert "points_base" not in mix  # les points dépendent de la classe tirée
    assert data["categories"][-1]["id"] == "mix"

    # Les catégories réelles portent toutes les classes ; `mix` exclut les
    # classes hard (anti-blocage).
    real_total = sum(
        category["class_count"]
        for category in data["categories"]
        if category["id"] != "mix"
    )
    assert real_total == expected_total
    assert mix["class_count"] < real_total
    assert real_total - mix["class_count"] > 0


def test_catalog_never_invents_classes():
    catalog = _catalog()
    labels = {
        line.strip()
        for line in (BACKEND_DIR / "model" / "labels.txt")
        .read_text(encoding="utf-8")
        .splitlines()
        if line.strip()
    }
    assert labels, "labels.txt vide"
    assert set(catalog.class_info).issubset(labels)
    _, expected_total, _ = _expected_counts()
    assert len(catalog.class_info) == expected_total


def test_mix_excludes_hard_classes():
    catalog = _catalog()
    mix = catalog.get_category("mix")
    assert mix.classes
    assert all(
        catalog.class_info[label].difficulty in {"easy", "medium"}
        for label in mix.classes
    )
    hard_labels = {
        label
        for label, info in catalog.class_info.items()
        if info.difficulty == "hard"
    }
    assert hard_labels, "le jeu doit conserver des classes hard hors mix"
    assert not hard_labels.intersection(mix.classes)
    assert mix.class_count == len(catalog.class_info) - len(hard_labels)


def test_validate_categories_checks_model_meta(tmp_path):
    from scripts.validate_categories import validate_categories

    categories_path = BACKEND_DIR / "config" / "categories.json"
    labels_path = BACKEND_DIR / "model" / "labels.txt"
    meta = json.loads(
        (BACKEND_DIR / "model" / "model_meta.json").read_text(encoding="utf-8")
    )

    meta_path = tmp_path / "model_meta.json"
    meta["id"] = "autre-modele"
    meta_path.write_text(json.dumps(meta), encoding="utf-8")
    errors = validate_categories(categories_path, labels_path, meta_path)
    assert any("model_id" in error for error in errors)

    meta["id"] = "mobilenetv2-7"
    meta["num_classes"] = 999
    meta_path.write_text(json.dumps(meta), encoding="utf-8")
    errors = validate_categories(categories_path, labels_path, meta_path)
    assert any("num_classes" in error for error in errors)


def test_draw_target_uses_category_metadata():
    catalog = _catalog()
    game = catalog.get_game("object_hunt")
    category = catalog.get_category("maison")
    target = catalog.draw_target(category, game, rng=random.Random(1))

    assert target.label in category.classes
    assert target.display_name
    assert target.difficulty in {"easy", "medium", "hard"}
    assert target.base_points >= 10
    assert target.potential_points >= target.base_points
    assert target.category_points_base == category.points_base


def test_mix_draws_from_every_category():
    catalog = _catalog()
    game = catalog.get_game("speed_hunt")
    mix = catalog.get_category("mix")
    rng = random.Random(42)
    seen = set()
    for _ in range(300):
        target = catalog.draw_target(mix, game, rng=rng)
        info = catalog.class_info[target.label]
        # La classe tirée garde la catégorie et les points de son origine.
        assert info.category_id in catalog.categories
        assert target.category_points_base == info.points_base
        assert (
            target.category_points_base
            == catalog.get_category(info.category_id).points_base
        )
        seen.add(info.category_id)
    assert seen == set(catalog.categories)


def test_startup_refuses_unknown_class(tmp_path):
    """Une classe inventée doit empêcher le démarrage (RuntimeError explicite)."""
    categories_path = BACKEND_DIR / "config" / "categories.json"
    data = json.loads(categories_path.read_text(encoding="utf-8"))
    data["categories"][0]["classes"].append("classe inventée")
    data["categories"][0]["display_names"]["classe inventée"] = "Classe inventée"
    data["categories"][0]["difficulty"]["classe inventée"] = "easy"

    (tmp_path / "categories.json").write_text(
        json.dumps(data, ensure_ascii=False), encoding="utf-8"
    )
    shutil.copy(BACKEND_DIR / "config" / "games.json", tmp_path / "games.json")

    settings = Settings(
        config_dir=tmp_path,
        auth_disabled=True,
        store_backend="memory",
    )
    app = create_app(
        settings=settings,
        classifier=FakeClassifier(),
        store=MemoryStore(seed_demo=False),
    )
    with pytest.raises(RuntimeError, match="Démarrage refusé"):
        with TestClient(app):
            pass
