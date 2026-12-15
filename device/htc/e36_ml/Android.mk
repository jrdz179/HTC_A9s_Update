#
# Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
#

LOCAL_PATH := $(call my-dir)

ifeq ($(TARGET_DEVICE),e36_ml)
include $(call all-makefiles-under,$(LOCAL_PATH))

# Con kernel precompilado (sin fuentes de kernel), satisfacer dependencias
# de módulos de LineageOS 14.1 (ej. libtinyalsa) sobre KERNEL_OBJ/usr
# usando las cabeceras UAPI estándar de bionic.
$(TARGET_OUT_INTERMEDIATES)/KERNEL_OBJ/usr:
	@mkdir -p $@/include
endif
