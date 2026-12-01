#!/bin/bash
# Apply the 4.19 BPF patches (lineageos-courbet/bpf-patches) one by one, safely.
# Prints OK (applied), PRESENT (already in the tree, e.g. via TrebleDroid) or FAIL.
# Use this instead of bpf-patches' own apply.sh, which without --mb runs
# `git reset --hard` + `git clean` in every project it touches.
# Usage: TREE=~/los23 [BPF=$TREE/bpf-patches] bash gsi/android-16/apply-bpf.sh
TREE=${TREE:-$HOME/los23}
B=${BPF:-$TREE/bpf-patches}
cd "$B" || { echo "no bpf-patches at $B"; exit 1; }
for d in $(find . -name "*.patch" -exec dirname {} \; | sed "s#^./##" | sort -u); do
  cd "$TREE/$d" || { echo "NO PROJECT $d"; continue; }
  for p in $(ls "$B/$d"/*.patch | sort); do
    n="$d/$(basename "$p")"
    if git am -3 --keep-cr "$p" >/dev/null 2>&1; then echo "OK      $n"
    else
      git am --abort >/dev/null 2>&1
      if git apply -R --check "$p" >/dev/null 2>&1; then echo "PRESENT $n"
      else echo "FAIL    $n"; fi
    fi
  done
done
