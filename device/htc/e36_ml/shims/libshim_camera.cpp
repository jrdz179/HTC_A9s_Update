/*
 * Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
 *
 * android::CameraParameters_EXT: extensión de HTC que en stock (Android 6.0)
 * vive en libcamera_client.so y que no existe en Nougat. La importan
 * libcam.device1.so, libcam.paramsmgr.so, libcam.client.so y
 * libcam.camadapter.so. libcam_platform.so enlaza libcam.device1.so con
 * BIND_NOW, así que sin estos 17 símbolos falla el
 * dlopen("libcam_platform.so") de CamDeviceManagerBase::getPlatform() y el
 * open de la cámara devuelve -ENODEV (-19), también con HAL3.
 * Diagnóstico de Neon: ~/android/fase4-logs/camara/neon-camara2.md.
 *
 * En stock los KEY_* y SCENE_MODE_* son arreglos char[] (objetos de tamaño
 * exacto), no punteros. El constructor solo guarda el puntero (stock
 * 0x29ef0: str r1, [r0]; bx lr). Se fuerza sobre /system/lib/libcamera_client.so
 * (LINKER_FORCED_SHIM_LIBS).
 */

namespace android {

class CameraParameters;

class CameraParameters_EXT {
public:
    CameraParameters_EXT(CameraParameters *params);

    static const char KEY_PDAF_POS[];
    static const char KEY_PDAF_VALUE[];
    static const char KEY_VIDEO_MODE[];
    static const char KEY_SAVE_MIRROR[];
    static const char SCENE_MODE_TEXT[];
    static const char SCENE_MODE_BURST[];
    static const char SCENE_MODE_MANUAL[];
    static const char SCENE_MODE_FLOWERS[];
    static const char KEY_SLOW_MOTION_RES[];
    static const char SCENE_MODE_PANORAMA[];
    static const char KEY_NONZSL_RAW_SUPPORTED[];
    static const char KEY_SLOW_MOTION_MULTIPLE[];
    static const char KEY_DUAL_CAMERA_SUPPORTED[];
    static const char KEY_SLOW_MOTION_SUPPORTED[];
    static const char KEY_FASTVIDEO_FPS60_SUPPORTED[];
    static const char KEY_FASTVIDEO_FPS60_1080P_SUPPORTED[];

    CameraParameters *mParams;
};

CameraParameters_EXT::CameraParameters_EXT(CameraParameters *params)
    : mParams(params) {}

const char CameraParameters_EXT::KEY_PDAF_POS[] = "pdaf-pos";
const char CameraParameters_EXT::KEY_PDAF_VALUE[] = "pd-value";
const char CameraParameters_EXT::KEY_VIDEO_MODE[] = "video-mode";
const char CameraParameters_EXT::KEY_SAVE_MIRROR[] = "save_mirror";
const char CameraParameters_EXT::SCENE_MODE_TEXT[] = "text";
const char CameraParameters_EXT::SCENE_MODE_BURST[] = "burst";
const char CameraParameters_EXT::SCENE_MODE_MANUAL[] = "manual";
const char CameraParameters_EXT::SCENE_MODE_FLOWERS[] = "flowers";
const char CameraParameters_EXT::KEY_SLOW_MOTION_RES[] = "slow-motion-res";
const char CameraParameters_EXT::SCENE_MODE_PANORAMA[] = "panorama";
const char CameraParameters_EXT::KEY_NONZSL_RAW_SUPPORTED[] = "nonzsl-dng-raw-supported";
const char CameraParameters_EXT::KEY_SLOW_MOTION_MULTIPLE[] = "slow-motion-x";
const char CameraParameters_EXT::KEY_DUAL_CAMERA_SUPPORTED[] = "dual-camera-supported";
const char CameraParameters_EXT::KEY_SLOW_MOTION_SUPPORTED[] = "video-slow-motion-supported";
const char CameraParameters_EXT::KEY_FASTVIDEO_FPS60_SUPPORTED[] = "video-720p60fps-supported";
const char CameraParameters_EXT::KEY_FASTVIDEO_FPS60_1080P_SUPPORTED[] = "video-1080p60fps-supported";

} // namespace android
