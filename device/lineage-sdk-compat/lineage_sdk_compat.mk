#
# org.lineageos.platform (Lineage SDK) for a non-Lineage ROM.
#
# The bronco device tree carries static RROs (LineageSdkDevice, LineageSdkCommon)
# and HAL services (vendor.lineage.health / livedisplay / touch) that need the
# Lineage SDK platform library and its permission allowlists. Lineage ships these
# from vendor/lineage/config/lineage_sdk_common.mk; Halcyon and AOSPA do not have
# vendor/lineage, so this include provides the same thing from the device tree.
#
# Source: LineageOS/android_vendor_lineage (config/lineage_sdk_common.mk),
# adapted from Project Infinity X's vendor/infinity/config/lineage_sdk_common.mk.
#

# Permissions for lineage sdk services
PRODUCT_COPY_FILES += \
    device/motorola/bronco/lineage-sdk-compat/permissions/org.lineageos.android.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/org.lineageos.android.xml \
    device/motorola/bronco/lineage-sdk-compat/permissions/org.lineageos.globalactions.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/org.lineageos.globalactions.xml \
    device/motorola/bronco/lineage-sdk-compat/permissions/org.lineageos.hardware.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/org.lineageos.hardware.xml \
    device/motorola/bronco/lineage-sdk-compat/permissions/org.lineageos.health.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/org.lineageos.health.xml \
    device/motorola/bronco/lineage-sdk-compat/permissions/org.lineageos.livedisplay.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/org.lineageos.livedisplay.xml \
    device/motorola/bronco/lineage-sdk-compat/permissions/org.lineageos.profiles.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/org.lineageos.profiles.xml \
    device/motorola/bronco/lineage-sdk-compat/permissions/org.lineageos.settings.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/org.lineageos.settings.xml \
    device/motorola/bronco/lineage-sdk-compat/permissions/org.lineageos.trust.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/org.lineageos.trust.xml \
    device/motorola/bronco/lineage-sdk-compat/permissions/lineage-sysconfig.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/sysconfig/lineage-sysconfig.xml

# Lineage Platform Library
PRODUCT_PACKAGES += \
    org.lineageos.platform-res \
    org.lineageos.platform

# AOSP has no support of loading framework resources from /system_ext
# so the SDK has to stay in /system for now
PRODUCT_ARTIFACT_PATH_REQUIREMENT_ALLOWED_LIST += \
    system/framework/org.lineageos.platform-res.apk \
    system/framework/org.lineageos.platform.jar

# Allow-list odex and vdex when OVERRIDE_DISABLE_DEXOPT_ALL isn't set.
ifneq ($(OVERRIDE_DISABLE_DEXOPT_ALL),true)
PRODUCT_ARTIFACT_PATH_REQUIREMENT_ALLOWED_LIST += \
    system/framework/oat/%/org.lineageos.platform.odex \
    system/framework/oat/%/org.lineageos.platform.vdex
endif
