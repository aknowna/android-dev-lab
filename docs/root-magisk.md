# Root with Magisk

Needs an unlocked bootloader (see your device folder for how).

## Patch your stock boot image

1. Get `boot.img` (or `init_boot.img` on phones launched with Android 13+) from **your exact stock firmware**, or dump it with root from another method.
2. Install Magisk from the official GitHub releases and push the image:
   ```
   adb install Magisk-vNN.apk
   adb push boot.img /sdcard/Download/boot.img
   ```
3. Magisk → **Install → Select and Patch a File** → `Download/boot.img`.
4. Flash the result to the ACTIVE slot:
   ```
   adb pull /sdcard/Download/magisk_patched-XXXXX_xxxxx.img boot.magisk.img
   adb reboot bootloader
   fastboot flash boot_<ACTIVE> boot.magisk.img
   fastboot reboot
   ```
5. Magisk → Superuser → allow **Shell**. Check: `adb shell su -c id` → `uid=0(root)`.

Keep `boot.magisk.img`: later kernel swaps start from it ([kernel/kernel-swap.md](kernel/kernel-swap.md)).

## After a data wipe (new ROM / GSI)

The Magisk ramdisk lives in the boot image, so it survives a wipe, but Magisk's files in `/data/adb` don't. Reinstall the app, open it and accept **"Requires additional setup"** (one reboot). Do this **before** you put data on the phone: if anything loops, a wipe costs nothing.

- After that reboot, check that **USB debugging is still on**. If the phone only shows up as MTP (file transfer), turn it back on.
- Seen once on Android 16 (tonga): the reboot after "additional setup" looped and needed a wipe; the retry worked and the loop never came back.

## Modules

- Install: Magisk → Modules → Install from storage, or `adb shell su -c "magisk --install-module /sdcard/Download/module.zip"`.
- **Safe mode:** if a module bootloops the phone, hold **volume down** during boot. Magisk starts with all modules disabled; remove the bad one, then reboot.
- A module zip needs `module.prop` at its root and the standard `META-INF/com/google/android/update-binary` installer stub (Magisk's own docs have a minimal example).

## Root prompts

Some apps (terminal apps, root tools) call `su` in a loop if their first root prompt is missed and never finish setup. Grant them in Magisk → Superuser and reopen the app.
