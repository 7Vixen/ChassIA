"""GET /model/info — modèle, dataset, nombre de classes, top-k, seuil."""
from __future__ import annotations

from fastapi import APIRouter, Depends

from ..dependencies import get_classifier, get_settings
from ..model.classifier import Classifier
from ..schemas import ModelInfoResponse
from .games import VALIDATION_TOP_K

router = APIRouter(tags=["modèle"])


@router.get("/model/info", response_model=ModelInfoResponse)
def model_info(
    classifier: Classifier = Depends(get_classifier),
    settings=Depends(get_settings),
) -> ModelInfoResponse:
    return ModelInfoResponse(
        model_id=classifier.model_id,
        name=str(getattr(classifier, "display_name", None) or classifier.model_id),
        dataset=str(getattr(classifier, "dataset", None) or "ImageNet-1k"),
        num_classes=classifier.num_classes,
        # Le top-k effectif de la validation est fixe (3), indépendamment
        # de `settings.top_k`.
        top_k=VALIDATION_TOP_K,
        confidence_threshold=settings.confidence_threshold,
        input=getattr(classifier, "input_metadata", None),
        preprocessing=getattr(classifier, "preprocessing_metadata", None),
    )
