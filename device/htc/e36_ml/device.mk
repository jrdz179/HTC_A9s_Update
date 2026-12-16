#
# Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
#

LOCAL_PATH := device/htc/e36_ml

# Pantalla HD 720p (xhdpi, 320 dpi confirmado en build.prop)
PRODUCT_AAPT_CONFIG := normal
PRODUCT_AAPT_PREF_CONFIG := xhdpi

# Dalvik / ART heap para equipo con 2-3 GB RAM y pantalla 720p
$(call inherit-product, frameworks/native/build/phone-xhdpi-2048-dalvik-heap.mk)

# Rootdir (init, fstab, ueventd adaptados del ramdisk real de Telcel 1.01.600.1)
PRODUCT_PACKAGES += \
    fstab.mt6755 \
    init.mt6755.rc \
    init.mt6755.usb.rc \
    init.project.rc \
    init.modem.rc \
    init.e36_ml.perms.rc \
    init.e36_ml.thermal.rc \
    ueventd.mt6755.rc

# Shims de compatibilidad para blobs Android 6.0 -> LineageOS 14.1
# libion de AOSP: lo requieren gralloc/hwcomposer/libGLES_mali/libion_mtk (DT_NEEDED)
PRODUCT_PACKAGES += \
    libion

PRODUCT_PACKAGES += \
    libshim_xlog \
    libshim_ioctl \
    libshim_audio \
    libshim_ui \
    libshim_icu \
    libshim_ifc \
    libshim_camera

# Audio / Media / Wi-Fi / Conectividad base de AOSP/LineageOS 14.1
PRODUCT_PACKAGES += \
    audio.a2dp.default \
    audio.usb.default \
    audio.r_submix.default \
    libaudio-resampler \
    libtinyalsa \
    libtinycompress \
    libtinyxml \
    libwpa_client \
    hostapd \
    wpa_supplicant \
    wpa_supplicant.conf \
    dhcpcd.conf

# Permisos de hardware estándar verificados en /system/etc/permissions/ del equipo real
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.bluetooth.xml:system/etc/permissions/android.hardware.bluetooth.xml \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:system/etc/permissions/android.hardware.bluetooth_le.xml \
    frameworks/native/data/etc/android.hardware.camera.xml:system/etc/permissions/android.hardware.camera.xml \
    frameworks/native/data/etc/android.hardware.camera.autofocus.xml:system/etc/permissions/android.hardware.camera.autofocus.xml \
    frameworks/native/data/etc/android.hardware.camera.flash-autofocus.xml:system/etc/permissions/android.hardware.camera.flash-autofocus.xml \
    frameworks/native/data/etc/android.hardware.camera.front.xml:system/etc/permissions/android.hardware.camera.front.xml \
    frameworks/native/data/etc/android.hardware.fingerprint.xml:system/etc/permissions/android.hardware.fingerprint.xml \
    frameworks/native/data/etc/android.hardware.location.gps.xml:system/etc/permissions/android.hardware.location.gps.xml \
    frameworks/native/data/etc/android.hardware.nfc.xml:system/etc/permissions/android.hardware.nfc.xml \
    frameworks/native/data/etc/android.hardware.nfc.hce.xml:system/etc/permissions/android.hardware.nfc.hce.xml \
    frameworks/native/data/etc/android.hardware.sensor.accelerometer.xml:system/etc/permissions/android.hardware.sensor.accelerometer.xml \
    frameworks/native/data/etc/android.hardware.sensor.compass.xml:system/etc/permissions/android.hardware.sensor.compass.xml \
    frameworks/native/data/etc/android.hardware.sensor.light.xml:system/etc/permissions/android.hardware.sensor.light.xml \
    frameworks/native/data/etc/android.hardware.sensor.proximity.xml:system/etc/permissions/android.hardware.sensor.proximity.xml \
    frameworks/native/data/etc/android.hardware.telephony.gsm.xml:system/etc/permissions/android.hardware.telephony.gsm.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:system/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:system/etc/permissions/android.hardware.usb.accessory.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:system/etc/permissions/android.hardware.usb.host.xml \
    frameworks/native/data/etc/android.hardware.wifi.xml:system/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.hardware.wifi.direct.xml:system/etc/permissions/android.hardware.wifi.direct.xml \
    frameworks/native/data/etc/handheld_core_hardware.xml:system/etc/permissions/handheld_core_hardware.xml

# Fase 3: teclas capacitivas, botones del audífono y touch (de stock)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/keylayout/himax-touchscreen-cap.kl:system/usr/keylayout/himax-touchscreen-cap.kl \
    $(LOCAL_PATH)/configs/keylayout/ACCDET.kl:system/usr/keylayout/ACCDET.kl \
    $(LOCAL_PATH)/configs/keylayout/fp_irq.kl:system/usr/keylayout/fp_irq.kl \
    $(LOCAL_PATH)/configs/idc/himax-touchscreen.idc:system/usr/idc/himax-touchscreen.idc

# Fase 5: perfiles de grabación para las 2 cámaras (stock no trae media_profiles.xml)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/configs/media_profiles.xml:system/etc/media_profiles.xml

# Configuración EGL (instalada vía BOARD_EGL_CFG en BoardConfig.mk)

# Propiedades de sistema
# Fase 3: no precargar GL en zygote; libGLES_mali deja abierto /proc/ged y
# zygote aborta con "Not whitelisted : /proc/ged" (fd_utils-inl.h).
PRODUCT_PROPERTY_OVERRIDES += \
    ro.zygote.disable_gl_preload=1

PRODUCT_PROPERTY_OVERRIDES += \
    ro.sf.lcd_density=320 \
    ro.opengles.version=196608 \
    persist.fuse_sdcard=true \
    wifi.interface=wlan0 \
    wifi.direct.interface=p2p0 \
    wifi.tethering.interface=ap0 \
    mediatek.wlan.chip=CONSYS_MT6755 \
    mediatek.wlan.module.postfix=_consys_mt6755 \
    rild.libpath=mtk-ril.so \
    rild.libargs=-d /dev/ttyC0 \
    ro.telephony.sim.count=1 \
    persist.radio.multisim.config=ss \
    ro.telephony.default_network=9

# Incluir blobs propietarios generados localmente por extract-files.sh
$(call inherit-product-if-exists, vendor/htc/e36_ml/e36_ml-vendor.mk)
