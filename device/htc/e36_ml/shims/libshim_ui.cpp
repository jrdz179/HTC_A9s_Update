/*
 * Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
 *
 * Shim de compatibilidad UI / GraphicBuffer / Fence para blobs de MediaTek
 * MT6755 (Android 6.0) sobre LineageOS 14.1 (Android 7.1.2).
 *
 * Símbolos observados en hwcomposer.mt6755.so y libMtkOmxVdecEx.so:
 *  - _ZN7android19GraphicBufferMapper4lockEPK13native_handlejRKNS_4RectEPPv
 *  - _ZN7android5Fence4waitEi
 *
 * Nota técnica:
 *  En LineageOS 14.1 (libui.so), GraphicBufferMapper::lock cambió la firma
 *  en algunas ramas entre int y uint32_t para 'usage', y Fence::wait(int)
 *  pasó a wait(int timeout) / waitForever. Este shim exporta puentes seguros
 *  cuando el binario de Marshmallow solicita la firma heredada de 32/64 bits.
 *
 * Estado de validación:
 *  - Requiere validación en hardware real durante la Fase 2 (SurfaceFlinger,
 *    hwcomposer.mt6755.so y decodificación OMX) observando logcat/linker.
 */

#define LOG_TAG "libshim_ui"

#include <stdint.h>
#include <new>
#include <string>
#include <ui/GraphicBuffer.h>
#include <ui/GraphicBufferMapper.h>
#include <ui/Fence.h>
#include <ui/Rect.h>
#include <cutils/log.h>

extern "C" {

/*
 * Puente para GraphicBufferMapper::lock(buffer_handle_t, int, const Rect&, void**)
 * si algún blob solicita la firma con 'int' en lugar de 'uint32_t' (o viceversa).
 */
void _ZN7android19GraphicBufferMapper4lockEPK13native_handleiRKNS_4RectEPPv(
        void *instance, buffer_handle_t handle, int usage,
        const android::Rect &bounds, void **vaddr) {
    auto *mapper = static_cast<android::GraphicBufferMapper *>(instance);
    mapper->lock(handle, static_cast<uint32_t>(usage), bounds, vaddr);
}

/*
 * Puente para GraphicBuffer::GraphicBuffer(uint32_t, uint32_t, PixelFormat, uint32_t)
 * (firma de Marshmallow) usado por libcam_utils, libcam.client, libcam.camnode,
 * libmtk_mmutils y libMtkOmxVenc. En Nougat el constructor lleva además
 * std::string requestorName; se construye en sitio con el de 5 argumentos.
 */
void _ZN7android13GraphicBufferC1Ejjij(
        void *instance, uint32_t inWidth, uint32_t inHeight,
        int32_t inFormat, uint32_t inUsage);

void _ZN7android13GraphicBufferC1Ejjij(
        void *instance, uint32_t inWidth, uint32_t inHeight,
        int32_t inFormat, uint32_t inUsage) {
    new (instance) android::GraphicBuffer(inWidth, inHeight,
            static_cast<android::PixelFormat>(inFormat), inUsage,
            std::string("<Unknown>"));
}

} // extern "C"
