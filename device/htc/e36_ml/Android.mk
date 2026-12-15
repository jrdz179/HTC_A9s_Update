#
# Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
#

LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),e36_ml)
include $(call all-makefiles-under,$(LOCAL_PATH))
endif
