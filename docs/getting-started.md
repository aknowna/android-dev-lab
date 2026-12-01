# Getting started

## Tools (Windows; Linux and macOS work the same with the native builds)

- **Android SDK Platform Tools** (Google): `adb` and `fastboot`. Use a recent version; old fastboot builds miss commands like `delete-logical-partition`. The Windows scripts in this repo expect them in `tools\platform-tools\` (edit `scripts/windows/common.ps1` otherwise).
- **Your phone maker's USB driver** (for example `winget install Motorola.MobileDrivers`). Without it, fastboot mode shows up with a driver error.
- **Git**, **Python 3**, and a good USB cable. Keep the battery above 50%.
- **Your phone's exact stock firmware.** Get it before anything else: it's your way back.

## The three modes you'll use

| Mode | How to get there | What it's for |
|---|---|---|
| Android with USB debugging | Settings → About → tap Build number 7×, then Developer options → USB debugging | `adb` commands, root shell, pushing files |
| **Bootloader fastboot** | `adb reboot bootloader` | flashing physical partitions (`boot`, `vbmeta`, `lk`…), erasing `userdata` |
| **fastbootd** (userspace fastboot) | `fastboot reboot fastboot` | flashing *logical* partitions inside `super` (`system`, `vendor`, `product`) on dynamic-partition phones |

Check which one you're in with `fastboot getvar is-userspace` (`yes` = fastbootd).

## A/B slots

Most phones since 2019 have two copies of the boot chain (`_a` and `_b`). Find your active slot with `fastboot getvar current-slot` or `adb shell getprop ro.boot.slot_suffix`. In these docs, **ACTIVE** means that slot and **OTHER** the other one. Flash to `boot_<ACTIVE>`, not plain `boot`, so you always know which copy you changed.

## Safety rules used throughout this repo

1. **Full backup first** ([backup-restore.md](backup-restore.md)), copied off the PC.
2. **Change one thing at a time** and boot-test it before the next.
3. **Never touch the bootloader chain** (`preloader`, `lk`, `abl`, `xbl`, `seccfg` and similar) unless a device doc tells you exactly why and how.
4. **Never relock** (`fastboot oem lock` / `flashing lock`) on anything except fully clean stock firmware.
5. **Test kernels on your current, working Android** before installing a new Android on top of them.
6. If `fastboot boot <img>` (RAM-only boot) works on your phone, use it to test kernels without flashing. Many MediaTek bootloaders don't support it.

## Identifying your device

```
adb shell getprop ro.product.device          (codename)
adb shell getprop ro.product.model
adb shell getprop ro.build.fingerprint
adb shell getprop ro.boot.slot_suffix
adb shell cat /proc/version                  (kernel version and compiler)
adb shell getprop ro.vndk.version            (vendor's Android API level, for GSIs)
fastboot getvar all                          (bootloader info; output goes to stderr)
```
`scripts/windows/01-snapshot.ps1` saves all of this and hashes it.

When you share logs or screenshots, **remove your serial number, IMEI and unlock data**.
