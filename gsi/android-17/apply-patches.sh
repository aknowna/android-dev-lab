#!/bin/bash
# Apply all patch tiers to a synced LineageOS 24.0 tree, in the order the tested build used.
# Usage: TREE=~/los24 bash gsi/android-17/apply-patches.sh
# Prints one line per patch: OK, PRESENT (already in the tree), FAIL or NOPROJ.
# Some upstream patches FAIL on purpose-built trees; that's expected (see docs/gsi/android-17.md).
# The tonga patches (tier 4) must all apply OK.
HERE=$(cd "$(dirname "$0")" && pwd)
T=${TREE:-$HOME/los24}
cd "$T" || exit 1
res() { printf "%-7s %s\n" "$1" "$2"; }
try() { # dir patch label
  cd "$T/$1" 2>/dev/null || { res NOPROJ "$3"; return; }
  if git am -3 --keep-cr "$2" >/dev/null 2>&1; then res OK "$3"
  else
    git am --abort >/dev/null 2>&1
    if git apply -R --check "$2" >/dev/null 2>&1; then res PRESENT "$3"; else res FAIL "$3"; fi
  fi
}
mapdir() { # patch-folder name -> tree path
  local p
  p="$(tr _ / <<<"$1" | sed -e 's;platform/;;g')"
  case "$p" in
    build) p=build/make ;;
    system/fs/fs/mgr) p=system/fs/fs_mgr ;;
    testing) p=platform_testing ;;
    treble/app) p=treble_app ;;
    vendor/hardware/overlay) p=vendor/hardware_overlay ;;
    vendor/partner/gms) p=vendor/partner_gms ;;
  esac
  echo "$p"
}
tier() { # dir-of-project-folders
  for proj in $(ls "$1"); do
    p=$(mapdir "$proj")
    for patch in $(ls "$1/$proj"/*.patch 2>/dev/null | sort); do try "$p" "$patch" "$p/$(basename "$patch")"; done
  done
}

echo "=== 1/4 TrebleDroid android-17.0 tier"
tier "$T/treble-patches-src/patches/trebledroid"

echo "=== 2/4 4.19 BPF patches (lineage-23.2)"
B=$T/bpf-patches
for d in $(cd "$B" && find . -name "*.patch" -exec dirname {} \; | sed 's#^./##' | sort -u); do
  for patch in $(ls "$B/$d"/*.patch | sort); do try "$d" "$patch" "$d/$(basename "$patch")"; done
done

echo "=== 3/4 MisterZtr LineageOS GSI 23.2 personal tier"
tier "$T/LineageOS_gsi-23.2/patches/personal"

echo "=== 4/4 tonga patches (this repo)"
for proj in $(ls "$HERE/patches"); do
  p=$(mapdir "$proj")   # e.g. packages_modules_Connectivity -> packages/modules/Connectivity, treble_app -> treble_app
  for patch in $(ls "$HERE/patches/$proj"/*.patch | sort); do try "$p" "$patch" "$p/$(basename "$patch")"; done
done
echo "=== done. Rebuild TrebleApp (it has a tonga patch): (cd treble_app && bash build.sh)"
