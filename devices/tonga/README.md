# Moto G Power 2022 — `tonga` (XT2165 / XT2165DL)

> Tested on **one** XT2165DL (TracFone). The carrier unlock patches the LK bootloader; if it goes wrong the phone can be permanently bricked (no usable BROM). Unlocking and flashing wipe data. At your own risk.

## Device

| Item | Value |
|---|---|
| Model | moto g power (2022), XT2165-5 (retail) / **XT2165DL** (TracFone, Straight Talk; CID 51 "RetailLocked") |
| SoC | MediaTek MT6765 (Helio G37), PowerVR GE8320 GPU, 64 GB eMMC |
| Stock | Android 12, `S3RQS32.20-42-10-6-10-5`, bootloader `MBM-2.1-tonga_g-2d536aebd7-231219` |
| Kernel | Motorola 4.19.191 (`-g5c44756837c0`), source tag `MMI-S3RQS32.20-42-10-9-8` |
| Partitions | A/B, virtual A/B, dynamic `super` (about 9.1 GB), boot header v2 (kernel + ramdisk + DTB in `boot`), vendor VNDK 31 |
| Bootloader quirks | no `fastboot boot` (RAM boot); `fastboot -w` in fastbootd wipes nothing; `--set-active` refused while locked |

## Status

| | |
|---|---|
| Bootloader unlock | ✅ retail: Motorola's site. Carrier (CID 51): ✅ Val Protocol, see [unlock.md](unlock.md) |
| Root | ✅ Magisk 31.1 |
| Own kernel (k1) | ✅ 4.19.191 + EROFS + upstream LZ4, built on the phone, vendor ABI identical (1,974/1,974 CRCs) |
| Android 14 | ✅ LineageOS 21 GSI on the stock kernel |
| **Android 16** | ✅ LineageOS 23.2 GSI on k1, SELinux enforcing: [install-android-16.md](install-android-16.md) |
| **Android 17** | ✅ LineageOS 24.0 GSI on k1, SELinux enforcing: [install-android-17.md](install-android-17.md) |

**Android 16 hardware:** ✅ boot, GPU (GLES 3.2), 43 sensors, touch, audio, charging, Wi-Fi, Bluetooth (with the MediaTek workaround), Magisk. ✅ detected but not exercised yet: 5 cameras, fingerprint HAL, SIM. ❓ untested: calls, mobile data, VoLTE.

**Android 17 hardware:** ✅ boot, GPU (GLES 3.2), 90 Hz display, 32 sensors, touch, audio, cameras, charging, Wi-Fi with app internet, Bluetooth (workaround on by default), Magisk. ❓ untested: calls, mobile data, VoLTE. ⚠️ per-app data usage isn't counted ([why](../../docs/gsi/android-17.md#known-limits)).

## Steps

1. [Backup](../../docs/backup-restore.md), then [unlock](unlock.md).
2. [Root](../../docs/root-magisk.md) and take the full raw backup.
3. [Install Android 16](install-android-16.md) (k1 kernel first, then the GSI), or [Android 17](install-android-17.md) (same kernel).
4. Optional: [build k1 yourself](#build-k1-yourself), [build the GSI](../../docs/gsi/android-16.md).

**Easy option, no building:** Andy Yan's prebuilt LineageOS 21 GSI (`lineage-21.0-…-arm64_bvN.img`, SourceForge `andyyan-gsi`) runs on the stock kernel. Install it like steps 4.3–4.5 of the Android 16 doc, skipping the kernel. Android 15+ GSIs need k1.

## Build k1 yourself

On the phone, in a Debian arm64 chroot (toolchain: [docs/kernel/build-on-device.md](../../docs/kernel/build-on-device.md)):
```
SRC_URL=https://github.com/MotorolaMobilityLLC/kernel-mtk/archive/refs/tags/MMI-S3RQS32.20-42-10-9-8.tar.gz \
CONFIG=devices/tonga/kernel/tonga_k1.config PATCHES=kernel/patches/4.19 \
LOCALVERSION=-g5c44756837c0 JOBS=6 bash kernel/build-kernel.sh
```
About an hour. Expect `kernel.release: 4.19.191-g5c44756837c0` and `module_layout 0x3c6e983b`. `devices/tonga/kernel/stock-running.config` is the phone's own `/proc/config.gz` for a plain stock rebuild.

## Files here

```
unlock.md                 carrier unlock with Val Protocol (+ tools/lkdiff.py to check the patched LK)
install-android-16.md     k1 kernel + Android 16 GSI install
install-android-17.md     Android 17 GSI install (same kernel)
kernel/                   tonga_k1.config, stock-running.config
release/                  release notes and SHA-256 sums for the tonga-a16-v1 and tonga-a17-v1 downloads
```

## Downloads

On the [Releases](../../../../releases) page:
- **`tonga-a17-v1`**: `tonga-a17-los24.0-gsi-system.img.xz`, `SHA256SUMS` (uses the kernel from `tonga-a16-v1`)
- **`tonga-a16-v1`**: `tonga-k1-Image.gz`, `tonga-a16-los23.2-gsi-system.img.xz`, `SHA256SUMS`

## Rollback

Everything here only writes `boot_<ACTIVE>`, `vbmeta_<ACTIVE>`, `system_<ACTIVE>` (in `super`) and `userdata`/`metadata`. Restore from your own raw backup ([docs/backup-restore.md](../../docs/backup-restore.md)). Use **your own** `super` backup: Motorola's `super.img_sparsechunk.*` files are laid out for slot `a`, which runs the stock LK. **Never** touch `lk_a`, `lk_b`, `preloader` or `seccfg`.
