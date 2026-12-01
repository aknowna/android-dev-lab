# Build a kernel on the phone itself

An arm64 phone with root and a Debian/Ubuntu arm64 chroot (any Linux userland you can `chroot` into) can build its own kernel natively. No Linux PC and no cross-compiler are needed. On a MediaTek Helio G37 (8× Cortex-A53) a full 4.19 build takes about **1 hour** with 6 jobs; rebuilds after small changes take minutes.

## 1. Find your kernel source and config

- **Source:** vendors publish kernel source under the GPL (Motorola: `github.com/MotorolaMobilityLLC`, Samsung: opensource.samsung.com, Xiaomi: `github.com/MiCode`, and so on). Pick the tag closest to (but not after) your stock kernel's build date in `/proc/version`.
- **Config:** your phone's own config is the safest start: `adb shell su -c "zcat /proc/config.gz" > stock.config`.
- **Version suffix:** `adb shell uname -r`, e.g. `4.19.191-g5c44756837c0`. The part after the base version (`-g5c44756837c0`) must be reproduced exactly, or vendor modules refuse to load.

## 2. Toolchain (inside the chroot)

```
apt install clang-21 lld-21 llvm-21 bc bison flex libelf-dev libssl-dev cpio make gcc wget patch
```
No network on the phone? Download the `.deb` files on a PC, push them with adb, and install with `apt-get install --no-download`.

Vendor kernels are usually written for an older clang. Newer clang turns many old warnings into errors; `kernel/build-kernel.sh` turns them back into warnings through `KCFLAGS`, which matches what the older compiler did. No source edits are needed for that.

## 3. Build

```
SRC_URL=<source tarball URL> CONFIG=stock.config LOCALVERSION=-g5c44756837c0 \
  JOBS=6 nohup nice bash kernel/build-kernel.sh > /dev/null 2>&1 &
tail -f /root/kbuild/stock/build.log
```
- Add `PATCHES=kernel/patches/4.19` (or your own folder) to apply patches on the first run.
- It ends with **BUILD OK**. The kernel is `out/arch/arm64/boot/Image.gz`.
- `dtbs` are skipped by default: many vendor trees ship x86-only helper binaries (`ufdt_apply_overlay`, `tools/build/cpio`) that can't run on arm64. The script swaps in the system `cpio`; for the DTB, reuse the one in your boot image.

**First build your stock config unchanged** (a "k0" build) and boot it. That proves the toolchain and the version string before you change anything.

## 4. Check, then test

1. ABI: [abi-check.md](abi-check.md). Don't boot a kernel that fails it.
2. Put it into your boot image: [kernel-swap.md](kernel-swap.md).
3. Boot it on your **current** Android, and check `/proc/version` (should show your clang), `lsmod`, display, touch, Wi-Fi, Bluetooth, sensors, charging, and `dmesg` for oopses.

Worked example: [devices/tonga](../../devices/tonga/).
