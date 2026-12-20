#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# OnePlus Nord CE6 (prado)
#

LOCAL_PATH := device/oneplus/prado

# 64-bit only (stock: ro.zygote=zygote64)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)

# Virtual A/B with compression (stock: VABC lz4, COW v2)
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/vabc_features.mk)
PRODUCT_VIRTUAL_AB_COMPRESSION_METHOD := lz4

# APEX
$(call inherit-product, $(SRC_TARGET_DIR)/product/updatable_apex.mk)

# Emulated storage
$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# Qualcomm common definitions (vendor linker config, /vendor/rfs symlinks)
$(call inherit-product, hardware/qcom-caf/common/common.mk)

# API levels — vendor is frozen at Android 14 (GRF: ro.board.api_level=34),
# the device launched with Android 16 (odm ro.product.first_api_level=36).
BOARD_SHIPPING_API_LEVEL := 34
PRODUCT_SHIPPING_API_LEVEL := 36

# A/B
AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_system=true \
    POSTINSTALL_PATH_system=system/bin/otapreopt_script \
    FILESYSTEM_TYPE_system=erofs \
    POSTINSTALL_OPTIONAL_system=true

AB_OTA_POSTINSTALL_CONFIG += \
    RUN_POSTINSTALL_vendor=true \
    POSTINSTALL_PATH_vendor=bin/checkpoint_gc \
    FILESYSTEM_TYPE_vendor=erofs \
    POSTINSTALL_OPTIONAL_vendor=true

PRODUCT_PACKAGES += \
    checkpoint_gc \
    otapreopt_script \
    update_engine \
    update_engine_sideload \
    update_verifier

# Boot control (stock: AIDL android.hardware.boot-service.qti)
PRODUCT_PACKAGES += \
    android.hardware.boot-service.qti \
    android.hardware.boot-service.qti.recovery

# Fastbootd
PRODUCT_PACKAGES += \
    android.hardware.fastboot-service.example_recovery \
    fastbootd

# Health (stock: AIDL android.hardware.health-service.qti)
PRODUCT_PACKAGES += \
    android.hardware.health-service.qti \
    android.hardware.health-service.qti_recovery

# Wi-Fi Display: stock libmiracastsystem needs libmdnssd on /system
PRODUCT_PACKAGES += \
    libmdnssd

# Display
TARGET_SCREEN_HEIGHT := 2772
TARGET_SCREEN_WIDTH := 1272

# Kernel
PRODUCT_ENABLE_UFFD_GC := true

# Overlays
PRODUCT_ENFORCE_RRO_TARGETS := *

# Partitions
PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_BUILD_SUPER_PARTITION := false

# Product characteristics
PRODUCT_CHARACTERISTICS := nosdcard

# Rootdir — init scripts (factory/FTM-only ones removed)
PRODUCT_PACKAGES += \
    early_eth.sh \
    init.at.post_boot.sh \
    init.class_main.sh \
    init.crda.sh \
    init.kernel.post_boot-memory.sh \
    init.kernel.post_boot-volcano.sh \
    init.kernel.post_boot-volcano_2_2_1.sh \
    init.kernel.post_boot-volcano_3_2_1.sh \
    init.kernel.post_boot-volcano_default_4_3_1.sh \
    init.kernel.post_boot.sh \
    init.mdm.sh \
    init.qcom.class_core.sh \
    init.qcom.coex.sh \
    init.qcom.early_boot.sh \
    init.qcom.efs.sync.sh \
    init.qcom.post_boot.sh \
    init.qcom.sdio.sh \
    init.qcom.sensors.sh \
    init.qcom.sh \
    init.qcom.usb.sh \
    init.qti.kernel.debug-ftrace.sh \
    init.qti.kernel.debug-volcano.sh \
    init.qti.kernel.debug.sh \
    init.qti.kernel.early_debug-volcano.sh \
    init.qti.kernel.early_debug.sh \
    init.qti.kernel.sh \
    init.qti.media.sh \
    init.qti.qcv.sh \
    init.qti.write.sh \
    onetracker_period.sh \
    qca6234-service.sh \
    system_dlkm_modprobe.sh \
    vendor_modprobe.sh

# Rootdir — init configs
PRODUCT_PACKAGES += \
    fstab.qcom \
    init.qcom.rc \
    init.qcom.usb.rc \
    init.qti.kernel.rc \
    init.qti.ufs.rc \
    init.target.rc \
    ueventd.qcom.rc

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/rootdir/etc/fstab.qcom:$(TARGET_COPY_OUT_VENDOR_RAMDISK)/first_stage_ramdisk/fstab.qcom \
    $(LOCAL_PATH)/rootdir/etc/init.recovery.qcom.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.qcom.rc

# Soong namespaces
PRODUCT_SOONG_NAMESPACES += \
    $(LOCAL_PATH)

# ---------------------------------------------------------------------------
# Qualcomm HALs built from CAF source (hardware/qcom-caf/sm8650 etc.), as on
# LineageOS for volcano. The stock copies of these are not extracted.
# ---------------------------------------------------------------------------

# Audio: stock android.hardware.audio.service_64 and Bluetooth audio HAL stay
# stock; the HAL libraries below (incl. the sound trigger HAL) are source.
PRODUCT_PACKAGES += \
    android.hardware.audio@7.1-impl \
    android.hardware.audio.effect@7.0-impl \
    android.hardware.soundtrigger@2.3-impl \
    audio.bluetooth.default \
    audio.primary.volcano \
    audio.r_submix.default \
    audio.usb.default \
    audioadsprpcd \
    sound_trigger.primary.volcano

PRODUCT_PACKAGES += \
    lib_bt_aptx \
    lib_bt_ble \
    lib_bt_bundle \
    libagm_compress_plugin \
    libagm_mixer_plugin \
    libagm_pcm_plugin \
    libbatterylistener \
    libcustomva_intf \
    libfmpal \
    libhfp_pal \
    libhotword_intf \
    libqcompostprocbundle \
    libqcomvisualizer \
    libqcomvoiceprocessing \
    libvolumelistener

# Display
PRODUCT_PACKAGES += \
    android.hardware.graphics.mapper@4.0-impl-qti-display \
    vendor.qti.hardware.display.allocator-service \
    vendor.qti.hardware.display.composer-service \
    vendor.qti.hardware.display.demura-service

PRODUCT_PACKAGES += \
    init.qti.display_boot.rc \
    init.qti.display_boot.sh

# DRM
PRODUCT_PACKAGES += \
    android.hardware.drm-service.clearkey

# IPACM
PRODUCT_PACKAGES += \
    ipacm \
    IPACM_cfg.xml \
    IPACM_Filter_cfg.xml

# QSPA
PRODUCT_PACKAGES += \
    vendor.qti.qspa-service \
    qspa_vendor.rc

# Sensors (stock sub-HALs are loaded by the source multihal)
PRODUCT_PACKAGES += \
    android.hardware.sensors-service.multihal \
    sensors.dynamic_sensor_hal

# Thermal
PRODUCT_PACKAGES += \
    android.hardware.thermal-service.qti

# Wi-Fi (stock overlays and WCNSS_qcom_cfg.ini stay stock)
PRODUCT_PACKAGES += \
    android.hardware.wifi-service \
    hostapd \
    hostapd_cli \
    libwifi-hal-qcom \
    wpa_cli \
    wpa_supplicant \
    wpa_supplicant.conf

# Stock vendor blobs replaced by their source builds (the source module and the
# blob would install the same /vendor file). Listed in vendor-from-source.txt.
PRODUCT_PACKAGES += $(strip $(shell cat $(LOCAL_PATH)/vendor-from-source.txt))

# Proprietary files
$(call inherit-product, vendor/oneplus/prado/prado-vendor.mk)
