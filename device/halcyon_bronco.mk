#
# Copyright (C) 2022 The LineageOS Project
#           (C) 2026 The Halcyon Project (bronco port)
#
# SPDX-License-Identifier: Apache-2.0
#
# Halcyon 17.0 "CallaLily" (Android 17) for the Motorola ThinkPhone (bronco).
# Derived from LineageOS' lineage_bronco.mk; the Lineage product inherit is
# replaced by vendor/halcyon/config/common.mk and the Lineage SDK is provided
# by the local lineage-sdk-compat include (see ../lineage-sdk-compat/).
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
TARGET_SUPPORTS_OMX_SERVICE := false
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit from bronco device
$(call inherit-product, device/motorola/bronco/device.mk)

# Stock Motorola camera prebuilt (see motocamera/motocamera.mk)
$(call inherit-product, device/motorola/bronco/motocamera/motocamera.mk)

# org.lineageos.platform + its permission allowlists. Required by the
# LineageSdkDevice / LineageSdkCommon static RROs in this device tree and by
# the vendor.lineage.{health,livedisplay,touch} HALs.
$(call inherit-product, device/motorola/bronco/lineage-sdk-compat/lineage_sdk_compat.mk)

# Inherit common Halcyon stuff
$(call inherit-product, vendor/halcyon/config/common.mk)

HALCYON_BUILD_TYPE := UNOFFICIAL

## Device identifier. This must come after all inclusions
PRODUCT_NAME := halcyon_bronco
PRODUCT_DEVICE := bronco
PRODUCT_MANUFACTURER := motorola
PRODUCT_BRAND := motorola
PRODUCT_MODEL := ThinkPhone by motorola

PRODUCT_GMS_CLIENTID_BASE := android-motorola

PRODUCT_BUILD_PROP_OVERRIDES += \
    DeviceProduct="bronco_g" \
    BuildDesc="bronco_g-user 16 W1TBS36H.1-63-2-9 c74e7-5da0b6 release-keys MW-413" \
    BuildFingerprint="motorola/bronco_g/bronco:16/W1TBS36H.1-63-2-9/c74e7-5da0b6:user/release-keys"
