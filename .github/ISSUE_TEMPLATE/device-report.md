---
name: Device report
about: Report results on your phone (worked / failed), or propose a new device
title: "[device] <codename>: <what you tried>"
labels: device-report
---

**Do not post your serial number, IMEI, MAC addresses, unlock key or account details.**

- Phone and model number (e.g. XT2165DL, carrier):
- Codename (`adb shell getprop ro.product.device`):
- Bootloader version (`fastboot getvar version-bootloader`):
- Stock build (`ro.build.fingerprint`, with the serial removed if present):
- Kernel (`adb shell uname -r`):
- What you followed (doc link and step):
- What happened (exact error text, `dmesg` / `logcat` excerpts):
- What works / what doesn't:
