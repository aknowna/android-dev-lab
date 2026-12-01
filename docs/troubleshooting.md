# Troubleshooting

| Symptom | Cause / fix |
|---|---|
| `fastboot boot img` → "Command is not support", then fastboot hangs | The bootloader doesn't support RAM boot (common on MediaTek). Recover with the phone's Start/Power option; flash to `boot_<ACTIVE>` instead. |
| Stuck on the boot animation after a new ROM/GSI | Data wasn't really wiped. Wipe from **bootloader** fastboot: `fastboot erase userdata` + `fastboot erase metadata`. Some fastbootd builds print "wipe task partition not found" for `fastboot -w` and wipe nothing. |
| "wipe task partition not found: userdata" | You're in fastbootd. `fastboot reboot bootloader` first. |
| `fastboot` prints "Fetching super … FAILED (Unknown command)" | Harmless: newer fastboot probing a feature the bootloader lacks. The flash still says OKAY. |
| Not enough space in `super` for a GSI | In fastbootd, delete the vendor `product_<ACTIVE>` and any leftover `*_<ACTIVE>-cow` partitions (`fastboot delete-logical-partition …`). |
| Android 15+ GSI won't boot on an old kernel | APEXes are EROFS and BPF wants 5.4+. Backport EROFS ([kernel/backports.md](kernel/backports.md)) and use a GSI built with the BPF patches ([gsi/android-16.md](gsi/android-16.md)). |
| Vendor modules fail to load with your kernel ("disagrees about version of symbol", "Exec format error") | CRC or version-string mismatch: [kernel/abi-check.md](kernel/abi-check.md). |
| `Exec format error` running a tool inside a vendor kernel tree on the phone | It's an x86 binary shipped in the tree (`tools/build/cpio`, `ufdt_apply_overlay`); use the system tool or skip that target. |
| Bluetooth turns itself off / crashes on newer Android (MediaTek) | `persist.sys.bt.unsupported.commands=182` (Treble Settings → Misc → Bluetooth workaround → MediaTek). |
| Phone not visible on the PC after setup or a Magisk reboot | USB debugging got turned off. Re-enable it; set Default USB configuration to **File transfer**. Avoid `svc usb setScreenUnlockedFunctions` (it left USB data dead on one phone). |
| Boot loop right after Magisk "additional setup" | Wipe from bootloader (`erase userdata` + `erase metadata`) or factory reset in recovery, then redo setup before restoring data. |
| Boot loop after installing a Magisk module | Hold **volume down** during boot (Magisk safe mode), remove the module. |
| Play Integrity / "device not certified" | Expected with an unlocked bootloader and root. Not covered here. |
| PowerShell-saved binary files are corrupt | PowerShell 5.1's `>` re-encodes output. Redirect through `cmd /c` or Git Bash. |
| `zstd: stdout is a console, aborting` under `su -c` | Magisk's `su` gives a terminal as stdout. Add `-c -f` to zstd; the bytes are passed through unchanged. |
| toybox `losetup` fails on an image | It refuses image paths longer than 64 characters; use a shorter path. |

Device-specific problems are in each `devices/<codename>/README.md`.
