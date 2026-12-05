"""Génère `docs/model_classes.md` à partir des VRAIS fichiers du modèle.

    python backend/scripts/generate_model_docs.py

Le document liste les métadonnées du modèle, les classes utilisées par chaque
catégorie de jeu et la liste complète des 1000 libellés ImageNet.
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parents[1]
ROOT_DIR = BACKEND_DIR.parent
MODEL_DIR = BACKEND_DIR / "model"
DOC_PATH = ROOT_DIR / "docs" / "model_classes.md"


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        encoding = (getattr(stream, "encoding", None) or "").lower()
        if encoding and "utf" not in encoding and hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")

    meta = json.loads((MODEL_DIR / "model_meta.json").read_text(encoding="utf-8"))
    labels = [
        line.strip()
        for line in (MODEL_DIR / "labels.txt").read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]
    categories_data = json.loads(
        (BACKEND_DIR / "config" / "categories.json").read_text(encoding="utf-8")
    )
    multipliers = categories_data.get("difficulty_points", {})
    categories = categories_data["categories"]
    used_total = sum(len(category["classes"]) for category in categories)

    lines: list[str] = []
    lines.append("# Classes du modèle IA")
    lines.append("")
    lines.append(
        "> Généré par `backend/scripts/generate_model_docs.py`. "
        "Ne pas éditer à la main."
    )
    lines.append("")
    lines.append(
        "> **Règle projet** : le modèle est la seule source de vérité. "
        "Toute classe de `backend/config/categories.json` doit exister *mot pour mot* "
        "dans `backend/model/labels.txt`. `backend/scripts/validate_categories.py` "
        "le vérifie et fait échouer le démarrage du serveur en cas d'écart."
    )
    lines.append("")
    lines.append("## Modèle")
    lines.append("")
    lines.append("| Champ | Valeur |")
    lines.append("|---|---|")
    lines.append(f"| Identifiant | `{meta['id']}` |")
    lines.append(f"| Nom | {meta['name']} |")
    lines.append(f"| Famille | {meta['family']} |")
    lines.append(f"| Jeu de données | {meta['dataset']} |")
    lines.append(f"| Nombre de classes | {meta['num_classes']} |")
    lines.append(f"| Source | [{meta['source']}]({meta['source_url']}) |")
    lines.append(f"| Licence | {meta['license']} |")
    lines.append(f"| Taille du fichier | {meta['weights']['size_bytes'] / 1048576:.1f} Mio |")
    lines.append(f"| SHA-256 | `{meta['weights']['sha256']}` |")
    lines.append(
        "| Entrée | `data`, tenseur `[1, 3, 224, 224]` RGB, normalisé ImageNet |"
    )
    lines.append("| Sortie | 1000 logits ImageNet |")
    lines.append(f"| Validé le | {meta['validated_on']} |")
    lines.append("")
    lines.append(
        "Prétraitement : redimensionnement bilinéaire 224×224, "
        "`(pixel / 255 - mean) / std` avec "
        f"mean={meta['preprocessing']['mean']}, std={meta['preprocessing']['std']}."
    )
    lines.append("")
    lines.append(
        "Le modèle tourne **uniquement côté backend** (ONNX Runtime). "
        "Il est chargé une seule fois au démarrage du serveur."
    )
    lines.append("")
    lines.append("## Catégories du jeu")
    lines.append("")
    lines.append(
        f"{len(categories)} catégories, {used_total} classes utilisées, "
        "toutes validées contre le modèle."
    )
    lines.append("")
    lines.append("| Catégorie | Identifiant | Classes | Points de base |")
    lines.append("|---|---|---|---|")
    for category in categories:
        lines.append(
            f"| {category['name']} | `{category['id']}` | "
            f"{len(category['classes'])} | {category['points_base']} |"
        )
    lines.append("")
    hard_total = sum(
        1
        for category in categories
        for label in category["classes"]
        if category["difficulty"][label] == "hard"
    )
    lines.append(
        "La catégorie spéciale **Mix / Aléatoire** est calculée par le backend "
        f"comme l'union des classes `easy` et `medium` ({used_total - hard_total} "
        f"classes). Les {hard_total} classes `hard` en sont volontairement exclues "
        "(anti-blocage). Le tirage conserve la catégorie d'origine de la classe, "
        "donc ses points de base."
    )
    lines.append("")

    for category in categories:
        lines.append(f"### {category['name']} (`{category['id']}`)")
        lines.append("")
        lines.append("| Libellé du modèle (exact) | Nom affiché | Difficulté | Points |")
        lines.append("|---|---|---|---|")
        for label in category["classes"]:
            display = category["display_names"][label]
            difficulty = category["difficulty"][label]
            points = round(category["points_base"] * multipliers.get(difficulty, 1.0))
            lines.append(f"| `{label}` | {display} | {difficulty} | {points} |")
        lines.append("")

    lines.append("## Liste complète des libellés du modèle (1000)")
    lines.append("")
    lines.append(
        "Ordre exact des sorties du modèle (`labels.txt`, source ONNX Model Zoo). "
        "Le libellé `crane` apparaît deux fois dans ImageNet (oiseau et machine) ; "
        "il n'est utilisé par aucune catégorie."
    )
    lines.append("")
    lines.append("| Index | Libellé |")
    lines.append("|---:|---|")
    for index, label in enumerate(labels):
        lines.append(f"| {index} | `{label}` |")
    lines.append("")

    DOC_PATH.parent.mkdir(parents=True, exist_ok=True)
    DOC_PATH.write_text("\n".join(lines), encoding="utf-8")
    print(f"✅ {DOC_PATH} généré ({len(labels)} libellés, {len(categories)} catégories).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
