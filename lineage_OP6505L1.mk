#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base_telephony.mk)

# Inherit from device
$(call inherit-product, device/oneplus/OP6505L1/device.mk)

# Inherit some common Lineage stuff.
$(call inherit-product, vendor/lineage/config/common_full_phone.mk)

PRODUCT_DEVICE := OP6505L1
PRODUCT_NAME := lineage_OP6505L1
PRODUCT_BRAND := OnePlus
PRODUCT_MODEL := CPH2805
PRODUCT_MANUFACTURER := OnePlus

PRODUCT_GMS_CLIENTID_BASE := android-oneplus

PRODUCT_BUILD_PROP_OVERRIDES += \
    DeviceName=OP6505L1 \
    DeviceProduct=CPH2805IN \
    SystemDevice=OP6505L1 \
    SystemName=CPH2805IN

PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="CPH2805IN-user 17 CP2A.260605.016 B.R4T2.189c344_e31395_e1e419 release-keys" \
    BuildFingerprint=OnePlus/CPH2805IN/OP6505L1:17/CP2A.260605.016/B.R4T2.189c344_e31395_e1e419:user/release-keys
