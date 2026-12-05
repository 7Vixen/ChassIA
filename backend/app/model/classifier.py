"""Classifieur d'images — ONNX Runtime (chargé une seule fois) + fake de test."""
from __future__ import annotations

import io
import json
from abc import ABC, abstractmethod
from dataclasses import dataclass
from pathlib import Path
from typing import Any


class InvalidImageError(ValueError):
    """L'octet-stream reçu n'est pas une image exploitable (→ HTTP 400)."""


@dataclass(frozen=True)
class Prediction:
    label: str
    confidence: float
    display_name: str | None = None


class Classifier(ABC):
    """Interface commune aux classifieurs (ONNX en prod, fake en test)."""

    model_id: str = "unknown"
    num_classes: int = 0

    @abstractmethod
    def predict_bytes(self, data: bytes, top_k: int = 5) -> list[Prediction]:
        """Retourne les `top_k` prédictions triées par confiance décroissante."""

    def predict_file(self, path: Path | str, top_k: int = 5) -> list[Prediction]:
        return self.predict_bytes(Path(path).read_bytes(), top_k=top_k)


class OnnxClassifier(Classifier):
    """MobileNetV2 ONNX (ImageNet-1k), CPU.

    Le prétraitement est lu dans `model_meta.json` : RGB, redimensionnement
    bilinéaire, `(pixel / 255 - mean) / std`, tenseur NCHW float32.
    """

    def __init__(
        self,
        model_path: Path | str,
        labels: list[str],
        meta: dict[str, Any] | None = None,
    ) -> None:
        try:
            import numpy as np
            import onnxruntime as ort
        except ImportError as exc:  # pragma: no cover - dépendances runtime
            raise RuntimeError(
                "onnxruntime et numpy sont requis pour OnnxClassifier. "
                "Installez backend/requirements.txt."
            ) from exc

        model_path = Path(model_path)
        if not model_path.exists():
            raise FileNotFoundError(
                f"Modèle ONNX introuvable : {model_path}. "
                "Lancez `python backend/scripts/download_model.py`."
            )
        if not labels:
            raise ValueError("Liste de labels vide : impossible de classifier.")

        self._np = np
        self._labels = list(labels)
        self.num_classes = len(self._labels)
        self._meta = dict(meta or {})
        self.model_id = str(self._meta.get("id") or "mobilenetv2-7")

        input_cfg = self._meta.get("input") or {}
        preprocessing = self._meta.get("preprocessing") or {}
        # Métadonnées exposées par /model/info.
        self.display_name = self._meta.get("name")
        self.dataset = self._meta.get("dataset")
        self.input_metadata = input_cfg or None
        self.preprocessing_metadata = preprocessing or None
        self._input_name = str(input_cfg.get("name") or "data")
        resize = preprocessing.get("resize") or [224, 224]
        self._resize = (int(resize[0]), int(resize[1]))
        self._mean = np.asarray(
            preprocessing.get("mean") or [0.485, 0.456, 0.406],
            dtype=np.float32,
        )
        self._std = np.asarray(
            preprocessing.get("std") or [0.229, 0.224, 0.225],
            dtype=np.float32,
        )
        self._scale = float(preprocessing.get("scale", 1.0 / 255.0))

        self._session = ort.InferenceSession(
            str(model_path), providers=["CPUExecutionProvider"]
        )

    # ------------------------------------------------------------------
    @classmethod
    def from_files(cls, model_dir: Path | str) -> "OnnxClassifier":
        model_dir = Path(model_dir)
        meta_path = model_dir / "model_meta.json"
        labels_path = model_dir / "labels.txt"
        meta: dict[str, Any] = {}
        if meta_path.exists():
            meta = json.loads(meta_path.read_text(encoding="utf-8"))
        if not labels_path.exists():
            raise FileNotFoundError(
                f"Fichier de labels introuvable : {labels_path}. "
                "Lancez `python backend/scripts/download_model.py`."
            )
        labels = [
            line.strip()
            for line in labels_path.read_text(encoding="utf-8").splitlines()
            if line.strip()
        ]
        weights_file = str((meta.get("weights") or {}).get("file") or "model.onnx")
        return cls(model_dir / weights_file, labels, meta)

    # ------------------------------------------------------------------
    def predict_bytes(self, data: bytes, top_k: int = 5) -> list[Prediction]:
        if not data:
            raise InvalidImageError("Image vide : aucun contenu reçu.")

        np = self._np
        from PIL import Image, ImageOps, UnidentifiedImageError

        try:
            with Image.open(io.BytesIO(data)) as opened:
                opened.load()
                image = ImageOps.exif_transpose(opened)
                image = image.convert("RGB")
                image = image.resize(self._resize, Image.Resampling.BILINEAR)
                array = np.asarray(image, dtype=np.float32)
        except (
            UnidentifiedImageError,
            OSError,
            ValueError,
            Image.DecompressionBombError,
        ) as exc:
            raise InvalidImageError(
                "Image invalide ou illisible. Formats acceptés : JPEG, PNG."
            ) from exc

        normalized = (array * self._scale - self._mean) / self._std
        tensor = np.transpose(normalized, (2, 0, 1))[None, ...].astype(np.float32)

        outputs = self._session.run(None, {self._input_name: tensor})
        logits = np.asarray(outputs[0], dtype=np.float64).reshape(-1)
        logits = logits - float(logits.max())
        exponentials = np.exp(logits)
        probabilities = exponentials / float(exponentials.sum())

        k = max(1, min(int(top_k), len(self._labels)))
        indices = np.argsort(probabilities)[::-1][:k]
        return [
            Prediction(
                label=self._labels[int(index)],
                confidence=float(probabilities[int(index)]),
            )
            for index in indices
        ]


class FakeClassifier(Classifier):
    """Classifieur déterministe pour les tests (aucun modèle, aucun réseau).

    `predictions` est soit une liste de `Prediction`, soit une fonction
    `(taille_octets) -> list[Prediction]` pour des scénarios dynamiques.
    """

    def __init__(
        self,
        predictions: list[Prediction] | None = None,
        model_id: str = "fake-model",
        num_classes: int = 1000,
    ) -> None:
        self.predictions: list[Prediction] | Any = list(predictions or [])
        self.model_id = model_id
        self.num_classes = num_classes
        self.calls: list[tuple[int, int]] = []

    def predict_bytes(self, data: bytes, top_k: int = 5) -> list[Prediction]:
        self.calls.append((len(data), int(top_k)))
        source = self.predictions
        if callable(source):
            predictions = list(source(len(data)))
        elif isinstance(source, Exception):
            raise source
        else:
            predictions = list(source)
        return predictions[: max(1, int(top_k))]
