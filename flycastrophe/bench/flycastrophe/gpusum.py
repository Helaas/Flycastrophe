#!/usr/bin/env python3
"""Per run of perf-run-gpu.sh: mean GPU utilisation next to perfsum's speed and frames rendered; GPU ms per rendered frame."""
import glob, os, re, statistics, sys
d = sys.argv[1]; t0 = 3.0
perf = re.compile(r'perf +([0-9.]+) s: vblank +([0-9.]+)/s +([0-9.]+)% .*?rendered +([0-9.]+)/s.*?emu cpu +([0-9]+)%.*?render cpu +([0-9]+)%.*?renders \d+ \(to textures \d+\) ([0-9.]+) ms')
rows = {}
for path in sorted(glob.glob(os.path.join(d, '*.log'))):
    m = re.match(r'(.*)-([^-]+)-r(\d+)$', os.path.basename(path)[:-4])
    p = [tuple(float(x) for x in q.groups()) for q in (perf.search(l) for l in open(path, errors='replace')) if q]
    p = [x for x in p if x[0] >= t0]
    g = [float(l.split()[1]) for l in open(path[:-4] + '.gpu') if l.startswith('gpu')][6:-2]
    if not p or not g: continue
    fps = statistics.mean(x[3] for x in p); util = statistics.mean(g)
    rows.setdefault((m.group(1), m.group(2)), []).append((statistics.mean(x[2] for x in p), fps, statistics.mean(x[4] for x in p), statistics.mean(x[5] for x in p), statistics.mean(x[6] for x in p), util, util * 10 / fps))
for (game, label), rr in sorted(rows.items()):
    for i, r in enumerate(rr, 1):
        print(f'{game:11} {label:8} r{i} speed {r[0]:6.1f}% rendered {r[1]:6.2f}/s emu {r[2]:3.0f}% render {r[3]:3.0f}% {r[4]:5.2f} ms | gpu {r[5]:5.1f}% = {r[6]:5.2f} ms/frame')
    if len(rr) > 1:
        print(f'{game:11} {label:8} mean rendered {statistics.mean(r[1] for r in rr):6.2f}/s gpu {statistics.mean(r[5] for r in rr):5.1f}% = {statistics.mean(r[6] for r in rr):5.2f} ms/frame')
