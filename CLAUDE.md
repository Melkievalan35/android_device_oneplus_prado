# CLAUDE.md — OnePlus Nord CE6 (prado) device tree

Codename: **prado** (OnePlus project name; tree, kernel and vendor paths, lunch target `lineage_prado`). The phone itself reports `ro.product.device=OP6505L1`, so `DeviceName` stays `OP6505L1` and `TARGET_OTA_ASSERT_DEVICE := OP6505L1,prado`. The master plan still says `OP6505L1` for paths: use `prado`.

Base firmware: **CPH2805_17.0.0.101(EX01)** (India, ColorOS 17 / Android 17, vendor frozen at Android 14).
Full plan: `oneplus_nord_ce6_device_tree_master_plan.md` (this folder).
Facts: `~/android/firmware_dump/inventory.md` and `~/android/firmware_dump/arb_avb_report.txt`.
**Where those files disagree with the plan, the firmware wins.** The corrections are listed at the top of `inventory.md`.

## Anti-rollback (non-negotiable)

* `AB_OTA_PARTITIONS` and any `firmware-update/` may hold **only** OS and kernel partitions:
  boot, init_boot, vendor_boot, recovery, dtbo, vbmeta*, system, system_ext, product, vendor, odm, vendor_dlkm, system_dlkm.
* Never add, package or flash: xbl, xbl_config, xbl_ramdump, abl, tz, hyp, aop, aop_config, devcfg, keymaster, qupfw, uefi, uefisecapp, imagefv, shrm, cpucp, cpucp_dtb, featenabler, oplus_sec, oplusstanvbk, engineering_cdt, splash, modem, bluetooth, dsp.
  They sit in `firmware_dump/raw_imgs/` for reference only.
* Blobs, VINTF, kernel, DTB and DTBO come only from CPH2805 17.0.0.101(EX01). No OxygenOS 16, no other region.
* Never downgrade the phone.

## AVB (must match stock)

| vbmeta chain | Location | Rollback index |
| :--- | :---: | ---: |
| recovery | 1 | 1 |
| vbmeta_system (system, system_ext, product) | 2 | 1793491200 |
| dtbo | 3 | 0 |
| boot | 4 | 0 |
| vbmeta_vendor (vendor, odm) | 5 | 1793491200 |

Read `arb_avb_report.txt` before touching any `BOARD_AVB_*` line. Rollback indices must never go below stock.

## Layout

* Prebuilt kernel: `kernel/oneplus/prado/` — stock `Image`, `dtbs/00-07.dtb` (concatenate byte-for-byte to the stock vendor_boot DTB), `dtbo.img`, modules for `vendor_ramdisk/`, `vendor_dlkm/` and `system_dlkm/` with their stock load lists.
* Boot image header v4. `boot` = kernel only (GKI 6.1.157-android14-11). Ramdisk is in `init_boot`. DTB and cmdline are in `vendor_boot`. `recovery` is a separate, ramdisk-only partition.
* 64-bit only.

## Build discipline

* Pipe every `mka` and `extract-files.py` run to `~/android/logs/` (`2>&1 | tee ~/android/logs/<name>.log`).
* Commit atomically after each milestone.
* Fix the first fatal error only, then rebuild just the affected image.
* SELinux: never paste raw `audit2allow`. Write minimal, scoped `.te` rules under `sepolicy/vendor/` and check for `neverallow`. `androidboot.selinux=permissive` in `BoardConfig.mk` is bring-up only and must go in Phase 7.

## Open items

* Lines marked `VERIFY AFTER repo sync` in `BoardConfig.mk`: the `volcano` platform mapping and the sepolicy_vndr variant.
* `BOARD_SUPER_PARTITION_SIZE` is derived. Confirm with `fastboot getvar partition-size:super`.
* UDFPS X/Y/R and whether NFC hardware exists on CPH2805: read them from the phone.
* `my_*` partitions were removed from the fstab. Check in Phase 3 whether any odm or vendor blob reads `/my_product` paths.
