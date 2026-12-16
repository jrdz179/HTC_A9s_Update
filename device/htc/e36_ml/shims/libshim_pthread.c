/*
 * Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
 *
 * __pthread_gettid para blobs MediaTek de 32 bits (Android 6.0).
 *
 * libvcodecdrv.so, libMtkOmxVdecEx.so y libmtkjpeg.so (solo /system/lib)
 * importan "__pthread_gettid@LIBC". En Nougat, bionic de 32 bits sigue
 * exportando el símbolo, pero con la versión LIBC_PRIVATE, así que el
 * linker lo rechaza ("cannot locate symbol __pthread_gettid"). Eso hacía
 * fallar dlopen(libGLES_mali.so) en todos los procesos de 32 bits
 * (zygote secundario y apps de 32 bits).
 *
 * Un símbolo sin versión en un shim cumple con cualquier versión pedida
 * (bionic/linker/linker.cpp, check_symbol_version + kVersymGlobal).
 *
 * Se compila dentro de libshim_xlog: ese shim ya está forzado sobre
 * liblog.so, que cargan todos los procesos, así que no hace falta
 * recompilar el linker para añadir otra entrada.
 */

#if !defined(__LP64__)
#include <pthread.h>
#include <sys/types.h>

pid_t __pthread_gettid(pthread_t thread) {
    return pthread_gettid_np(thread);
}
#endif
