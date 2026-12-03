# Android 17 (LineageOS 24.0) GSI for 4.19 kernels

Tested on `tonga` (Moto G Power 2022) with the k1 kernel: boots, SELinux enforcing, Wi-Fi with app internet, Bluetooth, GPU, audio, cameras. What was broken and why: [docs/gsi/android-17.md](../../docs/gsi/android-17.md).

## Files

```
sync.sh                      repo init/sync LineageOS 24.0 + TrebleDroid android-17.0, clone the patch sources
local_manifests/treble17.xml TrebleDroid device tree, apps and prebuilts used on top of LineageOS 24.0
apply-patches.sh             applies the 4 patch tiers in the tested order, one line of status per patch
patches/                     this repo's patches (tier 4), one folder per project
SOURCES.md                   exact commits of everything used for the tonga-a17-v1 build
```

## Steps

```
TREE=~/los24 JOBS=8 bash gsi/android-17/sync.sh
TREE=~/los24 bash gsi/android-17/apply-patches.sh
(cd ~/los24/treble_app && bash build.sh)      # TrebleApp, needs JDK 17 + Android SDK
TREE=~/los24 bash gsi/common/build.sh lineage_arm64_bvN4-cp2a-userdebug
```

## The tonga patches (tier 4)

| Project | What |
|---|---|
| `packages/modules/Connectivity` | Networking eBPF on 4.19: kernel gates, no boot hang or reboot on loader failure, loader self-tests non-fatal, 4.19 stats programs on 25Q2+, no BPF ring buffers needed, BpfNetMaps keeps going after the index-1 map write fails |
| `system/netd` | don't reboot when `netd1shot` fails |
| `packages/modules/DnsResolver` | don't abort if the DNS BPF helper can't start |
| `device/phh/treble` | Bluetooth audio HAL stub for a new A17 method, `user root` for phh services, `su` placeholder only with phh-su, MediaTek BT workaround default, USB debugging off by default |
| `vendor/magisk` | `resetprop_phh` builds against A17 bionic |
| `treble_app` | Bluetooth workaround uses the build's default (`ro.phh.bt_workaround.default`) until the user picks one, instead of resetting it to "none" on every boot |
| `frameworks/native` | SurfaceFlinger: fix a parenthesis in a TrebleDroid patch |
| `frameworks/base` | `@hide` on re-added APIs so the API check passes |
| `hardware/interfaces` | restore HIDL light@2.0 / vibrator@1.0 for TrebleDroid vendor HALs |
| `system/core` | revert the old-kernel session-keyring workaround (this kernel has `fscrypt_ioctl_add_key`) |
| `build/make`, `build/soong` | Etar instead of Calendar; skip the "non-generic modules" check for the GSI |

`device/phh/treble` and `Connectivity` are each one combined patch: the net result of the debugging, without the temporary debug commits.
