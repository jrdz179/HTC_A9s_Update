#!/usr/bin/env bash
#
# build-env.sh - Construye y lanza el contenedor Docker de compilación
# para LineageOS 14.1 (HTC One A9s / e36_ml).
#
# Optimizado para este host:
#   - 20 núcleos lógicos, 22 GB RAM, ~433 GB libres
#   - Límites seguros de Jack (-Xmx6g) y paralelismo (BUILD_JOBS=10 por defecto)
#     para evitar agotamiento de RAM (OOM) durante el enlazado C++/Java.
#
# Uso:
#   ./docker/build-env.sh build              # Construye la imagen Docker
#   ./docker/build-env.sh shell              # Abre shell interactiva en /workspace
#   ./docker/build-env.sh exec "<comando>"   # Ejecuta un comando dentro del contenedor
#
# Variables opcionales:
#   LOS_ROOT     Ruta en el host para el árbol LineageOS 14.1 (default: $HOME/android/lineage-14.1)
#   CCACHE_DIR   Ruta en el host para ccache (default: $HOME/android/ccache-e36_ml)
#   BACKUP_DIR   Ruta en el host del respaldo Telcel (se monta SOLO LECTURA en /backup)
#   BUILD_JOBS   Paralelismo make/mka (default: 10; seguro para 22 GB RAM)
#   JACK_HEAP    Memoria máxima del servidor Jack (default: 6g)
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
IMAGE_NAME="${IMAGE_NAME:-e36ml-los14-builder:ubuntu18.04}"

LOS_ROOT="${LOS_ROOT:-${HOME}/android/lineage-14.1}"
CCACHE_HOST_DIR="${CCACHE_DIR:-${HOME}/android/ccache-e36_ml}"
BACKUP_DIR="${BACKUP_DIR:-/home/jrodriguezcistem/Documents/Projects/HTC_One_A9s_Android_7/respaldo-telcel-1.01.600.1}"

# Límites conservadores para 20 cores / 22 GB RAM:
# Jack + enlaces paralelos de clang/ld pueden consumir >2 GB por hilo si se usa -j20.
BUILD_JOBS="${BUILD_JOBS:-10}"
JACK_HEAP="${JACK_HEAP:-6g}"
JACK_VM_ARGS="-Dfile.encoding=UTF-8 -XX:+TieredCompilation -Xmx${JACK_HEAP}"

cmd="${1:-shell}"
shift || true

build_image() {
    echo "[docker] Construyendo imagen ${IMAGE_NAME}..."
    docker build \
        --build-arg BUILD_USER="$(id -un)" \
        --build-arg BUILD_UID="$(id -u)" \
        --build-arg BUILD_GID="$(id -g)" \
        -t "${IMAGE_NAME}" \
        -f "${SCRIPT_DIR}/Dockerfile" \
        "${SCRIPT_DIR}"
}

run_container() {
    mkdir -p "${LOS_ROOT}/device/htc/e36_ml" "${CCACHE_HOST_DIR}"

    local docker_args=(
        --rm
        --hostname e36ml-builder
        -v "${LOS_ROOT}:/workspace"
        -v "${REPO_ROOT}/device/htc/e36_ml:/workspace/device/htc/e36_ml"
        -v "${CCACHE_HOST_DIR}:/ccache"
        -e "USE_CCACHE=1"
        -e "CCACHE_DIR=/ccache"
        -e "CCACHE_MAXSIZE=50G"
        -e "BUILD_JOBS=${BUILD_JOBS}"
        -e "JACK_SERVER_VM_ARGUMENTS=${JACK_VM_ARGS}"
        -e "ANDROID_JACK_VM_ARGS=${JACK_VM_ARGS}"
        -e "USER=$(id -un)"
        -e "LC_ALL=C"
    )

    if [[ -d "${BACKUP_DIR}" ]]; then
        # SIEMPRE solo lectura (:ro) para proteger el respaldo original
        docker_args+=(-v "${BACKUP_DIR}:/backup:ro")
    fi

    local mode="$1"
    shift || true
    if [[ "${mode}" == "shell" ]]; then
        echo "[docker] Entrando al entorno LineageOS 14.1 (BUILD_JOBS=${BUILD_JOBS}, JACK=${JACK_HEAP})"
        echo "[docker] Árbol LOS en /workspace -> ${LOS_ROOT}"
        echo "[docker] Device tree montado en /workspace/device/htc/e36_ml"
        [[ -d "${BACKUP_DIR}" ]] && echo "[docker] Respaldo Telcel montado SOLO LECTURA en /backup"
        docker run -it "${docker_args[@]}" "${IMAGE_NAME}" /bin/bash
    else
        docker run "${docker_args[@]}" "${IMAGE_NAME}" /bin/bash -lc "$*"
    fi
}

case "${cmd}" in
    build)
        build_image
        ;;
    shell)
        run_container shell
        ;;
    exec)
        if [[ $# -lt 1 ]]; then
            echo "Uso: $0 exec \"<comando>\"" >&2
            exit 1
        fi
        run_container exec "$*"
        ;;
    *)
        echo "Uso: $0 {build|shell|exec \"<comando>\"}" >&2
        exit 1
        ;;
esac
