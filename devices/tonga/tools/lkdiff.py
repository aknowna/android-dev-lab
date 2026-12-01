import sys, struct, hashlib

def parts(d):
    out, off = [], 0
    while off + 512 <= len(d):
        magic, dsize = struct.unpack_from('<II', d, off)
        if magic != 0x58881688:
            break
        name = d[off+8:off+40].split(b'\0')[0].decode()
        align = struct.unpack_from('<I', d, off + 8 + 32 + 4*7)[0]
        img_type = struct.unpack_from('<I', d, off + 8 + 32 + 4*5)[0]
        pad = ((dsize + align - 1)//align)*align if align else dsize
        out.append((name, off, dsize, pad, img_type))
        off += 512 + pad
    return out, off

def runs(a, b):
    r, s = [], None
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            if s is None: s = i
        elif s is not None:
            r.append((s, i - 1)); s = None
    if s is not None: r.append((s, min(len(a), len(b)) - 1))
    return r

A = open(sys.argv[1], 'rb').read()
B = open(sys.argv[2], 'rb').read()
pa, enda = parts(A); pb, endb = parts(B)
print(f"sizes: stock {len(A)} patched {len(B)}  (diff {len(B)-len(A)})")
print("subimages stock  :", [(n, hex(o), ds) for n, o, ds, p, t in pa], "end", hex(enda))
print("subimages patched:", [(n, hex(o), ds) for n, o, ds, p, t in pb], "end", hex(endb))
for (na, oa, da, pa_, ta), (nb, ob, db, pb_, tb) in zip(pa, pb):
    ha, hb = A[oa:oa+512], B[ob:ob+512]
    ca, cb = A[oa+512:oa+512+da], B[ob+512:ob+512+db]
    rr = runs(ca, cb) if da == db else None
    print(f"\n[{na}] dsize {da} -> {db}; header changed bytes: {sum(x!=y for x,y in zip(ha,hb))}")
    if rr is None:
        print("   size changed; prefix-of-original preserved at end?:",
              cb.endswith(ca), " original found inside:", ca in cb)
    else:
        tot = sum(e - s + 1 for s, e in rr)
        print(f"   changed runs: {len(rr)}, changed bytes: {tot}")
        for s, e in rr[:20]:
            print(f"     0x{s:06x}-0x{e:06x} len {e-s+1}")
tail_a, tail_b = A[enda:], B[endb:]
print(f"\ntrailing data after subimages: stock {len(tail_a)} patched {len(tail_b)} identical={tail_a==tail_b}")
print("sha256 stock  ", hashlib.sha256(A).hexdigest())
print("sha256 patched", hashlib.sha256(B).hexdigest())
