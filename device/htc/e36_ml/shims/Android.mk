#
# Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
#
# Shims multilib (32 + 64 bits) para cargar blobs Android 6.0 de HTC/MTK
# sobre el linker de LineageOS 14.1 (RTLD_NOW).
#

LOCAL_PATH := $(call my-dir)

# 1. libshim_xlog: __xlog_buf_printf (MediaTek) y __htclog_init_mask (HTC)
#    + __pthread_gettid (solo 32 bits; ver libshim_pthread.c)
include $(CLEAR_VARS)
LOCAL_SRC_FILES := libshim_xlog.c libshim_pthread.c
LOCAL_SHARED_LIBRARIES := liblog
LOCAL_MODULE := libshim_xlog
LOCAL_MODULE_TAGS := optional
LOCAL_MULTILIB := both
include $(BUILD_SHARED_LIBRARY)

# 2. libshim_audio: 8 métodos AudioSystem VoiceUnlock importados por audio.primary.mt6755.so
include $(CLEAR_VARS)
LOCAL_SRC_FILES := libshim_audio.cpp
LOCAL_SHARED_LIBRARIES := liblog libutils
LOCAL_MODULE := libshim_audio
LOCAL_MODULE_TAGS := optional
LOCAL_MULTILIB := both
include $(BUILD_SHARED_LIBRARY)

# 3. libshim_ui: compatibilidad de símbolos UI/Fence para blobs gráficos/OMX de MT6755
include $(CLEAR_VARS)
LOCAL_SRC_FILES := libshim_ui.cpp
LOCAL_SHARED_LIBRARIES := liblog libui libutils
LOCAL_MODULE := libshim_ui
LOCAL_MODULE_TAGS := optional
LOCAL_MULTILIB := both
include $(BUILD_SHARED_LIBRARY)

# 4. libshim_icu: ucnv_*_55 (ICU 55 de Android 6.0) -> ICU 56 de LineageOS 14.1
#    (libaudio_param_parser.so, dependencia del HAL de audio, y mtk_agpsd)
include $(CLEAR_VARS)
LOCAL_SRC_FILES := libshim_icu.cpp
LOCAL_SHARED_LIBRARIES := libicuuc
LOCAL_C_INCLUDES := external/icu/icu4c/source/common
LOCAL_MODULE := libshim_icu
LOCAL_MODULE_TAGS := optional
LOCAL_MULTILIB := both
include $(BUILD_SHARED_LIBRARY)

# 5. libshim_ifc: extensiones MTK de libnetutils (mtk-ril.so, thermal)
include $(CLEAR_VARS)
LOCAL_SRC_FILES := libshim_ifc.c
LOCAL_SHARED_LIBRARIES := liblog
LOCAL_MODULE := libshim_ifc
LOCAL_MODULE_TAGS := optional
LOCAL_MULTILIB := both
include $(BUILD_SHARED_LIBRARY)

# 6. libshim_ioctl: e36io() = ioctl con colchón de pila para libcam.halsensor.so
#    (bug de compat_alloc_user_space del driver de sensor MTK; ver libshim_ioctl.S)
include $(CLEAR_VARS)
LOCAL_SRC_FILES := libshim_ioctl.S
LOCAL_MODULE := libshim_ioctl
LOCAL_MODULE_TAGS := optional
LOCAL_MULTILIB := 32
include $(BUILD_SHARED_LIBRARY)

# 7. libshim_camera: android::CameraParameters_EXT de HTC (17 símbolos de la
#    libcamera_client.so de stock) para libcam.device1/paramsmgr/client/camadapter
#    (ver libshim_camera.cpp). La pila de cámara MTK es solo de 32 bits.
include $(CLEAR_VARS)
LOCAL_SRC_FILES := libshim_camera.cpp
LOCAL_MODULE := libshim_camera
LOCAL_MODULE_TAGS := optional
LOCAL_MULTILIB := 32
include $(BUILD_SHARED_LIBRARY)
