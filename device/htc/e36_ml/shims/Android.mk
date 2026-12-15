#
# Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
#
# Shims multilib (32 + 64 bits) para cargar blobs Android 6.0 de HTC/MTK
# sobre el linker de LineageOS 14.1 (RTLD_NOW).
#

LOCAL_PATH := $(call my-dir)

# 1. libshim_xlog: __xlog_buf_printf (MediaTek) y __htclog_init_mask (HTC)
include $(CLEAR_VARS)
LOCAL_SRC_FILES := libshim_xlog.c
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
