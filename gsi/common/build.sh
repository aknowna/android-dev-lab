#!/bin/bash
# Build a GSI system image from a synced and patched tree.
# Usage: TREE=~/los23 bash gsi/common/build.sh [lunch-target] [jobs]
#   Android 16 example target: lineage_arm64_bvN4-bp4a-userdebug  (arm64, vanilla, ext4)
# Output: $TREE/out/target/product/<product>/system.img (generic_arm64 for TrebleDroid targets)
TREE=${TREE:-$HOME/los23}
TARGET=${1:?give a lunch target, e.g. lineage_arm64_bvN4-bp4a-userdebug}
JOBS=${2:-$(nproc)}
cd "$TREE" || exit 1
export PATH=$HOME/bin:$PATH USE_CCACHE=1 CCACHE_EXEC=$(command -v ccache) CCACHE_COMPRESS=1
echo "=== $(date -u) build $TARGET -j$JOBS"
source build/envsetup.sh
[ -n "$CCACHE_EXEC" ] && ccache -M 50G >/dev/null
breakfast "$TARGET" || { echo "=== BREAKFAST FAILED"; exit 1; }
start=$(date +%s)
make systemimage -j"$JOBS"
rc=$?
echo "=== $(date -u) BUILD EXIT $rc after $(( ($(date +%s)-start)/60 )) min"
ls -la "$OUT"/system.img 2>/dev/null
exit $rc
