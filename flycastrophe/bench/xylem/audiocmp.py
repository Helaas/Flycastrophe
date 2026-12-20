#!/usr/bin/env python3
"""audio.sh's recordings (48 kHz s16 stereo): per scene, each core against the first. Level and left/right balance, silent
gaps inside sound (dropouts of 2 ms and more), clicks (a sample step far above its surroundings), and how alike the
loudness curves are once lined up (20 ms steps, best shift within 3 s). A second run of the first core is the yardstick.
Standard library only.   audiocmp.py DIR"""
import array, glob, math, os, sys
R = 48000; H = 960
def rms(v): return math.sqrt(sum(x * x for x in v) / max(1, len(v)))
def db(x): return 20 * math.log10(x / 32768 + 1e-9)
def corr(u, v):
    n = len(u); mu, mv = sum(u) / n, sum(v) / n; a = b = c = 0.0
    for x, y in zip(u, v): x -= mu; y -= mv; a += x * y; b += x * x; c += y * y
    return a / math.sqrt(b * c) if b > 0 and c > 0 else -1
def like(x, y):
    best = (-2, 0)
    for k in range(-150, 151):
        u, v = (x[k:], y) if k >= 0 else (x, y[-k:]); n = min(len(u), len(v))
        if n > 200: best = max(best, (corr(u[:n], v[:n]), k))
    return best
def gaps(l, r):
    out = []; start = None; n = len(l)
    for i in range(n):
        if l[i] == 0 and r[i] == 0:
            if start is None: start = i
        elif start is not None:
            if i - start >= 96 and start > R and i < n - R // 2 and sum(map(abs, l[start - 480:start])) > 28800 and sum(map(abs, l[i:i + 480])) > 28800: out.append(i - start)
            start = None
    return len(out), sum(out) / R * 1000
def clicks(l, r):
    c = 0
    for i in range(0, len(l) - 481, 480):
        d = sorted(abs(l[j + 1] + r[j + 1] - l[j] - r[j]) / 2 for j in range(i, i + 480))
        c += d[-1] > 40 * (d[240] + 20)
    return c
d = sys.argv[1]; files = sorted(glob.glob(d + '/*.raw'), key=os.path.getmtime)
for s in dict.fromkeys(os.path.basename(p).split('-', 1)[0] for p in files):
    ref = None
    for p in (f for f in files if os.path.basename(f).startswith(s + '-')):
        a = array.array('h'); raw = open(p, 'rb').read(); a.frombytes(raw[:len(raw) // 4 * 4]); l, r = a[0::2], a[1::2]; name = os.path.basename(p)[len(s) + 1:-4]
        if len(l) < 5 * R: print(f'{s:10} {name:16} only {len(l) / R:.1f} s recorded'); continue
        e = [math.log10(rms(a[i:i + 2 * H]) + 10) for i in range(0, len(a) - 2 * H, 2 * H)]; g, ms = gaps(l, r); t = len(l) // 3; c = ''
        if ref is None: ref = e
        else: q = like(ref, e); c = f'alike {q[0]:.3f} at {q[1] * H / R:+.2f} s'
        print(f'{s:10} {name:16} {len(l) / R:5.1f} s  level {db(rms(a)):6.1f} dB  L-R {db(rms(l)) - db(rms(r)):+5.1f} dB (last third {db(rms(l[-t:])) - db(rms(r[-t:])):+5.1f})  dropouts {g:3d} ({ms:6.1f} ms)  clicks {clicks(l, r):4d}  {c}', flush=True)
