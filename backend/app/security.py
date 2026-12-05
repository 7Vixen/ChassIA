"""Authentification : Firebase Auth en production, en-tête démo en local.

`AUTH_DISABLED=true` (défaut) : l'uid vient de `X-Dev-User-Id` (défaut
`dev-user`), assaini pour ne jamais injecter de caractères dangereux.

`AUTH_DISABLED=false` : l'en-tête `Authorization: Bearer <ID token Firebase>`
est vérifié par `firebase_admin.auth.verify_id_token` ; l'uid du token est
l'utilisateur. Toute absence/erreur renvoie 401 avec un message clair.
"""
from __future__ import annotations

import re

from fastapi import HTTPException, Request

from .config import Settings

_UID_SANITIZER = re.compile(r"[^A-Za-z0-9_.@-]")
DEFAULT_DEV_UID = "dev-user"


def sanitize_uid(raw: str | None) -> str:
    """Nettoie un uid pour servir de clé de stockage."""
    if raw is None:
        return DEFAULT_DEV_UID
    cleaned = _UID_SANITIZER.sub("-", raw.strip())[:128]
    return cleaned or DEFAULT_DEV_UID


def _unauthorized(detail: str) -> HTTPException:
    return HTTPException(
        status_code=401,
        detail=detail,
        headers={"WWW-Authenticate": "Bearer"},
    )


def get_current_user(request: Request) -> str:
    """Dépendance FastAPI retournant l'uid authentifié."""
    settings: Settings = request.app.state.settings

    if settings.auth_disabled:
        return sanitize_uid(request.headers.get("X-Dev-User-Id"))

    authorization = request.headers.get("Authorization")
    if not authorization:
        raise _unauthorized(
            "Authentification requise : en-tête Authorization manquant."
        )

    scheme, _, token = authorization.partition(" ")
    if scheme.lower() != "bearer" or not token.strip():
        raise _unauthorized(
            "En-tête Authorization invalide : 'Bearer <token>' attendu."
        )

    verifier = getattr(request.app.state, "token_verifier", None)
    if verifier is None:  # pragma: no cover - configuré au démarrage
        raise _unauthorized("Vérification Firebase non configurée sur le serveur.")

    try:
        decoded = verifier(token.strip())
    except Exception as exc:  # noqa: BLE001 - token invalide/expiré
        raise _unauthorized("Token Firebase invalide ou expiré.") from exc

    if isinstance(decoded, dict):
        uid = decoded.get("uid") or decoded.get("user_id") or decoded.get("sub")
    elif isinstance(decoded, str):
        uid = decoded
    else:
        uid = None

    if not uid:
        raise _unauthorized("Token Firebase sans identifiant utilisateur.")
    return sanitize_uid(str(uid))
