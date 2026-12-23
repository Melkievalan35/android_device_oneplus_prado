# HANDOFF — LineageOS 24.0 for OnePlus Nord CE6 (prado)

Everything needed to continue this port on a new server, if the current one
is lost. Read this first, then `CLAUDE.md` (the rules), then
`docs/firmware/inventory.md` (the facts).

Last updated: 2026-12-23.

---

## 1. Status in one paragraph

Phases 1–3 of the master plan are done. **Phase 4 is done: `mka bacon` builds a
full OTA zip** (round 94, test keys), and the output checks against stock pass
(section 8). Nothing has ever been flashed to the phone.
SELinux is permissive in `BoardConfig.mk` (bring-up only; remove in Phase 7).

---

## 2. Device facts (verified from firmware)

| Item | Value |
| :--- | :--- |
| Phone | OnePlus Nord CE6, model CPH2805 (India) |
| Codename | `prado` (tree paths, lunch target `lineage_prado`) |
| `ro.product.device` | `OP6505L1` (kept for DeviceName and OTA assert) |
| SoC | Snapdragon 7s Gen 4 (per owner). Firmware platform `volcano`. Stock DTBs cover Volcano (SoC ID 636) and Volcano6 (SoC ID 640); read `/sys/devices/soc0/soc_id` on the phone to know which. Do not write "SM7635": that was an unverified guess and was withdrawn. |
| Wi-Fi | QCA6750, `qca_cld3` driver |
| Base firmware | `CPH2805_17.0.0.101(EX01)`, ColorOS 17, Android 17 (SDK 37), patch 2026-11-01 |
| Fingerprint | `OnePlus/CPH2805IN/OP6505L1:17/CP2A.260605.016/...` |
| Vendor | frozen at Android 14 (`ro.board.api_level=34`), 64-bit only |
| Kernel | GKI 6.1.157-android14-11, prebuilt |
| Boot | header v4: `boot` = kernel, `init_boot` = ramdisk, `vendor_boot` = DTB + cmdline, `recovery` separate |
| Partitions | Virtual A/B, VABC lz4, super group `qti_dynamic_partitions` = 15908995072 |

### AVB (must match stock; never lower a rollback index)

| Chain | Location | Rollback index |
| :--- | :---: | ---: |
| recovery | 1 | 1 |
| vbmeta_system | 2 | 1793491200 |
| dtbo | 3 | 0 |
| boot | 4 | 0 |
| vbmeta_vendor | 5 | 1793491200 |

---

## 3. Hard safety rules (anti-rollback)

Copied from `CLAUDE.md`; they apply on every server.

* Only these may ever be in `AB_OTA_PARTITIONS`, a `firmware-update/` folder, or a
  flash command: boot, init_boot, vendor_boot, recovery, dtbo, vbmeta*, system,
  system_ext, product, vendor, odm, vendor_dlkm, system_dlkm.
* **An OTA or sideload switches the slot but brings no firmware.** The stock
  `xbl_config` has anti-rollback number 1. If the other slot holds older firmware,
  starting it can hard-brick the phone. Install as in `FLASHING.md` (current slot,
  through fastbootd), not by sideload.
* **Never** package or flash: xbl, xbl_config, xbl_ramdump, abl, tz, hyp, aop,
  aop_config, devcfg, keymaster, qupfw, uefi, uefisecapp, imagefv, shrm, cpucp,
  cpucp_dtb, featenabler, oplus_sec, oplusstanvbk, engineering_cdt, splash,
  modem, bluetooth, dsp. Doing so can hard-brick the phone through anti-rollback.
* Blobs, VINTF, kernel, DTB, DTBO: only from `CPH2805_17.0.0.101(EX01)`.
* Never downgrade the phone's firmware.
* Never flash anything without the owner's explicit go-ahead.
* `odm/etc/camera/license_release_fdc.lic` (SenseTime) must never be committed
  or pushed (LineageOS prohibited-file policy, DMCA risk).

---

## 4. Where everything lives

### GitHub (all PUBLIC, owner `Melkievalan35`)

| Repo | Checkout path | What |
| :--- | :--- | :--- |
| `android_device_oneplus_prado` | `device/oneplus/prado` | device tree, this file, docs |
| `android_kernel_oneplus_prado` | `device/oneplus/prado-kernel` | stock prebuilt kernel, DTBs, DTBO, modules |
| `android_vendor_oneplus_prado` | `vendor/oneplus/prado` | generated blobs (uses **Git LFS** for 3 files) |

Note the kernel repo is checked out at `device/oneplus/prado-kernel`, **not**
`kernel/oneplus/prado`: Lineage's `kernel.mk` treats `kernel/<vendor>/<device>`
as kernel *source* and fails with "NO KERNEL CONFIG".

The local manifest for all three is `docs/prado.xml`. It also pulls
`hardware/oplus` and two OnePlusOSS repos (about 2 GB, shallow) into
`kernel/oneplus/`, used only for kernel headers.

### Not on GitHub (would be lost with the server)

| Thing | Size | How to get it back |
| :--- | :--- | :--- |
| Stock OTA `nordce6.zip` | 7,881,339,654 bytes | Download the same full OTA for CPH2805 `17.0.0.101(EX01)` (India) again. Check it: `sha256 69b0854314713828b7cdb04e7a7087c18df8447bd98ea2af662556d965b0a260`. A different build is **not** acceptable. |
| `firmware_dump/` (raw images + extracted tree) | ~30 GB | Regenerate from the zip (section 6). |
| LineageOS source | ~110 GB | Re-sync (section 5). |
| Build logs `~/android/logs/` | small | Not needed; history is summarised in section 8. |
| aospdtgen draft `aospdtgen_out/` | small | Not needed; the tree replaced it. |

The firmware facts files (`inventory.md`, `arb_avb_report.txt`,
`payload_manifest.txt`) are copied into `docs/firmware/` of this repo, so they
survive. If the paths in `CLAUDE.md` say `~/android/firmware_dump/...`, the
copies in `docs/firmware/` are identical as of this handoff.

### Privacy note

The repos are public. Never commit server names or addresses, user names, home
paths, SSH details, tokens, signed links or build logs. Until 2026-12-22 the
master plan contained an old server's SSH host, user name and key path. The text
is removed from the current file but **is still in the git history**.

---

## 5. Rebuilding the workspace on a new server

Assumes Linux x86-64, ~250 GB free (source 110 GB + out/ + firmware dump),
Python 3.10+, git, git-lfs, tmux, and no sudo. The old server used
`~/android` as the root; keep that layout so every path in the docs still works.

### 5.1 Tools (no sudo)

```bash
mkdir -p ~/android/{tools,logs,stock_fw,firmware_dump} ~/.local/bin
cd ~/android/tools
```

```bash
git clone --depth 1 https://android.googlesource.com/platform/system/tools/mkbootimg mkbootimg
```

```bash
git clone --depth 1 https://android.googlesource.com/platform/external/avb avb
```

```bash
git clone --depth 1 https://android.googlesource.com/platform/system/libufdt libufdt
```

payload-dumper-go: download the latest `linux_amd64` release tarball from
https://github.com/ssut/payload-dumper-go/releases into `~/android/tools/pdg/`
and extract it there. Then put wrappers on PATH:

```bash
cd ~/.local/bin && ln -sf ~/android/tools/pdg/payload-dumper-go . && printf '#!/bin/sh\nexec python3 %s "$@"\n' ~/android/tools/mkbootimg/unpack_bootimg.py > unpack_bootimg && printf '#!/bin/sh\nexec python3 %s "$@"\n' ~/android/tools/avb/avbtool.py > avbtool && chmod +x unpack_bootimg avbtool
```

Also needed and usually preinstalled: `fsck.erofs` (erofs-utils), `debugfs`
(e2fsprogs), `dtc`, `unzip`. If one is missing, use
`apt download <pkg>` + `dpkg-deb -x <pkg>.deb ~/.local/`.

aospdtgen (only needed to redo the first draft; normally **not** needed):
`python3 -m venv ~/android/tools/venv && ~/android/tools/venv/bin/pip install aospdtgen` (was 1.2.1).

The `repo` tool: the old server had `/usr/bin/repo` and also a shell function
named `repo` that added `--force-sync --prune`. Always call the real binary as
`command repo`.

### 5.2 LineageOS 24.0 source

```bash
mkdir -p ~/android/rom && cd ~/android/rom && command repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs --depth=1 --no-clone-bundle
```

```bash
mkdir -p ~/android/rom/.repo/local_manifests && curl -fsSL -H "Authorization: token $(gh auth token)" https://raw.githubusercontent.com/Melkievalan35/android_device_oneplus_prado/main/docs/prado.xml -o ~/android/rom/.repo/local_manifests/prado.xml
```

(Or clone the device repo anywhere and copy `docs/prado.xml` there. The repos
are private, so git needs GitHub credentials: `gh auth login` then
`gh auth setup-git`.)

```bash
cd ~/android/rom && command repo sync -c -j8 --no-tags --no-clone-bundle --optimized-fetch --retry-fetches=3 2>&1 | tee ~/android/logs/repo_sync.log
```

Old server: 1,241 projects, 110 GB, all finished with no errors. Then check the
three prado repos came down, and that the vendor repo's LFS files are real
(not pointer files):

```bash
cd ~/android/rom/vendor/oneplus/prado && git lfs pull && git lfs ls-files
```

The three LFS files are `odm/lib64/sr_models.bin` (453 MB),
`libarcsoft_turbo_hdr_raw.so` and `libsdk_sr.so`. GitHub's free LFS bandwidth
is small: avoid repeated fresh clones of the vendor repo.

### 5.3 Build environment notes from the old server

* The old server set `USE_RBE=1` (remote build cache on `localhost:8081`, with
  local fallback) and `CCACHE_DISABLE=1` globally. A new server will not have
  this; that is fine. If builds fail with RBE errors, `unset USE_RBE`.
* The old server had 4 CPUs; a full ROM build there would be very slow. Prefer a
  machine with 16+ cores and 64 GB+ RAM.

---

## 6. Regenerating the firmware dump (needed for `extract-files.py`)

Put the verified zip at `~/android/stock_fw/nordce6.zip`, then:

```bash
cd ~/android && payload-dumper-go -c 4 -o firmware_dump/raw_imgs stock_fw/nordce6.zip 2>&1 | tee logs/payload_dump.log
```

48 images come out. Extract the filesystems (EROFS for the main ones, ext4 for
the two dlkm partitions):

```bash
cd ~/android/firmware_dump && mkdir -p extracted && for p in system system_ext product vendor odm my_product my_stock my_region my_manifest my_heytap my_engineering my_carrier my_bigball; do fsck.erofs --no-preserve --extract=extracted/$p raw_imgs/$p.img; done
```

```bash
cd ~/android/firmware_dump && for p in vendor_dlkm system_dlkm; do mkdir -p extracted/$p && debugfs -R "rdump / extracted/$p" raw_imgs/$p.img; done
```

```bash
cd ~/android/firmware_dump && for b in boot init_boot vendor_boot recovery; do unpack_bootimg --boot_img raw_imgs/$b.img --out extracted/$b > extracted/$b.info.txt; done
```

`extract-files.py` is then run against `~/android/firmware_dump/extracted`.
**Important:** on its first run, extract-utils rearranges the dump in place:
the system root moves to `extracted/system_root/` and `extracted/system/`
becomes the old `system/system/`. That is expected.

(DTB/DTBO splitting is only needed for audits; the kernel repo already holds
the split files. `mkdtboimg.py dump` from libufdt splits the DTBO; the DTB in
`vendor_boot/dtb` is 8 concatenated FDTs split on the `d00dfeed` magic.)

---

## 7. How to build (Phase 4 target)

```bash
cd ~/android/rom/device/oneplus/prado && ./extract-files.py ~/android/firmware_dump/extracted 2>&1 | tee ~/android/logs/extract_vendor.log
```

```bash
cd ~/android/rom && source build/envsetup.sh && lunch lineage_prado-cp2a-userdebug && mka bootimage initbootimage vendorbootimage dtboimage recoveryimage 2>&1 | tee ~/android/logs/build_NN.log
```

Run long builds inside `tmux` so a dropped SSH session does not kill them.

Re-run `extract-files.py` after **every** change to `proprietary-files.txt`,
`duplicate-libs.json` or `extract-files.py`, and commit the vendor repo together
with the device repo (the vendor repo commit message names the device commit it
was generated from).

---

## 8. Phase 4 history and current state

### What the tree does that is not obvious

* **`duplicate-libs.json`**: some stock libraries exist in more than one
  partition (vendor, odm, system_ext) with different contents. Each copy gets a
  partition-suffixed module name (`_vendor`, `_odm`, `_system_ext`) and
  `extract-files.py` rewrites each blob's dependencies to the copy in its own
  partition (`lib_fixup_same_partition`).
* **`vendor-from-source.txt`**: `<lib>.vendor` names of libraries the stock
  blobs need that are built from AOSP source; `device.mk` adds them to
  `PRODUCT_PACKAGES`.
* **`MODULE_SUFFIX`** in `proprietary-files.txt` renames a stock module whose
  name collides with a source module while keeping the installed file name.
  Works for libs and binaries only, not etc/xml.
* **Blob patches** (`blob_fixups` in `extract-files.py`):
  * `odm/lib64/libAlgoProcess.so`: needs graphics.common V4 → patched to V7.
  * `system_ext/lib64/libmiracastsystem.so`: audio.common.types V2 → V5.
  Both are needed because Soong forbids one module from depending on two
  versions of the same AIDL interface.
* **Stock VINTF fragments** must not go in `PRODUCT_COPY_FILES` (build error);
  use `;EXTRACT_ONLY` and merge via `DEVICE_MANIFEST_FILE` if ever needed again.
* `BOARD_INIT_BOOT_HEADER_VERSION := 4` and `TARGET_KERNEL_VERSION := 6.1` are
  required by this build system.
* `BOARD_API_LEVEL` must **not** be set in `device.mk` on Android 17 (the
  release config owns it). `BOARD_SHIPPING_API_LEVEL := 34` stays.

### The big decision (2026-12-20): Qualcomm HALs from source

Build round 45 failed because 163 stock files and CAF/AOSP source modules both
wrote the same install path. Soong writes install rules for every module in
`hardware/qcom-caf/sm8650` etc. whether or not it is used, so keeping both is
impossible; `BUILD_BROKEN_DUP_RULES` was rejected because which file wins would
depend on rule order. Decision (owner: "do which is best and less risk"):
**build those from source, the way LineageOS supports Qualcomm devices.**

Reference used: the official LineageOS `android_device_fairphone_FP6`
(branch `lineage-24.0`), which is also `volcano` with the same QCA6750 Wi-Fi.
Only platform-level settings were taken from it; everything phone-specific
still comes from prado's firmware.

What changed in that step:

* Dropped from `proprietary-files.txt`: the 162 clashing files still listed, 31
  matching stock `.rc` / VINTF / config files (display, Wi-Fi, IPACM, thermal,
  ClearKey, CAS, QSPA, adsprpc, sensors), stock `checkpoint_gc`, and (round 47)
  the stock sound-trigger HAL. 266 stale `duplicate-libs.json` mappings
  removed; all 129 that remain point at existing modules.
* `device.mk`: inherits `hardware/qcom-caf/common/common.mk` (vendor linker
  config, `/vendor/rfs` symlinks) and adds source audio, display, DRM, IPACM,
  QSPA, sensors multihal, thermal and Wi-Fi packages.
* `BoardConfig.mk`: FP6's audio feature flags and Wi-Fi settings (`qcwcn`,
  NL80211, `qca_cld3`, `/dev/wlan` ON/OFF).
* The display boot script is now CAF's (handles SoC IDs 636 and 640); the old
  `init.qti.display_boot.prado.sh` copy was deleted.
* Still stock on purpose: audio service (its `.rc` has OnePlus additions),
  `libagmmixer` (no source module here), Bluetooth audio HAL, GPS stack,
  media/OMX codecs, display colour stack, camera, all OnePlus-only blobs.

Risk accepted: source HALs lose OnePlus-specific tweaks; whether audio,
display, Wi-Fi and thermal behave can only be checked on the phone (Phase 6).

### Build rounds

* Rounds 1–45: dependency, namespace, AIDL-version and packaging fixes (each
  is visible in the device repo's commit history and above).
* Round 46: failed — `sound_trigger.primary.volcano` found both in stock blobs
  and `vendor/qcom/opensource/audio-hal/st-hal-ar-legacy`. Fixed by building it
  from source.
* Round 47: failed in Soong with 2 errors. Stock `libwfddisplayconfig`
  (Wi-Fi Display) depends on `libdisplayconfig.system.qti` and
  `vendor.qti.hardware.display.config-V16-ndk`, whose stock copies were
  dropped; the source versions live in Soong namespaces the vendor modules
  could not see. Fixed by giving `extract-files.py` the same
  `namespace_imports` as the official FP6 tree: `hardware/qcom-caf/sm8650`,
  `hardware/qcom-caf/wlan`, `vendor/qcom/opensource/commonsys/display`,
  `vendor/qcom/opensource/commonsys-intf/display`,
  `vendor/qcom/opensource/dataservices`.
* Round 48 (latest, old server): one Soong error. Stock `vendor/bin/cnss_diag`
  depends on `libwifi-hal-ctrl`, which exists only in source namespaces. Fixed
  on 2026-12-22 by dropping `cnss_diag` (see below); **round 49 has not run yet**.

### 2026-12-22: new server, offline work (nothing built)

**Blocked:** this server's `repo` is the admin's modified version and refuses to
sync without a git `http.cookiefile` for android.googlesource.com. The owner has
to log in there and run the setup script it gives. There is no source tree yet,
so no extraction and no build has run. The firmware dump is complete, and
kernel, DTB, DTBO and system_dlkm in the kernel repo match it byte for byte.

These changes are committed but **untested in a build**:

* Task 1 (part): `cnss_diag` dropped. Only debug services in stock
  `system_ext/etc/init/init.oplus.debug.rc` start it, and we do not ship that
  file. `lowi-server` opens `/system/vendor/lib64/libwifi-hal-ctrl.so` by path at
  run time and `libwifi-hal-qcom` links to it: check it is installed.
* Task 2: prop files moved to `properties/`.
* Task 3: features declared as in stock vendor and odm. Left out: features stock
  only has inside XML comments (wifi.aware, wifi.rtt, sensor.barometer,
  sensor.hifi_sensors), NFC, and `biometrics.face` (stock declares it in
  my_product and my_stock; decide when face unlock is looked at).
* Task 7:
  * Duplicate services `loc_launcher`, `time_daemon` and
    `vendor.msm_irqbalance` removed from `init.qcom.rc`. No duplicates remain
    among stock `.rc` files and `rootdir/`; source-built `.rc` files still need
    the same check after a build.
  * system_dlkm: 120 is the same 60 modules stored twice (`flatten/` and
    versioned folder). The kernel repo's 60 are correct.
  * `system_dlkm_modprobe.sh` looked in `lib/modules/<version>/`, but the build
    installs modules directly in `lib/modules/`, so none would have loaded.
    Script changed, and the stock `system_dlkm.modules.blocklist` is now shipped.
  * Five blobs name `/my_*` paths. `fingerprintpay`, `cryptoeng` and
    `libifaa_factory` search `/my_product/vendor/firmware`, which does not exist
    in stock either. `libgps.utils` names `/my_bigball/vendor/etc/gps.conf` and
    `izat.conf`, also absent in stock. `libdtlm` reads
    `/my_product/vendor/etc/multimedia_display_trackpoint_config.xml`, which
    does exist in stock and will be missing here (by its name, display
    statistics; effect not tested).
  * Some shipped `.rc` files start programs we do not ship: `datafree`,
    `qccsyshal@1.2-service`, `wfdservice64`, `oplus_performance.sh`,
    `init.oplus.storage.io_metrics.sh`, `wlan_ko_insmod.sh` (it reloads the
    driver for a different Wi-Fi chip). Decide: ship the program or drop the rc.
* NFC: stock links `odm/etc/permissions/feature_nfc.xml` to
  `/proc/oplus_nfc/feature`. Reading that file on the phone should show whether
  this unit has NFC (VERIFY ON DEVICE).
* Task 6 lead: `hardware/oplus/aidl/touch` takes the device's gesture header
  through the Soong variable `OPLUS_LINEAGE_TOUCH_HAL.INCLUDE_DIR`.
  `hardware/oplus` must be added to the local manifest.

Not started: tasks 4 (VINTF), 5 (overlays, configs) and 6 (touch).

### 2026-12-22: rounds 49-55, boot images pass

Fixed, one per round: graphics.allocator V1 blobs patched to V2
(`extract-files.py`); stock files clashing with source install rules dropped
(4 VINTF fragments, audio_effects.xml, sensors and vndservicemanager rc, mkshrc,
charger images, linker.config.pb); Bluetooth audio v3 and power v4 declarations
moved to `manifest.xml`; hardware_keystore 300 taken from AOSP's V3 xml; two
madvise sysprops removed from `system.prop`.

Checked against stock: kernel, DTB and the DTBO payload byte-identical, header
versions and cmdline equal, rollback indices equal. `libwifi-hal-ctrl` is
installed. OS version/patch level in image headers are the build's (17, 2026-12).
Images are signed with test keys.

Open: stock sets `dalvik.vm.madvise.{odex,vdex}file.size=0`; the platform value
(104857600) now applies.

### Build notes

* Run the build from a clean shell (`bash --noprofile --norc`): a shell that
  wraps `grep` breaks `lunch`. Unset `USE_RBE` if there is no RBE service.
* If `repo sync` is interrupted, a project can be left half checked out:
  `git -C <project> reset --hard HEAD`, then `command repo sync -l`.

---

### Task 4: VINTF, done (`check-vintf-all` COMPATIBLE, round 57)

Stock `manifest_volcano.xml` merged into `manifest.xml` (as a blob it would have
replaced ours on the phone, SKU `volcano`); ODM manifest is stock
`telephony_manifest_dsds.xml`; framework matrix entries copied from stock;
device matrix is stock's without vndk/system-sdk 34; hwservicemanager, HIDL
allocator and source USB HAL added. Stock `graphicbuffersource-aidl-ndk.so`
dropped (it overrode the AOSP module).

Open: NFC manifest not declared (VERIFY ON DEVICE; if present add stock
`manifest_dsnfc_pn560.xml` to the ODM manifests and `vendor.nxp.nxpnfc_aidl` to
the matrix). `android.hardware.cas` (no service shipped) and
`vendor.qti.hardware.wifi.supplicant` are declared by stock and not by us.

---

### Task 5: overlays, done (round 59, RRO builds)

`overlay/` holds cutout, corner radius, status bar, auto brightness, doze and
power profile from stock. Stock `displayconfig` XMLs already ship.
VERIFY ON DEVICE: battery capacity (India file says 8000, `odm` says 9000);
UDFPS X/Y/R are not in the dump, so `config_udfps_sensor_props` is unset.

---

### Task 6: touch, done (round 65)

`touch/` installs `vendor.lineage.touch-service.oplus` as a prebuilt from the
`hardware/oplus` build, without exporting that namespace (37 of its AIDL libs
clash with stock ones with different hashes). It uses the stock `touch-V2-ndk`.
`PRODUCT_CHECK_PREBUILT_MAX_PAGE_SIZE := false` (stock blobs are 4K-aligned,
kernel uses 4K pages). `touch/` copies the upstream rc and xml: re-sync them
with upstream. VERIFY ON DEVICE: supported gestures; high touch polling rate is
off.

The round 64 `vendorimage` failure (`linux/msm_audio.h` not found) is fixed; see below.

---

### Task 7: checks, done

* Init service names: checked every `.rc` input of system, system_ext, product,
  vendor and odm images (ninja graph). No real duplicates; the only repeats are
  platform recovery, APEX and zygote variants.
* `/my_product` paths and the system_dlkm count (60 is right): see the
  2026-12-22 offline notes above.
* Programs that shipped `.rc` files start but we didn't ship: resolved, see below.

---

### 2026-12-22 (night): all images build

`vendorimage` and `odmimage` (round 74), then `system`, `system_ext` and
`product` images (round 76), build.

* **Kernel headers.** The CAF HALs need kernel UAPI headers. `kernel-headers/`
  is a shim set as `TARGET_KERNEL_SOURCE`: it runs `headers_install` on
  OnePlus's published Nord CE6 kernel and adds the techpack headers from their
  modules repo (both in `docs/prado.xml`, branch
  `oneplus/sm7635_b_16.0.0_nord_ce6`, kernel 6.1.141). The shipped `Image`, DTBs
  and DTBO are still the stock prebuilts. A `.find-ignore` link keeps the build
  system out of both trees. Whether these Android 16 headers match the stock 17
  modules can only be checked on the phone (audio ioctls first).
* **LineageOS shims** (`libbinder_shim`, `libui_shim`, ...) are added to the
  blobs that need symbols dropped since the Android 14 VNDK.
* Stock `libtensorflowlite_c.so` ships as `libtensorflowlite_c_stock.so`, for
  `libVoiceSdk` (the source build lacks XNNPack).
* `configs/config.fs`: stock vendor user IDs.
* `;DISABLE_CHECKELF`: blobs whose SONAME differs from the file name, or that
  want symbol versions only stock libraries carry. A check that is off hides
  real breakage: look at these first if a camera or face feature crashes.
* `BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES`: three ELF data files.
* Dropped: `sigma_dut`, `hal_proxy_daemon` (Wi-Fi test tools nothing starts),
  the Sigma Miracast harness (`libsigmautils` needs OnePlus libgui additions),
  empty `feature_empty.xml`.

### Init scripts that started missing programs

`init_rc.py` removes services; `extract-files.py` uses it on stock scripts.

Shipped from stock:

| Program | Why |
| :--- | :--- |
| `wfdservice64` + 4 libs | Wi-Fi Display; `WfdService.apk` is shipped. VERIFY ON DEVICE |
| `oplus_performance.sh` | sets the Dalvik heap properties the same rc applies |
| `init.oplus.mm-vnd.sh` | read-ahead and memory tuning at boot |

Service or script dropped (program exists in stock):

| Program | Evidence |
| :--- | :--- |
| `datafree` | deletes app oat files; its trigger property is for the ColorOS framework |
| `qccsyshal@1.2-service` (+ its libs) | Qualcomm cloud telemetry |
| `init.omcf_chown_*.sh` | no shipped vendor binary sets `persist.vendor.radio.omcf_premission` |
| `init.oplus.storage.io_metrics.sh` | exits unless the build is an OnePlus `PRE_` build |
| `init.qti.hsuart.debug.sh` | Bluetooth UART tracing |
| `init.subsys.sh`, `cmd.subsys.sh` | modem log housekeeping and upload |
| `init.vendor.wifi.autochmod.sh` | OnePlus remote Wi-Fi updates, debug dumps and factory knobs |
| `wlan_ko_insmod.sh` | reloads `qca_cld3_kiwi_v2`; this phone has a QCA6750 |
| `engineer_vendor_shell.sh` | factory engineering mode |

Dropped, program not in stock either: `wfdservice` (32-bit), `dcfd.rc`,
`vendor.qsap.location.rc`, `init.qti.fm.rc` (and `init.qti.fm.sh`), and in
`rootdir/` the services for `dhcpcd`, `ptt_socket_app`, `msm_irqbalance`,
`LKCore`, `fan_service`, `load_dlkm`, `hbtp_daemon`, `iop`, `nqnfcinfo`,
`qmiproxy`, `wifi_ftmd` and the other absent QTI reference programs.

Left alone: AOSP's own scripts that name 32-bit self-tests, `adbd` (in an APEX)
and `traced_relay`.

### Full ROM (round 82) and checks against stock

Also fixed after the images built:

* The stock stability APEX needs its SELinux types declared
  (`sepolicy/vendor/`): the Bluetooth HAL calls `IOplusProject`. Stock also lets
  that service use sysfs, the oplusreserve block device, tee, theia and
  shutdown_detect; not added, so expect denials to sort out in Phase 7.
* The engineer APEX is dropped: no shipped blob uses it.
* The two `network_manifest_*.xml` links are relative `install_symlink`s
  (`Android.bp`); absolute links break OTA packaging.

| Check | Result |
| :--- | :--- |
| Dynamic partitions | 3,830,841,344 of 15,908,995,072 bytes in `qti_dynamic_partitions` |
| Fixed-size images | boot, init_boot, vendor_boot, recovery, dtbo equal the stock image sizes |
| `vbmeta*` images | 65,536 bytes; stock images are 12,288 / 4,096. VERIFY ON DEVICE that the partitions are at least 64 KiB |
| OTA contents | 16 partitions, all OS or kernel; no firmware files |
| AVB | chain locations and all rollback indices equal stock |
| AVB flags | `vbmeta` has flags 3 (verification off, bring-up); stock has 0 |
| VINTF | `check-vintf-all`: COMPATIBLE |
| Kernel, DTB, DTBO payload | byte-identical to the stock prebuilts |

### ROM review against stock (2026-12-23, round 89)

Built output compared with the stock dump, by script. The phone was not used.

Fixed (each its own commit):

| Severity | Problem | Effect it would have had |
| :--- | :--- | :--- |
| Critical | no `snapuserd` in `init_boot` | first boot after an OTA fails |
| Critical | `vndservicemanager` not shipped | composer, camera, audio, codecs cannot register |
| Critical | `ro.board.api_level` 202604 (stock 34) | init rejects 16 vendor services, `cnss-daemon` included |
| High | Wi-Fi and display init scripts and Wi-Fi firmware links missing | no Wi-Fi config, no access to display nodes |
| High | IMS and telephony shared libraries missing | stock IMS apps not installed, no VoLTE |
| High | framework, telephony and Wi-Fi settings at AOSP defaults | no navigation bar, one SIM, no VoLTE/5G/5 GHz |
| High | NFC HAL not declared, no NFC features | NFC dead on units that have it |
| Medium | AOSP `rild` shipped, `libaudiochargerlistener` missing, about 50 services without SELinux label | restart loop, missing PAL listener, blocks enforcing |

Checked, no problem found: OTA partition list (15, read from the payload; the
16 above is wrong), AVB chains and rollback indices, boot headers, fstab
encryption flags, dynamic partition size, kernel modules and load lists,
missing libraries and symbols (non-APEX ELFs), init users and imports, VINTF
both ways, priv-app permissions, firmware/audio/sensor/camera/codec configs,
precompiled policy hashes.

The payload's `vbmeta*` are 12,288 / 4,096 bytes as in stock. Only the loose
`.img` files are 64 KiB, so their size matters only for manual flashing.

NFC: the stock DTBO lets the kernel choose PN560 or no NFC per unit (GPIO 80).
The HAL is always declared; the feature list is a link to
`/proc/oplus_nfc/feature`, as in stock. A link in the VINTF directory is not
safe: libvintf drops the whole device manifest if the target is missing.

Still open:

* Items that were open here are settled in the second review below.
* AVB flags 3 and permissive SELinux are still set (bring-up).

Needs the phone: that it boots at all, every hardware feature, UDFPS position,
`cat /proc/oplus_nfc/chipset`, super and `vbmeta*` partition sizes, SELinux
denials.

### Second review (2026-12-23, round 91)

Fixed (each its own commit):

| Severity | Problem | Effect it would have had |
| :--- | :--- | :--- |
| Critical | nothing warned that an OTA switches to a slot whose firmware may be older | possible hard brick. `xbl_config_arb_check` now runs after each OTA and stops the switch; limits in `FLASHING.md` section 6 |
| Critical | `/vendor/firmware_mnt`, `/vendor/dsp`, `/vendor/bt_firmware` missing | mounts fail: no modem, DSP or Bluetooth firmware |
| High | nine vendor daemons without their stock owner and capabilities | IMS, data, location, sensors daemons lose rights |
| High | JNI libraries of `ims.apk`, `CneApp`, `WfdService` missing | IMS process crashes in a loop, no VoLTE |
| Medium | sysfs, proc and `/dev` nodes of the charger and vibrator HALs belong to root (stock sets them in the ColorOS `init.rc`) | those HALs cannot control charging or read calibration |
| Medium | region properties from `my_region`/`my_product` missing | `rmt_storage` has no SAR region for the modem |
| Low | `ueventd.reserve.rc` not imported; `iw`, `wififtm`, `wifisar`, `wifi_diag` labels | no access to the reserve partitions; denials when enforcing |

Checked, nothing to fix: 348 ELFs inside APEXes, linker namespaces with the real
`linkerconfig`, `-qti`/`-oplus` public library lists (none needed),
`hwservicemanager.always_sets_disabled` (as in stock), Telecom overlay, `qlogd`
(not shipped, nor in stock), HAL list and vendor/odm configs against stock.

Face unlock stays off. The HAL needs `commondcs` and `osense.client`, services of
the ColorOS framework that this ROM does not have.

Open:

* Before enforcing: 24 vendor and 153 odm libraries lack the
  `same_process_hal_file` label, and about 40 odm firmware files and tools have
  other labels than stock. The new `init.oplus.rc` needs `vendor_init` rules.
* `odm/etc/camera/singleblur/license_release.license` is an encrypted licence of
  an unknown vendor and is already in the public vendor repo from an earlier
  commit. It is not the SenseTime file. The owner should decide if it stays.
* The bootloader's slot fallback, the unlock procedure and a way to update the
  firmware of the other slot are not proven (`FLASHING.md`, VERIFY).

### Third review (2026-12-23, rounds 92 to 94)

Fixed (each its own commit):

| Severity | Problem | Effect it would have had |
| :--- | :--- | :--- |
| High | GKI `zsmalloc` and `zram` in `system_dlkm`: the build's `depmod` made OnePlus's `oplus_bsp_hybridswap_zram` depend on the GKI `zsmalloc`, which exports the same symbols as `oplus_bsp_zsmalloc` | whichever loads second is rejected; zram can be missing. Both GKI modules are now left out, stock never loads them |
| High | nothing set up swap on zram (stock does it from a ColorOS script in `product`) | no swap at all, apps killed early. `init.prado.zram.sh` now does it with the stock values |
| Low | `ro.oplus.image.my_engineering.type` unset | fingerprint HAL falls back to "preversion"; thermal and camera read it too |
| Low | seccomp policy of `wfdservice64` missing | the service aborts when started, no Wi-Fi Display |

`system_dlkm` therefore has 58 modules, stock has 60.

A zip in `out/` is a hard link to `lineage_prado-ota.zip`, and the next build rewrites that
file in place. Copy a build you want to keep out of `out/`.

Set `BUILD_USERNAME=android BUILD_HOSTNAME=localhost` for every build. Without them the
ROM's properties name the build server.

---

## 9. Next steps, in order

0. Follow `FLASHING.md`. Its section 3 lists the read-only checks.

1. Only with the owner's go-ahead: test on the phone (Phase 5/6). Read first:
   `/sys/devices/soc0/soc_id`, `fastboot getvar partition-size:super`, the
   `vbmeta*` partition sizes, UDFPS position, whether NFC hardware exists.
2. On the phone, check first: audio (kernel headers come from OnePlus's Android
   16 source), camera and face unlock (several ELF checks are off), Bluetooth,
   Wi-Fi Display.
3. Phase 7: SELinux enforcing (remove `androidboot.selinux=permissive`), and
   drop `--flags 3`.

---

Latest build: round 94, `mka bacon` and `check-vintf-all` pass.
