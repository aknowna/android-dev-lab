## tonga-a17-v1 — Android 17 on the k1 kernel (2026-12-02)

For the Moto G Power 2022 (`tonga`, XT2165 / XT2165DL) with an **unlocked bootloader**. Tested on one XT2165DL. Read the guide before flashing: https://github.com/aknowna/android-dev-lab/blob/main/devices/tonga/install-android-17.md

| File | What it is |
|---|---|
| `tonga-a17-los24.0-gsi-system.img.xz` | Android 17 (CP2A.260605.016, security patch 2026-11-01): LineageOS 24.0 + TrebleDroid + this repo's 4.19 networking/BPF patches, arm64, ext4, vanilla, userdebug. Unpacks to a 2.64 GB `system.img`. Needs the **k1 kernel** from release `tonga-a16-v1`. |

Check the download against `SHA256SUMS`. The unpacked `system.img` should be `000a0353ba4140048031e8ac932cfe67f37a3adc98a8204d56e7376c8cc582e1`.

**Works:** boot (SELinux enforcing), GPU, 90 Hz display, Wi-Fi with app internet, Bluetooth (MediaTek workaround on by default), sensors, audio, cameras, charging, Magisk 31.1. **Untested:** calls, mobile data, VoLTE. **Known limit:** per-app data usage isn't counted.

Source: `gsi/android-17/` (sync script, patch applier, patches, pinned manifest) and `docs/gsi/android-17.md` in this repo. Kernel source as in `tonga-a16-v1`.
