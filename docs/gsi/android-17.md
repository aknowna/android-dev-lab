# Android 17 (LineageOS 24.0) on a 4.19 kernel

Android 17 runs as a LineageOS 24.0 GSI on the `tonga` k1 kernel (4.19.191 + EROFS + upstream LZ4), with SELinux enforcing.

Android 17 officially needs a much newer kernel. Most of the work was in the networking stack: Android 17 loads eBPF programs at boot, and several parts of the system assume kernel features 4.19 doesn't have. This page records every blocker found on real hardware and how it was fixed, so the same recipe can be used for other 4.19 phones.

## Result on tonga

| | |
|---|---|
| Build | `lineage_arm64_bvN4-cp2a-userdebug` → `CP2A.260605.016`, LineageOS `24.0`, security patch 2026-11-01 |
| Kernel | k1, `4.19.191-g5c44756837c0` (same kernel as the Android 16 build) |
| SELinux | enforcing |
| ✅ Works | boot, GPU (PowerVR GE8320, GLES 3.2), 720×1600 at 90 Hz, touch, Wi-Fi + app internet, Bluetooth (MediaTek workaround on by default), 32 sensors, audio, cameras, charging, SIM detected, Magisk 31.1 |
| ❓ Untested | calls, mobile data, VoLTE |
| ⚠️ Limits | per-app data usage isn't counted; local-network access metrics are off (see "Known limits") |

## What the kernel needs

Same as Android 16:
- **EROFS** with lz4/lz4hc (the APEX images). Our self-built image only uses LZ4_0PADDING and BIG_PCLUSTER, both in the 4.19 backport. Prebuilt Android 17 GSIs may use ztailpacking/fragments/dedupe, which the backport lacks.
- **ART without `userfaultfd`:** Android 17's ART still falls back to its CC collector cleanly. No kernel change needed.
- **`fscrypt_ioctl_add_key`:** present in this kernel, so the old session-keyring workaround in `init` is reverted.

## Boot blockers and fixes, in the order they appeared

Each step got further through boot. The fixes are in [gsi/android-17/patches/](../../gsi/android-17/patches/).

1. **Stuck on the boot logo.** `netbpfload.rc` waits for `bpf.progs_loaded=1` with no timeout, and the network BPF loader failed. **Fix:** init sets the property after the loader exits, so a loader failure can't hang boot (`packages/modules/Connectivity`).
2. **Boot loop with reason `reboot,netd1shot-fail`.** netd's one-shot self-test has `reboot_on_failure`. **Fix:** don't reboot (`system/netd`). Kept as a safety net.
3. **The real loader failure.** A `ro.bpf.kver_override=5.10.0` property (from porting Android 16's "hardcode k5.10" patch) was also read by the network loader. Believing it ran on 5.10, it skipped its BTF sanitising for old kernels, and 4.19 rejected the BTF (`Invalid kind:14`). **Fix:** drop the override. Nothing else needs it on Android 17. With the real kernel version the loader takes its 4.19 code paths.
4. **Two loader checks that always fail on 4.19.** Writing `unprivileged_bpf_disabled` (upstream says "known to fail on at least 4.19"), and a sanity write to index 1 of a 2-entry array map. **Fix:** non-fatal below 5.13 / 5.10. Without this the loader returns before creating `mainline_done`, and netd aborts.
5. **netd aborting at `BpfHandler.cpp:201`.** The traffic-accounting programs (`cgroupskb ingress/egress_stats`) have a 4.19 variant, but it was limited to API 33–35. **Fix:** allow it on 25Q2+ (`bpf/progs/netd.c`).
6. **system_server aborting twice.** Two connectivity features (local-network event notes, loopback access metrics) open BPF ring buffers, which need kernel 5.8. **Fix:** skip them when the ring buffer map doesn't exist.
7. **Apps had no internet** (Wi-Fi validated, the shell could ping, every app's socket refused). On this kernel the index-1 write into the 2-entry `configuration_map` fails with EINVAL. TrebleDroid catches the failure, but that leaves every other BPF map unopened, while the firewall chains are already enabled, so all apps are blocked. **Fix:** treat that one write, and the periodic stats-map swap, as non-fatal (`BpfNetMaps.java`).

Smaller build fixes for Android 17: Magisk's `resetprop` (`file_attr` clash, missing `__BIONIC_ALIGN`), a SurfaceFlinger parenthesis from a TrebleDroid patch, HIDL light/vibrator interfaces restored for TrebleDroid's vendor HALs, explicit `user root` for phh init services, a stub for a new Bluetooth audio HAL method, `@hide` on re-added APIs, Etar instead of Calendar, and the soong "non-generic modules" check skipped for the GSI.

## Known limits

- **Data usage per app:** the stats map can't be switched (same index-1 bug), so Settings shows little or no per-app usage.
- **Local-network access notes and loopback metrics:** off. They need BPF ring buffers (kernel 5.8+).
- **The index-1 array-map write bug** is in k1, not in Android. UBSAN is off, so the likely cause is clang 21 (stock Motorola used clang 11). It's being investigated; a fixed kernel would bring data usage back.

## Build it

On an x86-64 Linux build machine (Ubuntu 24.04 tested; 16+ cores and 32+ GB RAM recommended, about 150 GB for the tree):

```
TREE=~/los24 JOBS=8 bash gsi/android-17/sync.sh
TREE=~/los24 bash gsi/android-17/apply-patches.sh
(cd ~/los24/treble_app && bash build.sh)      # TrebleApp, needs JDK 17 + Android SDK
TREE=~/los24 bash gsi/common/build.sh lineage_arm64_bvN4-cp2a-userdebug
```

- `apply-patches.sh` applies four tiers in order: TrebleDroid `android-17.0`, the 4.19 BPF patches (`lineage-23.2`), MisterZtr's LineageOS GSI 23.2 personal tier, then this repo's tonga patches.
- Some upstream patches report `FAIL` (already superseded, or not needed on Android 17). The tonga patches must all be `OK`.
- The exact commits used are in [gsi/android-17/SOURCES.md](../../gsi/android-17/SOURCES.md).
- Output: `out/target/product/generic_arm64/system.img`, ext4. One metalava API-docs step (`api-stubs-docs-non-updatable`) fails on the re-added TelephonyManager constants; it isn't part of the system image and can be ignored.

## Install

See [devices/tonga/install-android-17.md](../../devices/tonga/install-android-17.md).
