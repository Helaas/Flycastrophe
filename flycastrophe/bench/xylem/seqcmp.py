#!/usr/bin/env python3
"""Two runs' frame hashes compared in order of drawing: for runs that are deterministic frame by frame (threaded rendering off).
Finds the offset at which the runs' pixel hashes agree best, then counts frames whose pixels differ, and whether the
input hashes agreed. usage: seqcmp.py A.log B.log"""
import re, sys
pat = re.compile(r'glhash: in ([0-9a-f]+) out ([0-9a-f]+)')
a, b = ([m.groups() for m in map(pat.search, open(p, errors='replace')) if m] for p in sys.argv[1:3])
def score(o):
    pairs = list(zip(a[max(0, -o):], b[max(0, o):])); return sum(x[1] == y[1] for x, y in pairs), len(pairs)
o = max(range(-30, 31), key=lambda k: score(k)[0]); same, n = score(o)
pairs = list(zip(a[max(0, -o):], b[max(0, o):]))
first = next((i for i, (x, y) in enumerate(pairs) if x[1] != y[1]), None)
print(f'frames {len(a)} and {len(b)}, aligned at {o:+d}: {n} compared, {len(set(x[1] for x, _ in pairs))} distinct pictures, {same} identical, {n - same} differ (first at {first}); inputs agree on {sum(x[0] == y[0] for x, y in pairs)}')
