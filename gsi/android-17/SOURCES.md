# Sources used for `tonga-a17-v1`

| What | Where | Commit |
|---|---|---|
| LineageOS manifest | https://github.com/LineageOS/android, branch `lineage-24.0` | `e1e99b53b13068376b136bf1aaad96d49d6119ae` |
| AOSP base | `android-17.0.0_r1` (via the LineageOS manifest) | |
| TrebleDroid device tree etc. | [local_manifests/treble17.xml](local_manifests/treble17.xml) | see pinned manifest |
| TrebleDroid Android 17 patches | https://github.com/cawilliamson/treble_aosp, branch `android-17.0`, `patches/trebledroid` | `8eeb4723606e9d49d87bfd7b8792e50cc47736bc` |
| 4.19 BPF patches | https://git.zarantonello.dev/lineageos-courbet/bpf-patches, branch `lineage-23.2` | `c4d3b76f61ba087e2d227cf020258441acefa6a3` |
| LineageOS GSI personal tier | https://github.com/MisterZtr/LineageOS_gsi, branch `lineage-23.2`, `patches/personal` | snapshot of 2026-12-01 (branch head on 2026-12-02: `7bf212f449d1aa253ebc97b1ab3c4924be88effa`) |
| tonga patches | [patches/](patches/) | this repo |

## Reproducing the exact tree

[pinned-manifest.xml](pinned-manifest.xml) is the full tree (1,253 projects) at the revisions used, **before** any patches. Each patched project points at its upstream base commit, so a normal sync works:

```
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs --depth=1
cp gsi/android-17/pinned-manifest.xml .repo/manifests/tonga-a17-v1.xml
repo init -m tonga-a17-v1.xml
repo sync -c --no-tags -j8
```

Then clone the three patch sources above at the listed commits, and run `apply-patches.sh`.
