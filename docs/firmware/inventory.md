# OP6505L1 Firmware Inventory — `CPH2805_17.0.0.101(EX01)` (India)

Codename: **prado** (OnePlus project name, seen in `odm/firmware/tp/prado/` and `ro.oplus.audio.*.para=Prado_…`). `ro.product.device` is `OP6505L1`. The generic `ossi` in system/vendor props is the shared Oplus image name, not this device.

Source: `~/android/stock_fw/nordce6.zip` (full A/B OTA, `ota-id=CPH2805_11.C.11_1110_202611041134`).
Generated 2026-12-20 from `raw_imgs/`, `extracted/`, `payload_manifest.txt`, `arb_avb_report.txt`.
Every value below was read from the dump unless marked **DERIVED** or **VERIFY ON DEVICE**.

---

## ⚠️ Corrections to the master plan

| Plan said | Firmware says | Impact |
| :--- | :--- | :--- |
| `vbmeta_system` rollback index location `1` | **`2`** | Plan's Section 4 snippet is wrong. Use 2. |
| `vbmeta_vendor` rollback index location `2` | **`5`** | Plan's Section 4 snippet is wrong. Use 5. |
| (not mentioned) | `boot` chained at location **4**, `dtbo` at **3**, `recovery` at **1** | All three are chained partitions with their own RSA4096 key, not hash descriptors in `vbmeta`. |
| `vbmeta_system/vendor` key `SHA256_RSA4096` | Stock uses **`SHA256_RSA2048`** | Either algorithm works with an unlocked bootloader. Use 4096 with the test key (as in the plan) or 2048, but be consistent. |
| `ro.product.first_api_level=36` | `vendor`: **34**, `odm`: **36** | Vendor is frozen at Android 14 (GRF): `ro.board.api_level=34`, `ro.board.first_api_level=34`, `ro.vendor.build.version.release=14`. Set `BOARD_SHIPPING_API_LEVEL := 34` and `PRODUCT_SHIPPING_API_LEVEL := 36`. |
| `ro.sf.lcd_density=476` | **560** (`my_product/build.prop`), with `ro.oplus.density.fhd_default=480` | Lineage has no Oplus resolution switch. Use **480** for 1272×2772. 560 is for the oplus "qhd" mode. |
| `NFC not supported on CPH2805` | `odm` ships the NXP SN100x NFC HAL (`init.SN100x.nfc.rc`, `nfc-service-nxp.rc`) | `odm` is shared across SKUs. Confirm on the phone that NFC hardware is absent before dropping the HAL. |
| Kernel `6.1.157` | `6.1.157-android14-11-o-gf5ec2d744f81` | Confirmed. GKI `android14-6.1`, so the boot image `os_version` is 14 while `init_boot` is 17. |

---

## 2.1 Partition layout & dynamic partitions

| Field | Value |
| :--- | :--- |
| Super group | `qti_dynamic_partitions` |
| `BOARD_QTI_DYNAMIC_PARTITIONS_SIZE` | `15908995072` (payload manifest) |
| `BOARD_SUPER_PARTITION_SIZE` | `15913189376` — **DERIVED** (group + 4 MiB, the AOSP VAB convention). **VERIFY ON DEVICE:** `fastboot getvar partition-size:super` |
| Virtual A/B | `ro.virtual_ab.enabled=true`, `ro.virtual_ab.compression.enabled=true`, VABC `lz4`, COW v2 |
| Group members | `system system_ext vendor product my_product odm my_engineering vendor_dlkm system_dlkm my_stock my_heytap my_carrier my_region my_bigball my_manifest` |
| fstab also lists (absent in this OTA) | `my_company`, `my_preload` (both `nofail`) |
| FS types | `system system_ext product vendor odm my_*` = **erofs**. `vendor_dlkm system_dlkm` = **ext4**. `userdata` = **f2fs**. `metadata` = **f2fs** (not ext4 as the plan said). |
| OTA block size | 4096 |

Fixed partition sizes (= payload image size):

| Partition | Bytes | Hex |
| :--- | ---: | :--- |
| boot | 100663296 | 0x6000000 (96 MiB) |
| init_boot | 8388608 | 0x800000 (8 MiB) |
| vendor_boot | 100663296 | 0x6000000 (96 MiB) |
| recovery | 104857600 | 0x6400000 (100 MiB) |
| dtbo | 25165824 | 0x1800000 (24 MiB) |
| vbmeta | 12288 | |
| vbmeta_system / vbmeta_vendor | 4096 each | |

Dynamic partition image sizes (stock): system 810864640, system_ext 943845376, product 156733440, vendor 463740928, odm 1790943232, vendor_dlkm 113483776, system_dlkm 12431360, my_product 2280427520, my_stock 3356401664, my_region 11968512, my_manifest 413696, my_engineering/my_heytap/my_carrier/my_bigball 335872.

**A dedicated `recovery` partition exists** (A/B). So Lineage recovery goes to `recovery`, not `vendor_boot`: `BOARD_USES_RECOVERY_AS_BOOT` stays unset and `BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT` is not needed.

## 2.2 Boot, ramdisk & AVB / ARB

| Field | Value |
| :--- | :--- |
| `boot` header version | 4 (kernel only, ramdisk size 0, empty cmdline) |
| `init_boot` present | **Yes** (generic ramdisk, LZ4) |
| `vendor_boot` header version | 4, one vendor ramdisk (LZ4, 24753727 B), DTB 4018927 B |
| `BOARD_KERNEL_PAGESIZE` | 4096 |
| Base / offsets | kernel `0x00008000`, ramdisk `0x01000000`, tags `0x00000100`, dtb `0x01f00000` → `BOARD_KERNEL_BASE := 0x00000000` |
| Vendor cmdline | `video=vfb:640x400,bpp=32,memsize=3072000 log_buf_len=2M nosoftlockup bootconfig` |
| Bootconfig | `androidboot.hardware=qcom`, `androidboot.memcg=1`, `androidboot.usbcontroller=a600000.dwc3`, `androidboot.load_modules_parallel=true` |
| DTB (`vendor_boot`) | 8 FDTs: volcano ×2, cliffs ×2, pineapple ×2, pineapplep ×2 → `extracted/dtb/` |
| DTBO | 11 overlays → `extracted/dtbo/` |

AVB (full output in `arb_avb_report.txt`):

| Image | Algorithm | Rollback index | Location in `vbmeta` |
| :--- | :--- | ---: | :--- |
| vbmeta | SHA256_RSA4096 | 0 | – (flags 0) |
| vbmeta_system | SHA256_RSA2048 | **1793491200** | **2** (system, system_ext, product) |
| vbmeta_vendor | SHA256_RSA2048 | **1793491200** | **5** (vendor) |
| boot | SHA256_RSA4096 | 0 | 4 (chained) |
| dtbo | SHA256_RSA4096 | 0 | 3 (chained) |
| recovery | SHA256_RSA4096 | 1 | 1 (chained) |
| init_boot, vendor_boot, vendor_dlkm, system_dlkm | hash descriptors inside `vbmeta` | – | – |

`odm` and `my_*` are **not in any vbmeta**. They are verified with `/vendor/etc/oplus_avb.pubkey` (`avb_keys=` in the fstab).

ARB eFuse: the bootloader-chain images (`xbl abl tz hyp aop devcfg keymaster qupfw uefisecapp shrm cpucp modem bluetooth dsp …`) were dumped **only for reference** and are never to be flashed or packaged.

## 2.3 Key stock `build.prop` values

```ini
ro.build.fingerprint=OnePlus/CPH2805IN/OP6505L1:17/CP2A.260605.016/B.R4T2.189c344_e31395_e1e419:user/release-keys
ro.system.build.fingerprint=qti/qssi_64/qssi_64:17/CP2A.260605.016/1793607778370:user/release-keys
ro.vendor.build.fingerprint=oplus/ossi/ossi:14/UKQ1.231108.001/1793719950218:user/release-keys
ro.build.version.release=17
ro.build.version.sdk=37
ro.board.api_level=34
ro.board.first_api_level=34
ro.product.first_api_level=34   # vendor; odm/product says 36
ro.build.version.security_patch=2026-11-01
ro.vendor.build.security_patch=2026-11-01
ro.soc.manufacturer=QTI
ro.soc.model=        # not set in any build.prop (runtime from kernel)
# SoC: Snapdragon 7s Gen 4 (per user). Platform "volcano". The stock vendor_boot DTB
# supports Volcano (msm-id 0x27c = 636, dtb.6) and Volcano6 (0x280 = 640, dtb.7);
# which one this phone is must be read on the device: /sys/devices/soc0/soc_id.
# Earlier note "SM7635" was an unverified assumption and is withdrawn.
# Wi-Fi: QCA6750, qca_cld3 driver (qca_cld3_qca6750.ko), configs vendor/etc/wifi/qca6750.
ro.board.platform=volcano
ro.hardware.egl=adreno
ro.hardware.vulkan=adreno
ro.product.vendor.device=ossi
ro.product.odm.device=OP6505L1
ro.product.odm.model=CPH2805
ro.product.odm.name=CPH2805IN
ro.oplus.image.my_product.type=25861   # project number
ro.sf.lcd_density=560   # my_product; fhd_default=480
ro.oplus.resolution.high=1272,2772
ro.oplus.resolution.low=1080,2354
ro.oplus.display.screenhole.positon=599,46:673,120
```

## 2.4 fstab, init, encryption, overlays, modules

* **fstab:** `vendor/etc/fstab.qcom` and `vendor_boot` `first_stage_ramdisk/fstab.qcom`. Both list ext4 and erofs entries for each logical partition.
* **Encryption:** `fileencryption=aes-256-xts:aes-256-cts:v2+inlinecrypt_optimized+wrappedkey_v0`, `metadata_encryption=aes-256-xts:wrappedkey_v0`, `keydirectory=/metadata/vold/metadata_encryption`, `checkpoint=fs`, `fscompress`. UFS node `1d84000.ufshc`.
* **Vendor init (`vendor/etc/init/hw/`):** `init.qcom.rc`, `init.target.rc`, `init.qti.kernel.rc`, `init.qti.ufs.rc`, `init.qcom.usb.rc`, `init.qcom.factory.rc` (+ `oem_ftm` ones, factory only, to be dropped).
* **ODM init (`odm/etc/init/`):** `init.oplus.sensor.rc`, `init.oplus.bt.rc`, `init.oplus.mm.rc`, `init.touchDaemon.rc`, `init.multimedia.rc`, `init.network.rc`, `init.SN100x.nfc.rc`, `init.camera_*.rc`, `oplus_performance.rc`, …
* **UDFPS X/Y/R:** not stored in any prop or overlay in the dump. **VERIFY ON DEVICE** (stock `dumpsys fingerprint` / `dumpsys display`, or measure). The cutout is known: hole at `599,46 – 673,120`.
* **Rounded corners / cutout path:** derive from `screenhole.positon` above. Stock framework-res overlay values are in `my_product` overlays (to be pulled by aospdtgen).
* **Kernel modules:** `vendor_boot` 488 `.ko` (`modules.load` 143 lines, plus `modules.load.recovery` and `modules.blocklist`), `vendor_dlkm` 427 `.ko`, `system_dlkm` 120 `.ko` (GKI).

### HAL table

| Subsystem | Type | Version | Service binary |
| :--- | :--- | :--- | :--- |
| KeyMint / Gatekeeper | AIDL / AIDL | keymint 3 (+ISecureClock, ISharedSecret, IRemotelyProvisionedComponent) / IGatekeeper | `android.hardware.security.keymint-service-qti`, `android.hardware.gatekeeper-service-qti` |
| Graphics Composer | AIDL | composer3 v2 | `vendor.qti.hardware.display.composer-service` |
| Audio | HIDL | `@7.1::IDevicesFactory` (+ AIDL bluetooth.audio v3) | `android.hardware.audio.service_64` |
| Camera | AIDL | camera.provider v2 | `vendor.qti.camera.provider-service_64` |
| Biometrics | AIDL | fingerprint v3, face v3 | `vendor.oplus.hardware.biometrics.fingerprint@2.1-service_uff` |
| Power / Thermal / Health | AIDL | power v4, power.stats v2 / thermal v1 / health v2 | `android.hardware.power-service`, `android.hardware.power.stats-impl.oplus` / `android.hardware.thermal-service.qti` / `android.hardware.health-service.qti` |
| Sensors / ConsumerIR | AIDL | sensors v2 (multihal) / ir v1 | `android.hardware.sensors-service.multihal` / `android.hardware.ir-service` |
| Vibrator / Light | AIDL | vibrator v2 / light v2 | `vendor.oplus.hardware.vibrator-service` |
| Wi-Fi / Bluetooth | AIDL / HIDL | wifi, supplicant v2, hostapd / bluetooth 1.1 | `android.hardware.wifi-service`, `vendor.oplus.hardware.wifi-aidl-service` / `android.hardware.bluetooth@1.1-service-qti` |
| Radio / RIL / IMS | AIDL | radio.config v2, qtiradioconfig v4, qti IMS | QTI `qcrild` (vendor RIL) |
| NFC | AIDL | android.hardware.nfc + vendor.nxp / oplus nfc v2 | NXP SN100x (see note on CPH2805) |

---

## Open items (need the phone)

1. `fastboot getvar partition-size:super` → confirm `BOARD_SUPER_PARTITION_SIZE`.
2. UDFPS sensor X / Y / radius.
3. Whether NFC hardware exists on your CPH2805 unit.
4. Back up `persist`, `modemst1`, `modemst2`, `fsg`, `fsc` before any flashing (plan Phase 4.2).
