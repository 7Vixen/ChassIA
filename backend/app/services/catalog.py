"""Chargement du catalogue : jeux (`games.json`) et catégories (`categories.json`).

Le catalogue est immuable après chargement. Il construit aussi la catégorie
virtuelle `mix` et la table des noms affichés en français. Aucune classe n'est
inventée : tout vient de `categories.json`, lui-même validé contre
`model/labels.txt` au démarrage.

Anti-blocage : `mix` ne contient QUE les classes de difficulté `easy` ou
`medium`. Les classes `hard` (objets ambigus ou rares, difficiles à trouver)
sont exclues du tirage aléatoire. Le tirage reste malgré tout rattaché à la
catégorie d'origine de la classe via `ClassInfo` : les points de base sont donc
ceux de la catégorie réelle (et non ceux de `mix`, qui n'en a pas).
"""
from __future__ import annotations

import json
import random
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Mapping

from .scoring import DIFFICULTY_MULTIPLIERS, round_half_up

MIX_CATEGORY_ID = "mix"
MIX_CATEGORY_NAME = "Mix / Aléatoire"
MIX_CATEGORY_ICON = "shuffle"
# Difficultés autorisées dans la catégorie virtuelle `mix` (anti-blocage).
# Les classes `hard` sont volontairement exclues du tirage aléatoire.
MIX_ALLOWED_DIFFICULTIES: frozenset[str] = frozenset({"easy", "medium"})


class CatalogError(RuntimeError):
    """Catalogue invalide ou incomplet."""


@dataclass(frozen=True)
class Game:
    id: str
    name: str
    description: str
    icon: str
    time_limit_seconds: int
    skips_allowed: int
    skip_penalty: int
    speed_bonus_max_ratio: float
    score_multiplier: float
    available: bool = True


@dataclass(frozen=True)
class ClassInfo:
    label: str
    display_name: str
    difficulty: str
    category_id: str
    points_base: int


@dataclass(frozen=True)
class Category:
    id: str
    name: str
    icon: str
    points_base: int | None
    classes: tuple[str, ...]
    is_virtual: bool = False

    @property
    def class_count(self) -> int:
        return len(self.classes)


@dataclass(frozen=True)
class Target:
    label: str
    display_name: str
    difficulty: str
    # Points de base pour CE jeu :
    # points_base catégorie × multiplicateur de difficulté × multiplicateur jeu.
    base_points: int
    # Meilleur score possible : base × (1 + bonus de rapidité maximum).
    potential_points: int
    # Valeurs brutes conservées pour appliquer le contrat de scoring.
    category_points_base: int
    difficulty_multiplier: float


@dataclass(frozen=True)
class Catalog:
    games: Mapping[str, Game]
    categories: Mapping[str, Category]
    class_info: Mapping[str, ClassInfo]
    difficulty_points: Mapping[str, float]
    mix_category: Category

    # --- Chargement ------------------------------------------------------
    @classmethod
    def load(cls, config_dir: Path | str) -> "Catalog":
        config_dir = Path(config_dir)
        categories_path = config_dir / "categories.json"
        games_path = config_dir / "games.json"

        if not categories_path.exists():
            raise CatalogError(f"Fichier de catégories introuvable : {categories_path}")
        if not games_path.exists():
            raise CatalogError(f"Fichier de jeux introuvable : {games_path}")

        try:
            raw_categories: dict[str, Any] = json.loads(
                categories_path.read_text(encoding="utf-8")
            )
            raw_games: dict[str, Any] = json.loads(
                games_path.read_text(encoding="utf-8")
            )
        except json.JSONDecodeError as exc:
            raise CatalogError(f"Catalogue JSON invalide : {exc}") from exc

        difficulty_points: dict[str, float] = dict(DIFFICULTY_MULTIPLIERS)
        for key, value in (raw_categories.get("difficulty_points") or {}).items():
            difficulty_points[str(key)] = float(value)

        categories: dict[str, Category] = {}
        class_info: dict[str, ClassInfo] = {}

        for index, item in enumerate(raw_categories.get("categories") or []):
            if not isinstance(item, dict):
                raise CatalogError(f"categories[{index}] : objet attendu")
            try:
                category_id = str(item["id"])
                name = str(item["name"])
                icon = str(item["icon"])
                points_base = int(item["points_base"])
                classes = tuple(str(label) for label in item["classes"])
            except (KeyError, TypeError, ValueError) as exc:
                raise CatalogError(
                    f"Catégorie invalide à l'index {index} : {exc}"
                ) from exc

            display_names: dict[str, str] = dict(item.get("display_names") or {})
            difficulty: dict[str, str] = dict(item.get("difficulty") or {})

            categories[category_id] = Category(
                id=category_id,
                name=name,
                icon=icon,
                points_base=points_base,
                classes=classes,
            )
            for label in classes:
                if label in class_info:
                    raise CatalogError(
                        f"Classe dupliquée entre catégories : {label!r}"
                    )
                class_info[label] = ClassInfo(
                    label=label,
                    display_name=display_names.get(label, label),
                    difficulty=difficulty.get(label, "easy"),
                    category_id=category_id,
                    points_base=points_base,
                )

        if not categories:
            raise CatalogError("Aucune catégorie chargée depuis categories.json")
        if not class_info:
            raise CatalogError("Aucune classe chargée depuis categories.json")

        # `mix` exclut les classes `hard` (anti-blocage). Chaque classe garde
        # son `ClassInfo` d'origine, donc sa catégorie et ses points de base.
        mix_labels = tuple(
            label
            for label, info in class_info.items()
            if info.difficulty in MIX_ALLOWED_DIFFICULTIES
        )
        if not mix_labels:
            raise CatalogError(
                "La catégorie virtuelle mix est vide : aucune classe easy/medium."
            )
        mix_category = Category(
            id=MIX_CATEGORY_ID,
            name=MIX_CATEGORY_NAME,
            icon=MIX_CATEGORY_ICON,
            points_base=None,
            classes=mix_labels,
            is_virtual=True,
        )

        games: dict[str, Game] = {}
        for index, item in enumerate(raw_games.get("games") or []):
            if not isinstance(item, dict):
                raise CatalogError(f"games[{index}] : objet attendu")
            try:
                game = Game(
                    id=str(item["id"]),
                    name=str(item["name"]),
                    description=str(item.get("description", "")),
                    icon=str(item.get("icon", "camera")),
                    time_limit_seconds=int(item["time_limit_seconds"]),
                    skips_allowed=int(item.get("skips_allowed", 0)),
                    skip_penalty=int(item.get("skip_penalty", 0)),
                    speed_bonus_max_ratio=float(
                        item.get("speed_bonus_max_ratio", 0.0)
                    ),
                    score_multiplier=float(item.get("score_multiplier", 1.0)),
                    available=bool(item.get("available", True)),
                )
            except (KeyError, TypeError, ValueError) as exc:
                raise CatalogError(f"Jeu invalide à l'index {index} : {exc}") from exc
            if game.time_limit_seconds <= 0:
                raise CatalogError(
                    f"Jeu {game.id!r} : time_limit_seconds doit être > 0"
                )
            games[game.id] = game

        if not games:
            raise CatalogError("Aucun jeu chargé depuis games.json")

        return cls(
            games=games,
            categories=categories,
            class_info=class_info,
            difficulty_points=difficulty_points,
            mix_category=mix_category,
        )

    # --- Accès -----------------------------------------------------------
    def get_game(self, game_id: str) -> Game | None:
        return self.games.get(game_id)

    def get_category(self, category_id: str) -> Category | None:
        if category_id == MIX_CATEGORY_ID:
            return self.mix_category
        return self.categories.get(category_id)

    def list_games(self) -> list[Game]:
        return list(self.games.values())

    def list_categories(self) -> list[Category]:
        """Catégories réelles puis la catégorie virtuelle `mix` en dernier."""
        return [*self.categories.values(), self.mix_category]

    def display_name(self, label: str) -> str | None:
        info = self.class_info.get(label)
        return info.display_name if info is not None else None

    def difficulty_multiplier(self, difficulty: str) -> float:
        return float(
            self.difficulty_points.get(
                difficulty,
                DIFFICULTY_MULTIPLIERS.get(difficulty, 1.0),
            )
        )

    # --- Tirage de cible -------------------------------------------------
    def draw_target(
        self,
        category: Category,
        game: Game,
        rng: random.Random | None = None,
        exclude_label: str | None = None,
    ) -> Target:
        """Tire une cible uniformément parmi les classes de la catégorie."""
        picker = rng or random
        candidates = [
            label for label in category.classes if label != exclude_label
        ] or list(category.classes)
        label = picker.choice(candidates)
        info = self.class_info[label]
        multiplier = self.difficulty_multiplier(info.difficulty)
        base_points = round_half_up(
            info.points_base * multiplier * float(game.score_multiplier)
        )
        potential_points = round_half_up(
            base_points * (1.0 + float(game.speed_bonus_max_ratio))
        )
        return Target(
            label=info.label,
            display_name=info.display_name,
            difficulty=info.difficulty,
            base_points=base_points,
            potential_points=potential_points,
            category_points_base=info.points_base,
            difficulty_multiplier=multiplier,
        )
