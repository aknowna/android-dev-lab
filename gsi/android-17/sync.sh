#!/bin/bash
# Sync LineageOS 24.0 (Android 17) + TrebleDroid android-17.0 GSI sources + the patch sources.
# Usage: TREE=~/los24 JOBS=8 bash gsi/android-17/sync.sh
# Needs about 150 GB. Then: bash gsi/android-17/apply-patches.sh, then gsi/common/build.sh.
set -o pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
TREE=${TREE:-$HOME/los24}
JOBS=${JOBS:-8}
export PATH=$HOME/bin:$PATH
mkdir -p "$TREE" && cd "$TREE" || exit 1

echo "=== $(date -u) init $TREE"
[ -d .repo ] || repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs --depth=1 --no-clone-bundle
mkdir -p .repo/local_manifests
cp "$HERE/local_manifests/treble17.xml" .repo/local_manifests/treble17.xml

# Patch sources (pinned commits are listed in SOURCES.md)
# 1. TrebleDroid Android 17 patches (GrapheneOS-based tree, trebledroid tier)
[ -d treble-patches-src ] || git clone -b android-17.0 https://github.com/cawilliamson/treble_aosp.git treble-patches-src
# 2. 4.19 BPF patches (lineage-23.2; most of them are carried forward by our own patches)
[ -d bpf-patches ] || git clone -b lineage-23.2 https://git.zarantonello.dev/lineageos-courbet/bpf-patches.git
# 3. MisterZtr LineageOS GSI 23.2 "personal" tier (lineage GSI targets/config)
[ -d LineageOS_gsi-23.2 ] || git clone --depth=1 -b lineage-23.2 https://github.com/MisterZtr/LineageOS_gsi.git LineageOS_gsi-23.2

echo "=== $(date -u) sync"
rc=1
for i in 1 2 3 4 5; do
  repo sync -c --force-sync --optimized-fetch --no-tags --no-clone-bundle --prune -j"$JOBS" && { rc=0; break; }
  echo "sync attempt $i failed, retrying"; sleep 30
done
echo "=== $(date -u) SYNC EXIT $rc"
du -sh "$TREE"
exit $rc
