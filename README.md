# android-dev-lab

Practical, tested notes and scripts for doing your own Android development on real phones: unlocking, rooting, backups, building and swapping kernels, building GSIs for new Android versions, and turning a phone into a Linux dev box.

The repo is split three ways:

- **Generic** (`docs/`, `kernel/`, `scripts/`): works on any Android phone, or any arm64 phone with root.
- **Per Android version** (`gsi/android-NN/`, `docs/gsi/android-NN.md`): what each release needs from the kernel and the build.
- **Per device** (`devices/<codename>/`): unlocks, configs, release notes and status for one specific phone.

Everything was done on real hardware. Each doc says what was tested and what wasn't.

> Unlocking, flashing and kernel work can wipe or brick a phone. Read a whole doc before running anything from it, keep a full backup, and only touch partitions a doc tells you to.

## Start here

| I want to… | Read |
|---|---|
| Set up adb/fastboot and learn the safety rules | [docs/getting-started.md](docs/getting-started.md) |
| Back up everything before I touch the phone | [docs/backup-restore.md](docs/backup-restore.md) |
| Root with Magisk | [docs/root-magisk.md](docs/root-magisk.md) |
| Build a kernel (on the phone itself, no PC Linux needed) | [docs/kernel/build-on-device.md](docs/kernel/build-on-device.md) |
| Put my own kernel into my own boot image | [docs/kernel/kernel-swap.md](docs/kernel/kernel-swap.md) |
| Make sure vendor modules still load with my kernel | [docs/kernel/abi-check.md](docs/kernel/abi-check.md) |
| Run a newer Android than my kernel officially supports | [docs/kernel/backports.md](docs/kernel/backports.md), [docs/gsi/](docs/gsi/) |
| Build a GSI (system image) from source | [docs/gsi/build-gsi.md](docs/gsi/build-gsi.md) |
| Fix a problem | [docs/troubleshooting.md](docs/troubleshooting.md) |

## Devices

| Device | Codename | Unlock | Root | Own kernel | Newest Android | Notes |
|---|---|---|---|---|---|---|
| Moto G Power 2022 (XT2165 / XT2165DL) | `tonga` | ✅ incl. carrier units | ✅ | ✅ 4.19 + EROFS/LZ4 | ✅ 17 (GSI) | [devices/tonga](devices/tonga/) |

Adding a phone: copy [devices/_template](devices/_template/) and open a pull request, or file a **Device report** issue.

## Android versions

| Version | Status | Notes |
|---|---|---|
| Android 16 | ✅ built and booting (LineageOS 23.2 GSI) | [docs/gsi/android-16.md](docs/gsi/android-16.md) |
| Android 17 | ✅ built and booting on a 4.19 kernel (LineageOS 24.0 GSI) | [docs/gsi/android-17.md](docs/gsi/android-17.md) |

## Layout

```
docs/                 how-tos (generic), plus docs/gsi/android-NN.md per version
kernel/
  build-kernel.sh     clang/LLD kernel build; source, config, patches and version are options
  abi-verify.py       checks vendor-module symbol CRCs against a build
  patches/4.19/       EROFS + upstream LZ4 for 4.19 kernels (more versions as they come)
gsi/
  common/             build script shared by all versions
  android-16/         sync script, manifest fix, BPF patch applier for older kernels
  android-17/         sync script, patch applier, the 4.19 networking/BPF patches for Android 17
scripts/
  windows/            PowerShell: snapshot, raw partition backup, verify, GSI hardware check, debloat
devices/
  _template/          what to record when adding a phone
  tonga/              Moto G Power 2022: unlock, install, kernel configs, releases
```

Separate tools (for example a phone-based security-testing kit) live in [software-projects](https://github.com/aknowna/software-projects).

## Downloads

Binaries are on the [Releases](../../releases) page, tagged per device and version (for example `tonga-a16-v1`), each with SHA-256 sums.

## Licenses

- `kernel/` and `devices/*/kernel/`: **GPL-2.0-only**, like the Linux kernel they belong to.
- Everything else: MIT, see [LICENSE](LICENSE).
- Third-party projects (Magisk, LineageOS, TrebleDroid, Val Protocol, bpf-patches) keep their own licenses and are linked, not copied.

## Credits

topjohnwu (Magisk), phhusson and TrebleDroid, MisterZtr (LineageOS GSI manifest and patches), the lineageos-courbet maintainers (4.19 BPF patches), the EROFS developers (erofs-backports), LineageOS, Andy Yan, crabcakes97 / Maikyxd (Val Protocol), R0rt1z2 (liblk / lkpatcher), bkerler (mtkclient), and the XDA community.
