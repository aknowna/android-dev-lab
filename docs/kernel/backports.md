# Kernel backports for newer Android

Newer Android releases expect features that older vendor kernels lack. Some can be backported into the kernel; others are better handled on the Android side. This page lists what's needed per kernel version and what's in this repo.

## 4.19 kernels (`kernel/patches/4.19/`)

| Patch | Why | Status |
|---|---|---|
| `0001-lib-lz4-update-to-upstream.patch` | Old (2017-era) vendor `lib/lz4` fails EROFS partial and in-place decompression ("failed to decompress", short reads). Replaces the implementation files with upstream; the `lz4.h` API is unchanged, so the exported ABI is unchanged. zram also uses the new decoder. | ✅ tested |
| `0002-fs-erofs-add-erofs-backport.patch` | Adds `fs/erofs` from [erofs-backports](https://github.com/erofs/erofs-backports) `linux-4.19.y` (`f68c34ca`). Android 16 ships its APEX modules as EROFS images. | ✅ tested |
| `0003-fs-hook-up-erofs.patch` | Hooks `fs/erofs` into `fs/Kconfig` and `fs/Makefile`, and unhooks the old `drivers/staging/erofs`. | ✅ tested |

Config to add: `CONFIG_EROFS_FS=y` (built in, needed at boot), `CONFIG_EROFS_FS_XATTR=y`, `CONFIG_EROFS_FS_POSIX_ACL=y`, `CONFIG_EROFS_FS_SECURITY=y`, `CONFIG_EROFS_FS_ZIP=y`.

**EROFS features supported:** lz4/lz4hc, compression configs, big pclusters, xattrs, ACLs, security labels. **Not supported:** ztailpacking, fragments, dedupe, lzma, deflate. Images must be made with `mkfs.erofs -zlz4hc` (optionally `-C<pcluster>`) and no `-E` extras. Android 16's APEXes fit this.

All three apply with `patch -p1` against a Motorola 4.19.191 tree and keep the vendor module ABI identical (see [abi-check.md](abi-check.md)). Other 4.19 trees should be close; check for rejects.

**Test EROFS without rebooting:** build images from any folder with `mkfs.erofs -zlz4hc`, loop-mount them and checksum every file. On Android, toybox `losetup` refuses image paths longer than 64 characters.

## What a 4.19 kernel still lacks for Android 16/17, and how it's handled

| Missing | Effect | Handled by |
|---|---|---|
| eBPF features from 5.4+ | Android 16's `bpfloader` and `netd` refuse kernels older than 5.4 | system-side patches ([../gsi/android-16.md](../gsi/android-16.md)) |
| `userfaultfd` / `MREMAP_DONTUNMAP` | ART can't use its newest garbage collector | ART falls back to the older CC collector automatically (Android 16 checked) |
| `BINDER_FREEZE` | no app freezer | Android carries on without it |

## Other kernel versions

Not covered yet. Contributions welcome: add `kernel/patches/<version>/` and a section here.
