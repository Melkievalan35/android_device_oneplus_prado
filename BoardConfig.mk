#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
# OnePlus Nord CE6 (prado, ro.product.device OP6505L1) — base: CPH2805_17.0.0.101(EX01)
# Every value here was read from ~/android/firmware_dump (see inventory.md and
# arb_avb_report.txt). Read CLAUDE.md before editing.
#

DEVICE_PATH := device/oneplus/prado
KERNEL_PREBUILT_DIR := device/oneplus/prado-kernel

# ---------------------------------------------------------------------------
# A/B — ANTI-ROLLBACK SAFETY
# ONLY OS and kernel partitions. NEVER add xbl, xbl_config, abl, tz, hyp, aop,
# devcfg, keymaster/keymint, qupfw, uefisecapp, shrm, cpucp, modem, bluetooth,
# dsp or any other bootloader-chain image here: a lower ARB counter hard-bricks.
# ---------------------------------------------------------------------------
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    dtbo \
    init_boot \
    odm \
    product \
    recovery \
    system \
    system_dlkm \
    system_ext \
    vendor \
    vendor_boot \
    vendor_dlkm \
    vbmeta \
    vbmeta_system \
    vbmeta_vendor

# Architecture (64-bit only: stock ro.zygote=zygote64, abilist32 empty)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := cortex-a76

TARGET_SUPPORTS_64_BIT_APPS := true
TARGET_SUPPORTS_32_BIT_APPS := false

# OTA assert: the phone reports ro.product.device=OP6505L1; prado is the project name
TARGET_OTA_ASSERT_DEVICE := OP6505L1,prado

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := volcano
TARGET_NO_BOOTLOADER := true

# Platform
TARGET_BOARD_PLATFORM := volcano

# The vendor side is stock Android 14 code (stock ro.board.api_level=34). The
# release default makes ro.vendor.api_level 202504, and init then refuses
# services without a user line, cnss-daemon (Wi-Fi) among them; the camera
# service also stops filtering metadata keys that the stock HAL does not know.
BOARD_API_LEVEL_PROP_OVERRIDE := 34
BOARD_USES_QCOM_HARDWARE := true

# Radio: stock runs qcrilNrd. AOSP's rild would only restart in a loop, because
# the library rild.libpath names does not exist (nor does it in stock).
ENABLE_VENDOR_RIL_SERVICE := true

# Audio (CAF sm8650 audio HAL, as on LineageOS FP6 / volcano)
AUDIO_FEATURE_ENABLED_DLKM := true
AUDIO_FEATURE_ENABLED_GEF_SUPPORT := true
AUDIO_FEATURE_ENABLED_INSTANCE_ID := true
AUDIO_FEATURE_ENABLED_AGM_HIDL := true
AUDIO_FEATURE_ENABLED_PAL_HIDL := true
AUDIO_FEATURE_ENABLED_PROXY_DEVICE := true
BOARD_SUPPORTS_OPENSOURCE_STHAL := true
TARGET_USES_QCOM_MM_AUDIO := true

# Wi-Fi: QCA6750, qca_cld3 driver (stock qca_cld3_qca6750.ko, vendor/etc/wifi/qca6750)
BOARD_WLAN_DEVICE := qcwcn
BOARD_HOSTAPD_DRIVER := NL80211
BOARD_HOSTAPD_PRIVATE_LIB := lib_driver_cmd_$(BOARD_WLAN_DEVICE)
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
BOARD_WPA_SUPPLICANT_PRIVATE_LIB := lib_driver_cmd_$(BOARD_WLAN_DEVICE)
WIFI_HAL_INTERFACE_COMBINATIONS := {{{STA}, 1}, {{AP}, 1}}, {{{STA}, 1}, {{P2P, NAN}, 1}}, {{{AP}, 2}}, {{{STA}, 2}}
WIFI_DRIVER_BUILT := qca_cld3
WIFI_DRIVER_DEFAULT := qca_cld3
WIFI_DRIVER_STATE_CTRL_PARAM := "/dev/wlan"
WIFI_DRIVER_STATE_OFF := "OFF"
WIFI_DRIVER_STATE_ON := "ON"
WIFI_FEATURE_HOSTAPD_11AX := true
WIFI_HIDL_UNIFIED_SUPPLICANT_SERVICE_RC_ENTRY := true
WPA_SUPPLICANT_VERSION := VER_0_8_X
# volcano is native in lineage-24.0: hardware/qcom-caf/common lists it in
# QCOM_BOARD_PLATFORMS and UM_6_1_FAMILY, so QCOM_HARDWARE_VARIANT := sm8650.

# ---------------------------------------------------------------------------
# Kernel — prebuilt stock GKI 6.1.157-android14-11 from ColorOS 17
# ---------------------------------------------------------------------------
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_BASE := 0x00000000
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_IMAGE_NAME := Image
BOARD_RAMDISK_USE_LZ4 := true

BOARD_KERNEL_CMDLINE := \
    video=vfb:640x400,bpp=32,memsize=3072000 \
    log_buf_len=2M \
    nosoftlockup

BOARD_BOOTCONFIG := \
    androidboot.hardware=qcom \
    androidboot.memcg=1 \
    androidboot.usbcontroller=a600000.dwc3 \
    androidboot.load_modules_parallel=true

# Bring-up only (plan Phase 6). REMOVE in Phase 7 before calling the build done.
BOARD_BOOTCONFIG += androidboot.selinux=permissive

BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)

# init_boot holds the generic ramdisk; stock uses header v4 too.
BOARD_INIT_BOOT_HEADER_VERSION := 4
BOARD_MKBOOTIMG_INIT_ARGS += --header_version $(BOARD_INIT_BOOT_HEADER_VERSION)

TARGET_KERNEL_VERSION := 6.1

TARGET_FS_CONFIG_GEN := $(DEVICE_PATH)/configs/config.fs

# Stock ships ELF-format data under lib64 (odm/lib64/sr_models.bin,
# sr_ref_models.bin, libAncHumanRetain.so). They are copied unchanged.
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true
TARGET_PREBUILT_KERNEL := $(KERNEL_PREBUILT_DIR)/Image

# The HALs need kernel UAPI headers. TARGET_KERNEL_SOURCE only generates them
# (see kernel-headers/Makefile); the stock Image above is what ships.
TARGET_KERNEL_SOURCE := $(DEVICE_PATH)/kernel-headers
TARGET_KERNEL_CONFIG := gki_defconfig
TARGET_FORCE_PREBUILT_KERNEL := true

# DTB: header v4 puts it in vendor_boot (never in the GKI boot.img).
# dtbs/00..07.dtb concatenate byte-for-byte to the stock vendor_boot DTB.
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_PREBUILT_DTBIMAGE_DIR := $(KERNEL_PREBUILT_DIR)/dtbs
BOARD_PREBUILT_DTBOIMAGE := $(KERNEL_PREBUILT_DIR)/dtbo.img

# Kernel modules (lists copied verbatim from stock; vendor_dlkm de-duplicated)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := $(wildcard $(KERNEL_PREBUILT_DIR)/vendor_ramdisk/*.ko)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := $(strip $(shell cat $(KERNEL_PREBUILT_DIR)/vendor_ramdisk/modules.load))
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(strip $(shell cat $(KERNEL_PREBUILT_DIR)/vendor_ramdisk/modules.load.recovery))
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_BLOCKLIST_FILE := $(KERNEL_PREBUILT_DIR)/vendor_ramdisk/modules.blocklist

BOARD_VENDOR_KERNEL_MODULES := $(wildcard $(KERNEL_PREBUILT_DIR)/vendor_dlkm/*.ko)
BOARD_VENDOR_KERNEL_MODULES_LOAD := $(strip $(shell cat $(KERNEL_PREBUILT_DIR)/vendor_dlkm/modules.load))
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(KERNEL_PREBUILT_DIR)/vendor_dlkm/modules.blocklist

# The GKI zram and zsmalloc stay out: stock never loads them (blocklisted in
# system_dlkm.modules.blocklist), and with them here depmod makes OnePlus's
# hybridswap_zram depend on the GKI zsmalloc. That one exports the same symbols
# as oplus_bsp_zsmalloc, so whichever loads second fails and zram can be missing.
PRADO_UNUSED_GKI_MODULES := zram.ko zsmalloc.ko
BOARD_SYSTEM_KERNEL_MODULES := $(filter-out $(addprefix %/,$(PRADO_UNUSED_GKI_MODULES)),$(wildcard $(KERNEL_PREBUILT_DIR)/system_dlkm/*.ko))
BOARD_SYSTEM_KERNEL_MODULES_LOAD := $(filter-out $(PRADO_UNUSED_GKI_MODULES),$(strip $(shell cat $(KERNEL_PREBUILT_DIR)/system_dlkm/modules.load)))

# ---------------------------------------------------------------------------
# Partitions (sizes from the ColorOS 17 payload manifest)
# ---------------------------------------------------------------------------
BOARD_FLASH_BLOCK_SIZE := 262144

BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600
BOARD_DTBOIMG_PARTITION_SIZE := 25165824

# Group size is exact (payload manifest). Super size is DERIVED (group + 4 MiB):
# confirm with `fastboot getvar partition-size:super` before the first full flash.
BOARD_SUPER_PARTITION_SIZE := 15913189376
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 15908995072
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := \
    odm \
    product \
    system \
    system_dlkm \
    system_ext \
    vendor \
    vendor_dlkm

BOARD_USES_METADATA_PARTITION := true
BOARD_USES_VENDOR_DLKMIMAGE := true
BOARD_USES_SYSTEM_DLKMIMAGE := true

BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SYSTEM_DLKMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs

TARGET_COPY_OUT_ODM := odm
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_DLKM := system_dlkm
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm

TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true

# ---------------------------------------------------------------------------
# Properties
# ---------------------------------------------------------------------------
TARGET_ODM_PROP += $(DEVICE_PATH)/properties/odm.prop
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/properties/product.prop
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/properties/system.prop
TARGET_SYSTEM_EXT_PROP += $(DEVICE_PATH)/properties/system_ext.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/properties/vendor.prop

# ---------------------------------------------------------------------------
# Recovery — dedicated A/B `recovery` partition, ramdisk-only (stock
# recovery.img has kernel_size 0; the bootloader takes the kernel from boot).
# ---------------------------------------------------------------------------
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/etc/fstab.qcom
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_RECOVERY_UI_MARGIN_HEIGHT := 125

# ---------------------------------------------------------------------------
# Security patch
# ---------------------------------------------------------------------------
VENDOR_SECURITY_PATCH := 2026-11-01
BOOT_SECURITY_PATCH := 2026-11-01

# ---------------------------------------------------------------------------
# Verified Boot — chain layout and rollback indices MATCH STOCK
# (arb_avb_report.txt). The master plan's Section 4 snippet used locations
# 1/2 for vbmeta_system/vbmeta_vendor; stock is 2/5. Stock chains boot (4),
# dtbo (3) and recovery (1) too. Rollback indices must be >= stock.
# ---------------------------------------------------------------------------
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3
BOARD_AVB_ROLLBACK_INDEX := 0

BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1

BOARD_AVB_VBMETA_SYSTEM := system system_ext product
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := 1793491200
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 2

BOARD_AVB_DTBO_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_DTBO_ALGORITHM := SHA256_RSA4096
BOARD_AVB_DTBO_ROLLBACK_INDEX := 0
BOARD_AVB_DTBO_ROLLBACK_INDEX_LOCATION := 3

BOARD_AVB_BOOT_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_BOOT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_BOOT_ROLLBACK_INDEX := 0
BOARD_AVB_BOOT_ROLLBACK_INDEX_LOCATION := 4

BOARD_AVB_VBMETA_VENDOR := vendor odm
BOARD_AVB_VBMETA_VENDOR_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_VENDOR_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX := 1793491200
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX_LOCATION := 5

# ---------------------------------------------------------------------------
# SELinux
# ---------------------------------------------------------------------------
include device/qcom/sepolicy_vndr/SEPolicy.mk
include hardware/oplus/sepolicy/qti/SEPolicy.mk
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor

# ---------------------------------------------------------------------------
# VINTF — stock vendor fragments come from the blobs (Phase 3)
# ---------------------------------------------------------------------------
DEVICE_MANIFEST_FILE += $(DEVICE_PATH)/manifest.xml
DEVICE_MATRIX_FILE := $(DEVICE_PATH)/device_compatibility_matrix.xml
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE := \
    $(DEVICE_PATH)/framework_compatibility_matrix.xml \
    hardware/qcom-caf/common/vendor_framework_compatibility_matrix.xml

# Radio HALs. Stock picks the dual or single SIM file through a /proc link made
# by oplus_mdmfeature.ko, which defaults to dsds (as does vendor/build.prop).
ODM_MANIFEST_FILES := vendor/oneplus/prado/proprietary/odm/etc/vintf/telephony_manifest_dsds.xml


# Proprietary files
include vendor/oneplus/prado/BoardConfigVendor.mk
