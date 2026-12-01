# <Phone name> — `<codename>` (<model numbers>)

> Tested on <how many> unit(s): <model / carrier>. <Main risks.>

## Device

| Item | Value |
|---|---|
| Model | |
| SoC | |
| Stock | Android version, build number, bootloader version |
| Kernel | `uname -r`, source repo + tag |
| Partitions | A/B? dynamic `super`? boot header version? `vendor_boot`/`init_boot`? VNDK (`ro.vndk.version`) |
| Bootloader quirks | `fastboot boot` supported? `fastboot -w` in fastbootd works? |

## Status

| | |
|---|---|
| Bootloader unlock | |
| Root | |
| Own kernel | |
| Newest Android | |

Hardware on the newest Android: what works, what was only detected, what's untested.

## Steps

Link to the generic docs and add only what's specific to this phone (unlock method, partitions to delete for space, quirks).

## Files

`kernel/` configs, device-only scripts, `release/` notes and SHA-256 sums.

---

**Before you publish:** remove serial numbers, IMEI, MAC addresses, unlock keys/secrets, account names and local paths from everything you add.
