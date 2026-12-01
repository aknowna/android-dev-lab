# Backup and restore

## Before root: snapshot (no changes to the phone)

`scripts/windows/01-snapshot.ps1` saves `getprop`, the partition list, `fastboot getvar all` and the installed packages, and SHA-256 hashes everything. Also write down your IMEI (`*#06#`) and keep it offline.

## With root: full raw partition backup

Copy every partition except `userdata` to the PC, with SHA-256 checked on both sides. `scripts/windows/02-partition-backup.ps1` does this (`-SkipSuper` skips the large `super`; `-Only a,b` limits it to named partitions). It refuses to run if the connected phone's codename isn't `$env:EXPECTED_CODENAME`.

Partitions that are **unique to your phone** and can't be downloaded anywhere (calibration, IMEI, keys, DRM). Names vary by chipset; on MediaTek they include:
`nvram, nvdata, nvcfg, protect1, protect2, proinfo, persist, seccfg, utags, utagsBackup, hw, frp, otp, efuse, md_udc, metadata, para, expdb, sec1`.
Also save the GPT and the eMMC boot areas (`mmcblk0boot0/1`, which hold the preloader). **Keep a copy off the PC.**

Gotchas:
- `/dev/block/by-name/` can also list the whole chip (`mmcblk0`) and `mmcblk0boot0/1`. Skip those in a loop or you dump the entire flash.
- Some entries are dangling links. Skip anything `blockdev --getsize64` can't read.
- On Windows, wrap the remote command in **double quotes** and redirect with `cmd /c`, not PowerShell 5.1's `>` (it corrupts binary data):
  `cmd /c "adb exec-out ""su -c 'cat /dev/block/by-name/nvram'"" > nvram.img"`

## Restoring

| To undo | How (bootloader fastboot) |
|---|---|
| A kernel or Magisk change | `fastboot flash boot_<ACTIVE> <backup>\boot_<ACTIVE>.img` |
| Verification flags | `fastboot flash vbmeta_<ACTIVE> <backup>\vbmeta_<ACTIVE>.img` |
| A GSI / system change | `fastboot flash super <backup>\super.img` (your own raw backup) |
| Everything | `boot`, `vbmeta`, `super` from the backup, then `fastboot erase userdata` and `fastboot erase metadata` |

- Prefer **your own** `super` backup over vendor `super` sparse chunks, which may be laid out for a specific slot.
- Don't restore bootloader-chain partitions unless you know exactly why.
