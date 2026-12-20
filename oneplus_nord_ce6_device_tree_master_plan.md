# Master Plan: OnePlus Nord CE6 Custom ROM Device Tree (All-in-Claude Code)

**Target Device:** OnePlus Nord CE6 (`CPH2805` IN / `CPH2807` GLO)  
**Codename:** `OP6505L1`  
**SoC / Board:** Qualcomm Snapdragon 7s Gen 4 (`SM7635-AC`) / `volcano`  
**Target Firmware Base:** ColorOS 17 / Android 17 (`CPH2805_17.0.0.101(EX01)` IN, `CPH2807_17.0.0.101(EX01)` GLO)  
**Build Host:** ServerHive (Remote Linux Environment via SSH)  
**AI Tooling:** Claude Code (End-to-End Single-Agent Workflow)

---

> ### ⚠️ CRITICAL: Anti-Rollback (ARB) & Brick Prevention Warning
> OnePlus enforces **hardware eFuse Anti-Rollback (ARB)** on ColorOS 16.0.3.501+ and **ColorOS 17**. Flashing any bootloader, TrustZone, or modem image with a lower ARB counter than the device's blown eFuse causes an **irreversible hard brick**.
>
> **Non-Negotiable Rules for Custom ROM Building:**
> 1. **OS & Kernel Partitions ONLY:** Never include `xbl`, `xbl_config`, `abl`, `tz`, `hyp`, `aop`, `devcfg`, `keymint`, `qupfw`, `uefisecapp`, `shrm`, `cpucp`, `modem`, `bluetooth`, or `dsp` in `AB_OTA_PARTITIONS` or any `firmware-update/` folder.
> 2. **Exact Base & Region Lock:** Extract all proprietary blobs, VINTF manifests, and prebuilt kernel/DTB/DTBO artifacts strictly from the **exact ColorOS 17 build installed on your phone** (`CPH2805_17.0.0.101(EX01)` IN or `CPH2807_17.0.0.101(EX01)` GLO). Never mix OxygenOS 16 blobs or cross-region firmware.
> 3. **Never Downgrade:** Never flash an older firmware or downgrade the device back to OxygenOS 16.
> 4. **Match AVB Rollback Indices:** Always extract stock `rollback_index` values with `avbtool info_image` before generating `BoardConfig.mk`.

---

## 1. Verified Device Profile & Hardware Specifications

### 1.1 Core Identity & Platform
* **Marketing Name:** OnePlus Nord CE6
* **Model Numbers:** `CPH2805` (India) / `CPH2807` (Global)
* **Codename (`ro.product.device`):** `OP6505L1`
* **Manufacturer / Brand:** `OnePlus`
* **SoC:** Qualcomm Snapdragon 7s Gen 4 (`SM7635-AC`, 4nm — 1×2.71GHz Cortex-A720 + 3×2.40GHz Cortex-A720 + 4×1.80GHz Cortex-A520)
* **GPU:** Qualcomm Adreno 810 (Vulkan 1.3 / OpenGL ES 3.2)
* **Board Platform (`ro.board.platform`):** `volcano`
* **Hardware (`ro.hardware`):** `qcom`
* **Architecture / ABI:** `arm64-v8a` (64-bit primary)
* **Memory / Storage:** 8GB LPDDR5 / 128GB or 256GB UFS 3.1
* **Shipping OS / First API Level:** OxygenOS 16 / Android 16 (`ro.product.first_api_level=36`)
* **Current Stock OS Base:** ColorOS 17 / Android 17 (`17.0.0.101(EX01)`)
* **Kernel Baseline:** `6.1.157` (OOS 16 baseline — verify exact `6.1.x` sublevel from ColorOS 17 `boot.img`)
* **Treble / DRM:** Project Treble Supported, Widevine L1, HDCP 2.3
* **Update & Partition Scheme:** A/B Seamless Updates (`AB_OTA_UPDATER := true`), Dynamic Partitions (`BOARD_USE_DYNAMIC_PARTITIONS := true`)

### 1.2 Hardware, Sensors & Peripherals
* **Display:** 6.78" 10-bit AMOLED, `1272 × 2772` (19.5:9, 450 ppi), `ro.sf.lcd_density=476` (verify in `vendor/build.prop`), `30/60/90/120/144 Hz`, 800/1800/3600 nits, HDR10/HDR10+/HLG, 100% DCI-P3, 3840Hz PWM, Touch Reflex Chip (3200Hz touch sampling)
* **Biometrics & Haptics:** In-display Optical UDFPS, X-axis linear motor
* **Sensors:** TDK-Invensense `icm456xx` (accel/gyro), Haechitech `mxg4300` (mag), `tcs3720` + OPLUS Fusion Light Sensor Next Gen (prox/light/RGB/CCT), IR Blaster (ConsumerIR HAL)
* **Cameras:**
  * Rear Main: 50MP OmniVision `OV50D40` (1/2.88", f/1.8, Dual-axis OIS + EIS)
  * Rear Assist: 2MP GalaxyCore `GC02M1B` (f/2.4)
  * Front: 32MP GalaxyCore `GC32E2` (1/3.1", f/2.0, AF, EIS)
* **Audio & Connectivity:** Stereo speakers, USB-C audio (no 3.5mm jack), Dual Nano-SIM (DSDA, no eSIM), Wi-Fi 6/6E (`802.11 a/b/g/n/ac/ax`), BT 5.2 (SBC, AAC, aptX, aptX HD, aptX Adaptive, LDAC, LHDC 5.0), NFC **not supported** on `CPH2805` (verify on `CPH2807`), GPS/GLONASS/BDS/Galileo/QZSS, USB 2.0 Type-C
* **Battery & Charging:** `8,000 mAh` Si-Carbon, 80W SUPERVOOC / 13.5W PD (55W PPS) / 27W reverse wired / Bypass Charging

---

## 2. Firmware Dump Reference Sheet (`[TBD]` Fields to Populate)

*Claude Code must extract these values from `~/android/firmware_dump/` during Phase 1 before generating `BoardConfig.mk`, `device.mk`, or `fstab`.*

### 2.1 Partition Layout & Dynamic Partitions
*Source: `lpdump super.img`, `vendor/etc/fstab.*`, and `payload.bin` metadata.*
* **Super Partition Size (`BOARD_SUPER_PARTITION_SIZE`):** `[TBD - bytes]`
* **Super Partition Group (`BOARD_SUPER_PARTITION_GROUPS`):** `qti_dynamic_partitions` `[TBD - confirm]`
* **Group Size (`BOARD_QTI_DYNAMIC_PARTITIONS_SIZE`):** `[TBD - bytes]`
* **Dynamic Partition List:** `system`, `system_ext`, `product`, `vendor`, `odm`, `vendor_dlkm`, `odm_dlkm`, `system_dlkm`, `my_*` `[TBD - exact list]`
* **Virtual A/B (`ro.virtual_ab.enabled`):** `[TBD]`
* **Filesystem Types:** `system/vendor/product/odm` = `[TBD - erofs/ext4]`, `userdata` = `[TBD - f2fs/ext4]`, `metadata` = `ext4`
* **Fixed Partition Sizes (bytes):** `boot` `[TBD]`, `init_boot` `[TBD]`, `vendor_boot` `[TBD]`, `recovery` `[TBD]`, `dtbo` `[TBD]`, `vbmeta*` `[TBD]`

### 2.2 Boot, Ramdisk & AVB / ARB Rollback Indices
*Source: `unpack_bootimg` and `avbtool info_image`.*
* **`boot.img` / `vendor_boot.img` Header Version:** `[TBD - e.g. 4]`
* **`init_boot.img` Present:** `[TBD - Yes/No]`
* **Page Size (`BOARD_KERNEL_PAGESIZE`):** `[TBD - e.g. 4096]`
* **Offsets:** `[TBD - base, kernel_offset, ramdisk_offset, tags_offset, dtb_offset]`
* **Stock AVB Rollback Indices (`~/android/firmware_dump/arb_avb_report.txt`):**
  * `vbmeta` Rollback Index: `[TBD]`
  * `vbmeta_system` Rollback Index (Location `1`): `[TBD]`
  * `vbmeta_vendor` Rollback Index (Location `2`): `[TBD]`
* **Bootconfig / Kernel Cmdline (`BOARD_KERNEL_CMDLINE`):**
  ```text
  [TBD - paste exact cmdline and bootconfig from ColorOS 17 vendor_boot.img]
  ```

### 2.3 Key Stock `build.prop` Values
```ini
ro.build.fingerprint=[TBD - from CPH2805_17.0.0.101(EX01)]
ro.vendor.build.fingerprint=[TBD]
ro.build.version.release=17
ro.board.api_level=[TBD]
ro.build.version.security_patch=[TBD]
ro.vendor.build.security_patch=[TBD]
ro.soc.manufacturer=QTI
ro.soc.model=SM7635-AC
ro.board.platform=volcano
ro.hardware.egl=[TBD - adreno]
ro.hardware.vulkan=[TBD - adreno]
```

### 2.4 VINTF Manifests, Init & Overlays
* **Stock `fstab` File(s):** `[TBD - e.g. fstab.qcom, fstab.default]`
* **Key `init` RC Files:** `[TBD - init.qcom.rc, init.target.rc, init.oplus.rc]`
* **Encryption (`fileencryption` / `metadata_encryption`):** `[TBD]`
* **UDFPS Coordinates & Radius:** `[TBD - X, Y, R from SystemUI overlay]`
* **Rounded Corners / Cutout Paths:** `[TBD - from framework-res overlay]`
* **Prebuilt Kernel Modules (`vendor_boot` / `vendor_dlkm` `.ko` list):** `[TBD]`

| Subsystem | Type (AIDL/HIDL) | Version | Service Binary |
| :--- | :--- | :--- | :--- |
| KeyMint / Gatekeeper | `[TBD]` | `[TBD]` | `[TBD]` |
| Graphics Composer | `[TBD]` | `[TBD]` | `[TBD]` |
| Audio (AudioReach/PAL) | `[TBD]` | `[TBD]` | `[TBD]` |
| Camera | `[TBD]` | `[TBD]` | `[TBD]` |
| Biometrics (UDFPS) | `[TBD]` | `[TBD]` | `[TBD]` |
| Power / Thermal / Health | `[TBD]` | `[TBD]` | `[TBD]` |
| Sensors / ConsumerIR | `[TBD]` | `[TBD]` | `[TBD]` |
| Wi-Fi / Bluetooth | `[TBD]` | `[TBD]` | `[TBD]` |
| Radio / RIL / IMS | `[TBD]` | `[TBD]` | `[TBD]` |

---

## 3. ServerHive SSH & Claude Code Workspace Setup

### 3.1 SSH Multiplexing (`~/.ssh/config`)
```sshconfig
Host serverhive
    HostName waffle.serverhive.in
    User flying554
    IdentityFile ~/.ssh/id_ed25519
    ControlMaster auto
    ControlPath ~/.ssh/sockets/%r@%h-%p
    ControlPersist 600
    ServerAliveInterval 60
    ServerAliveCountMax 5
```

### 3.2 Directory Layout on ServerHive
```text
~/android/
├── firmware_dump/                  # Extracted ColorOS 17 partitions + inventory.md + arb_avb_report.txt
├── tools/                          # payload-dumper-go, lpunpack, unpack_bootimg, extract-utils
├── logs/                           # build_*.log, missing_blobs.txt, dmesg.log, logcat.log, audit.log
└── rom/                            # AOSP / LineageOS source tree
    ├── device/oneplus/OP6505L1/    # Device tree repo (place CLAUDE.md + this plan here)
    ├── vendor/oneplus/OP6505L1/    # Extracted proprietary blobs
    └── kernel/oneplus/OP6505L1/    # Prebuilt kernel/DTB/DTBO or kernel source
```

### 3.3 Launch Claude Code in `tmux`
```bash
ssh serverhive
tmux new -s ce6-dt
mkdir -p ~/android/rom/device/oneplus/OP6505L1 ~/android/firmware_dump ~/android/logs
cd ~/android/rom/device/oneplus/OP6505L1
git init -b main
claude
```

### 3.4 `CLAUDE.md` Rules (ARB + Build Discipline)
* Never include low-level bootloader/modem/TZ partitions in `AB_OTA_PARTITIONS` or `firmware-update/`.
* Always read this document and `~/android/firmware_dump/arb_avb_report.txt` before editing `BoardConfig.mk`.
* Pipe all `mka` / `extract-files.sh` output to `~/android/logs/` and commit atomically after each milestone.
* Never blindly paste raw `audit2allow` output—write minimal, scoped `.te` rules and check for `neverallow` violations.

---

## 4. Safe `BoardConfig.mk` Template Snippet (ARB-Safe)

```makefile
# Anti-Rollback Safety: ONLY include OS & kernel partitions (NEVER xbl/abl/tz/modem/aop/hyp/keymint)
AB_OTA_PARTITIONS += \
    boot \
    dtbo \
    init_boot \
    odm \
    odm_dlkm \
    product \
    system \
    system_dlkm \
    system_ext \
    vendor \
    vendor_boot \
    vendor_dlkm \
    vbmeta \
    vbmeta_system \
    vbmeta_vendor

# AVB Configuration (fill exact values from ~/android/firmware_dump/arb_avb_report.txt)
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3
BOARD_AVB_ROLLBACK_INDEX := <STOCK_VBMETA_ROLLBACK_INDEX>

BOARD_AVB_VBMETA_SYSTEM := system system_ext product
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := <STOCK_VBMETA_SYSTEM_ROLLBACK_INDEX>
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 1

BOARD_AVB_VBMETA_VENDOR := vendor odm
BOARD_AVB_VBMETA_VENDOR_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_VENDOR_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX := <STOCK_VBMETA_VENDOR_ROLLBACK_INDEX>
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX_LOCATION := 2
```

---

## 5. Step-by-Step Execution Roadmap (All in Claude Code)

### Phase 1: Stock Firmware Unpacking & ARB/AVB Audit
1. Install/verify tools: `python3`, `git`, `aria2`, `unzip`, `p7zip-full`, `e2fsprogs`, `erofs-utils`, `android-sdk-libsparse-utils`, `dtc`, `payload-dumper-go`, `lpunpack`, `unpack_bootimg`.
2. Unpack ColorOS 17 (`17.0.0.101`) `payload.bin`:
   ```bash
   payload-dumper-go -o ~/android/firmware_dump/raw_imgs/ payload.bin
   ```
3. Extract EROFS/EXT4 partitions and boot images:
   ```bash
   fsck.erofs --extract=~/android/firmware_dump/extracted/vendor ~/android/firmware_dump/raw_imgs/vendor.img
   fsck.erofs --extract=~/android/firmware_dump/extracted/odm ~/android/firmware_dump/raw_imgs/odm.img
   fsck.erofs --extract=~/android/firmware_dump/extracted/system ~/android/firmware_dump/raw_imgs/system.img
   fsck.erofs --extract=~/android/firmware_dump/extracted/product ~/android/firmware_dump/raw_imgs/product.img
   unpack_bootimg --boot_img ~/android/firmware_dump/raw_imgs/boot.img --out ~/android/firmware_dump/extracted/boot
   unpack_bootimg --boot_img ~/android/firmware_dump/raw_imgs/vendor_boot.img --out ~/android/firmware_dump/extracted/vendor_boot
   unpack_bootimg --boot_img ~/android/firmware_dump/raw_imgs/init_boot.img --out ~/android/firmware_dump/extracted/init_boot
   ```
4. **Log AVB/ARB Rollback Indices** before touching any config:
   ```bash
   for img in boot init_boot vendor_boot dtbo vbmeta vbmeta_system vbmeta_vendor; do
     if [ -f ~/android/firmware_dump/raw_imgs/${img}.img ]; then
       echo "=== ${img}.img ==="
       avbtool info_image --image ~/android/firmware_dump/raw_imgs/${img}.img | grep -E "Rollback Index|Algorithm|Hash Algorithm|Partition Name"
     fi
   done > ~/android/firmware_dump/arb_avb_report.txt
   ```
5. Have Claude Code populate all `[TBD]` fields in Section 2 and save `~/android/firmware_dump/inventory.md`.

### Phase 2: Device Tree Scaffolding
Have Claude Code generate the clean initial tree in `~/android/rom/device/oneplus/OP6505L1/`:
* `Android.bp`, `Android.mk`, `AndroidProducts.mk`, `lineage_OP6505L1.mk`
* `BoardConfig.mk` (using the **ARB-safe** `AB_OTA_PARTITIONS` and AVB snippet from Section 4)
* `device.mk`, `extract-files.sh`, `setup-makefiles.sh`, initial `proprietary-files.txt`
* Ported `rootdir/etc/fstab.qcom`, `init.target.rc`, `init.oplus.rc` (stripped of stock bloat), and `system.prop` / `vendor.prop`
* Commit: `git add -A && git commit -m "OP6505L1: initial ARB-safe device tree scaffold"`

### Phase 3: Proprietary Blob Extraction
1. Run `./extract-files.sh ~/android/firmware_dump/extracted` and log missing files to `~/android/logs/missing_blobs.txt`.
2. Verify `vendor/oneplus/OP6505L1/` generates clean `Android.bp` and `OP6505L1-vendor.mk`.
3. Resolve missing `.so` dependencies or shims (`patchelf` / `blob_fixup()`) in `extract-files.sh` and commit.

### Phase 4: Bringup Milestone 1 — Recovery & Fastbootd
1. Build minimal images:
   ```bash
   source build/envsetup.sh
   lunch lineage_OP6505L1-userdebug
   mka bootimage vendorbootimage dtboimage recoveryimage 2>&1 | tee ~/android/logs/build_01.log
   ```
2. **Pre-flash backup (on your physical device):** Back up `persist`, `modemst1`, `modemst2`, `fsg`, `fsc`, plus stock `boot`, `init_boot`, `vendor_boot`, `dtbo`, and `vbmeta*`.
3. **ARB-Safe Flash Command (NEVER flash `xbl`/`abl`/`tz`/`modem`):**
   ```bash
   fastboot --disable-verity --disable-verification flash vbmeta vbmeta.img
   fastboot --disable-verity --disable-verification flash vbmeta_system vbmeta_system.img
   fastboot --disable-verity --disable-verification flash vbmeta_vendor vbmeta_vendor.img
   fastboot flash boot boot.img
   fastboot flash init_boot init_boot.img
   fastboot flash vendor_boot vendor_boot.img
   fastboot flash dtbo dtbo.img
   ```
4. **Verify:** Display renders, touchscreen works, `adb shell` connects, dynamic partitions mount cleanly.

### Phase 5: Bringup Milestone 2 — First System Boot
1. Run full ROM build:
   ```bash
   mka bacon 2>&1 | tee ~/android/logs/build_full.log
   ```
2. Sideload/flash the custom ROM zip (OS/kernel partitions only) and capture `logcat.log` and `dmesg.log` (`pstore/console-ramoops` if bootlooping).
3. Have Claude Code diagnose the **first fatal error**, patch, and rebuild only affected partitions (`mka vendorimage` / `mka systemimage`) for fast iteration.

### Phase 6: Hardware Bringup Checklist
Once booted (initially with `BOARD_KERNEL_CMDLINE += androidboot.selinux=permissive`):
* [ ] Display (`1272×2772`, 60/90/120/144Hz, HBM/brightness, AOD)
* [ ] Biometrics (Optical UDFPS) & X-axis Haptics
* [ ] Wi-Fi 6/6E, Bluetooth 5.2, Hotspot
* [ ] Cellular RIL, Dual SIM, SMS, Mobile Data, VoLTE/IMS
* [ ] Audio (Stereo speakers, mic, BT audio, USB-C audio, call audio)
* [ ] Cameras (50MP `OV50D40` OIS, 2MP `GC02M1B`, 32MP `GC32E2` front, video)
* [ ] Sensors (`icm456xx`, `mxg4300`, `tcs3720`, IR Blaster)
* [ ] Charging & USB (80W SUPERVOOC / PD / Bypass charging, MTP, ADB)

### Phase 7: SELinux Enforcing Hardening
1. Exercise all hardware in permissive mode and pull `avc: denied` entries into `~/android/logs/audit.log`.
2. Have Claude Code deduplicate denials by domain and write minimal, scoped `.te` rules under `sepolicy/vendor/` along with `file_contexts`, `property_contexts`, and `service_contexts`.
3. Audit for `neverallow` violations, remove `androidboot.selinux=permissive`, rebuild, and verify a clean **Enforcing** boot.