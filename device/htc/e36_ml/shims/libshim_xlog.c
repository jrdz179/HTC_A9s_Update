/*
 * Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
 *
 * Shim de logging para blobs propietarios de HTC / MediaTek (Android 6.0)
 * ejecutándose sobre LineageOS 14.1 (Android 7.1.2).
 *
 * Símbolos verificados con readelf --dyn-syms en system.img Telcel 1.01.600.1:
 *  - __xlog_buf_printf: importado por audio.primary.mt6755.so,
 *    hwcomposer.mt6755.so, libgem.so, libMtkOmxVdecEx.so, etc.
 *  - __htclog_init_mask: importado por audio.primary.mt6755.so,
 *    sensors.mt6755.so, lights.mt6755.so, gps.mt6755.so, camera.mt6755.so,
 *    mtk-ril.so, libgem.so, libMtkOmxCore.so, etc.
 *
 * Seguridad de estos stubs:
 *  - Ambos son funciones de trazado/diagnóstico (logging). Redirigir
 *    __xlog_buf_printf a __android_log_vprint y fijar la máscara de
 *    __htclog_init_mask en error+warning NO altera rutas de control de hardware.
 */

#include <stdarg.h>
#include <stdint.h>
#include <android/log.h>

struct xlog_record {
    const char *tag_str;
    const char *fmt_str;
    int prio;
};

int __xlog_buf_printf(int bufid, const struct xlog_record *rec, ...) {
    va_list args;
    int ret = 0;

    (void)bufid;
    if (!rec || !rec->fmt_str) {
        return 0;
    }

    va_start(args, rec);
    ret = __android_log_vprint(rec->prio, rec->tag_str ? rec->tag_str : "MTK_XLOG",
                               rec->fmt_str, args);
    va_end(args);
    return ret;
}

/*
 * HTC compila sus HALs llamando a __htclog_init_mask(tag, index, &cache) antes
 * de cada log. Firma real (liblog.so de stock, desensamblada): el tercer
 * argumento es un byte de caché propio de cada blob; con el bit 7 en 0 ya está
 * inicializado y la función solo lo devuelve. Los blobs prueban el bit 0x10
 * (error) y 0x08 (warning) antes de cada ALOGE/ALOGW.
 * Fase 5: devolver 0x18 (antes 0) para ver los errores y avisos de los HALs
 * (p. ej. el "dlopen: libcam_platform.so error=..." de la cámara), sin activar
 * los ALOGD/ALOGV. Si cache es NULL, stock devuelve 0x3f; aquí también 0x18.
 */
int __htclog_init_mask(const char *tag, unsigned int index, unsigned char *cache) {
    (void)tag;
    (void)index;
    if (cache) {
        *cache = 0x18;
    }
    return 0x18;
}
