#
# Copyright (C) 2026 HTC One A9s (e36_ml) LineageOS 14.1 Bring-up
#

# Heredar configuración telefónica base de 64 bits
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Heredar configuración específica del dispositivo
$(call inherit-product, device/htc/e36_ml/device.mk)

# Heredar configuración común de LineageOS 14.1 (cm-14.1)
$(call inherit-product, vendor/cm/config/common_full_phone.mk)

# Identificadores de producto LineageOS 14.1
PRODUCT_NAME := lineage_e36_ml
PRODUCT_DEVICE := e36_ml
PRODUCT_BRAND := htc
PRODUCT_MODEL := HTC One A9s
PRODUCT_MANUFACTURER := HTC

PRODUCT_GMS_CLIENTID_BASE := android-htc

# Huella basada en el firmware real Telcel 1.01.600.1 (htc_e36_ml_uhl)
PRODUCT_BUILD_PROP_OVERRIDES += \
    PRODUCT_NAME=e36_ml_uhl_00600 \
    TARGET_DEVICE=htc_e36_ml_uhl \
    BUILD_FINGERPRINT="htc/e36_ml_uhl_00600/htc_e36_ml_uhl:6.0/MRA58K/823893.1:user/release-keys" \
    PRIVATE_BUILD_DESC="1.01.600.1 8.0_g CL823893 release-keys"
