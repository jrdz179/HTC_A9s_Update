/*
 * Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
 *
 * mtk-ril.so y /system/bin/thermal (Android 6.0, MediaTek) importan extensiones
 * de libnetutils propias de MTK que no existen en AOSP/LineageOS 14.1:
 *   ifc_ccmni_md_cfg, ifc_set_txq_state, ifc_set_throttle
 * Stubs seguros (no-op, devuelven 0) para que el linker resuelva los símbolos.
 * Datos móviles: si hace falta su efecto real, implementarlos con ioctl sobre ccmni.
 */
#define LOG_TAG "libshim_ifc"
#include <log/log.h>

int ifc_ccmni_md_cfg(const char *ifname, int md_id) {
    ALOGW("stub ifc_ccmni_md_cfg(%s, %d)", ifname ? ifname : "(null)", md_id);
    return 0;
}

int ifc_set_txq_state(const char *ifname, int state) {
    ALOGW("stub ifc_set_txq_state(%s, %d)", ifname ? ifname : "(null)", state);
    return 0;
}

int ifc_set_throttle(const char *ifname, int rxKbps, int txKbps) {
    ALOGW("stub ifc_set_throttle(%s, %d, %d)", ifname ? ifname : "(null)", rxKbps, txKbps);
    return 0;
}
