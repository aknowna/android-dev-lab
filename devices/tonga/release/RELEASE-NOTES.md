## tonga-a16-v1 — k1 kernel + Android 16 (2026-12-01)

For the Moto G Power 2022 (`tonga`, XT2165 / XT2165DL) with an **unlocked bootloader**. Tested on one XT2165DL. Read the guide before flashing: https://github.com/aknowna/android-dev-lab/tree/main/devices/tonga

| File | What it is |
|---|---|
| `tonga-k1-Image.gz` | Kernel 4.19.191-g5c44756837c0 #2: Motorola base + EROFS backport + upstream LZ4. Swap it into **your own** boot image with magiskboot (`devices/tonga/install-android-16.md`, step 4.1). |
| `tonga-a16-los23.2-gsi-system.img.xz` | Android 16 (BP4A.251205.006, security patch 2026-11-01): LineageOS 23.2 + TrebleDroid + 4.19 BPF patches, arm64, ext4, vanilla, userdebug. Unpacks to a 2.75 GB `system.img`. Needs the k1 kernel. |

Check every file against `SHA256SUMS`. The unpacked `system.img` should be `4031d7a64c10dd51d4272e48924647a49e8aab115070035fbe5e2cc4af65f397`.

Kernel source (GPL-2.0): Motorola `kernel-mtk` tag `MMI-S3RQS32.20-42-10-9-8` + `kernel/patches/4.19/` and `devices/tonga/kernel/tonga_k1.config` in this repo.
