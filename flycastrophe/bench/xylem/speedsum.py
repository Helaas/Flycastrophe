#!/usr/bin/env python3
"""speed.sh's runs: per scene and arm, emulated speed, frames a second and GPU ms a frame (whole-window means from 3 s on)."""
import collections, glob, os, re, statistics as st, sys
d = sys.argv[1]; base = sys.argv[2] if len(sys.argv) > 2 else None
pat = re.compile(r'perf +([0-9.]+) s: vblank +([0-9.]+)/s +([0-9.]+)% .*?rendered +([0-9.]+)/s.*?emu cpu +([0-9]+)%.*?render cpu +([0-9]+)%.*?renders \d+ \(to textures \d+\) ([0-9.]+) ms')
rows = collections.defaultdict(dict); order = []
for p in sorted(glob.glob(d + '/*.meta'), key=os.path.getmtime):
    s, a, r = re.match(r'([^-]+)-([^-]+)-r(\d+)\.meta', os.path.basename(p)).groups()
    meta = dict(kv.split('=', 1) for kv in open(p).read().split() if '=' in kv)
    L = [tuple(map(float, m.groups())) for m in (pat.search(l) for l in open(p[:-5] + '.log', errors='replace')) if m]
    L = [x for x in L if x[0] >= 3][:-1]   # the last line can cover the quit
    if meta.get('result') != 'ok' or not L or meta.get('throttled') != '0' or int(meta.get('below_clock_ms', 1)) > 0: print(f'{s} {a} r{r}: BAD {meta}'); continue
    fps = st.mean(x[3] for x in L); gpu = float(meta['gpu_busy_pct'])
    rows[s, a][int(r)] = dict(speed=st.mean(x[2] for x in L), fps=fps, emu=st.mean(x[4] for x in L), rend=st.mean(x[5] for x in L), ms=st.mean(x[6] for x in L), gpu=gpu, gms=gpu * 10 / fps)
    if (s, a) not in order: order.append((s, a))
ref = {}
for s, a in order:
    if s not in ref: ref[s] = (base.replace('-', '_') if base else a)
for s, a in order:
    R = rows[s, a]; m = {k: st.mean(x[k] for x in R.values()) for k in next(iter(R.values()))}
    b = rows[s, ref[s]]; bm = st.mean(x['speed'] for x in b.values()); bg = st.mean(x['gms'] for x in b.values())
    print(f"{s:5} {a:12} speed {m['speed']:6.1f}% ({m['speed']/bm*100-100:+5.1f}%) [" + ' '.join(f"{x['speed']:.1f}" for _, x in sorted(R.items())) + f"] fps {m['fps']:6.1f} emu {m['emu']:3.0f}% render {m['rend']:3.0f}% {m['ms']:5.2f} ms gpu {m['gpu']:4.1f}% {m['gms']:5.2f} ms/frame ({m['gms']/bg*100-100:+5.1f}%)")
