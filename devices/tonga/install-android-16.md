# Part 3 — Install Android 16 (kernel first, then the GSI)

**Why a custom kernel?** Android 16 packs its mainline modules (APEXes) as **EROFS** images. The stock 4.19 kernel has no EROFS and an old LZ4, so stock-kernel tonga can't boot any Android 16 GSI. The **k1** kernel adds both and is otherwise ABI-identical to stock, so all vendor drivers still load. Android 16's BPF checks (which want kernel 5.4+) are handled on the system side by the 4.19 BPF patches built into this GSI.

**You need:** an unlocked, Magisk-rooted tonga ([unlock.md](unlock.md), then [docs/root-magisk.md](../../docs/root-magisk.md)), your full backup, the files from the `tonga-a16-v1` release (verify their SHA-256), and Platform Tools.

## 4.1 Put the k1 kernel into YOUR boot image

You keep your own boot image (Magisk ramdisk, DTB, cmdline) and only swap the kernel inside it. On the phone, with root:

```
adb push tonga-k1-Image.gz /data/local/tmp/
adb shell
su
cd /data/local/tmp
dd if=/dev/block/by-name/boot_$(getprop ro.boot.slot_suffix | tr -d _) of=boot.img
/data/adb/magisk/magiskboot unpack boot.img
gzip -dc tonga-k1-Image.gz > kernel
/data/adb/magisk/magiskboot repack boot.img boot-k1.img
exit
exit
adb pull /data/local/tmp/boot-k1.img
```
`unpack` should report `KERNEL_FMT [gzip]` and `HEADER_VER [2]`; `repack` re-gzips the kernel for you.

## 4.2 Test the kernel on your CURRENT system

```
adb reboot bootloader
fastboot flash boot_<ACTIVE> boot-k1.img
fastboot reboot
```
- `fastboot boot <img>` (RAM-only test) does **not** work on this bootloader: "Command is not support", then the USB link hangs. Press **Start** on the phone to recover.
- After boot, `adb shell cat /proc/version` should start with `Linux version 4.19.191-g5c44756837c0` and name `clang version 21` as the compiler.
- If it bootloops: `fastboot flash boot_<ACTIVE> <backup>\boot_<ACTIVE>.img`.

## 4.3 Disable verification (bootloader fastboot)

Skip if you already did this for another GSI:
```
fastboot --disable-verity --disable-verification flash vbmeta_<ACTIVE> <firmware>\vbmeta.img
```
This must be done in **bootloader** fastboot, not fastbootd.

## 4.4 Flash the system image (fastbootd)

Unpack `tonga-a16-los23.2-gsi-system.img.xz` with 7-Zip (gives a 2.75 GB `system.img`), then:
```
fastboot reboot fastboot
fastboot getvar is-userspace        (must say yes)
fastboot delete-logical-partition product_<ACTIVE>
fastboot delete-logical-partition system_<ACTIVE>-cow
fastboot delete-logical-partition system_ext_<ACTIVE>-cow
fastboot delete-logical-partition product_<ACTIVE>-cow
fastboot delete-logical-partition vendor_<ACTIVE>-cow
fastboot flash system_<ACTIVE> system.img
```
- The deletes make room in `super` (Motorola's `product` is about 4.9 GB). "Not found" errors just mean it's already gone.
- The flash takes about 3 minutes (10 sparse chunks).

## 4.5 Wipe (from the BOOTLOADER, not fastbootd)

```
fastboot reboot bootloader
fastboot erase userdata
fastboot erase metadata
fastboot reboot
```
On tonga, `fastboot -w` in fastbootd prints "wipe task partition not found" and **wipes nothing**, which leaves you stuck on the boot animation.

**First boot takes about 3.5 minutes.** Then set up the phone and turn on USB debugging again.

## 4.6 Root on Android 16

The Magisk ramdisk in your boot image survives, but the wipe removed Magisk's files.
1. `adb install Magisk-v31.1.apk`, open Magisk, accept **"Requires additional setup"**. It reboots.
2. After the reboot, **turn USB debugging back on** if adb is gone (the phone only shows up as MTP).
3. Allow Shell in Magisk → Superuser. Check `adb shell su -c id`.

> **Boot-loop note:** on the first attempt here, the reboot after Magisk's setup **looped** and needed a factory reset. A second attempt, on a clean data partition and with logs recording, worked first time and the loop never came back. Do this **before** putting anything on the phone, so a reset costs nothing. To escape a loop: bootloader → `fastboot erase userdata` + `fastboot erase metadata`, or factory reset from recovery.

## 4.7 Fix Bluetooth

MediaTek's Bluetooth controller answers `READ_DEFAULT_ERRONEOUS_DATA_REPORTING` in a way Android 16's stack doesn't expect, so Bluetooth crashes on enable. Either:
- **Treble Settings → Misc → Bluetooth workaround → MediaTek**, or
- `adb shell su -c "setprop persist.sys.bt.unsupported.commands 182"`

then toggle Bluetooth off and on.

## 4.8 Check it

```
adb shell getprop ro.build.version.release     → 16
adb shell getenforce                           → Enforcing
adb shell uname -r                             → 4.19.191-g5c44756837c0
```
`scripts/windows/04-gsi-hwcheck.ps1` runs a fuller hardware check over adb.
