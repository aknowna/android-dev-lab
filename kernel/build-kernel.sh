#!/bin/bash
# Build an Android device kernel with clang/LLD (works natively on an arm64 phone in a
# Debian/Ubuntu chroot, or on any Linux PC). Every device-specific value is an option.
#
# Usage:
#   SRC_URL=<kernel source .tar.gz URL>  CONFIG=<config file>  [options] build-kernel.sh
#
# Options (environment variables):
#   SRC_URL       kernel source tarball (e.g. a GitHub tag archive). Needed on first run.
#   CONFIG        starting config (e.g. your phone's /proc/config.gz, unzipped). First run.
#   LOCALVERSION  must match your stock kernel's `uname -r` suffix so vendor modules load,
#                 e.g. -g5c44756837c0 for 4.19.191-g5c44756837c0. Default: keep CONFIG's.
#   PATCHES       directory of *.patch files applied once with patch -p1 (optional)
#   WORK          working dir (default /root/kbuild/<name of CONFIG without extension>)
#   JOBS          parallel jobs (default: nproc)
#   TARGETS       make targets (default: "Image.gz modules"; dtbs are skipped because many
#                 vendor trees ship x86-only dtc helpers; reuse the DTB in your boot image)
#   LLVM_SUFFIX   clang/LLD version suffix (default -21, i.e. clang-21, ld.lld-21)
#
# Example (Moto G Power 2022, see devices/tonga):
#   SRC_URL=https://github.com/MotorolaMobilityLLC/kernel-mtk/archive/refs/tags/MMI-S3RQS32.20-42-10-9-8.tar.gz \
#   CONFIG=devices/tonga/kernel/tonga_k1.config PATCHES=kernel/patches/4.19 \
#   LOCALVERSION=-g5c44756837c0 JOBS=6 bash kernel/build-kernel.sh
set -o pipefail
: "${CONFIG:?set CONFIG to a kernel config file}"
CONFIG=$(readlink -f "$CONFIG")
[ -n "$PATCHES" ] && PATCHES=$(readlink -f "$PATCHES")
NAME=$(basename "${CONFIG%.*}")
# The kernel Makefile also reads LOCALVERSION from the environment and would append it
# a second time, so take it into our own variable and unset it.
KLOCAL=$LOCALVERSION; unset LOCALVERSION
WORK=${WORK:-/root/kbuild/$NAME}
SRC=$WORK/src
OUT=$WORK/out
J=${JOBS:-$(nproc)}
S=${LLVM_SUFFIX:--21}
TARGETS=${TARGETS:-Image.gz modules}
MK=(ARCH=arm64 CC=clang$S LD=ld.lld$S AR=llvm-ar$S NM=llvm-nm$S OBJCOPY=llvm-objcopy$S
    OBJDUMP=llvm-objdump$S STRIP=llvm-strip$S READELF=llvm-readelf$S HOSTCC=gcc HOSTCXX=g++
    O=$OUT
    # Newer clang turns old-code warnings into errors. Turn them back into warnings
    # (the behaviour of the clang version these vendor kernels were written for).
    KCFLAGS="-Wno-error -Wno-unused-but-set-variable -Wno-default-const-init-unsafe -Wno-error=strict-prototypes -Wno-strict-prototypes -Wno-error=deprecated-non-prototype -Wno-deprecated-non-prototype -Wno-error=int-conversion -Wno-error=incompatible-function-pointer-types -Wno-error=incompatible-pointer-types -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=enum-conversion -Wno-error=single-bit-bitfield-constant-conversion -Wno-error=unused-but-set-variable -Wno-error=array-parameter -Wno-error=gnu-variable-sized-type-not-at-end -Wno-error=unused-const-variable -Wno-error=format -Wno-error=pointer-sign -Wno-error=unused-variable -Wno-error=unused-function -Wno-error=misleading-indentation -Wno-error=tautological-constant-out-of-range-compare -Wno-error=fortify-source -Wno-error=uninitialized -Wno-error=sometimes-uninitialized -Wno-error=void-pointer-to-enum-cast -Wno-error=pointer-to-int-cast -Wno-error=int-to-pointer-cast -Wno-error=unused-value -Wno-error=self-assign -Wno-error=parentheses-equality -Wno-error=excess-initializers -Wno-error=enum-enum-conversion -Wno-error=bitwise-instead-of-logical -Wno-error=unaligned-access -Wno-error=deprecated-declarations -Wno-error=frame-larger-than")
mkdir -p "$WORK" "$OUT"
exec > >(tee -a "$WORK/build.log") 2>&1
echo "=== $(date -u) start: $NAME, $J jobs ==="

if [ ! -d "$SRC" ]; then
  : "${SRC_URL:?set SRC_URL for the first run}"
  echo "--- downloading and extracting source"
  wget -q -O "$WORK/src.tar.gz" "$SRC_URL" || exit 1
  mkdir -p "$WORK/x" && tar -xzf "$WORK/src.tar.gz" -C "$WORK/x" || exit 1
  mv "$WORK/x"/* "$SRC" && rmdir "$WORK/x"
  if [ -n "$PATCHES" ]; then
    for p in "$PATCHES"/*.patch; do echo "--- patch $(basename "$p")"; (cd "$SRC" && patch -p1 -s < "$p") || exit 1; done
  fi
  # Some vendor trees ship x86-only helper binaries; use the host's instead.
  [ -f "$SRC/tools/build/cpio" ] && ln -sf "$(command -v cpio)" "$SRC/tools/build/cpio"
fi
cd "$SRC" || exit 1

if [ ! -f "$OUT/.config" ]; then
  echo "--- config from $CONFIG"
  cp "$CONFIG" "$OUT/.config" || exit 1
  if [ -n "$KLOCAL" ]; then
    ./scripts/config --file "$OUT/.config" --disable LOCALVERSION_AUTO --set-str LOCALVERSION "$KLOCAL"
  fi
  make "${MK[@]}" olddefconfig || exit 1
fi
echo "kernel.release: $(make "${MK[@]}" -s kernelrelease)"

start=$(date +%s)
make "${MK[@]}" -j"$J" $TARGETS 2>&1 | grep -vE '^\s+(CC|LD|AR|AS|HOSTCC|GEN|CHK|UPD|SYNC|WRAP|DTC|OBJCOPY|GZIP|MODPOST|SHIPPED|CALL|VDSO|LDS|HOSTLD|SYSHDR|SYSTBL|EXPORTS|KSYM)\b'
rc=${PIPESTATUS[0]}
echo "--- make rc=$rc after $(( ($(date +%s) - start) / 60 )) min"
if [ "$rc" -eq 0 ]; then
  ls -la "$OUT/arch/arm64/boot/"Image* 2>/dev/null
  grep -m1 module_layout "$OUT/Module.symvers" 2>/dev/null
  echo "BUILD OK"
else
  echo "BUILD FAILED"
fi
