# Build a GSI from source

A GSI (Generic System Image) is a `system.img` that runs on any Treble phone, using that phone's own vendor and kernel. Building your own lets you add patches a prebuilt GSI can't have, for example making a new Android run on an older kernel.

## Machine

Phones and ordinary laptops can't build Android. You need Linux with:

| | Practical minimum | Used for Android 16 |
|---|---|---|
| CPU | 8+ cores | 28 cores |
| RAM | **32 GB** + swap | 48 GB + 24 GB swap |
| Disk | 400 GB free (SSD strongly preferred) | 500 GB |
| OS | Ubuntu 22.04 / 24.04 | Ubuntu 24.04 |

Peaks seen on Android 16: 40 GB RAM during Soong setup, 38 GB + 10 GB swap in the Java phase. A full build took 3 h 40 min on hard disks. A rented cloud server is fine.

Install the AOSP/LineageOS build dependencies and `repo` (see LineageOS's build docs), plus `ccache` and **JDK 17** (TrebleDroid's TrebleApp needs it).

## Steps (same shape for every version)

1. **Sync** LineageOS for the version, plus a TrebleDroid local manifest. Version-specific script: `gsi/android-NN/sync.sh`.
2. **Apply the GSI patches** (TrebleDroid / LineageOS GSI patch set for that version).
3. **Apply version-specific extra patches** (for example the 4.19 BPF patches for Android 16).
4. **Build TrebleApp** if the manifest needs it: `cd treble_app && bash build.sh`.
5. **Build:** `TREE=<tree> bash gsi/common/build.sh <lunch target> [jobs]`.

## Picking a target

TrebleDroid-style targets are named `<rom>_<arch>_<variant>`, for example `lineage_arm64_bvN4-bp4a-userdebug`:
- `arm64` + `b` = A/B (system-as-root) layout, which is what every modern phone uses.
- `v` = vanilla (no Google apps); `g` = with GApps.
- `N` = no built-in su (use Magisk instead).
- `4` = ext4 system image; `E` = EROFS system image (your kernel must support EROFS).

The output lands in `out/target/product/generic_arm64/system.img` for these targets.

## Install

General flow on a dynamic-partition A/B phone (your device doc has the exact steps):
1. Bootloader fastboot: disable verification on `vbmeta_<ACTIVE>`.
2. `fastboot reboot fastboot` (fastbootd), make room in `super` if needed, `fastboot flash system_<ACTIVE> system.img`.
3. Back to the bootloader: `fastboot erase userdata` and `fastboot erase metadata`, then reboot.

Version notes: [android-16.md](android-16.md), [android-17.md](android-17.md).
