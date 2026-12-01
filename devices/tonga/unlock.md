# Part 1 — Unlock a carrier-locked tonga (Val Protocol)

> This is the risky part. Read all of it before you start. If your bootloader version differs from the one below, the analyzer step will tell you **on the PC, before you touch the phone**. Don't skip it.

## 1.1 Tested device

| Item | Value |
|---|---|
| Model | XT2165DL (TracFone), `tonga_g` |
| CID | `0x0033` (= 51, "RetailLocked"; retail XT2165-5 is 50) |
| Bootloader | `MBM-2.1-tonga_g-2d536aebd7-231219` |
| Build | `S3RQS32.20-42-10-6-10-5` (Android 12, patch 2023-12-01) |
| LK architecture | arm32 Thumb |
| Slots | A/B, virtual A/B, dynamic partitions |

The stock firmware's `signing-info.txt` shows the software is the same as retail; only the CID differs, and Motorola's site rejects CID 51.

## 1.2 What does NOT work

- **Motorola unlock site:** "Your device does not qualify for bootloader unlocking."
- **mtkclient:** with Vol Up+Down+Power the preloader appears for about 1 s, then "Handshake failed", then it boots. No known BROM test point for tonga.
- **`fastboot --set-active=<other>` while locked:** refused. So you can't test a patched LK on the inactive slot.

## 1.3 What you need (Windows 11)

- Android SDK Platform Tools (fastboot 37 or newer)
- Motorola Mobile Drivers: `winget install Motorola.MobileDrivers`
- Motorola/Lenovo **Software Fix** (to download your exact stock firmware; needs a free Lenovo ID)
- Git and Python 3.12
- **val-protocol**: https://github.com/crabcakes97/val-protocol (tested at commit `20179b9`)
- Magisk APK from the official GitHub release (v31.1 tested)
- Battery above 50% and a good USB cable

## 1.4 Back up first

1. Write down your IMEI (`*#06#`) and keep it offline.
2. Enable USB debugging, then save device info. `scripts/windows/01-snapshot.ps1` does this and hashes everything:
   ```
   adb shell getprop > getprop.txt
   adb reboot bootloader
   fastboot getvar all 2> getvar.txt
   fastboot reboot
   ```
3. Copy everything personal off the phone. **Unlocking wipes it.**

**Get your exact stock firmware:** open Software Fix → Rescue, let it detect the phone, and let it **download only** (don't start the rescue). It lands in `C:\ProgramData\RSA\Download\RomFiles\<name>\`. Check that its MBM version matches `fastboot getvar version-bootloader`, then copy the folder somewhere safe. Its `lk.img` is the input for the patch, and the folder is your restore image.

## 1.5 Build the patched LK (PC only, zero risk)

```
git clone https://github.com/crabcakes97/val-protocol
python -m venv val-venv
val-venv\Scripts\python -m pip install -r val-protocol\requirements.txt
val-venv\Scripts\python -m pip install pyasn1
```
- `pyasn1` is missing from requirements; without it you get a misleading "falta la dependencia 'liblk'" error.
- Delete the repo's committed `__pycache__` folders before running anything.

Work on a copy: `copy <firmware>\lk.img work\lk\lk.stock.img`

**a) Analyze (no changes):**
```
val-venv\Scripts\python val-protocol\lk_auto_patch.py --detect-only work\lk\lk.stock.img
```
Expect `arm32_thumb`, **KEY validators: 1**, FRP checkers: 1, Serialno runtime. The `Modem/Factory : REFUSE` lines and the error exit are expected. **No KEY validator = STOP, your LK is not compatible.**

**b) Patch (choose your own secret word):**
```
val-venv\Scripts\python val-protocol\lk_auto_patch.py work\lk\lk.stock.img --preset unlock-serial --key-token-secret <YOURSECRET> --keep-workdir -o work\lk\lk.unlock-serial.img
```
It must print **`Result: VALID`** twice.

**c) Make your key:**
```
fastboot getvar serialno
val-venv\Scripts\python val-protocol\lk_keygen.py --secret <YOURSECRET> --serialno <YOURSERIAL> --count 1
```
This prints a 20-character key that only works with the LK patched with the same secret.

**d) Check the diff (recommended):** `python devices\tonga\tools\lkdiff.py lk.stock.img lk.unlock-serial.img`. On this build: 415 bytes of LK code changed (validator at `0x73f0c–0x740ab` plus 3 bytes at `0x7e88b`, `0x7eb79`, `0x7ec3d`), cert2 grows about 1 KB, everything else identical.

## 1.6 Flash and unlock

`adb reboot bootloader`, then `fastboot getvar current-slot`. Below, **ACTIVE** is that slot and **OTHER** is the other one.

> `Fetching super ... FAILED (Unknown command)` before each flash is harmless: newer fastboot probing a feature this bootloader lacks.

1. Make sure OTHER has stock LK (so a fallback lands on stock):
   ```
   fastboot flash lk_<OTHER> <firmware>\lk.img
   ```
2. **Point of no return** — flash the patched LK to ACTIVE:
   ```
   fastboot flash lk_<ACTIVE> work\lk\lk.unlock-serial.img
   fastboot reboot bootloader
   ```
   It should be back in fastboot in a few seconds. **If it doesn't come back, there is no known recovery.**
3. Unlock (type the key by hand if pasting fails):
   ```
   fastboot oem unlock <YOURKEY>
   ```
   Expect `Bootloader is unlocked! Rebooting phone`. The phone wipes and reboots, with the orange "unlocked" warning from now on.
4. After setup: `adb shell getprop ro.boot.flash.locked` → `0`, `ro.boot.verifiedbootstate` → `orange`.

> **Leave the patched LK on ACTIVE.** Never run `fastboot oem lock` / `flashing lock` unless you have flashed full clean stock firmware first.
