"""Configuration de l'API ChassIA (variables d'environnement + fichiers).

Toutes les valeurs peuvent être surchargées par une variable d'environnement
du même nom (insensible à la casse) ou par le fichier `backend/.env`.
Exemple : `AUTH_DISABLED=false`, `STORE_BACKEND=firestore`.
"""
from __future__ import annotations

from pathlib import Path
from typing import Literal

from pydantic import Field, field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

# `backend/` : racine des ressources (modèle, configuration, scripts).
BACKEND_DIR = Path(__file__).resolve().parents[1]


class Settings(BaseSettings):
    """Paramètres du serveur, chargés une fois au démarrage."""

    model_config = SettingsConfigDict(
        env_file=str(BACKEND_DIR / ".env"),
        env_file_encoding="utf-8",
        case_sensitive=False,
        extra="ignore",
        protected_namespaces=(),
    )

    app_name: str = "ChassIA API"
    version: str = "1.0.0"

    # Authentification
    auth_disabled: bool = True
    firebase_credentials: str | None = None

    # Données
    store_backend: Literal["memory", "firestore"] = "memory"

    # Classification / validation
    confidence_threshold: float = Field(default=0.15, ge=0.0, le=1.0)
    # Hérité : la validation est TOUJOURS un top 3 strict
    # (`VALIDATION_TOP_K` dans routers/games.py) et `/classify` renvoie 5
    # prédictions. Ce réglage n'influence donc plus les règles du jeu.
    top_k: int = Field(default=3, ge=1, le=50)
    max_upload_mb: int = Field(default=10, ge=1, le=100)

    # Réseau
    cors_origins: str = "*"

    # Chemins (résolus depuis `backend/` si relatifs)
    model_dir: Path = BACKEND_DIR / "model"
    config_dir: Path = BACKEND_DIR / "config"

    # Sessions
    session_retention_seconds: int = Field(default=3600, ge=60)
    expiry_tolerance_seconds: float = Field(default=2.0, ge=0.0)

    @field_validator("model_dir", "config_dir", mode="after")
    @classmethod
    def _resolve_from_backend(cls, value: Path) -> Path:
        if not value.is_absolute():
            return (BACKEND_DIR / value).resolve()
        return value

    # --- Chemins dérivés -------------------------------------------------
    @property
    def labels_path(self) -> Path:
        return self.model_dir / "labels.txt"

    @property
    def model_meta_path(self) -> Path:
        return self.model_dir / "model_meta.json"

    @property
    def model_path(self) -> Path:
        return self.model_dir / "model.onnx"

    @property
    def categories_path(self) -> Path:
        return self.config_dir / "categories.json"

    @property
    def games_path(self) -> Path:
        return self.config_dir / "games.json"

    @property
    def max_upload_bytes(self) -> int:
        return self.max_upload_mb * 1024 * 1024

    @property
    def cors_origin_list(self) -> list[str]:
        origins = [item.strip() for item in self.cors_origins.split(",") if item.strip()]
        return origins or ["*"]
