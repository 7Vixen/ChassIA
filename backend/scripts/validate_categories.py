"""Vérifie que chaque classe de `backend/config/categories.json` existe
mot pour mot dans la liste de labels réelle du modèle (`backend/model/labels.txt`).

Règle projet (CLAUDE.md §3bis) : le modèle est la seule source de vérité.
Ce script est appelé au démarrage de l'API FastAPI et peut être lancé seul :

    python backend/scripts/validate_categories.py

Il sort avec le code 1 en cas d'écart, ce qui doit aussi faire échouer la CI.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Any

BACKEND_DIR = Path(__file__).resolve().parents[1]
DEFAULT_LABELS = BACKEND_DIR / "model" / "labels.txt"
DEFAULT_CATEGORIES = BACKEND_DIR / "config" / "categories.json"
DEFAULT_META = BACKEND_DIR / "model" / "model_meta.json"


def _force_utf8_stdio() -> None:
    """Évite un crash cp1252 sous Windows lors de l'affichage des accents/emoji."""
    for stream in (sys.stdout, sys.stderr):
        encoding = (getattr(stream, "encoding", None) or "").lower()
        if encoding and "utf" not in encoding and hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")


MIN_CLASSES_PER_CATEGORY = 15
VALID_DIFFICULTIES = {"easy", "medium", "hard"}


def load_labels(path: Path = DEFAULT_LABELS) -> list[str]:
    if not path.exists():
        raise FileNotFoundError(
            f"Fichier de labels introuvable : {path}. "
            "Lancez `python backend/scripts/download_model.py`."
        )
    labels = [line.strip() for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]
    if not labels:
        raise ValueError(f"Fichier de labels vide : {path}")
    return labels


def _load_meta(meta_path: Path) -> tuple[dict[str, Any] | None, str | None]:
    """Charge `model_meta.json` ; retourne (meta, erreur)."""
    if not meta_path.exists():
        return None, f"Fichier de métadonnées du modèle introuvable : {meta_path}"
    try:
        meta = json.loads(meta_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        return None, f"model_meta.json invalide (JSON) : {exc}"
    if not isinstance(meta, dict):
        return None, "model_meta.json doit contenir un objet JSON"
    return meta, None


def validate_categories(
    categories_path: Path = DEFAULT_CATEGORIES,
    labels_path: Path = DEFAULT_LABELS,
    meta_path: Path = DEFAULT_META,
) -> list[str]:
    """Retourne la liste des erreurs (vide = tout est valide)."""
    errors: list[str] = []

    try:
        labels = load_labels(labels_path)
    except (FileNotFoundError, ValueError) as exc:
        return [str(exc)]

    label_set = set(labels)

    if not categories_path.exists():
        return [f"Fichier de catégories introuvable : {categories_path}"]

    try:
        data: dict[str, Any] = json.loads(categories_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        return [f"categories.json invalide (JSON) : {exc}"]

    # Cohérence avec les métadonnées du modèle : même identifiant et même
    # nombre de classes que `labels.txt`. Toute divergence est bloquante.
    meta, meta_error = _load_meta(meta_path)
    if meta_error is not None:
        errors.append(meta_error)
    else:
        assert meta is not None
        meta_id = meta.get("id")
        if not isinstance(meta_id, str) or not meta_id:
            errors.append("model_meta.json : 'id' manquant ou invalide")
        elif data.get("model_id") != meta_id:
            errors.append(
                "categories.json : 'model_id' "
                f"{data.get('model_id')!r} ne correspond pas à model_meta.json "
                f"({meta_id!r})"
            )

        num_classes = meta.get("num_classes")
        if not isinstance(num_classes, int) or num_classes <= 0:
            errors.append(
                "model_meta.json : 'num_classes' doit être un entier > 0"
            )
        elif len(labels) != num_classes:
            errors.append(
                f"labels.txt contient {len(labels)} libellés mais "
                f"model_meta.json annonce num_classes={num_classes}"
            )

    categories = data.get("categories")
    if not isinstance(categories, list) or not categories:
        return ["categories.json doit contenir une liste non vide 'categories'"]

    seen_ids: set[str] = set()
    seen_classes: dict[str, str] = {}

    for index, category in enumerate(categories):
        prefix = f"catégories[{index}]"
        if not isinstance(category, dict):
            errors.append(f"{prefix} : objet attendu")
            continue

        cat_id = category.get("id")
        if not isinstance(cat_id, str) or not cat_id.strip():
            errors.append(f"{prefix} : 'id' manquant ou invalide")
            continue
        prefix = f"catégorie '{cat_id}'"
        if cat_id in seen_ids:
            errors.append(f"{prefix} : id dupliqué")
        seen_ids.add(cat_id)

        if not isinstance(category.get("name"), str) or not category["name"].strip():
            errors.append(f"{prefix} : 'name' manquant")
        if not isinstance(category.get("icon"), str) or not category["icon"].strip():
            errors.append(f"{prefix} : 'icon' manquant")

        points_base = category.get("points_base")
        if not isinstance(points_base, int) or points_base <= 0:
            errors.append(f"{prefix} : 'points_base' doit être un entier > 0")

        classes = category.get("classes")
        if not isinstance(classes, list) or not classes:
            errors.append(f"{prefix} : 'classes' doit être une liste non vide")
            continue
        if len(classes) < MIN_CLASSES_PER_CATEGORY:
            errors.append(
                f"{prefix} : {len(classes)} classes, minimum "
                f"{MIN_CLASSES_PER_CATEGORY} requis"
            )

        display_names = category.get("display_names", {})
        difficulty = category.get("difficulty", {})
        if not isinstance(display_names, dict):
            errors.append(f"{prefix} : 'display_names' doit être un objet")
            display_names = {}
        if not isinstance(difficulty, dict):
            errors.append(f"{prefix} : 'difficulty' doit être un objet")
            difficulty = {}

        local_seen: set[str] = set()
        for label in classes:
            if not isinstance(label, str) or not label:
                errors.append(f"{prefix} : classe vide ou non textuelle")
                continue
            if label not in label_set:
                errors.append(
                    f"{prefix} : classe INCONNUE du modèle : {label!r} "
                    "(doit exister mot pour mot dans backend/model/labels.txt)"
                )
            if label in local_seen:
                errors.append(f"{prefix} : classe dupliquée : {label!r}")
            local_seen.add(label)
            if label in seen_classes and seen_classes[label] != cat_id:
                errors.append(
                    f"{prefix} : classe {label!r} déjà utilisée dans "
                    f"'{seen_classes[label]}' (un objet = une seule catégorie)"
                )
            seen_classes.setdefault(label, cat_id)

            if label not in display_names:
                errors.append(f"{prefix} : 'display_names' ne couvre pas {label!r}")
            if label not in difficulty:
                errors.append(f"{prefix} : 'difficulty' ne couvre pas {label!r}")
            elif difficulty[label] not in VALID_DIFFICULTIES:
                errors.append(
                    f"{prefix} : difficulté invalide pour {label!r} : "
                    f"{difficulty[label]!r} (valeurs : {sorted(VALID_DIFFICULTIES)})"
                )

    model_id = data.get("model_id")
    if not isinstance(model_id, str) or not model_id:
        errors.append("categories.json : 'model_id' manquant")

    return errors


def main() -> int:
    _force_utf8_stdio()
    errors = validate_categories()
    if errors:
        print(f"❌ {len(errors)} erreur(s) de validation des catégories :", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        return 1

    data = json.loads(DEFAULT_CATEGORIES.read_text(encoding="utf-8"))
    total = sum(len(c["classes"]) for c in data["categories"])
    print(
        f"✅ categories.json valide : {len(data['categories'])} catégories, "
        f"{total} classes, toutes présentes dans le modèle '{data['model_id']}'."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
