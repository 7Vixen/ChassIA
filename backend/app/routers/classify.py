"""POST /classify — classification d'une image, top 5."""
from __future__ import annotations

from fastapi import APIRouter, Depends, File, HTTPException, UploadFile
from starlette.concurrency import run_in_threadpool

from ..dependencies import (
    get_catalog,
    get_classifier,
    get_settings,
    read_image_upload,
)
from ..model.classifier import Classifier, InvalidImageError
from ..schemas import ClassifyResponse, PredictionOut
from ..security import get_current_user
from ..services.catalog import Catalog

router = APIRouter(tags=["classification"])

CLASSIFY_TOP_K = 5


@router.post("/classify", response_model=ClassifyResponse)
async def classify(
    file: UploadFile = File(...),
    uid: str = Depends(get_current_user),  # noqa: ARG001 - authentification requise
    settings=Depends(get_settings),
    classifier: Classifier = Depends(get_classifier),
    catalog: Catalog = Depends(get_catalog),
) -> ClassifyResponse:
    data = await read_image_upload(file, settings)
    try:
        # ONNX Runtime est synchrone et CPU-bound : exécution hors event loop.
        predictions = await run_in_threadpool(
            classifier.predict_bytes, data, CLASSIFY_TOP_K
        )
    except InvalidImageError as exc:
        raise HTTPException(status_code=400, detail=str(exc)) from exc

    return ClassifyResponse(
        predictions=[
            PredictionOut(
                label=prediction.label,
                confidence=prediction.confidence,
                display_name=prediction.display_name
                or catalog.display_name(prediction.label),
            )
            for prediction in predictions
        ],
        model_id=classifier.model_id,
        top_k=CLASSIFY_TOP_K,
    )
