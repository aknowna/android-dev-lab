# Android 16 (LineageOS 23.2 GSI)

Status: ✅ built and booting on a 4.19 kernel ([devices/tonga](../../devices/tonga/)).

## What Android 16 needs from the device

| Need | Why | On kernels older than 5.4 / 5.10 |
|---|---|---|
| **EROFS** in the kernel | APEX modules are EROFS images (`RELEASE_APEX_USE_EROFS_PREINSTALLED`, apexer `-z lz4hc`), even when `system` is ext4 | backport it: [../kernel/backports.md](../kernel/backports.md) |
| eBPF 5.4+ | `bpfloader` / `netd` refuse older kernels | system-side patches (below) |
| `userfaultfd` | ART's newest GC (CMC) | ART falls back to the CC collector automatically. Checked: `ShouldUseUserfaultfd()` only picks CMC when `KernelSupportsUffd()` |
| VNDK of your vendor | GSI must carry your vendor's VNDK | the TrebleDroid manifest includes VNDK v28–v34 |

## Recipe

```
TREE=~/los23 JOBS=8 bash gsi/android-16/sync.sh
cd ~/los23
bash LineageOS_gsi/patches/apply-patches.sh .
TREE=~/los23 bash /path/to/android-dev-lab/gsi/android-16/apply-bpf.sh
(cd treble_app && bash build.sh)
TREE=~/los23 bash /path/to/android-dev-lab/gsi/common/build.sh lineage_arm64_bvN4-bp4a-userdebug 20
```

Sources:
- LineageOS `lineage-23.2`, shallow sync (131 GB).
- [MisterZtr/treble_manifest](https://github.com/MisterZtr/treble_manifest) `lineage-23.2` as the local manifest, with one fix: `TrebleDroid/treble_app` has no `master` any more, so the copy in `gsi/android-16/local_manifests/` uses `main` (`sync.sh` installs it).
- [MisterZtr/LineageOS_gsi](https://github.com/MisterZtr/LineageOS_gsi) patches: 313/314 applied; the one failure (goodix `support_pen` guard) is obsolete upstream.
- [lineageos-courbet/bpf-patches](https://git.zarantonello.dev/lineageos-courbet/bpf-patches) `lineage-23.2`: reverts the 5.4+ kernel checks so Android 16 boots on 4.19 and 4.14.
  - **Don't run its `apply.sh` without `--mb`:** it does `git reset --hard` and `git clean` in every project it touches, wiping the GSI patches. Use `apply-bpf.sh`, which applies each patch with `git am -3` and reports `OK` / `PRESENT` / `FAIL`.
  - Result: 18 OK, 3 present, 12 "failed" only because TrebleDroid already carries equivalents. Verify that `bpfloader` treats `vendorBpfLoader` as non-fatal and that the minimum kernel is lowered to 4.19.

Result: `BP4A.251205.006`, 2.75 GB ext4 `system.img`, security patch 2026-11-01.

## Known issues on MediaTek

- **Bluetooth crashes on enable:** the controller answers `READ_DEFAULT_ERRONEOUS_DATA_REPORTING` unexpectedly. Fix: `persist.sys.bt.unsupported.commands=182` (Treble Settings → Misc → Bluetooth workaround → MediaTek, or `su -c setprop …`).
- **Wipe from bootloader fastboot**, not fastbootd: on some MediaTek phones `fastboot -w` in fastbootd wipes nothing and the phone sits on the boot animation.
