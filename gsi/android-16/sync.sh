#!/bin/bash
# Sync LineageOS 23.2 (Android 16) + TrebleDroid GSI sources + the 4.19 BPF patches.
# Usage: TREE=~/los23 JOBS=8 bash gsi/android-16/sync.sh
# Needs about 131 GB. See docs/gsi/build-gsi.md and docs/gsi/android-16.md.
set -o pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
TREE=${TREE:-$HOME/los23}
JOBS=${JOBS:-8}
export PATH=$HOME/bin:$PATH
mkdir -p "$TREE" && cd "$TREE" || exit 1
echo "=== $(date -u) init $TREE"
[ -d .repo ] || repo init -u https://github.com/LineageOS/android.git -b lineage-23.2 --git-lfs --depth=1 --no-clone-bundle
if [ ! -d .repo/local_manifests ]; then
  git clone https://github.com/MisterZtr/treble_manifest.git .repo/local_manifests -b lineage-23.2
  # TrebleDroid/treble_app no longer has a master branch; use the fixed manifest.
  cp "$HERE/local_manifests/manifest.xml" .repo/local_manifests/manifest.xml
fi
[ -d bpf-patches ] || git clone https://git.zarantonello.dev/lineageos-courbet/bpf-patches.git -b lineage-23.2
echo "=== $(date -u) sync"
for i in 1 2 3; do
  repo sync -c --force-sync --optimized-fetch --no-tags --no-clone-bundle --prune -j"$JOBS" && break
  echo "sync attempt $i failed, retrying"
done
echo "=== $(date -u) SYNC EXIT $?"
du -sh "$TREE"
