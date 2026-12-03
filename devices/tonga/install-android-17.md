# Install Android 17 (LineageOS 24.0 GSI)

Android 17 uses the **same k1 kernel** as Android 16. If you already run Android 16 from this repo, only the system image changes: skip to 17.3.

**You need:** an unlocked, Magisk-rooted tonga ([unlock.md](unlock.md), [docs/root-magisk.md](../../docs/root-magisk.md)), your full backup, the files from the `tonga-a17-v1` release (verify their SHA-256), and Platform Tools. Why it works on a 4.19 kernel: [docs/gsi/android-17.md](../../docs/gsi/android-17.md).

## 17.1 k1 kernel

Not on k1 yet? Do steps 4.1 and 4.2 of [install-android-16.md](install-android-16.md): put `tonga-k1-Image.gz` into your own boot image and test it on your current system first.

## 17.2 Disable verification (once)

If you haven't for an earlier GSI, in **bootloader** fastboot:
```
fastboot --disable-verity --disable-verification flash vbmeta_<ACTIVE> <firmware>\vbmeta.img
```

## 17.3 Flash the system image (fastbootd)

Unpack `tonga-a17-los24.0-gsi-system.img.xz` with 7-Zip (gives a 2.64 GB `system.img`), then:
```
adb reboot bootloader
fastboot reboot fastboot
fastboot getvar is-userspace        (must say yes)
fastboot flash system_<ACTIVE> system.img
```
- Coming from stock or another ROM, first free space in `super` with the `delete-logical-partition` lines from step 4.4 of the Android 16 guide.
- The flash takes about 3 minutes. If it stops with a USB error partway through, re-plug into a different port (directly on the PC) and flash again. A half-written `system` just won't boot; nothing else is touched.

## 17.4 Wipe (from the BOOTLOADER, not fastbootd)

```
fastboot reboot bootloader
fastboot erase userdata
fastboot erase metadata
fastboot reboot
```
**First boot takes about 3–4 minutes** (it compiles and signs the boot classpath). You'll see the Motorola logo for most of it, then the LineageOS animation.

Updating from an earlier Android 17 build of this repo, you can skip the wipe (keeps your apps and settings). Going from Android 16 to 17, wipe.

## 17.5 Root

1. Set up the phone, then turn on **USB debugging** (Settings → About phone → tap Build number 7 times → System → Developer options) and tap **Allow** when the phone asks to trust your PC.
2. `adb install Magisk-v31.1.apk`. Your boot image already has the Magisk ramdisk, so root works straight away.
3. Open Magisk. If it offers **additional setup**, you can **cancel**: it isn't needed for root (on Android 16 it once caused a boot loop).
4. Run `adb shell su -c id` and tap **Grant** for Shell.

Don't use Developer options → **Rooted debugging** (`adb root`): this build isn't debuggable, and adb crashes in a loop until you replug the cable.

## 17.6 Check it

```
adb shell getprop ro.build.version.release     → 17
adb shell getenforce                           → Enforcing
adb shell uname -r                             → 4.19.191-g5c44756837c0
adb shell getprop persist.sys.bt.unsupported.commands   → 182
```
The Bluetooth workaround is on by default in this build. If Bluetooth still crashes, set it as in step 4.7 of the Android 16 guide.

## What to expect

✅ Works: Wi-Fi and app internet, Bluetooth, GPU, 90 Hz display, sensors, audio, cameras, charging, Magisk. ❓ Untested: calls, mobile data, VoLTE. ⚠️ Per-app data usage isn't counted (kernel limit, see the Android 17 doc).

**Going back to Android 16:** flash the Android 16 `system.img` the same way and wipe (17.3, 17.4). The kernel stays.
