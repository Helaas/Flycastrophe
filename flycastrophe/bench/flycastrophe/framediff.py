#!/usr/bin/env python3
"""Pair two runs' dumped frames (FLYCASTROPHE_GLDUMPDIR with FLYCASTROPHE_GLDUMPMOD, named by input hash) and compare their pixels.
usage: framediff.py BASE_DIR NEW_DIR [WORST.png]: one line: frames paired, identical, and for the rest the
pixels that differ at all and by 16 or more in a channel; the worst pair is written side by side."""
import os, re, struct, sys, zlib
def load(p):
    d = open(p, 'rb').read(); nl = d.index(b'\n'); w, h = (int(x) for x in d[:nl].split()); return w, h, d[nl + 1:]
def png(path, w, h, rgb):
    rows = b''.join(b'\0' + rgb[y * w * 3:(y + 1) * w * 3] for y in range(h))
    ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + ch(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + ch(b'IDAT', zlib.compress(rows, 6)) + ch(b'IEND', b''))
a, b = sys.argv[1], sys.argv[2]
common = sorted(set(os.listdir(a)) & set(os.listdir(b)))
same = 0; worst = (-1, None); tot_any = tot_big = 0; differing = 0; maxbig = 0
for name in common:
    w, h, pa = load(os.path.join(a, name)); w2, h2, pb = load(os.path.join(b, name))
    if (w, h) != (w2, h2): continue
    if pa == pb: same += 1; continue
    differing += 1
    n = len(pa)
    x = (int.from_bytes(pa, 'little') ^ int.from_bytes(pb, 'little')).to_bytes(n, 'little')
    pix = (int.from_bytes(x[0::4], 'little') | int.from_bytes(x[1::4], 'little') | int.from_bytes(x[2::4], 'little')).to_bytes(n // 4, 'little')
    anyd = big = 0
    for m in re.finditer(rb'[^\x00]', pix):
        i = m.start() * 4; anyd += 1
        if max(abs(pa[i] - pb[i]), abs(pa[i + 1] - pb[i + 1]), abs(pa[i + 2] - pb[i + 2])) >= 16: big += 1
    tot_any += anyd; tot_big += big; maxbig = max(maxbig, big)
    if big > worst[0]: worst = (big, name)
print(f'{len(common)} frames paired: {same} identical, {differing} differ; in those, pixels differing {tot_any} (by 16 or more: {tot_big}, worst frame {maxbig} = {maxbig / 3072:.2f}% of the picture)')
if len(sys.argv) > 3 and worst[1]:
    w, h, pa = load(os.path.join(a, worst[1])); _, _, pb = load(os.path.join(b, worst[1]))
    out = bytearray()
    for y in range(h):
        ra = pa[y * w * 4:(y + 1) * w * 4]; rb = pb[y * w * 4:(y + 1) * w * 4]
        for row in (ra, rb):
            rgb = bytearray(w * 3); rgb[0::3] = row[0::4]; rgb[1::3] = row[1::4]; rgb[2::3] = row[2::4]; out += rgb
        d = bytearray(w * 3)
        for xx in range(w):
            i = xx * 4
            if ra[i:i + 3] != rb[i:i + 3]:
                big = max(abs(ra[i] - rb[i]), abs(ra[i + 1] - rb[i + 1]), abs(ra[i + 2] - rb[i + 2])) >= 16
                d[xx * 3:xx * 3 + 3] = b'\xff\x00\x00' if big else b'\x00\x60\xff'
        out += d
    png(sys.argv[3], w * 3, h, bytes(out))
