# Check that vendor modules will load with your kernel

Android vendor partitions ship kernel modules (`/vendor/lib/modules/*.ko`, sometimes `/vendor_dlkm`) built against the stock kernel. With `CONFIG_MODVERSIONS=y`, every kernel symbol a module uses carries a CRC. If your build changes any of them, that module refuses to load, and you lose Wi-Fi, touch, sensors or worse.

## Run the check

1. Copy the vendor modules into the chroot (from an Android root shell; `<CHROOT>` is your chroot's root folder):
   ```
   mkdir -p <CHROOT>/root/kbuild/vendor-ko
   cp /vendor/lib/modules/*.ko <CHROOT>/root/kbuild/vendor-ko/
   ```
2. In the chroot, after a build:
   ```
   python3 kernel/abi-verify.py /root/kbuild/vendor-ko /root/kbuild/<name>/out
   ```
It compares every CRC each module was built against with your build's `Module.symvers`, and prints matches, mismatches and unresolved symbols, plus `module_layout`. It exits non-zero on any problem.

Example (tonga, k1 kernel): `modules: 23  symbol CRCs: 1974  match: 1974  mismatch: 0  unresolved: 0`, `module_layout: 0x3c6e983b` (same as stock).

## Also check

- `make -s kernelrelease` matches `uname -r` on the phone exactly.
- `modinfo -F vermagic` of a vendor module matches your build (same release, `SMP preempt mod_unload` flags).
- `CONFIG_MODULE_SIG`: if it's on in stock, vendor modules are signed with a key you don't have; then you must keep the module signing settings compatible (on many phones it's off).

## Why CRCs change

Changing a struct that an exported function takes, enabling a config option that adds fields to shared structs, or a different compiler that changes type info. Additions in new, self-contained code (a new filesystem, a new driver) usually don't touch existing CRCs; that's why backports like EROFS can stay ABI-identical.
