# =============================================================================
# ChassIA — backend FastAPI + ONNX Runtime
#
# Contexte de build : ./backend (voir docker-compose.yml).
# Le binaire du modèle n'est pas versionné : il est téléchargé et vérifié
# (taille + SHA-256) pendant le build via backend/scripts/download_model.py,
# puis les catégories sont validées contre les labels du modèle.
#
# Dépendances Python figées dans backend/requirements.txt.
# =============================================================================
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

# libgomp1 est requis par onnxruntime (OpenMP) sur une base slim.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates libgomp1 \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

# Code, configuration et scripts. Le binaire du modèle est téléchargé ci-dessous.
COPY app ./app
COPY config ./config
COPY scripts ./scripts
COPY model/model_meta.json model/labels.txt ./model/

# Télécharge model.onnx (URL + SHA-256 lus dans model_meta.json) et valide
# categories.json. Échoue le build si le modèle ou les catégories sont invalides.
RUN python scripts/download_model.py

EXPOSE 8000

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
