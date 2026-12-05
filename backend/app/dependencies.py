"""Dépendances FastAPI partagées (accès à l'état de l'application)."""
from __future__ import annotations

import io

from fastapi import HTTPException, Request, UploadFile

from .config import Settings
from .model.classifier import Classifier
from .services.catalog import Catalog
from .services.sessions import SessionManager
from .services.store import Store


def get_settings(request: Request) -> Settings:
    return request.app.state.settings


def get_catalog(request: Request) -> Catalog:
    return request.app.state.catalog


def get_classifier(request: Request) -> Classifier:
    return request.app.state.classifier


def get_store(request: Request) -> Store:
    return request.app.state.store


def get_sessions(request: Request) -> SessionManager:
    return request.app.state.sessions


async def read_image_upload(file: UploadFile, settings: Settings) -> bytes:
    """Lit un upload image en appliquant la limite de taille.

    - 413 si le fichier dépasse `MAX_UPLOAD_MB` ;
    - 400 si le content-type n'est pas `image/*` et que PIL ne reconnaît pas
      le contenu comme une image.
    """
    if file is None:
        raise HTTPException(status_code=400, detail="Aucun fichier reçu.")

    chunks: list[bytes] = []
    total = 0
    while True:
        chunk = await file.read(1024 * 1024)
        if not chunk:
            break
        total += len(chunk)
        if total > settings.max_upload_bytes:
            raise HTTPException(
                status_code=413,
                detail=(
                    "Fichier trop volumineux : "
                    f"{settings.max_upload_mb} Mo maximum."
                ),
            )
        chunks.append(chunk)

    data = b"".join(chunks)
    if not data:
        raise HTTPException(status_code=400, detail="Fichier vide.")

    content_type = (file.content_type or "").lower()
    if content_type and not content_type.startswith("image/"):
        try:
            from PIL import Image

            with Image.open(io.BytesIO(data)) as image:
                image.verify()
        except Exception as exc:  # noqa: BLE001 - tout format inconnu → 400
            raise HTTPException(
                status_code=400,
                detail="Le fichier envoyé n'est pas une image valide.",
            ) from exc

    return data
