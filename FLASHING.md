# FLASHING: LineageOS 24.0 on the OnePlus Nord CE6 (prado)

Read all of it before you start. **Nobody has flashed this ROM on a phone yet.**
Everything here comes from the stock firmware, the built images and the source,
not from a test on a device.

How the steps are marked:

* **[E: ...]** the evidence for the step.
* **VERIFY** not proven. Check it on your phone. If the answer differs from what
  is written here, stop and ask.

Unlocking and installing **erase everything** on the phone.

---

## 1. The three ways to do real damage

1. **Booting old firmware.** The anti-rollback number in the stock
   17.0.0.101(EX01) `xbl_config` is **1** [E: OEM metadata of the stock image].
   The phone keeps two sets of firmware, one per slot. A LineageOS OTA contains no
   firmware, but it **switches the slot**. If the other slot still holds older
   firmware (for example 16.x with number 0), the phone may refuse to start at all,
   and a hard brick cannot be undone with fastboot. The install below therefore
   stays in the slot the phone already runs from and never switches.
2. **Flashing firmware partitions** (the list in section 8) or an older or foreign
   build.
3. **Locking the bootloader** with this ROM on the phone. It is signed with public
   test keys [E: `META-INF` and vbmeta keys], so a locked bootloader will not
   start it.

Do **not** sideload the ROM zip for the first install (section 6).

## 2. What you need

* The phone with **CPH2805 17.0.0.101(EX01), India**, not older and not newer.
* A computer with current platform-tools, a good cable, battery above 60 %.
* The ROM zip, unpacked: use `payload-dumper-go` on it. You get 15 images [E:
  payload manifest]. Do not use the loose `.img` files from a build's `out/`
  folder: their vbmeta images belong to another set of images.
* **Before you touch the phone:** the full stock OTA for the same build, checked
  (sha256 `69b0854314713828b7cdb04e7a7087c18df8447bd98ea2af662556d965b0a260`) and
  unpacked the same way. It is your way back. Compare the 15 images with the table
  in section 7.

## 3. Checks on the phone, before anything is flashed

On stock, with USB debugging on:

```
adb shell getprop ro.product.device
adb shell getprop ro.build.display.id
adb shell getprop ro.boot.slot_suffix
```

| Must be | Why |
| :--- | :--- |
| `OP6505L1` | [E: stock build.prop, OTA metadata] |
| `CPH2805_17.0.0.101(EX01)` | Kernel, blobs and firmware must match. Older: update with the official updater first. Newer: stop, this ROM was not checked against it. |
| `_a` or `_b` | Write it down. This is the slot you will use. |

Then:

* Copy your photos, chats and files off the phone. Remove the screen lock and sign
  out of your Google and OnePlus accounts. Otherwise factory reset protection may
  ask for them when you go back to stock (VERIFY).
* Unlocking: turn on "OEM unlocking" in the developer options. Whether OnePlus
  wants an approval or an app first in India is **VERIFY** [E: the stock
  bootloader has an unlock-ability check and a "Flashing Unlock is not allowed"
  message].

In the bootloader (`adb reboot bootloader`), read only:

```
fastboot getvar unlocked
fastboot getvar current-slot
fastboot getvar slot-successful:a
fastboot getvar slot-successful:b
fastboot getvar slot-unbootable:a
fastboot getvar slot-unbootable:b
fastboot getvar snapshot-update-status
fastboot getvar battery-soc-ok
fastboot getvar partition-size:super
fastboot getvar partition-size:vbmeta
fastboot getvar partition-size:recovery
```

[E: all these names are in the stock bootloader.]

| Value | Go on only if |
| :--- | :--- |
| `unlocked` | `yes` |
| `current-slot` | the slot you wrote down |
| `slot-successful` of that slot | `yes` |
| `slot-unbootable` of that slot | `no` |
| `snapshot-update-status` | `none`. Otherwise start stock, let the update finish, and look again. |
| `partition-size:vbmeta` | at least `0x3000` (12288 bytes) |
| `partition-size:recovery` | at least `0x6400000` (104857600 bytes) |
| `partition-size:super` | note it. Expected `0x3B4800000` or more; the build's figure is derived, not read from a phone. |

Write all values down.

## 4. Install

The idea: put the LineageOS recovery on the phone, then write the rest from its
fastbootd into the **same slot**. The `my_*` partitions of ColorOS stay where they
are, which makes the way back short.

**4.1 Recovery.** In the bootloader:

```
fastboot flash recovery recovery.img
fastboot reboot recovery
```

[E: `recovery` is a partition of its own. The kernel and the modules this recovery
uses are byte-identical in stock and in this ROM. An unlocked bootloader reports
the unknown key and goes on: "State: Unlocked, AvbSlotVerify returned %a, continue
boot".] Go straight to recovery, do not start ColorOS in between. If the phone does
not reach the LineageOS recovery, nothing else has changed: flash the stock
`recovery.img` again.

Touch may not work in recovery. Use the volume keys and the power button.

**4.2 Optional: back up the phone's own data.** Partitions such as `persist` and
the modem storage hold calibration and IMEI data that no download contains. This
only reads. In recovery: Advanced → Enable ADB.

```
adb root
adb shell ls -l /dev/block/by-name
adb pull /dev/block/by-name/persist persist.img
adb pull /dev/block/by-name/modemst1 modemst1.img
adb pull /dev/block/by-name/modemst2 modemst2.img
adb pull /dev/block/by-name/fsg fsg.img
```

[E: `persist` is in the stock fstab, the others are named in the stock
`rmt_storage`.] VERIFY the names in the `ls` list first. Keep the files private and
never write them back without help.

**4.3 Fastbootd.** In recovery: Advanced → Enter fastboot. Check first:

```
fastboot getvar is-userspace
fastboot getvar current-slot
```

It must say `yes` and the slot you wrote down. If not, stop.

**4.4 The other 14 images.** Without `--slot`, so they go to the current slot:

```
fastboot flash boot boot.img
fastboot flash init_boot init_boot.img
fastboot flash vendor_boot vendor_boot.img
fastboot flash dtbo dtbo.img
fastboot flash system_dlkm system_dlkm.img
fastboot flash vendor_dlkm vendor_dlkm.img
fastboot flash system system.img
fastboot flash system_ext system_ext.img
fastboot flash product product.img
fastboot flash vendor vendor.img
fastboot flash odm odm.img
fastboot flash vbmeta_system vbmeta_system.img
fastboot flash vbmeta_vendor vbmeta_vendor.img
fastboot flash vbmeta vbmeta.img
```

[E: the images need 3,830,915,072 bytes in super where the stock ones took 4,292,042,752,
and the partition group has over 5 GB free. Fastbootd needs an unlocked bootloader:
`system/core/fastboot/device`.]

If a command fails, **do not restart into Android**. Stay in fastbootd, fix the
cable or the cause, and repeat that command. If you must restart, go to recovery
again: it is already the LineageOS one.

**4.5 Erase the data.** On the fastbootd screen choose "Enter recovery", then
Factory reset → Format data/factory reset. Needed, because ColorOS data and keys
cannot be used by this ROM. Do not choose "Format system partition". Do not use
`fastboot -w`; the recovery uses this ROM's own data settings.

**4.6 Start.** Reboot system now. Give the first start 10 to 15 minutes (VERIFY the
real time). A bootloader warning about an unlocked phone is normal.

## 5. If it does not start

You can always get back to the menu as long as the firmware is untouched, and
nothing above writes to it.

* Bootloader: phone off, hold Volume Up + Volume Down + Power (VERIFY, taken from
  other OnePlus phones). From there `fastboot reboot recovery` [E: bootloader has
  the command].
* Boot loop or stuck logo: wait 15 minutes once, then go to recovery and save the
  log of the failed start. USB debugging is off until you allow it in Android, so
  this is the way to get a log. Advanced → Enable ADB, then:

```
adb root
adb shell mount -t pstore pstore /sys/fs/pstore
adb shell ls -l /sys/fs/pstore
adb pull /sys/fs/pstore pstore
```

  [E: the stock kernel has the pstore console, RAM and pmsg options on.] VERIFY
  that the memory survives the restart. The log can contain private data.
* Format data once more (4.5) and try again.
* Still nothing: go back to stock (section 7).
* Do **not** try the other slot. With a slot marked successful, the bootloader
  should not move to the other one by itself (VERIFY: this follows Qualcomm's
  public bootloader source, not a test). If `current-slot` ever changes without
  you, stop and ask before starting it.
* Nothing on the screen and no fastboot at all: do not experiment. That needs
  OnePlus service.

## 6. Later updates (OTA or sideload): not yet

An update always goes to the other slot and then switches to it. That is only safe
if the other slot holds the same firmware.

* The ROM checks this itself: after an update, `xbl_config_arb_check` compares the
  anti-rollback number of both slots, and the switch does not happen if the other
  one is older [E: `device.mk`, postinstall entry in the payload]. **Do not rely on
  it alone**: it looks only at `xbl_config`, does not notice different firmware
  with the same number, and says "fine" if it cannot read the partition.
* The full check, read only, from the LineageOS recovery with ADB on. Do it for
  each firmware partition in the table and for both slots, with the byte count of
  the table:

```
adb root
adb shell "head -c 315392 /dev/block/by-name/xbl_config_a | sha256sum"
adb shell "head -c 315392 /dev/block/by-name/xbl_config_b | sha256sum"
```

  Every partition of **both** slots must match. If one does not, do not install any
  OTA. VERIFY for `oplusstanvbk`, `engineering_cdt` and `splash`: the phone may
  change them itself.
* How to bring an old slot up to date safely is **not proven**, so there is no
  command here. Installing the same full stock OTA from inside ColorOS may do it
  (VERIFY). Never write firmware partitions by hand.
* If you ever sideload: format data **before**, never between sideload and first
  start. The format also erases `/metadata`, where the unfinished update is
  recorded [E: `bootable/recovery/install/wipe_data.cpp`].

Stock 17.0.0.101(EX01) firmware:

| Partition | Bytes | sha256 |
| :--- | ---: | :--- |
| abl | 278528 | `ea035e53e95457b1f8274635db28a37066729515dfac5a336fb04f9479c95bee` |
| aop | 315392 | `f20ad538cb1d7d73278cbdccce42a8632fce82cc161bbc00e7f1f3e7108dcde5` |
| aop_config | 20480 | `5c5f2e90f1176bfc4b665461e277c31492c37d063a8d8631d9cd96db1b759648` |
| bluetooth | 552960 | `2aef490085ae1a092b7b77bc6c9cf5d23e3055202fe067ef0dda4c810c1f0d3d` |
| cpucp | 204800 | `9cbe1db76085869b1eba3c2f8435af15f099a694e8bde542e76e6ce0a08b08d4` |
| cpucp_dtb | 12288 | `0caebb596ef0d272f10766ba324f96b4a463a74c8270893492bfb6c5353703be` |
| devcfg | 53248 | `4103e9c1d35ffe3847d849c468380d69e0ea5a96a4dc095644220e491911cce7` |
| dsp | 67108864 | `b89344776747de48b815375a255f9394a4d9372173f8a503dcf89b35abfd32d9` |
| engineering_cdt | 1048576 | `36f021a47e2748db3ae65b3e9540cd3efb3ecba6a9e3647126a759af61df306d` |
| featenabler | 106496 | `89bde1a2aa7bb2eaf145ae64d0db27039e290fe4396c2042ff0f8123962d049b` |
| hyp | 1683456 | `4a8d82cf675f15c490893b9307806e93f8b65d5f0382c9b0f6ab331b3bd4ed5e` |
| imagefv | 106496 | `9ac14cc1bf390889d4993e4c82ab6c926fff715f0574580d418e4569a03e667b` |
| keymaster | 430080 | `d31141380eabe18cf7e9a00e07dbdf2a2fd13f0a9e113dc016aec9711537bcc5` |
| modem | 355299328 | `f92c7ea30f2c5885e38c3274b0ebceef0c24a45543c45929e3fa3d4bb7dd8d35` |
| oplus_sec | 991232 | `92a7e76a3bda75e44b521fb84a5163271fe98ce0b0e16f6c17bcc3be86361215` |
| oplusstanvbk | 1150976 | `dc14bf5915f76cfd5fccb6d9cd0b53797b768fd2e1785912aa3244116c07dd4b` |
| qupfw | 61440 | `e9ffb5cb6679f87117c04e3095722a192d707764d4a33262a9d679050f7a7215` |
| shrm | 53248 | `73c8d130fa17fc6de9710b3bd566019a10c1dbe40025bd3882b15882bb13be4d` |
| splash | 491520 | `dd0b502d76385011acf51f1a6301278e5c131350608f924d1d2d7b659ab5780d` |
| tz | 3989504 | `45679117f99246d0ad7a4d1966b562fbb76bbe43c5bea326b43682b3d453bb49` |
| uefi | 3153920 | `7b1e0557a8a74bb572e81a379ea8158665ae7f60aab59059e74d57225efb058c` |
| uefisecapp | 200704 | `bbb7e22aba13d92331cf6641c78f793931625b2a7c4d09bdd186e9a8ca2751ba` |
| xbl | 1167360 | `d88397855ceb80591c047653b0f8ea14337d4d556d2619e91170b2b048e45b48` |
| xbl_config | 315392 | `a47f2b2a872eb64aa3c7f1299b137bfcf0b9904d30ff98f3d896c51e44c236ac` |
| xbl_ramdump | 897024 | `10ef8d27e350b6ccdfb0a2610c7521fc64f1745d3ab3dd51118684eee711983a` |

## 7. Back to stock

This works after an install as in section 4, because `my_*` and the firmware were
never touched. After an OTA or sideload `my_*` may be gone: stop and ask, these
steps are then not enough.

1. Use only images of `CPH2805 17.0.0.101(EX01)`, and compare them with the table.
2. LineageOS recovery → Advanced → Enter fastboot. Check `is-userspace` and
   `current-slot` as in 4.3.
3. Flash the 14 **stock** images with the commands of 4.4 [E: same partitions, same
   method].
4. "Enter recovery" on the fastbootd screen → Factory reset → Format data. Needed:
   stock has the older security patch level (2026-11 against 2026-12), so the keys
   of this ROM's data cannot be used.
5. Advanced → Reboot to bootloader. Then the stock recovery:

```
fastboot flash recovery recovery.img
fastboot reboot
```

6. VERIFY that ColorOS starts, that calls work and that the IMEI is shown. If it
   asks to erase data, let it.
7. Leave the bootloader **unlocked**. Locking erases the phone, and if any
   partition is not exactly stock it will not start any more. Locking again was not
   checked, so it is not described here.

Stock images for the way back:

| Partition | Bytes | sha256 |
| :--- | ---: | :--- |
| boot | 100663296 | `0bf50c2258a19aaa0958cbfd78ef6816c9a12135a4742ca016a73874c17d534d` |
| init_boot | 8388608 | `18b76defb28a54c65cc7dfc76d1e617cd881ccc89f56012f4e53eeb094f2879d` |
| vendor_boot | 100663296 | `c680ce95d1cf9320ea211983112d9cb621fd84f5a481cfdec03045beef2ad619` |
| dtbo | 25165824 | `8c1094015b8eea60bd2ccaf0bffdd6da3cf1c409b0aed24b973baae91e56334b` |
| recovery | 104857600 | `d471a91fa0ca03bb1d568748fab2ecb13a5d05506ee20ddcfbfbbb577812bd68` |
| vbmeta | 12288 | `9e922ff79241bdfd3ce9c7858100e2aa0c55586a4a049920b59de5671aff8e3e` |
| vbmeta_system | 4096 | `fb17e7e50b8af2f5ecbd0340cf66dd0709df0ef5805e7635f947d3dea83a53b4` |
| vbmeta_vendor | 4096 | `e2120d4ad983702c69872ca91bed75183262c963b723935e67203168cea2a218` |
| system | 810864640 | `6619f21ec7025d90c5dac15cad50898b049f4cbe31ed4efc9f7988c90bd4dfa6` |
| system_ext | 943845376 | `c5abcc5ca305ea0f33f607e7c86bcbf5616a586ea6046441431c3029cbe7b8c7` |
| product | 156733440 | `af7704eb83c540122eede79937ce62134c32bb57742328780d3c62e758495086` |
| vendor | 463740928 | `0be2d9826e5253ed5d50169f925b56de327e862fddf349f1b52cd39d731ce411` |
| odm | 1790943232 | `00287c6180a883c890f6896b6d08309dcdebbbe1f4895ad51fdc0b5653aea93a` |
| vendor_dlkm | 113483776 | `cee5ef1279c4a945c2c089fb5b2eba5f31dc86c49e1b1fa73f4430bbfdac23b2` |
| system_dlkm | 12431360 | `5aa18ca2f754712c248cf823116772a6bf6a56f5d1aabc0fb2335bf83268be82` |

## 8. Never

* Never flash: xbl, xbl_config, xbl_ramdump, abl, tz, hyp, aop, aop_config, devcfg,
  keymaster, qupfw, uefi, uefisecapp, imagefv, shrm, cpucp, cpucp_dtb, featenabler,
  oplus_sec, oplusstanvbk, engineering_cdt, splash, modem, bluetooth, dsp.
* Never flash an older build, OxygenOS or another region.
* Never switch the slot (`set_active`, `--set-active`, `--slot`). Never use
  `flashall` or `update`: they switch or set the slot too.
* Never flash or erase `super`, `persist`, `misc`, `metadata` or modem storage.
* Never lock the bootloader while this ROM is on the phone.

## 9. After the first start

Check these before you rely on the phone: calls and VoLTE, an SMS, mobile data on
both SIMs, Wi-Fi, Bluetooth, fingerprint, all cameras, sensors, charging speed and
temperature, idle drain over a night. Try an emergency-capable second phone first
if this is your only one. SELinux is permissive and verity is off in this build,
so do not treat it as a secure daily phone yet. Face unlock is off.
