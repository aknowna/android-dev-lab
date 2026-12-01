#!/usr/bin/env python3
"""Check that a kernel build is ABI-compatible with the phone's vendor modules.

Run inside the Debian/Ubuntu arm64 chroot after a build (<CHROOT> = the chroot's root folder):
  1. Copy the vendor modules into the chroot (from an Android root shell):
       mkdir -p <CHROOT>/root/kbuild/vendor-ko
       cp /vendor/lib/modules/*.ko <CHROOT>/root/kbuild/vendor-ko/
  2. python3 abi-verify.py [vendor-ko dir] [build out dir]

Every symbol CRC a vendor module was built against must match the CRC in the new
build's Module.symvers. Any mismatch or missing symbol means a module will refuse to load.
"""
import glob
import subprocess
import sys

vk = sys.argv[1] if len(sys.argv) > 1 else "/root/kbuild/vendor-ko"
out = sys.argv[2] if len(sys.argv) > 2 else "/root/kbuild/full/out"

build = {}
for line in open(f"{out}/Module.symvers"):
    p = line.split()
    if len(p) >= 2:
        build[p[1]] = int(p[0], 16)

own = set()  # symbols exported by the vendor modules themselves
for ko in glob.glob(f"{vk}/*.ko"):
    syms = subprocess.run(["nm", ko], capture_output=True, text=True).stdout
    own.update(l.split()[-1][len("__crc_"):] for l in syms.splitlines() if "__crc_" in l)

total = match = 0
bad, missing = [], []
mods = sorted(glob.glob(f"{vk}/*.ko"))
for ko in mods:
    dump = subprocess.run(["modprobe", "--dump-modversions", ko], capture_output=True, text=True).stdout
    for line in dump.splitlines():
        p = line.split()
        if len(p) < 2:
            continue
        crc, sym = int(p[0], 16), p[1]
        total += 1
        if sym in build:
            if build[sym] == crc:
                match += 1
            else:
                bad.append((ko.rsplit("/", 1)[-1], sym))
        elif sym not in own:
            missing.append((ko.rsplit("/", 1)[-1], sym))
        else:
            match += 1

print(f"modules: {len(mods)}  symbol CRCs: {total}  match: {match}  mismatch: {len(bad)}  unresolved: {len(missing)}")
print(f"module_layout: {hex(build.get('module_layout', 0))}  (stock tonga: 0x3c6e983b)")
for m, s in bad[:50]:
    print(f"MISMATCH {m}: {s}")
for m, s in missing[:50]:
    print(f"UNRESOLVED {m}: {s}")
sys.exit(0 if not bad and not missing else 1)
