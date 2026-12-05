"""Application FastAPI ChassIA — factory `create_app` + `app` pour uvicorn.

Lancement :
    cd backend
    uvicorn app.main:app --host 0.0.0.0 --port 8000
"""
from __future__ import annotations

import asyncio
import json
import sys
from contextlib import asynccontextmanager, suppress
from datetime import datetime
from pathlib import Path
from typing import Any, Callable

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .config import BACKEND_DIR, Settings
from .model.classifier import Classifier, OnnxClassifier
from .routers import (
    categories,
    classify,
    friends,
    games,
    health,
    leaderboard,
    model_info,
    results,
    users,
)
from .services.catalog import Catalog
from .services.sessions import SessionManager
from .services.store import MemoryStore, Store

# `backend/` doit être dans sys.path pour importer le package `scripts`.
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

from scripts.validate_categories import validate_categories  # noqa: E402

Clock = Callable[[], datetime]
TokenVerifier = Callable[[str], Any]


# ---------------------------------------------------------------------------
# Firebase (uniquement si auth réelle ou Firestore)
# ---------------------------------------------------------------------------
def _ensure_firebase(settings: Settings) -> None:
    """Initialise Firebase Admin, ou échoue avec un message explicite."""
    try:
        import firebase_admin
        from firebase_admin import credentials
    except ImportError as exc:  # pragma: no cover - dépendance runtime
        raise RuntimeError(
            "firebase-admin est requis pour AUTH_DISABLED=false ou "
            "STORE_BACKEND=firestore. Installez backend/requirements.txt."
        ) from exc

    try:
        firebase_admin.get_app()
        return  # déjà initialisé
    except ValueError:
        pass

    if not settings.firebase_credentials:
        raise RuntimeError(
            "Firebase est requis (AUTH_DISABLED=false ou "
            "STORE_BACKEND=firestore) mais FIREBASE_CREDENTIALS n'est pas "
            "défini. Pointez cette variable d'environnement vers le fichier "
            "JSON du compte de service Firebase."
        )

    credentials_path = Path(settings.firebase_credentials)
    if not credentials_path.is_absolute():
        credentials_path = (BACKEND_DIR / credentials_path).resolve()
    if not credentials_path.exists():
        raise RuntimeError(
            f"Fichier de credentials Firebase introuvable : {credentials_path}"
        )

    firebase_admin.initialize_app(credentials.Certificate(str(credentials_path)))


def _firebase_disabled_verifier(token: str) -> Any:  # noqa: ARG001
    raise RuntimeError(
        "Firebase Auth est désactivé (AUTH_DISABLED=true). "
        "Utilisez l'en-tête X-Dev-User-Id en développement."
    )


async def _cleanup_loop(manager: SessionManager, interval_seconds: int = 60) -> None:
    while True:
        await asyncio.sleep(interval_seconds)
        manager.cleanup()


# ---------------------------------------------------------------------------
# Factory
# ---------------------------------------------------------------------------
def create_app(
    settings: Settings | None = None,
    classifier: Classifier | None = None,
    store: Store | None = None,
    clock: Clock | None = None,
    token_verifier: TokenVerifier | None = None,
) -> FastAPI:
    """Construit l'application (injection possible pour les tests)."""
    settings = settings or Settings()

    @asynccontextmanager
    async def lifespan(app: FastAPI):
        # 1. Le modèle est la source de vérité : refuser de démarrer sinon.
        errors = validate_categories(
            categories_path=settings.categories_path,
            labels_path=settings.labels_path,
            meta_path=settings.model_meta_path,
        )
        if errors:
            details = "\n  - ".join(errors)
            raise RuntimeError(
                "Démarrage refusé : le catalogue ou les métadonnées du modèle "
                "sont incohérents :\n  - "
                f"{details}"
            )

        # 2. Catalogue (jeux + catégories + mix).
        catalog = Catalog.load(settings.config_dir)

        # 3. Métadonnées du modèle (pour /model/info).
        model_meta: dict[str, Any] = {}
        if settings.model_meta_path.exists():
            model_meta = json.loads(
                settings.model_meta_path.read_text(encoding="utf-8")
            )

        # 4. Classifieur : chargé UNE seule fois ici, pas par requête.
        active_classifier = classifier
        if active_classifier is None:
            active_classifier = OnnxClassifier.from_files(settings.model_dir)

        # 5. Firebase si nécessaire (jamais pour les tests avec injection).
        needs_firebase = (
            (not settings.auth_disabled and token_verifier is None)
            or (store is None and settings.store_backend == "firestore")
        )
        if needs_firebase:
            _ensure_firebase(settings)

        # 6. Store.
        active_store = store
        if active_store is None:
            if settings.store_backend == "firestore":
                from .services.store import FirestoreStore

                active_store = FirestoreStore()
            else:
                active_store = MemoryStore()

        # 7. Vérificateur de token Firebase.
        verifier = token_verifier
        if verifier is None:
            if settings.auth_disabled:
                verifier = _firebase_disabled_verifier
            else:  # pragma: no cover - nécessite de vraies credentials
                from firebase_admin import auth as firebase_auth

                verifier = firebase_auth.verify_id_token

        # 8. Sessions.
        session_manager = SessionManager(
            catalog,
            clock=clock,
            retention_seconds=settings.session_retention_seconds,
            expiry_tolerance_seconds=settings.expiry_tolerance_seconds,
        )

        app.state.settings = settings
        app.state.catalog = catalog
        app.state.classifier = active_classifier
        app.state.store = active_store
        app.state.sessions = session_manager
        app.state.model_meta = model_meta
        app.state.model_loaded = True
        app.state.categories_valid = True
        app.state.token_verifier = verifier

        cleanup_task = asyncio.create_task(_cleanup_loop(session_manager))
        try:
            yield
        finally:
            cleanup_task.cancel()
            with suppress(asyncio.CancelledError):
                await cleanup_task
            app.state.model_loaded = False

    app = FastAPI(
        title=settings.app_name,
        version=settings.version,
        description=(
            "API ChassIA : classification d'images (MobileNetV2 / ImageNet) "
            "et jeux photo côté serveur."
        ),
        lifespan=lifespan,
    )

    origins = settings.cors_origin_list
    app.add_middleware(
        CORSMiddleware,
        allow_origins=origins,
        allow_credentials=origins != ["*"],
        allow_methods=["*"],
        allow_headers=["*"],
    )

    for module in (
        health,
        model_info,
        games,
        categories,
        classify,
        results,
        users,
        leaderboard,
        friends,
    ):
        app.include_router(module.router)

    @app.get("/", include_in_schema=False)
    def root() -> dict[str, str]:
        return {
            "name": settings.app_name,
            "version": settings.version,
            "docs": "/docs",
            "health": "/health",
        }

    return app


# Instance utilisée par `uvicorn app.main:app`.
app = create_app()
