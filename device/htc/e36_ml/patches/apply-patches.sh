#!/bin/bash
# Aplica (de forma idempotente) los parches de e36_ml sobre el árbol LineageOS 14.1.
# Uso (dentro del contenedor o en el host): device/htc/e36_ml/patches/apply-patches.sh [raiz_LOS]
# Estructura: patches/<proyecto_con_guiones_bajos>/<NNNN-*.patch>, p. ej.
#   patches/system_sepolicy/0001-...patch  ->  <raiz>/system/sepolicy
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${1:-$(cd "${HERE}/../../../.." && pwd)}"
for dir in "${HERE}"/*/; do
    proj="$(basename "${dir}")"
    target="${ROOT}/${proj//_//}"
    [[ -d "${target}" ]] || { echo "[parches] falta ${target}" >&2; exit 1; }
    for p in "${dir}"*.patch; do
        if git -C "${target}" apply --reverse --check "${p}" 2>/dev/null; then
            echo "[parches] ya aplicado: ${proj}/$(basename "${p}")"
        else
            git -C "${target}" apply "${p}"
            echo "[parches] aplicado:    ${proj}/$(basename "${p}")"
        fi
    done
done
