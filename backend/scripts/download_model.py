"""Télécharge le modèle MobileNetV2 (ONNX) et vérifie son intégrité.

Le binaire du modèle n'est pas versionné (`.gitignore`) : chaque poste et le
conteneur le téléchargent au premier lancement.

    python backend/scripts/download_model.py [--force]

Étapes :
1. lit `backend/model/model_meta.json` (URL, taille, SHA-256) ;
2. télécharge `backend/model/model.onnx` si absent ou invalide ;
3. vérifie la taille et le SHA-256 ;
4. vérifie que `labels.txt` contient bien 1000 libellés ;
5. valide `categories.json` contre ces libellés.

Sort avec le code 1 au moindre écart.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import sys
import urllib.request
from pathlib import Path

BACKEND_DIR = Path(__file__).resolve().parents[1]
MODEL_DIR = BACKEND_DIR / "model"
META_PATH = MODEL_DIR / "model_meta.json"
SYNSET_URL = (
    "https://raw.githubusercontent.com/onnx/models/main/"
    "validated/vision/classification/synset.txt"
)

sys.path.insert(0, str(Path(__file__).resolve().parent))
from validate_categories import validate_categories  # noqa: E402


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def download(url: str, destination: Path) -> None:
    print(f"→ Téléchargement : {url}")
    tmp = destination.with_suffix(destination.suffix + ".part")
    with urllib.request.urlopen(url, timeout=120) as response, tmp.open("wb") as out:
        total = int(response.headers.get("Content-Length") or 0)
        received = 0
        while True:
            chunk = response.read(1024 * 512)
            if not chunk:
                break
            out.write(chunk)
            received += len(chunk)
            if total:
                print(
                    f"\r  {received / 1048576:.1f} / {total / 1048576:.1f} Mio",
                    end="",
                    flush=True,
                )
    print()
    tmp.replace(destination)


def ensure_labels() -> bool:
    labels_path = MODEL_DIR / "labels.txt"
    if labels_path.exists():
        count = len([l for l in labels_path.read_text(encoding="utf-8").splitlines() if l.strip()])
        if count == 1000:
            return True
        print(f"⚠️  labels.txt contient {count} lignes (1000 attendues), régénération…")

    print("→ Téléchargement des libellés ImageNet (synset.txt)…")
    raw = urllib.request.urlopen(SYNSET_URL, timeout=60).read().decode("utf-8")
    labels = [
        line.strip().split(" ", 1)[1]
        for line in raw.splitlines()
        if line.strip()
    ]
    if len(labels) != 1000:
        print(f"❌ synset.txt inattendu : {len(labels)} libellés", file=sys.stderr)
        return False
    labels_path.write_text("\n".join(labels) + "\n", encoding="utf-8")
    print(f"✅ {len(labels)} libellés écrits dans {labels_path}")
    return True


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        encoding = (getattr(stream, "encoding", None) or "").lower()
        if encoding and "utf" not in encoding and hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="replace")

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--force", action="store_true", help="retélécharger même si valide")
    args = parser.parse_args()

    meta = json.loads(META_PATH.read_text(encoding="utf-8"))
    weights = meta["weights"]
    destination = MODEL_DIR / weights["file"]

    needs_download = args.force or not destination.exists()
    if not needs_download:
        actual_size = destination.stat().st_size
        actual_sha = sha256(destination)
        if actual_size != weights["size_bytes"] or actual_sha != weights["sha256"]:
            print("⚠️  Modèle présent mais corrompu, retéléchargement…")
            needs_download = True

    if needs_download:
        download(meta["download_url"], destination)

    actual_size = destination.stat().st_size
    actual_sha = sha256(destination)
    if actual_size != weights["size_bytes"]:
        print(
            f"❌ Taille invalide : {actual_size} octets "
            f"(attendu {weights['size_bytes']})",
            file=sys.stderr,
        )
        return 1
    if actual_sha != weights["sha256"]:
        print(
            f"❌ SHA-256 invalide :\n  obtenu : {actual_sha}\n"
            f"  attendu : {weights['sha256']}",
            file=sys.stderr,
        )
        return 1
    print(f"✅ Modèle vérifié : {destination.name} ({actual_size / 1048576:.1f} Mio, SHA-256 OK)")

    if not ensure_labels():
        return 1

    errors = validate_categories()
    if errors:
        print(f"❌ {len(errors)} erreur(s) dans categories.json :", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        return 1

    print(
        f"✅ Prêt : modèle '{meta['name']}', {meta['num_classes']} classes ImageNet, "
        "catégories validées."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
