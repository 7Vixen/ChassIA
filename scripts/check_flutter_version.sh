#!/usr/bin/env bash
#
# ChassIA — vérifie que la version de Flutter est la même partout :
#   1. flutter --version (poste local / FVM)
#   2. ARG FLUTTER_VERSION du Dockerfile racine
#   3. .fvmrc
#
# Code retour : 0 si les trois versions sont identiques, 1 sinon
# (y compris si Flutter est absent ou si un fichier manque).
#
# Usage : bash scripts/check_flutter_version.sh
#         (ou ./scripts/check_flutter_version.sh)

set -u

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DOCKERFILE="${ROOT_DIR}/Dockerfile"
FVMRC="${ROOT_DIR}/.fvmrc"

fail() {
  echo "❌ $*" >&2
}

# --- Lecture des versions de référence ---------------------------------------

if [ ! -f "${DOCKERFILE}" ]; then
  fail "Dockerfile introuvable : ${DOCKERFILE}"
  exit 1
fi

if [ ! -f "${FVMRC}" ]; then
  fail ".fvmrc introuvable : ${FVMRC}"
  exit 1
fi

dockerfile_version="$(
  sed -nE 's/^[[:space:]]*ARG[[:space:]]+FLUTTER_VERSION=([0-9][^[:space:]]*).*/\1/p' "${DOCKERFILE}" \
    | head -n 1
)"
fvmrc_version="$(
  sed -nE 's/.*"flutter"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "${FVMRC}" \
    | head -n 1
)"

if [ -z "${dockerfile_version}" ]; then
  fail "ARG FLUTTER_VERSION introuvable dans ${DOCKERFILE}"
  exit 1
fi

if [ -z "${fvmrc_version}" ]; then
  fail "Champ \"flutter\" introuvable dans ${FVMRC}"
  exit 1
fi

# --- Version de Flutter installée -------------------------------------------

if ! command -v flutter > /dev/null 2>&1; then
  fail "flutter est absent du PATH : impossible de vérifier la version locale."
  echo "   Attendu : Flutter ${fvmrc_version} (voir .fvmrc et le Dockerfile)." >&2
  echo "   Installez Flutter ${fvmrc_version}, ou utilisez FVM : fvm use ${fvmrc_version}" >&2
  exit 1
fi

local_version="$(
  flutter --version 2> /dev/null \
    | sed -nE 's/^Flutter ([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' \
    | head -n 1
)"

if [ -z "${local_version}" ]; then
  fail "Impossible de lire la version de Flutter (sortie de 'flutter --version' inattendue)."
  exit 1
fi

# --- Comparaison -------------------------------------------------------------

echo "Version Flutter locale      : ${local_version}"
echo "Dockerfile (FLUTTER_VERSION) : ${dockerfile_version}"
echo ".fvmrc                       : ${fvmrc_version}"

if [ "${local_version}" != "${dockerfile_version}" ] || \
   [ "${local_version}" != "${fvmrc_version}" ]; then
  fail "Versions Flutter incohérentes — mettez à jour .fvmrc, le Dockerfile et docker-compose.yml."
  exit 1
fi

echo "✅ Versions Flutter cohérentes (${local_version})."
exit 0
