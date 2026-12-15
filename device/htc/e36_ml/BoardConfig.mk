#
# Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
#
# Parámetros verificados contra el respaldo real Telcel 1.01.600.1
# (htc_e36_ml_uhl, MID 2PWD10000, CID HTC__332, MT6755)
#

DEVICE_PATH := device/htc/e36_ml

# Platform & Bootloader
TARGET_BOARD_PLATFORM := mt6755
TARGET_BOOTLOADER_BOARD_NAME := mt6755
TARGET_NO_BOOTLOADER := true
BOARD_VENDOR := htc

# Architecture (ARM64 + ARM32 multilib, Cortex-A53 confirmado en build.prop)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv7-a-neon
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53

TARGET_CPU_SMP := true
ARCH_ARM_HAVE_TLS_REGISTER := true
TARGET_BOARD_SUFFIX := _64
TARGET_USES_64_BIT_BINDER := true

# Kernel (precompilado extraído del boot.img stock Telcel 1.01.600.1)
# Linux version 3.18.22-perf-01049-g2f15fb2 (Image.gz + 3 DTBs concatenados)
# Offsets exactos verificados en la cabecera ANDROID! de boot.img:
#   kernel_addr  = 0x40080000 (base 0x40078000 + 0x00008000)
#   ramdisk_addr = 0x45000000 (base 0x40078000 + 0x04f88000)
#   second_addr  = 0x40f00000 (base 0x40078000 + 0x00e88000)
#   tags_addr    = 0x44000000 (base 0x40078000 + 0x03f88000)
#   pagesize     = 2048
#   board name   = "boot:0"
#   cmdline      = "bootopt=64S3,32N2,64N2"
# Nota: androidboot.selinux=permissive se añade para Fase 2 (bring-up inicial).
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2 androidboot.selinux=permissive
BOARD_KERNEL_BASE := 0x40078000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x04f88000
BOARD_SECOND_OFFSET := 0x00e88000
BOARD_TAGS_OFFSET := 0x03f88000
BOARD_MKBOOTIMG_ARGS := \
    --kernel_offset $(BOARD_KERNEL_OFFSET) \
    --ramdisk_offset $(BOARD_RAMDISK_OFFSET) \
    --second_offset $(BOARD_SECOND_OFFSET) \
    --tags_offset $(BOARD_TAGS_OFFSET) \
    --board boot:0

TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/kernel

# Partitions (tamaños exactos en bytes según partitions.txt del equipo real)
# boot     (mmcblk0p38): 24576 * 1024 = 25165824 (24 MiB)
# recovery (mmcblk0p39): 24576 * 1024 = 25165824 (24 MiB)
# cache    (mmcblk0p40): 229376 * 1024 = 234881024 (224 MiB)
# system   (mmcblk0p41): 3153920 * 1024 = 3229614080 (~3.01 GiB)
# userdata (mmcblk0p42): 26271744 * 1024 = 26902265856 (~25.05 GiB)
BOARD_BOOTIMAGE_PARTITION_SIZE := 25165824
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 25165824
BOARD_CACHEIMAGE_PARTITION_SIZE := 234881024
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 3229614080
BOARD_USERDATAIMAGE_PARTITION_SIZE := 26902265856
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_FLASH_BLOCK_SIZE := 131072 # (BOARD_KERNEL_PAGESIZE * 64)
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := false

# Display & Graphics (Mali-T860 MP2, 720x1280 5.0", OpenGL ES 3.0+)
USE_OPENGL_RENDERER := true
BOARD_EGL_CFG := $(DEVICE_PATH)/configs/egl.cfg
NUM_FRAMEBUFFER_SURFACE_BUFFERS := 3
TARGET_RUNNING_WITHOUT_SYNC_FRAMEWORK := false
TARGET_FORCE_HWC_FOR_VIRTUAL_DISPLAYS := true
PRESENT_TIME_OFFSET_FROM_VSYNC_NS := 0

# Audio (HAL propietario audio.primary.mt6755.so + TFA98xx + /dev/htc-acoustic)
# Android 7.1.2 compila audioserver en 32 bits por defecto; mantenemos shims multilib.
BOARD_USES_MTK_AUDIO := true

# Wi-Fi (CONSYS_MT6755 / WMT + wpa_supplicant nl80211)
# Nota: cm-14.1 no incluye libwifi-hal-mt66xx ni lib_driver_cmd_mt66xx por defecto;
# se omite BOARD_WLAN_DEVICE := MediaTek para enlazar el libwifi-hal estándar con NL80211.
WPA_SUPPLICANT_VERSION := VER_0_8_X
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_HOSTAPD_DRIVER := NL80211
WIFI_DRIVER_FW_PATH_PARAM := "/dev/wmtWifi"
WIFI_DRIVER_FW_PATH_STA := "STA"
WIFI_DRIVER_FW_PATH_AP := "AP"
WIFI_DRIVER_FW_PATH_P2P := "P2P"
WIFI_DRIVER_STATE_CTRL_PARAM := "/dev/wmtWifi"
WIFI_DRIVER_STATE_ON := "1"
WIFI_DRIVER_STATE_OFF := "0"

# Bluetooth
BOARD_HAVE_BLUETOOTH := true
BOARD_HAVE_BLUETOOTH_MTK := true

# RIL (MTK RIL propietario mtk-ril.so sobre /dev/ttyC0, single SIM)
BOARD_CONNECTIVITY_VENDOR := MediaTek
BOARD_CONNECTIVITY_MODULE := conn_soc

# Camera
USE_CAMERA_STUB := false

# Shims para compatibilidad de blobs Android 6.0 (M) en LineageOS 14.1 (N 7.1.2)
# - libshim_xlog.so: resuelve __xlog_buf_printf y __htclog_init_mask (usados por casi todos los HALs)
# - libshim_audio.so: resuelve los 8 métodos AudioSystem VoiceUnlock faltantes en AOSP 7.1.2
# - libshim_ui.so: compatibilidad UI/Fence para blobs gráficos/OMX si se requiere en runtime
TARGET_LD_SHIM_LIBS := \
    /system/lib/liblog.so|libshim_xlog.so \
    /system/lib64/liblog.so|libshim_xlog.so \
    /system/lib/hw/audio.primary.mt6755.so|libshim_audio.so \
    /system/lib64/hw/audio.primary.mt6755.so|libshim_audio.so \
    /system/lib/libMtkOmxVdecEx.so|libshim_ui.so \
    /system/lib64/hw/hwcomposer.mt6755.so|libshim_ui.so

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/fstab.mt6755
BOARD_HAS_LARGE_FILESYSTEM := true
BOARD_HAS_NO_SELECT_BUTTON := true
BOARD_SUPPRESS_SECURE_ERASE := true

# SELinux (kernel stock soporta policydb v30, compatible con Nougat;
# se inicia en permissive en Fase 2 y se endurece tras validar hardware)
# BOARD_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy

# Compatibilidad de compilación con blobs prebuilt antiguos
TARGET_NEEDS_PLATFORM_TEXT_RELOCATIONS := true
MALLOC_SVELTE := false

# Incluir BoardConfig del árbol vendor generado por extract-files.sh (si existe)
-include vendor/htc/e36_ml/BoardConfigVendor.mk
