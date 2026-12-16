#!/usr/bin/env bash
#
# extract-files.sh - Extrae blobs propietarios y kernel precompilado del respaldo
# Telcel 1.01.600.1 hacia vendor/htc/e36_ml/ y device/htc/e36_ml/prebuilt/kernel
# SIN modificar el respaldo original, SIN requerir sudo (usa debugfs) y SIN meter
# binarios a Git (vendor/ y prebuilt/ están en .gitignore).
#
# Uso:
#   ./device/htc/e36_ml/extract-files.sh [RUTA_RESPALDO_O_DUMP] [--dry-run]
#
# Ejemplos:
#   ./device/htc/e36_ml/extract-files.sh /ruta/a/respaldo-telcel-1.01.600.1
#   ./device/htc/e36_ml/extract-files.sh /ruta/a/system_montado
#   ./device/htc/e36_ml/extract-files.sh /ruta/a/respaldo-telcel-1.01.600.1 --dry-run
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
PROP_LIST="${SCRIPT_DIR}/proprietary-files.txt"
VENDOR_DIR="${REPO_ROOT}/vendor/htc/e36_ml"
BLOB_DIR="${VENDOR_DIR}/proprietary"
KERNEL_OUT="${SCRIPT_DIR}/prebuilt/kernel"

SRC_PATH=""
DRY_RUN=0

for arg in "$@"; do
    case "$arg" in
        --dry-run)
            DRY_RUN=1
            ;;
        -h|--help)
            sed -n '2,18p' "$0"
            exit 0
            ;;
        *)
            if [[ -z "$SRC_PATH" ]]; then
                SRC_PATH="$arg"
            else
                echo "Error: argumento inesperado: $arg" >&2
                exit 1
            fi
            ;;
    esac
done

if [[ -z "$SRC_PATH" ]]; then
    SRC_PATH="/home/jrodriguezcistem/Documents/Projects/HTC_One_A9s_Android_7/respaldo-telcel-1.01.600.1"
fi

if [[ ! -f "$PROP_LIST" ]]; then
    echo "Error: no existe ${PROP_LIST}" >&2
    exit 1
fi

if [[ ! -e "$SRC_PATH" ]]; then
    echo "Error: la ruta fuente no existe: ${SRC_PATH}" >&2
    exit 1
fi

# Leer lista limpia de archivos (ignorar comentarios y líneas vacías)
mapfile -t BLOBS < <(grep -vE '^\s*(#|$)' "$PROP_LIST")
echo "[e36_ml] Total de blobs en proprietary-files.txt: ${#BLOBS[@]}"

# Detectar modo: imagen ext4 (system.img) vs directorio extraído/montado
MODE=""
SYSTEM_IMG=""
BOOT_IMG=""
SYSTEM_DIR=""

if [[ -f "${SRC_PATH}/system.img" ]]; then
    MODE="img"
    SYSTEM_IMG="${SRC_PATH}/system.img"
    [[ -f "${SRC_PATH}/boot.img" ]] && BOOT_IMG="${SRC_PATH}/boot.img"
elif [[ -f "$SRC_PATH" && "$SRC_PATH" == *.img ]]; then
    MODE="img"
    SYSTEM_IMG="$SRC_PATH"
    CAND_BOOT="$(dirname "$SRC_PATH")/boot.img"
    [[ -f "$CAND_BOOT" ]] && BOOT_IMG="$CAND_BOOT"
elif [[ -d "${SRC_PATH}/system" ]]; then
    MODE="dir"
    SYSTEM_DIR="${SRC_PATH}/system"
elif [[ -d "${SRC_PATH}/lib" && -d "${SRC_PATH}/etc" ]]; then
    MODE="dir"
    SYSTEM_DIR="$SRC_PATH"
else
    echo "Error: no se reconoció ni system.img ni un directorio system/ válido en ${SRC_PATH}" >&2
    exit 1
fi

echo "[e36_ml] Modo de extracción: ${MODE} (fuente: ${SRC_PATH})"

if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[e36_ml] Modo --dry-run activo: no se escribirán binarios en disco."
    if [[ "$MODE" == "img" ]]; then
        command -v debugfs >/dev/null 2>&1 || { echo "Error: falta debugfs (paquete e2fsprogs)" >&2; exit 1; }
        echo "[e36_ml] Verificando existencia de blobs dentro de ${SYSTEM_IMG}..."
        MISSING=0
        CMDS=""
        for rel in "${BLOBS[@]}"; do
            CMDS+="stat /${rel}"$'\n'
        done
        OUT_STAT="$(printf "%s" "$CMDS" | debugfs "$SYSTEM_IMG" 2>&1 || true)"
        if grep -q "File not found" <<< "$OUT_STAT"; then
            MISSING="$(grep -c "File not found" <<< "$OUT_STAT")"
            echo "[e36_ml] ADVERTENCIA: ${MISSING} archivo(s) no encontrados en ${SYSTEM_IMG}." >&2
            exit 1
        fi
        echo "[e36_ml] OK: los ${#BLOBS[@]} blobs existen en ${SYSTEM_IMG}."
        [[ -n "$BOOT_IMG" ]] && echo "[e36_ml] OK: boot.img detectado para extraer kernel precompilado."
    else
        MISSING=0
        for rel in "${BLOBS[@]}"; do
            if [[ ! -e "${SYSTEM_DIR}/${rel}" ]]; then
                echo "  FALTA: ${rel}" >&2
                MISSING=$((MISSING + 1))
            fi
        done
        [[ "$MISSING" -gt 0 ]] && exit 1
        echo "[e36_ml] OK: los ${#BLOBS[@]} blobs existen en ${SYSTEM_DIR}."
    fi
    exit 0
fi

# Preparar directorios de salida (todos en .gitignore)
rm -rf "${BLOB_DIR}"
mkdir -p "${BLOB_DIR}" "$(dirname "${KERNEL_OUT}")"

# 1. Extraer blobs desde system.img o directorio
if [[ "$MODE" == "img" ]]; then
    command -v debugfs >/dev/null 2>&1 || { echo "Error: falta debugfs (instalar e2fsprogs)" >&2; exit 1; }
    BATCH_FILE="$(mktemp)"
    trap 'rm -f "$BATCH_FILE"' EXIT
    for rel in "${BLOBS[@]}"; do
        dest="${BLOB_DIR}/${rel}"
        mkdir -p "$(dirname "$dest")"
        printf 'dump /%s %s\n' "$rel" "$dest" >> "$BATCH_FILE"
    done
    echo "[e36_ml] Extrayendo ${#BLOBS[@]} blobs con debugfs (solo lectura)..."
    debugfs -f "$BATCH_FILE" "$SYSTEM_IMG" >/dev/null 2>&1
    rm -f "$BATCH_FILE"
else
    echo "[e36_ml] Copiando ${#BLOBS[@]} blobs desde ${SYSTEM_DIR}..."
    for rel in "${BLOBS[@]}"; do
        dest="${BLOB_DIR}/${rel}"
        mkdir -p "$(dirname "$dest")"
        cp -a "${SYSTEM_DIR}/${rel}" "$dest"
    done
fi

# 1b. Fixups de blobs (Fase 3)
#  - lib/libcam.halsensor.so: renombra el import "ioctl" -> "e36io" (misma longitud)
#    para que lo resuelva libshim_ioctl.so (colchón de pila ante el bug de
#    compat_alloc_user_space del kernel MTK; ver shims/libshim_ioctl.S).
fixup_rename_import() {
    python3 - "$1" "$2" "$3" << 'PYEOF'
import sys
path, old, new = sys.argv[1], sys.argv[2].encode(), sys.argv[3].encode()
assert len(old) == len(new)
d = open(path, "rb").read()
if d.count(b"\0" + new + b"\0") == 1 and d.count(b"\0" + old + b"\0") == 0:
    print("[e36_ml] fixup ya aplicado: %s" % path); sys.exit(0)
if d.count(b"\0" + old + b"\0") != 1:
    raise SystemExit("Error: se esperaba exactamente un '%s' en %s" % (old.decode(), path))
open(path, "wb").write(d.replace(b"\0" + old + b"\0", b"\0" + new + b"\0"))
print("[e36_ml] fixup: %s %s -> %s" % (path, old.decode(), new.decode()))
PYEOF
}
if [[ -f "${BLOB_DIR}/lib/libcam.halsensor.so" ]]; then
    fixup_rename_import "${BLOB_DIR}/lib/libcam.halsensor.so" ioctl e36io
fi

# 2. Extraer kernel precompilado (Image.gz-dtb) desde boot.img si está disponible
if [[ -n "$BOOT_IMG" ]]; then
    echo "[e36_ml] Extrayendo kernel precompilado (Image.gz-dtb) desde ${BOOT_IMG}..."
    python3 - "$BOOT_IMG" "$KERNEL_OUT" << 'PYEOF'
import struct, sys
boot_img, out_path = sys.argv[1], sys.argv[2]
with open(boot_img, "rb") as f:
    hdr = f.read(64)
    if hdr[:8] != b"ANDROID!":
        raise SystemExit("Error: boot.img no tiene cabecera ANDROID!")
    kernel_size, _, _, _, _, _, _, page_size = struct.unpack("<8I", hdr[8:40])
    f.seek(page_size)
    data = f.read(kernel_size)
with open(out_path, "wb") as out:
    out.write(data)
print(f"[e36_ml] Kernel extraido ({len(data)} bytes) en {out_path}")
PYEOF
fi

# 3. Generar vendor/htc/e36_ml/e36_ml-vendor.mk y BoardConfigVendor.mk
VENDOR_MK="${VENDOR_DIR}/e36_ml-vendor.mk"
BOARD_VENDOR_MK="${VENDOR_DIR}/BoardConfigVendor.mk"
ANDROID_MK="${VENDOR_DIR}/Android.mk"

{
    echo "# Autogenerado por device/htc/e36_ml/extract-files.sh - NO editar manualmente ni subir a Git"
    echo ""
    echo "PRODUCT_COPY_FILES += \\"
    COUNT=${#BLOBS[@]}
    IDX=0
    for rel in "${BLOBS[@]}"; do
        IDX=$((IDX + 1))
        if [[ "$IDX" -lt "$COUNT" ]]; then
            echo "    vendor/htc/e36_ml/proprietary/${rel}:system/${rel} \\"
        else
            echo "    vendor/htc/e36_ml/proprietary/${rel}:system/${rel}"
        fi
    done
} > "$VENDOR_MK"

cat > "$BOARD_VENDOR_MK" << 'EOF'
# Autogenerado por device/htc/e36_ml/extract-files.sh
EOF

cat > "$ANDROID_MK" << 'EOF'
# Autogenerado por device/htc/e36_ml/extract-files.sh
LOCAL_PATH := $(call my-dir)
ifeq ($(TARGET_DEVICE),e36_ml)
endif
EOF

echo "[e36_ml] Extracción completada en ${VENDOR_DIR}"
echo "[e36_ml] Nota: vendor/ y device/htc/e36_ml/prebuilt/ están ignorados en .gitignore."
